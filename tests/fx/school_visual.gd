extends SceneTree
## Real asset compatibility + committed-event playback, separate from save/training tests.
const Arena=preload("res://app/arena.gd")
const School=preload("res://fx/school_presentation.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Game=preload("res://game/progression.gd")
const HUD=preload("res://app/battle_hud.gd")
var ckdata:Dictionary={}
func ck(n:String,b:bool):ckdata[n]=b;if not b:printerr("FAIL ",n)
func ev(k:String,id:String,who:String,other:String,amount:int=1)->Dictionary:return {"kind":k,"skill":id,"actor":who,"target":other,"amount":amount}
func _initialize():call_deferred("run")
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()<2:printerr("pass absolute source and cache roots");quit(2);return
	var b=Book.new();b.setup();var g=Game.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),3)
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},sim.snapshot())
	var hud=HUD.new();ar.add_child(hud);hud.setup(a[0]);var items=[]
	for id in School.NAMES:items.append({"id":id,"name":School.NAMES[id],"cost":1,"enabled":true})
	hud.sync(sim.snapshot(),items,false);hud.open_mode("magic")
	for id in School.NAMES:
		var bs=hud.menu.get_children().filter(func(node):return node is Button and node.get_meta("skill_id","")==id and node.icon!=null and node.get_meta("original_skill_icon",false))
		ck("real native school button icon "+id,bs.size()==1 and hud.command_art.lookup(id,1)!=null)
	var fx=ar.sk_fx;fx.audio.watch_retirement()
	var probe:Array=[]
	var all_the_same=fx.describe("600005").groups==fx.describe("760023").groups and fx.describe("600005").sounds==fx.describe("760023").sounds
	ck("original route shared with legacy trial; IDs remain separate",all_the_same)
	for id in School.NAMES:
		var targets=["hero1","hero2","pet1","pet2"] if id=="100001" else ["enemy1","enemy1","enemy1"] if id=="600008" else ["enemy1","enemy2"]
		var src="hero2" if id=="100001" else "hero1";var e=[ev("cast",id,src,targets[0])]
		if id=="600008":e.append(ev("self_cost",id,src,src,63))
		for dst in targets:e.append(ev("buff" if id=="100001" else "damage",id,src,dst,17))
		if id=="600008":e.append(ev("fatigue",id,src,src,1))
		var acts=fx.describe(id).actions;var plan=School.plan(e,0,acts,ar._chest,ar._foot)
		var expected={"100001":[901,1,4,1,1],"100701":[618,3,2,1,0],"600008":[402,1,1,1,0],"600005":[903,1,2,3,1]}[id]
		ck(id+" native motion and correct visual pulse/actual recipient count",plan.motion==expected[0] and plan.pulses.size()==expected[1] and plan.pulses[0].contacts.size()==expected[2])
		fx.clear_fx();ar.tips.clear()
		var fc=fx.issued_fx;var sc=fx.issued_sounds
		ar.play_events(e)
		ck(id+" avatar playing exact own unaltered source",ar.actors[src].info().path.ends_with("/%03d.c3"%expected[0]))
		ck(id+" reports specific missing samples if any",(ar.toast.contains("有动作、无可用贴图") and ar.toast.contains("缺原音")) if id=="100701" else (ar.toast.contains("缺1组原演出") and not ar.toast.contains("缺原音")) if id=="600008" else (ar.toast.contains("原阵面3组缺") and not ar.toast.contains("缺原音")) if id=="100001" else (not ar.toast.contains("缺")))
		if id=="600005":
			var hit=fx.active.filter(func(x):return x.source_group=="100knife1_atk")
			ck("lightning at both impacted enemy chests and nowhere else",hit.size()==2 and hit[0].pos==ar._chest("enemy1") and hit[1].pos==ar._chest("enemy2"))
			ck("single cast art / one original audio file",fx.active.filter(func(x):return x.source_group=="100knife1_conjure").size()==1 and fx.audio.last_ref.to_lower().ends_with("skill-ltzr.wav"))
		if id=="100701":
			ck("net damage only once at last visual beat",is_equal_approx(plan.effect_time[1],3.6) and is_equal_approx(plan.effect_time[2],3.6))
			var cut=e.duplicate(true);cut.append(ev("defeat",id,src,"enemy2"));cut.append(ev("cast",id,"hero2","enemy2"));cut.append(ev("damage",id,"hero2","enemy2"))
			var p=School.plan(cut,0,acts,ar._chest,ar._foot)
			ck("no following hits on a defeated unit or next cast bleed",p.pulses[0].contacts.size()==2 and p.pulses[1].contacts.size()==1 and p.pulses[2].contacts.size()==1 and is_equal_approx(p.effect_time[2],2.0))
		fx._process(4.)
		for tw in get_processed_tweens():tw.custom_step(4.)
		ck(id+" actual total native FX + native sound",fx.issued_fx-fc==expected[3] and fx.issued_sounds-sc==expected[4])
		if id=="600008":
			ck("bloodknife emitted once but up to three real damage pops + one self-cost",ar.tips.filter(func(x):return x.text=="−17").size()==3 and ar.tips.filter(func(x):return x.text=="耗血 63").size()==1 and ar.tips.filter(func(x):return x.text.contains("力竭")).size()==1)
			var early=[e[0],e[1],e[2],ev("defeat",id,src,"enemy1"),e[-1]]
			var p=School.plan(early,0,acts,ar._chest,ar._foot)
			ck("early kill shows only the actual one hit",p.effect_time.size()==3 and p.pulses[0].contacts.size()==1)
	var n=fx.issued_sounds;var fc=fx.issued_fx
	fx.clear_fx();var evs=[ev("cast","600005","hero1","enemy1"),ev("damage","600005","hero1","enemy1")]
	ar.play_events(evs);fx._process(0.01)
	ck("only one valid recipient does not receive two hits",fx.issued_fx-fc==2 and fx.issued_sounds-n==1 and fx.active.filter(func(x):return x.anchor_kind=="target").size()==1)
	probe.append_array(fx.audio.retirement_probes());probe.append_array(fx.audio._streams.values().map(func(v):return weakref(v)))
	ar.free();var end=Time.get_ticks_msec()+3000
	while probe.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<end:await process_frame
	ck("no orphaned original playback",not probe.any(func(w):return w.get_ref()!=null))
	print("SCHOOL_VISUAL ",JSON.stringify({"ok":not false in ckdata.values(),"checks":ckdata}));quit(1 if false in ckdata.values() else 0)
