extends "res://tests/three_schools_logic.gd"
const Branch=preload("res://game/trio_branch_lessons.gd")
func finish():print("TRIO_BRANCH_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func learn(m,p,id)->bool:
	var q=m.quote(p,id)
	return q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok
func choose_seed()->int:
	var rng=RandomNumberGenerator.new()
	for i in range(1,200):
		rng.seed=i
		if rng.randf()<.7 and rng.randf()<.7:return i
	return -1
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-trio-branch-logic-"),"isolated home"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual original skill sources and unique monster identities"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var saved={}
	for sid in [3,4,5]:
		var m=b.combat_school_advanced[sid]
		var old=m.course_ids()[0];var id=Branch.IDS[sid]
		if not ck(m.ready() and m.visible_ids().slice(0,2)==[old,id] and m.rows.has(id),"real native branch matches: "+id+" "+m.branches.error):finish();return
		var r=m.rows[id];var expected=Branch.DATA[id]
		ck(r.level==expected.level and r.cost==expected.mp and r.pos==expected.pos and r.page==expected.page and r.prerequisite==expected.pre and not r.route_proof.is_empty(),"original tree, rank1, mana and source timing")
		var p=role.candidate(g,sid,0,"新增门人").profile;p.gold=72;p.level=15
		var other=role.candidate(g,2,0,"外派").profile;other.level=50;other.gold=72
		ck(not m.quote(other,id).ok,"no cross-school grant")
		var low=p.duplicate(true);low.level=r.level-1
		ck(not m.quote(low,id).ok,"source level gate")
		if expected.pre!="":
			ck(not m.quote(p,id).ok,"required earlier learned skill")
			if not ck(learn(m,p,old),"legitimate earlier lesson"):finish();return
		var quote=m.quote(p,id);var prev=p.duplicate(true);var price=int(m.cfg.fees[id])
		if not ck(quote.ok and not m.commit(p,quote.token,func(_x):return {"ok":false}).ok and p==prev,"failed save no charge"):finish();return
		quote=m.quote(p,id);m.cancel();ck(not m.commit(p,quote.token,func(_x):return {"ok":true}).ok and p==prev,"cancelled stale confirm no charge")
		quote=m.quote(p,id)
		if not ck(quote.ok and m.commit(p,quote.token,func(_x):return {"ok":true}).ok and int(p.gold)==int(prev.gold)-price and m.granted(p).has(id),"own skill once from original source"):finish();return
		ck(int(m.read(p).known[id])==1 and not m.commit(p,quote.token,func(_x):return {"ok":true}).ok,"exact first grade and duplicate confirmation refused")
		p=JSON.parse_string(JSON.stringify(p));saved[sid]=p
		var sim=Sim.new().setup(b);sim.start(p,82);sim.order=["hero1","hero2","enemy1","enemy2"];focus(sim,"hero1")
		if not ck(id in sim.units.hero1.skills and not id in sim.units.hero2.skills,"source only owned player ability restored"):finish();return
		var u=sim.units.hero1;var mp=u.mp;var rnd=sim.rng.state
		ck(not sim.act(id,"hero2").ok and u.mp==mp and sim.rng.state==rnd,"invalid ally target before cost or RNG")
		var a=sim.units.enemy1;var z=sim.units.enemy2;var hp=z.hp;var other_hp=a.hp
		if sid==3:
			sim.rng.seed=choose_seed()
			var act=sim.act(id,"enemy2")
			if not ck(act.ok and u.mp==mp-5 and z.hp==hp and a.hp==other_hp and act.events.filter(func(x):return x.kind=="sleep" and x.skill==id).size()==2 and a.shura_sleep==2 and z.shura_sleep==2,"two real independently successful sleeps, no direct damage"):finish();return
			# Known recovery rule: 15% default exposed; exercise extremes
			# on copied isolated status without altering official application rate.
			ck(r.sleep_escape_pct==15 and a.shura_escape_pct==15,"local escape default reaches recipient")
			a.shura_escape_pct=0;z.shura_escape_pct=0
			var oldpet=int(a.sleep);var e=[]
			ck(Branch.on_turn(sim,e,a) and a.shura_sleep==1 and Branch.on_turn(sim,e,a) and a.shura_sleep==0 and not Branch.on_turn(sim,e,a) and a.sleep==oldpet,"two personal skips; old sleep untouched")
			z.shura_escape_pct=100
			ck(not Branch.on_turn(sim,e,z) and z.shura_sleep==0 and e[-1].reason=="挣脱","configurable per-action escape")
			var sample=sim.units.enemy1
			sample.shura_sleep=2;sample.shura_wake_on_damage=true
			Branch.on_damage(e,u,sample,sim,0);ck(sample.shura_sleep==2,"no wake on zero HP loss")
			Branch.on_damage(e,u,sample,sim,1);ck(sample.shura_sleep==0,"optional real damage wake")
			# Use actual dispatch/initiative, not just helper calls:
			sim=Sim.new().setup(b);sim.start(p,choose_seed());sim.order=["hero1","enemy2","enemy1","hero2"];focus(sim,"hero1")
			sim._school_rows[id].sleep_escape_pct=0
			var res=sim.act(id,"enemy2")
			ck(res.ok and res.events.filter(func(x):return x.kind=="skip" and x.skill==id).size()==2 and sim.actor=="hero2" and sim.units.enemy1.shura_sleep==1 and sim.units.enemy2.shura_sleep==1,"actual initiative skips two affected enemies independently")
			evidence[id]={"cost":5,"sleep_events":act.events.filter(func(x):return x.kind=="sleep"),"percent":[r.person_pct,r.monster_pct],"turns":2}
		else:
			var expected_damage=maxi(1,roundi(sim._damage(u,z,1.)*r.percent*.01));sim.rng.state=rnd
			var act=sim.act(id,"enemy2");var hits=act.events.filter(func(x):return x.kind=="damage" and x.skill==id)
			if not ck(act.ok and u.mp==mp-7 and z.hp==hp-expected_damage and a.hp==other_hp and hits.size()==1 and hits[0].amount==expected_damage,"single target exact total and no secondary/extra animation ticks"):finish();return
			ck(act.events[0].rank==1 and act.events[0].source_route==r.route_proof,"exact source route carried to presentation")
			evidence[id]={"ratio":r.percent,"hit":expected_damage,"source_hit_count":r.route_proof.actions.uHitCount,"source_interval":r.route_proof.actions.uHitInterval}
	# Disabled/invalid new branch preserves already learned base skills; the
	# absent current branch remains in the save but cannot be applied/relearned.
	var f=FileAccess.open(Branch.Override,FileAccess.WRITE);f.store_string('{"enabled":false}');f.close()
	var m=School.new().setup_school(4)
	ck(m.load_source(src).ok and "400028" in m.visible_ids() and "400027" not in m.visible_ids() and "400020" not in m.visible_ids() and m.granted(saved[4])==["400028"] and not m.quote(saved[4],"400027").ok and saved[4].martial_lessons.known.has("400027"),"disabled branch leaves old learned skill and preserves branch record")
	f=FileAccess.open(Branch.Override,FileAccess.WRITE);f.store_string('{"sleep_escape_pct":101}');f.close()
	m=School.new().setup_school(3)
	ck(m.load_source(src).ok and "300005" in m.visible_ids() and "300067" in m.visible_ids() and "300526" not in m.visible_ids() and "300054" not in m.visible_ids() and m.branches.error!="","invalid old branch policy preserves base and independent later curse without unavailable sleep/wind")
	f=FileAccess.open(Branch.Override,FileAccess.WRITE);f.store_string('{"sleep_escape_pct":0,"sleep_refresh":false,"sleep_wake_on_damage":true}');f.close()
	m=School.new().setup_school(3)
	ck(m.load_source(src).ok and m.rows["300526"].sleep_escape_pct==0 and not m.rows["300526"].sleep_refresh and m.rows["300526"].sleep_wake_on_damage,"valid local policy actually reaches independent row")
	f=FileAccess.open(Branch.Override,FileAccess.WRITE);f.store_string('{"fees":{"300526":15}}');f.close()
	m=School.new().setup_school(3)
	ck(m.load_source(src).ok and m.cfg.fees["300526"]==15 and Branch.policy().fees["400027"]==16,"developer tuning partial fee overlay keeps other branch defaults")
	finish()
