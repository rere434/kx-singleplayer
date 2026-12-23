extends SceneTree
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const HUD=preload("res://app/battle_hud.gd")
var checks={};var ar;var fx
func ck(n:String,b:bool):
	checks[n]=b
	if not b:printerr("FAIL ",n)
func event(k:String,id:String,tar:String,n:int)->Dictionary:
	return {"kind":k,"skill":id,"actor":"hero1","target":tar,"amount":n}
func tick(s:float):
	fx._process(s)
	for tw in get_processed_tweens():tw.custom_step(s)
func marks(r:Dictionary):
	# Synthetic route exercise only: no original imagery reconstructed.
	for ref in r.groups:
		var tex=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);tex.fill(Color.PURPLE)
		fx.groups[ref.name]={"src":"atlases/synthetic-test.webp","frames":1,"duration":3.,"fps":1,"w":8,"h":8,"cols":1}
		fx._textures[ref.name]=ImageTexture.create_from_image(tex)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),83)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},sim.snapshot())
	var hud=HUD.new();ar.add_child(hud);hud.setup(args[0]);hud.sync(sim.snapshot(),[{"id":"300054","name":"烈风蚀骨","cost":1,"enabled":true},{"id":"400020","name":"天雷返","cost":23,"enabled":true}],false);hud.open_mode("magic")
	fx=ar.sk_fx
	for id in ["300054","400020"]:
		ck(id+" actual normal/gray icon",hud.command_art.lookup(id,0)!=null and hud.command_art.lookup(id,1)!=null)
	var w=fx.describe("300054");var c=fx.describe("400020")
	ck("original wind own route",w.groups.map(func(x):return x.name)==["magic_300054","magic_300054_hit","magic_300042_beat"] and w.sounds.attack=="sound/skill-xl-lfsg.wav")
	ck("original charge own route",c.groups.map(func(x):return x.name)==["cardshow01","magic_400020_store"] and c.sounds.attack=="sound/skill-mz-tlf.wav")
	ck("sample exact groups/audio all missing",(w.groups+c.groups).all(func(q):return fx.groups.get(q.name,{}).get("status")=="source_group_missing") and fx.missing_audio_refs("300054").size()==1 and fx.missing_audio_refs("400020").size()==1)
	var e=[event("cast","300054","enemy2",1),event("damage","300054","enemy2",45),event("damage","300054","enemy1",41)]
	e[0].rank=1;e[0].source_route=w.duplicate(true)
	var p=Plan.plan(e,0,w.actions,ar._chest,ar._foot)
	ck("wind one beat 1000ms not 500ms, two actual contacts",p.pulses.size()==1 and p.pulses[0].contacts.map(func(y):return y.id)==["enemy2","enemy1"] and p.effect_time=={1:1.,2:1.} and p.motions[0].code==611)
	var iv=fx.issued_fx;var snd=fx.issued_sounds
	ar.play_events(e);ck("wind reports 3 missing groups and own absent motion/audio",ar.toast.contains("缺3组原演出") and ar.toast.contains("缺动作611") and ar.toast.contains("缺原音"))
	tick(.98);ck("wind real results not shown early",ar.tips.is_empty());tick(.03)
	ck("wind one genuine HP label per real target",ar.tips.map(func(y):return y.text)==["−45","−41"] and fx.issued_fx==iv and fx.issued_sounds==snd)
	tick(3.);ar.tips.clear();fx.clear_fx()
	var charge=[event("cast","400020","hero1",23),event("charge","400020","hero1",1)]
	charge[0].phase="charge";charge[0].rank=1;charge[0].source_route=c.duplicate(true);charge[1].percent=30
	var pc=Plan.plan(charge,0,c.actions,ar._chest,ar._foot)
	ck("self charge original own action 613 and self-only contact",pc.pulses.size()==1 and pc.pulses[0].contacts.map(func(y):return y.id)==["hero1"] and pc.motions.map(func(y):return y.code)==[613,613])
	ar.play_events(charge)
	ck("charge informs exact missing original groups/audio and no fake hit",ar.toast.contains("缺2组原演出") and ar.toast.contains("缺原音") and ar.actors.hero1.action=="source:613" and ar.actors.hero1.info().path.ends_with("/613.c3"))
	tick(.02);ck("charge is truthful state label, not enemy damage",ar.tips.size()==1 and ar.tips[0].id=="hero1" and ar.tips[0].text=="蓄力 · 下回合敏捷+30%" and fx.issued_fx==iv and fx.issued_sounds==snd)
	tick(3.);ar.tips.clear();fx.clear_fx();marks(c)
	ar.play_events(charge)
	ck("synthetic exact future materials attach self/caster only",fx.issued_fx-iv==2 and fx.active.all(func(y):return y.pos==ar._chest("hero1") and y.source_group in ["cardshow01","magic_400020_store"]))
	tick(3.1);ar.tips.clear();fx.clear_fx()
	var release=[event("cast","400020","enemy2",0),event("damage","400020","enemy2",130)]
	release[0].rank=1;release[0].phase="release"
	ck("release has no charge plan even with cached original charge row",Plan.plan(release,0,c.actions,ar._chest,ar._foot).is_empty())
	ck("release schedules exactly one actual outcome label",Plan.release_effect_time(release,0)=={1:.15})
	iv=fx.issued_fx;snd=fx.issued_sounds;var last=fx.last_action
	ar.play_events(release)
	ck("release explicitly unproven, no original charge groups/audio/cue even with supplied markers",ar.toast.contains("原释放演出缺证") and fx.issued_fx==iv and fx.issued_sounds==snd and fx.last_action==last and fx._queue.is_empty())
	tick(.16);ck("release actual one numeric hit on selected enemy",ar.tips.size()==1 and ar.tips[0].id=="enemy2" and ar.tips[0].text=="−130")
	tick(3.);ar.tips.clear();fx.clear_fx()
	# Even a malformed caller giving release the (valid) charge proof cannot play it.
	release[0].source_route=c.duplicate(true);ar.play_events(release)
	ck("release cannot replay charge when passed its route object",fx.issued_fx==iv and fx.issued_sounds==snd and fx._queue.is_empty())
	tick(3.);ar.tips.clear();fx.clear_fx()
	var wrong=charge.duplicate(true);wrong[0].erase("source_route")
	ar.play_events(wrong);ck("unproven charge does not use available cached groups",fx.issued_fx==iv and fx.issued_sounds==snd and ar.toast.contains("未证实"))
	tick(3.);ar.tips.clear();fx.clear_fx()
	var cancel=event("charge_cancel","400020","hero1",0);cancel.reason="换身，蓄气取消";ar.play_events([cancel]);tick(.2)
	ck("actual cancelled charge label, no cast or hit",ar.tips.size()==1 and ar.tips[0].text.contains("换身") and fx.issued_fx==iv)
	ar.free();print("FOLLOWUP_FX ",JSON.stringify({"checks":checks,"passed":checks.values().count(true),"ok":not false in checks.values()}));quit(1 if false in checks.values() else 0)
