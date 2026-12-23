extends SceneTree
## Real source-backed battle + boundary checks. No player profile reads or writes.
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Scene=preload("res://app/arena.gd")
const Plan=preload("res://fx/multi_hit_layout.gd")
var results:Dictionary={}
func check(key:String,ok:bool)->bool:
	results[key]=ok
	if not ok:printerr("FAIL ",key)
	return ok
func _initialize():call_deferred("_run")
func count_group(fx,g:String,p=Vector2.INF)->int:
	var n=0
	for l in fx.active:
		if l.source_group==g and (p==Vector2.INF or l.pos.is_equal_approx(p)):n+=1
	return n
func finish():
	print("JIANQI_IMPACT ",JSON.stringify({"ok":not false in results.values(),"checks":results}))
	quit(1 if false in results.values() else 0)
func _run():
	var args=OS.get_cmdline_user_args()
	if not check("external arguments",args.size()>=2):finish();return
	var b=Book.new()
	if not check("rules",b.setup().ok):finish();return
	var p=Progress.new().setup(b).new_profile()
	var sim=Sim.new().setup(b);sim.start(p,83)
	for i in 20:
		if sim.actor=="hero1":break
		sim.act("defend",sim.actor)
	if not check("hero can choose spell",sim.actor=="hero1" and sim.targets(Plan.ID).size()==2):finish();return
	var before=sim.snapshot();var a=Scene.new();root.add_child(a);a.size=Vector2(1120,620);a.set_meta("prepared_fx_cache",args[1]);a.setup(args[0],{},before);var f=a.sk_fx
	var r:Dictionary=f.describe(Plan.ID);var spec:Dictionary=r.get("actions",{})
	if not check("four local source groups",r.get("groups",[]).size()==4 and f.groups.has("shhill_si")):a.free();finish();return
	check("table hit 2 / 1800-plus-500 ms",int(spec.uHitCount)==2 and int(spec.uAtkDelay)==1800 and int(spec.uHitInterval)==500)
	var go:Dictionary=sim.act(Plan.ID,"enemy1");var done=sim.snapshot()
	var model:Dictionary=Plan.plan(go.events,0,spec,a._chest,a._foot)
	check("two real damage records in both pulses",go.ok and model.pulses[0].contacts.size()==2 and model.pulses[1].contacts.size()==2)
	var times=model.effect_time.values();times.sort()
	check("number and hit clocks match authored ms",times.size()==4 and is_equal_approx(times[0],1.8) and is_equal_approx(times[1],1.8) and is_equal_approx(times[2],2.3) and is_equal_approx(times[3],2.3))
	a.play_events(go.events);a.update_state(done);var centroid=(a._foot("enemy1")+a._foot("enemy2"))*.5
	check("startup has one cast and one screen",f.issued_fx==2 and count_group(f,"magic_100008_role")==1 and count_group(f,"shhill_scre")==1)
	f._process(1.79);check("before hit there is no impact",count_group(f,"shhill_si")==0)
	f._process(.02);check("first pulse anchored on both bodies",f.issued_fx==5 and count_group(f,"shhill_si",a._chest("enemy1"))==1 and count_group(f,"shhill_si",a._chest("enemy2"))==1)
	check("one first ground at feet",count_group(f,"magic_100008_ground",centroid)==1)
	f._process(.47);check("no early second pulse",f.issued_fx==5)
	f._process(.04);check("second pulse once per body",f.issued_fx==8 and count_group(f,"shhill_si",a._chest("enemy1"))==2 and count_group(f,"shhill_si",a._chest("enemy2"))==2)
	check("ground two total not four, no recast or sound substitution",count_group(f,"magic_100008_ground",centroid)==2 and count_group(f,"shhill_scre")==1 and count_group(f,"magic_100008_role")==1 and f.issued_sounds==0)
	check("presentation did not alter game result or turn",sim.snapshot()==done)
	var gaps=f.groups.magic_100008_role.get("missing",[]).size()
	check("actual bound material coverage displayed",f.material_notice(Plan.ID)==("缺%d层材质"%gaps if gaps else ""))
	f.groups.erase("shhill_si");check("missing group surfaced",f.material_notice(Plan.ID).begins_with("缺1组"))
	f.clear_fx();f.play_skill(Plan.ID,a._chest("hero1"),a._chest("enemy1"),1,model.pulses);f._process(1.81)
	check("missing contact art does not create substitutes",count_group(f,"shhill_si")==0 and f.missing_counts.size()>=1)
	# Existing legitimate game outcome: a unit with only one HP dies on pulse one.
	sim.start(p,83);sim.units.enemy1.hp=1
	for i in 20:
		if sim.actor=="hero1":break
		sim.act("defend",sim.actor)
	var edge=sim.act(Plan.ID,"enemy1");var killplan=Plan.plan(edge.events,0,spec,a._chest,a._foot)
	check("no second hit on unit actually defeated",edge.ok and sim.units.enemy1.hp==0 and killplan.pulses[0].contacts.size()==2 and killplan.pulses[1].contacts.size()==1 and killplan.pulses[1].contacts[0].id=="enemy2" and killplan.pulses[1].ground==a._foot("enemy2"))
	check("other skills not altered",Plan.plan([{"kind":"cast","skill":"760023"}],0,spec,a._chest,a._foot).is_empty())
	a.free();finish()
