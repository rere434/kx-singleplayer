extends SceneTree
## Current original manifests, actual arena, synthetic positive markers only where no actual source exists.
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const HUD=preload("res://app/battle_hud.gd")
const RANKS=preload("res://game/martial_ranks.gd")
const IDS=["300526","400027","501003"]
var checks={};var ar;var fx
func ck(n:String,b:bool):
	checks[n]=b
	if not b:printerr("FAIL ",n)
func emit_event(k:String,id:String,tar:String,amount:=0,actor:="hero1")->Dictionary:
	return {"kind":k,"skill":id,"actor":actor,"target":tar,"amount":amount}
func events(id:String)->Array:
	if id=="300526":return [emit_event("cast",id,"enemy2",5),emit_event("sleep",id,"enemy2",2),emit_event("resist",id,"enemy1")]
	return [emit_event("cast",id,"enemy2",7),emit_event("damage",id,"enemy2",38)]
func tick(s:float):
	fx._process(s)
	for tw in get_processed_tweens():tw.custom_step(s)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),83)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},sim.snapshot())
	var hud=HUD.new();ar.add_child(hud);hud.setup(args[0]);var acts=[]
	for id in IDS:acts.append({"id":id,"name":Plan.NAMES[id],"cost":5 if id=="300526" else 7,"enabled":true})
	hud.sync(sim.snapshot(),acts,false);hud.open_mode("magic")
	fx=ar.sk_fx;fx.audio.watch_retirement()
	var expect={
		"300526":{"groups":["conjure-xiuluo","magic_300526_screen","magic_300526_hit"],"motions":[611],"sound":"sound/skill-xl-xslh.wav","beats":1,"start":1.0,"last":1.0,"render":3},
		"400027":{"groups":["beat_300_1"],"motions":[380,607,381],"sound":"sound/skill-mhp.wav","beats":1,"start":1.6,"last":1.6,"render":1},
		"501003":{"groups":["magic_wjcx_arrow_3","beat_shot"],"motions":[750,751,752],"sound":"sound/skill-wy-t-wjcx.wav","beats":5,"start":0.0,"last":.6,"render":6}}
	for id in IDS:
		var x:Dictionary=expect[id]
		var icons=hud.menu.get_children().filter(func(node):return node is Button and node.get_meta("skill_id","")==id and node.get_meta("original_skill_icon",false))
		ck(id+" own original icon normal/grey",icons.size()==1 and icons[0].icon!=null and hud.command_art.lookup(id,1)!=null)
		var r=fx.describe(id);var e=events(id);e[0].rank=1;e[0].source_route=r.duplicate(true)
		ck(id+" exact source phase groups",r.groups.map(func(y):return y.name)==x.groups and r.sounds.get("attack")==x.sound)
		ck(id+" sample missing exact groups/audio",r.groups.all(func(y):return fx.groups.get(y.name,{}).get("status")=="source_group_missing") and fx.missing_audio_refs(id)==[x.sound])
		var p=Plan.plan(e,0,r.actions,ar._chest,ar._foot)
		ck(id+" exact source timing and one result",p.pulses.size()==x.beats and p.effect_time.keys()==[1] and is_equal_approx(p.effect_time[1],x.last) and p.motions.map(func(y):return y.code)==x.motions)
		ck(id+" only committed actual exact target",p.pulses.all(func(y):return y.contacts.map(func(z):return z.id)==["enemy2"]))
		var altered=e.duplicate(true);altered.append(emit_event("cast",id,"enemy1",7));altered.append(emit_event("damage",id,"enemy1",38))
		ck(id+" other cast never creates extra contact",Plan.plan(altered,0,r.actions,ar._chest,ar._foot).effect_time.keys()==[1])
		fx.clear_fx();ar.tips.clear();ar.actors.hero1.set_action("idle")
		var prev=fx.issued_sounds;var vis=fx.issued_fx
		ar.play_events(e)
		ck(id+" explicit sample omissions",ar.toast.begins_with(Plan.NAMES[id]) and ar.toast.contains("缺%d组原演出"%x.groups.size()) and ar.toast.contains("缺原音") and ar.toast.contains("缺动作%d"%({"300526":611,"400027":607,"501003":751}[id])))
		if float(x.last)>.02:
			tick(float(x.last)-.02)
			ck(id+" actual outcome not drawn early",ar.tips.is_empty())
		tick(.03)
		var actual=ar.tips.filter(func(z):return z.id=="enemy2").map(func(z):return z.text)
		ck(id+" exactly one actual result label",actual==(["睡眠 · 2回合"] if id=="300526" else ["−38"]))
		tick(.4)
		if id=="300526":
			ck("sleep does not trigger fake hit action on either actor",ar.actors.enemy1.action!="hit" and ar.actors.enemy2.action!="hit")
			ck("resisted enemy gets actual resist not sleep",ar.tips.any(func(z):return z.id=="enemy1" and z.text=="抵抗"))
			ar.tips.clear();var wake=emit_event("resist",id,"enemy2",0,"enemy2");wake.reason="受伤惊醒";ar.play_events([wake]);tick(.2)
			ck("later awakening independent of cast",ar.tips.any(func(z):return z.text=="受伤惊醒"))
		tick(5.)
		ck(id+" no fabricated replacement audio/image",fx.issued_fx==vis and fx.issued_sounds==prev)
		fx.clear_fx();ar.tips.clear()
		var wrong=e.duplicate(true);wrong[0].source_route.groups[0].name="unrelated_effect"
		ar.play_events(wrong)
		ck(id+" rejects modified route instead of using other spell",ar.toast.contains("本阶缓存缺失或不匹配") and fx.issued_fx==vis and fx.issued_sounds==prev)
		tick(4.);ar.tips.clear();fx.clear_fx()
		# Positive-path marker: synthetic in-memory 8x8 material, never claimed or shipped as original art.
		for ref in r.groups:
			var tex=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);tex.fill(Color.PURPLE)
			fx.groups[ref.name]={"src":"atlases/synthetic-test.webp","frames":1,"duration":3.,"fps":1,"w":8,"h":8,"cols":1}
			fx._textures[ref.name]=ImageTexture.create_from_image(tex)
		fx.play_skill(id,ar._chest("hero1"),ar._chest("enemy2"),1,p.pulses);fx._process(maxf(2.,float(x.last)+.04))
		ck(id+" synthetic positive exact group anchors / five visual beats with one outcome",fx.issued_fx-vis==x.render and fx.active.filter(func(y):return y.anchor_kind=="target" and y.pos==ar._chest("enemy2")).size()==x.beats and not fx.active.any(func(y):return y.anchor_kind=="target" and y.pos==ar._chest("enemy1")))
		fx.clear_fx()
	var sick=events("300526");sick[1]=emit_event("resist","300526","enemy2")
	ck("two truly resisted targets have no original hit contact",Plan.plan(sick,0,fx.describe("300526").actions,ar._chest,ar._foot).pulses[0].contacts.is_empty())
	# A second successful target is an additional exact contact, not another cast.
	sick[1]=emit_event("sleep","300526","enemy2",2);sick[2]=emit_event("sleep","300526","enemy1",2)
	var both=Plan.plan(sick,0,fx.describe("300526").actions,ar._chest,ar._foot)
	ck("two real successful sleep targets share one beat",both.pulses.size()==1 and both.pulses[0].contacts.map(func(y):return y.id)==["enemy2","enemy1"] and both.effect_time.size()==2)
	ar.free()
	print("NEW_SCHOOL_FX ",JSON.stringify({"checks":checks,"passed":checks.values().count(true),"ok":not false in checks.values(),"scope":"sample real source manifest; positive future source routing only synthetic markers"}));quit(1 if false in checks.values() else 0)
