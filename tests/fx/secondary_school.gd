extends SceneTree
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const HUD=preload("res://app/battle_hud.gd")
const OLD=["300005","400028","501001"]
var checks={};var ar;var fx
func ck(n:String,b:bool):
	checks[n]=b
	if not b:printerr("FAIL ",n)
func event(k:String,id:String,tar:String)->Dictionary:
	return {"kind":k,"skill":id,"actor":"hero1","target":tar,"amount":2 if k=="debuff" else 38,"stat":"outgoing_damage","percent":10}
func get_e(id:String)->Array:
	var k="debuff" if id=="300005" else "damage"
	return [event("cast",id,"enemy2"),event(k,id,"enemy2"),event(k,id,"enemy1"),event(k,id,"enemy2")]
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
	for id in OLD:acts.append({"id":id,"name":Plan.NAMES[id],"cost":1,"enabled":true})
	hud.sync(sim.snapshot(),acts,false);hud.open_mode("magic")
	fx=ar.sk_fx;fx.audio.watch_retirement()
	for id in OLD:
		var icons=hud.menu.get_children().filter(func(node):return node is Button and node.get_meta("skill_id","")==id and node.get_meta("original_skill_icon",false))
		ck(id+" genuine button icon normal/grey",icons.size()==1 and icons[0].icon!=null and hud.command_art.lookup(id,1)!=null)
		var r=fx.describe(id);var e=get_e(id);var start=1.0 if id=="300005" else 1.4 if id=="400028" else .7
		var p=Plan.plan(e,0,r.actions,ar._chest,ar._foot);var stage_count=3 if id=="501001" else 1
		ck(id+" real target IDs and count",p.pulses.size()==stage_count and p.pulses[0].contacts.map(func(x):return x.id)==["enemy2","enemy1"])
		ck(id+" no duplicate net results",p.effect_time.keys()==[1,2] and is_equal_approx(p.effect_time[1],start+(stage_count-1)*.15))
		ck(id+" expected original-motion IDs",p.motions.map(func(x):return x.code)==({"300005":[611],"400028":[380,608,381],"501001":[750,751,752]}[id]))
		var dup=e.duplicate(true)
		dup.append(event("defeat",id,"enemy2"));dup.append(event("cast",id,"enemy1"));dup.append(event("damage",id,"hero2"))
		var cut=Plan.plan(dup,0,r.actions,ar._chest,ar._foot)
		ck(id+" no contacts after defeat or another cast",cut.pulses[0].contacts.size()==2 and (stage_count==1 or cut.pulses[2].contacts.size()==1) and is_equal_approx(cut.effect_time[1],start))
		fx.clear_fx();ar.tips.clear();ar.actors.hero1.set_action("idle");var prev=fx.issued_sounds;var vis=fx.issued_fx
		ar.play_events(e)
		ck(id+" correct spell label and missing sources",ar.toast.begins_with(Plan.NAMES[id]) and ar.toast.contains("缺%d组原演出"%(3 if id=="300005" else 2)) and ar.toast.contains("缺动作%d"%({"300005":611,"400028":608,"501001":751}[id])) and (ar.toast.contains("缺原音")==(id=="501001")))
		ck(id+" uses original cast only when present",ar.actors.hero1.action==("source:380" if id=="400028" else "idle"))
		ck(id+" exact point-in-time original audio",fx.issued_sounds-prev==(1 if id=="400028" else 0) and (id!="400028" or fx.audio.last_ref.to_lower()=="sound/skill-hsqj.wav"))
		tick(start-.02)
		ck(id+" result not presented early",ar.tips.is_empty())
		tick(.03+(stage_count-1)*.15)
		var labels=ar.tips.map(func(x):return x.text)
		ck(id+" exactly 2 true results",labels==(["输出 −10% · 2回合","输出 −10% · 2回合"] if id=="300005" else ["−38","−38"]))
		if id=="300005":ck("non damaging debuff not generic hit",ar.actors.enemy1.action!="hit" and ar.actors.enemy2.action!="hit")
		if id=="400028":ck("real back phase 381 fired at 1.4 s",ar.actors.hero1.action=="source:381")
		if id=="501001":ck("missing 3 motions independently cited",ar.toast.contains("缺动作750") and ar.toast.contains("缺动作751") and ar.toast.contains("缺动作752"))
		tick(5.);ck(id+" no fabricated image or extra sound",fx.issued_fx==vis and fx.issued_sounds-prev==(1 if id=="400028" else 0))
	var initial="600008";ar.play_events(get_e("400028"));ar.play_events([event("cast",initial,"enemy1"),event("damage",initial,"enemy1")]);tick(1.41)
	ck("an old back phase cannot interrupt a newer command",ar.actors.hero1.action!="source:381")
	# Strictly synthetic in-memory material markers to exercise how the SAME routes
	# fan out if the owner later supplies missing files. Not evidence of original art.
	for pair in [["300005",4],["501001",7]]:
		var id:String=pair[0];fx.clear_fx();var route=fx.describe(id)
		for ref in route.groups:
			var tex:=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);tex.fill(Color.PURPLE)
			fx.groups[ref.name]={"src":"atlases/synthetic-test.webp","frames":1,"duration":2.,"fps":1,"w":8,"h":8,"cols":1}
			fx._textures[ref.name]=ImageTexture.create_from_image(tex)
		var e=get_e(id);var a=Plan.plan(e,0,route.actions,ar._chest,ar._foot);var old=fx.issued_fx
		fx.play_skill(id,ar._chest("hero1"),ar._chest("enemy2"),1,a.pulses)
		fx._process(1.1)
		var xs=fx.active.filter(func(x):return x.anchor_kind=="target").map(func(x):return x.pos)
		var per=1 if id=="300005" else 3
		ck(id+" future valid manifest maps to every original anchor (synthetic positive)",fx.issued_fx-old==pair[1] and xs.count(ar._chest("enemy1"))==per and xs.count(ar._chest("enemy2"))==per and fx.material_notice(id)=="")
	fx.clear_fx()
	var snd=fx.audio.retirement_probes();snd.append_array(fx.audio._streams.values().map(func(s):return weakref(s)))
	ar.free();var end=Time.get_ticks_msec()+3000
	while snd.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<end:await process_frame
	ck("all actual sounds retired",not snd.any(func(w):return w.get_ref()!=null))
	print("SECONDARY_SCHOOL_FX ",JSON.stringify({"checks":checks,"ok":not false in checks.values()}));quit(1 if false in checks.values() else 0)
