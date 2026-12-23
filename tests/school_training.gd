extends SceneTree
const M=preload("res://game/school_training.gd")
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const PanelUI=preload("res://app/school_training_page.gd")
var oops=[]
var counts=0
var src=""
var last={}
func ck(ok:bool,n:String)->bool:
	if ok:counts+=1
	else:oops.append(n);printerr("SCHOOL_FAIL ",n)
	return ok
func save(p:Dictionary)->Dictionary:last=p.duplicate(true);return {"ok":true}
func _initialize():call_deferred("go")
func done():print("SCHOOL ",JSON.stringify({"passes":counts,"failures":oops}));quit(0 if oops.is_empty() else 1)
func go():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var m=M.new();if not ck(m.load_source(src).ok,"external four assets not emulated"):done();return
	var b=B.new();ck(b.setup().ok and b.load_school_training(src).ok,"rulebook hooks")
	var p={"level":13,"gold":72}
	var q=m.quote(p,M.IDS[0]);ck(q.ok and "旁听" in q.message and p.size()==2,"explicit audited old character; preview only")
	m.cancel();ck(not m.commit(p,q.token,save).ok,"cancel/refuse")
	var wrong={"level":13,"gold":72,"created_role":{"version":1,"school_id":1}}
	ck(not m.check(wrong,"200022").ok and m.granted(wrong)==[],"new non-Penglai not legacy")
	for malformed in [null,[],4,{},{"version":1,"school_id":"2"},{"version":0,"school_id":2},{"version":1,"school_id":2}]:
		wrong.created_role=malformed;ck(not m.check(wrong,"200005").ok,"malformed identity denied")
	var native={"level":13,"gold":72,"created_role":{"version":1,"school_id":2,"name":"竹月","avatar":"player_0003","leader":1,"starter_type":"402600"}}
	ck(m.check(native,"200005").ok and m.identity(native)=="penglai","new Penglai eligible")
	for pair in [[1,20],[13,0]]:
		var bad=p.duplicate();bad.gold=pair[1];bad.level=pair[0];ck(not m.check(bad,"200022").ok,"funds and level guard")
	q=m.quote(p,"200022");p.gold=73;ck(not m.commit(p,q.token,save).ok,"stale quote");p.gold=72
	q=m.quote(p,"200022");ck(not m.commit(p,q.token,func(a):return {"ok":false}).ok and p.size()==2 and p.gold==72,"save failure rolls back")
	for id in M.IDS:
		q=m.quote(p,id);ck(q.ok and m.commit(p,q.token,save).ok and not m.commit(p,q.token,save).ok and not m.check(p,id).ok,"single use "+id)
	ck(p.gold==40 and p[M.KEY].known.size()==2 and m.granted(JSON.parse_string(JSON.stringify(last)))==M.IDS,"reload serialize")
	var diff=p.duplicate(true);diff.created_role={"version":1,"school_id":3};ck(m.granted(diff).is_empty(),"refuse carry across identity")
	var sim=S.new().setup(b);sim.start(p,1);ck("200005" in sim.units.hero1.skills and not "200022" in sim.units.hero2.skills,"only trained first hero")
	var baseline=S.new().setup(b);baseline.start({"level":13,"gold":40},1);ck(not "200022" in baseline.units.hero1.skills,"untrained not granted")
	sim.actor="hero1";sim.pos=sim.order.find("hero1")
	ck(sim.targets("200022").size()==4 and not "enemy1" in sim.targets("200022") and not sim.act("200022","enemy1").ok,"friendly targeting mandatory")
	var mp=sim.units.hero1.mp
	for uid in ["hero1","hero2","pet1","pet2"]:sim.units[uid].hp-=500
	var h=sim.act("200022","pet1")
	var heirs=h.events.filter(func(x):return x.kind=="heal");ck(h.ok and heirs.size()==3 and heirs[0].target=="pet1" and sim.units.hero1.mp==mp-2,"3 targets, selected first, 2MP")
	for hu in heirs:ck(hu.amount==roundi(sim.units[hu.target].max_hp*.14),"14% of target max health")
	sim.actor="hero1";sim.pos=sim.order.find("hero1");var temp=sim.act("200005","hero1")
	var bs=temp.events.filter(func(x):return x.kind=="buff");ck(temp.ok and sim.units.hero1.mp==mp-5 and bs.size()==2 and sim.units.hero1.penglai_guardians==2 and sim.units.hero2.penglai_guardians==2,"two buffs; self new status not aged on cast")
	var sampled={}
	for subj in ["baseline","buffed"]:
		var v=S.new().setup(b);v.start(p,2);v.rng.seed=5077;v.actor="hero1";v.pos=v.order.find("hero1")
		if subj=="buffed":v.units.hero1.penglai_guardians=2
		var r=v.act("attack","enemy1")
		sampled[subj]=r.events.filter(func(x):return x.kind=="damage")[0].amount
		if subj=="buffed":
			ck(v.units.hero1.penglai_guardians==1,"one action used")
			v.actor="hero1";v.pos=v.order.find("hero1");v.act("defend","hero1");ck(v.units.hero1.penglai_guardians==0,"expires after second recipient action")
	ck(sampled.buffed==roundi(sampled.baseline*1.1) and sampled.buffed>sampled.baseline,"10% direct damage with same seed "+str(sampled))
	var u=PanelUI.new();root.add_child(u);ck(u.setup(p,src).ok and u.board.texture!=null and u.skill_node.icon!=null,"original heal tree/skill icon loaded")
	u.lesson("200005");ck(u.board.texture!=null and u.skill_node.icon!=null and u.tex_cache.has("Skill_AssistantDepBtn") and u.tex_cache.has("Skill_CureDepBtn"),"second original tree/skill icon, both original category buttons")
	u.free()
	ck(not m.load_source(src.path_join("missing")).ok and m.granted(p).is_empty(),"missing source not fallback")
	done()
