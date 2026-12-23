extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const School=preload("res://game/martial_school.gd")
const Sim=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
const Role=preload("res://game/role_creation.gd")
var failures=[]
var passed=0
var evidence={}
func ck(condition:bool,label_:String)->bool:
	if condition:passed+=1
	else:failures.append(label_);printerr("THREE_SCHOOLS_FAIL ",label_)
	return condition
func finish():print("THREE_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func focus(s,who):
	s.actor=who;s.pos=s.order.find(who)
func _initialize():call_deferred("go")
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-three-test-"),"isolated temp home"):finish();return
	var root_dir=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):root_dir=arg.trim_prefix("--asset-root=")
	var book=Book.new();book.setup();var ok=book.load_school_training(root_dir)
	if not ck(ok.ok and book.combat_school_advanced.size()==5,"six sources, no replacement of original three"):finish();return
	var g=Growth.new().setup(book);var role=Role.new();role.load_local(root_dir)
	var saved={}
	for sid in [3,4,5]:
		var m=book.combat_school_advanced[sid];var id=m.course_ids()[0]
		if not ck(m.ready() and m.rows.has(id) and id in m.visible_ids(),"native verified learned row "+str(sid)):finish();return
		var p=role.candidate(g,sid,0,"月灵").profile;p.gold=72
		var other=role.candidate(g,2,0,"隔壁").profile;other.gold=72
		var legacy=g.new_profile();legacy.gold=72
		ck(not m.check(other,id).ok and not m.check(legacy,id).ok,"no foreign or old sample grants")
		var low=p.duplicate(true);low.level=int(m.rows[id].level)-1;ck(not m.check(low,id).ok,"level restriction")
		var poor=p.duplicate(true);poor.gold=0;ck(not m.check(poor,id).ok,"lack of silver")
		var q=m.quote(p,id);if not ck(q.ok and not m.commit(p,q.token,func(_v):return {"ok":false}).ok and not p.has("martial_lessons") and p.gold==72,"storage failure atomic"):finish();return
		q=m.quote(p,id);var result=m.commit(p,q.token,func(_v):return {"ok":true})
		if not ck(result.ok and m.granted(p)==[id] and not m.commit(p,q.token,func(_v):return {"ok":true}).ok,"learned once"):finish();return
		var wrong=p.duplicate(true);wrong.martial_lessons.known={"200022":1};ck(m.granted(wrong).is_empty(),"foreign injected save is rejected")
		var s=Sim.new().setup(book);s.start(JSON.parse_string(JSON.stringify(p)),311);focus(s,"hero1")
		var h=s.units.hero1;var m0=h.mp;var rng0=s.rng.state
		ck(not s.act(id,"hero2").ok and h.mp==m0 and s.rng.state==rng0,"refuse friendly target before cost/RNG")
		h.mp=0;ck(not s.act(id,"enemy2").ok and s.rng.state==rng0,"refuse unaffordable cast");h.mp=m0
		if sid==3:
			var a=s.units.enemy1;var b=s.units.enemy2;var r=s.act(id,"enemy2")
			ck(r.ok and r.events.filter(func(x):return x.kind=="debuff" and x.amount==2 and x.percent==10).size()==2 and a.huabing==2 and b.huabing==2,"two debuffs, not two damage hits")
			focus(s,"hero1");s.act(id,"enemy1");ck(a.huabing==2 and b.huabing==2,"recast refreshes not additive")
			var hits=[]
			for i in 3:
				focus(s,"enemy1");var before=h.hp;var state=s.rng.state;var raw=s._damage(a,h,1.0);s.rng.state=state
				var punch=s.act("attack","hero1");var loss=before-h.hp
				ck(punch.ok and loss==(roundi(raw*0.90) if i<2 else raw),"enemy action %d real damage %d raw %d"%[i+1,loss,raw]);hits.append([raw,loss])
			ck(a.huabing==0 and b.huabing==2,"each recipient's own turns, independently")
			evidence[id]={"three_hits_raw_and_actual":hits}
		else:
			var rr=.55 if sid==4 else .50
			var expect=[]
			for name_ in ["enemy2","enemy1"]:expect.append(roundi(s._damage(h,s.units[name_],1.)*rr))
			s.rng.state=rng0;var result2=s.act(id,"enemy2");var events=result2.events.filter(func(x):return x.kind=="damage")
			ck(result2.ok and h.mp==m0-1 and events.size()==2 and events[0].target=="enemy2" and events[1].target=="enemy1" and events[0].amount==expect[0] and events[1].amount==expect[1],"source percentage exact, primary first, no threefold total "+id)
			focus(s,"hero1");s.units.enemy2.hp=0;var only=s.act(id,"enemy1").events.filter(func(x):return x.kind=="damage")
			ck(only.size()==1 and only[0].target=="enemy1","dead secondary ignored")
			evidence[id]={"ratio":rr,"damage_by_target":expect}
	for patch in [{"fees":{"300005":1}},{"fees":{"300005":-1,"400028":1,"501001":1}},{"junk":1},{"enabled":"yes"},{"refresh_curse":"yes"}]:
		var f=FileAccess.open("user://override.json",FileAccess.WRITE);f.store_string(JSON.stringify(patch));f.flush();f.close()
		var m=School.new().setup_school(3);ck(not m.load_source(root_dir,"user://override.json").ok and not m.ready(),"malformed pricing cannot grant")
	var f=FileAccess.open("user://override.json",FileAccess.WRITE);f.store_string('{"fees":{"300005":8,"400028":9,"501001":10}}');f.flush();f.close()
	var m=School.new().setup_school(3);ck(m.load_source(root_dir,"user://override.json").ok and m.cfg.fees["300005"]==8,"valid separate pricing")
	f=FileAccess.open("user://override.json",FileAccess.WRITE);f.store_string('{"refresh_curse":false}');f.flush();f.close()
	m=School.new().setup_school(3)
	if ck(m.load_source(root_dir,"user://override.json").ok and not m.rows["300005"].refresh_curse,"repeat override genuinely reaches original skill row"):
		book.combat_school_advanced[3]=m
		var p=role.candidate(g,3,0,"修罗仙").profile;p.gold=20
		var q=m.quote(p,"300005");m.commit(p,q.token,func(_v):return {"ok":true})
		var sim=Sim.new().setup(book);sim.start(p,312);focus(sim,"hero1");sim.act("300005","enemy1");focus(sim,"enemy1");sim.act("attack","hero1")
		focus(sim,"hero1");sim.act("300005","enemy1");ck(sim.units.enemy1.huabing==1 and sim.units.enemy2.huabing==2,"nonrefresh policy keeps each recipient's actual remaining turns")
	var absent=School.new().setup_school(5);ck(not absent.load_source(root_dir.path_join("absent"),"").ok and not absent.ready(),"absent data not a source")
	finish()
