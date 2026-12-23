extends SceneTree
## Actual native assets and source recipes, with isolated presentation event fixtures.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var checks=0;var errors=[];var facts={}
func ck(ok:bool,k:String):
	checks+=1
	if not ok:errors.append(k);printerr("INJURY_FX_FAIL ",k)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func ev(k:String,id:String,who:String,target:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":who,"target":target,"amount":n}
func cast(id:String,tar:String,num:int)->Dictionary:
	var e=ev("cast",id,"hero1",tar,num);e.rank=1;e.source_route=fx.describe(id).duplicate(true);return e
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},sim.snapshot());fx=ar.sk_fx
	var t=fx.describe("400001");var d=fx.describe("600003")
	ck(t.groups.map(func(q):return q.name)==["beat_301"] and int(t.actions.uIntoneAction)==380 and int(t.actions.uAtkAction)==602 and int(t.actions.uAtkDelay)==2200 and int(t.actions.uHitCount)==1 and fx.missing_audio_refs("400001")==["sound/skill-mz-hsx.wav"],"actual original first injury route and missing original sound/action boundary")
	ck(d.groups.map(func(q):return q.name)==["bloodknife"] and int(d.actions.uIntoneAction)==901 and int(d.actions.uAtkAction)==401 and int(d.actions.uHitCount)==1 and d.sounds.attack=="sound/skill-xixue.wav" and fx.missing_audio_refs("600003").is_empty(),"actual original drain own visible group and decodable sound")
	ck(ar.injury_event_ref=={"name":"beat_300","field":"strEventEffect","anchor":"target"} and not fx.groups.get("beat_300",{}).has("src"),"unique real original status event ref, sample absent")
	var injury=ev("debuff","400001","hero1","enemy2",3);injury.merge({"stat":"internal_injury","damage_per_turn":40,"refreshed":true})
	var e=[cast("400001","enemy2",43),ev("damage","400001","hero1","enemy2",793),injury]
	var p=Plan.plan(e,0,t.actions,ar._chest,ar._foot)
	ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==["enemy2"] and p.effect_time=={1:2.2,2:2.2},"initial true HP loss and injury status share one raw first beat, no second hit")
	var start=fx.issued_fx;var snd=fx.issued_sounds;ar.play_events(e)
	ck(ar.actors.hero1.action=="source:380" and ar.actors.hero1.info().path.ends_with("/380.c3") and ar.toast.contains("缺动作602") and ar.toast.contains("缺原音") and ar.toast.contains("原内伤周期组缺"),"actual compatible first motion, exact missing source disclosure")
	tick(2.19);ck(ar.tips.is_empty() and fx.issued_fx==start,"no early damage or source hit")
	tick(.03);ck(fx.issued_fx==start+1 and fx.active.size()==1 and fx.active[0].source_group=="beat_301" and fx.active[0].pos==ar._chest("enemy2") and ar.tips.map(func(q):return q.text)==["−793","内伤 · 每回合 −40 · 3回合"],"real source beat_301 one first hit and true injury value")
	facts.tiger={"issued_source_hits":fx.issued_fx-start,"source":"beat_301","numeric":ar.tips.map(func(q):return q.text)}
	tick(4.);ar.tips.clear();fx.clear_fx();start=fx.issued_fx
	var periodic=ev("damage","400001","departed-old-caster","enemy2",40);periodic.phase="tick";periodic.source_body="player_0001"
	var before=ar.actors.hero1.action;var last=fx.last_action
	ar.play_events([periodic]);tick(.16)
	ck(ar.tips.map(func(q):return q.text)==["内伤 −40"] and ar.tips[0].id=="enemy2" and fx.issued_fx==start and fx.issued_sounds==snd and fx.last_action==last and ar.actors.hero1.action==before,"tick only real victim despite old caster absent; missing original event not substituted")
	tick(3.);ar.tips.clear();fx.clear_fx()
	# Routing-only marker (not any original or shipped art) proves future exact
	# periodic group selection, with current sample's real group absent.
	var mark=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);mark.fill(Color.CYAN)
	fx.groups.beat_300={"src":"atlases/route-marker-only.webp","frames":1,"duration":3.,"fps":1,"w":8,"h":8,"cols":1};fx._textures.beat_300=ImageTexture.create_from_image(mark)
	periodic.amount=0;ar.play_events([periodic]);tick(.16)
	ck(fx.active.size()==1 and fx.active[0].source_group=="beat_300" and fx.active[0].pos==ar._chest("enemy2") and ar.tips.map(func(q):return q.text)==["内伤 −0"] and fx.issued_sounds==snd and fx.last_action==last,"legal zero tick uses only exact verified original status event group; no recast")
	tick(4.);ar.tips.clear();fx.clear_fx();start=fx.issued_fx;ar.injury_event_ref={};ar.play_events([periodic]);tick(.16)
	ck(fx.issued_fx==start,"without proven status row, even available marker must not play")
	var status={"hp":20,"school_support_status":{"400001":{"turns":2,"percent":5,"power":40}}}
	ck(Plan.support_status(status)==["伤2"],"actual persistent injury rounds shown")
	status.hp=0;ck(Plan.support_status(status).is_empty(),"KO does not keep stale injury counter")
	tick(4.);ar.tips.clear();fx.clear_fx();start=fx.issued_fx
	var heal=ev("heal","600003","hero1","hero1",17);heal.phase="drain";heal.actual_initial_loss=334
	var w=[cast("600003","enemy2",85),ev("damage","600003","hero1","enemy2",334),heal]
	p=Plan.plan(w,0,d.actions,ar._chest,ar._foot)
	ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==["enemy2"] and p.effect_time=={1:0.,2:0.},"own real drain self result does not make caster a bloodknife target")
	ar.play_events(w);tick(.02)
	ck(ar.actors.hero1.action=="source:401" and ar.actors.hero1.info().path.ends_with("/401.c3") and fx.issued_fx==start+1 and fx.issued_sounds==snd+1 and fx.audio.last_ref.to_lower()=="sound/skill-xixue.wav" and fx.active.size()==1 and fx.active[0].source_group=="bloodknife" and fx.active[0].pos==ar._chest("enemy2"),"actual source bloodknife one enemy only, original own motion and actual audio")
	ck(ar.tips.map(func(q):return q.text)==["−334","饮血 +17"] and ar.tips.map(func(q):return q.id)==["enemy2","hero1"],"real HP loss plus actual separate self heal once")
	facts.drain={"source":"bloodknife","source_sound":fx.audio.last_ref,"actual_labels":ar.tips.map(func(q):return q.text)}
	tick(4.);ar.tips.clear();fx.clear_fx();heal.amount=0;ar.play_events(w);tick(.02)
	ck(ar.tips.map(func(q):return q.text)==["−334","饮血 +0"],"real full-health heal zero never fakes positive gain")
	tick(4.);ar.tips.clear();fx.clear_fx();start=fx.issued_fx;heal.actual_initial_loss=0;var miss=[cast("600003","enemy2",85),heal];ar.play_events(miss);tick(.02)
	ck(fx.issued_fx==start and ar.tips.map(func(q):return q.text)==["饮血 +0"],"actual prevented first damage with zero result cannot invent bloodknife contact")
	ar.free();print("INJURY_DRAIN_FX ",JSON.stringify({"checks":checks,"errors":errors,"facts":facts,"scope":"true original source bodies/atlases/WAV; isolated visual outcomes and one temporary periodic marker only"}));quit(1 if not errors.is_empty() else 0)
