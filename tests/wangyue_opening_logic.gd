extends "res://tests/trio_branch_logic.gd"
const Passive=preload("res://game/wangyue_opening.gd")
const Formation=preload("res://game/local_battle_formation.gd")
func finish():print("WANGYUE_OPENING_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func damage(s)->Array:return s.opening_events.filter(func(x):return x.kind=="damage" and x.skill==Passive.ID)
func grow(s,root_,profile,stars,count_:int):
	var b=Book.new();s.snapshot_for_battle(b);Formation.extend(b.encounter,count_)
	var p=profile.duplicate(true);p.pets.starter.total_stars=stars
	var sim=Sim.new().setup(b);sim.start(p,17)
	return sim
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-wangyue-opening-logic-"),"isolated tests"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup();if not ck(b.load_school_training(src).ok,"source setup"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var m=b.combat_school_advanced[5];var id=Passive.ID
	if not ck(m.rows.has(id),"original row ready: "+m.opening.error):finish();return
	var row=m.rows[id];ck(row.passive and row.level==30 and row.cost==0 and row.opening_cap==60 and row.prerequisite=="501001" and not row.has("route_proof"),"original passive only no simulated cast route")
	var p=role.candidate(g,5,0,"散射望月").profile;p.gold=100;p.level=30
	ck(not m.check(p,id).ok,"predecessor gate")
	if not ck(learn(m,p,"501001"),"actual predecessor lesson transaction"):finish();return
	var low=p.duplicate(true);low.level=29;ck(not m.check(low,id).ok,"original gate level30")
	var base=Sim.new().setup(b);base.start(p,17);ck(base.opening_events.is_empty(),"ordinary no learned passive unchanged")
	var q=m.quote(p,id);var prev=p.duplicate(true)
	ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==prev,"failed write no debit")
	if not ck(learn(m,p,id) and m.granted(p).has(id),"real learned one fee"):finish();return
	ck(int(p.gold)==int(prev.gold)-int(row.branch_fee) and not m.check(p,id).ok,"one fee and no duplicate")
	p=JSON.parse_string(JSON.stringify(p));var original=p.duplicate(true)
	var sim=Sim.new().setup(b);sim.start(p,17)
	var hits=damage(sim)
	if not ck(hits.size()==2 and sim.opening_events[0].kind=="opening_passive" and not sim.opening_events.any(func(x):return x.kind=="cast"),"two actual before-turn hits, no fabricated animation"):finish();return
	for h in hits:
		ck(h.amount>0 and h.amount<=60 and base.units[h.target].hp-sim.units[h.target].hp==h.amount,"HP delta equals emitted capped damage")
	ck(sim.round_no==1 and sim.units.hero1.mp==base.units.hero1.mp and sim.units.hero1.hp==base.units.hero1.hp and p==original,"no turn or MP spent nor profile writes")
	var events=sim.take_opening_events();var hp=sim.units.enemy1.hp;var rng0=sim.rng.state
	sim._apply_opening(p);ck(not events.is_empty() and sim.take_opening_events().is_empty() and sim.units.enemy1.hp==hp and sim.rng.state==rng0,"opening replay/refresh cannot duplicate damage or consume RNG")
	focus(sim,"hero1")
	ck(not id in sim.units.hero1.skills and not sim.actions().any(func(x):return x.id==id) and sim.targets(id).is_empty() and not sim.act(id,"enemy1").ok and sim.rng.state==rng0,"never a manual or repeated action")
	var counts=[]
	for st in [0,10,20,40,60,80]:
		var s=grow(b,src,p,st,10);var n=damage(s).size()
		counts.append(n);ck(n==Passive.target_count(row.opening_targets,st) and n>=2,"star tier "+str(st))
		ck(damage(s).all(func(x):return x.amount<=60) and damage(s).map(func(x):return x.target).size()==n,"capped stable multi-seat hits")
	var invalid=p.duplicate(true);invalid.pets.starter.origin="copycat"
	var s=Sim.new().setup(b);s.start(invalid,17);ck(s.opening_events.is_empty() and s.opening_summary.targets==0,"wrong native identity no silent substitute")
	invalid=p.duplicate(true);invalid.pets.starter.total_stars=-1;s.start(invalid,17);ck(s.opening_events.is_empty(),"malformed native stars never grants")
	var other=role.candidate(g,2,0,"其他门人").profile;other.level=40;other.gold=100;ck(not m.check(other,id).ok,"no cross-school grant")
	# A genuine trial may set local armor before turn one. Verify reduced
	# actual opening damage instead of silently bypassing it.
	s.start(p,17,50);ck(s.units.enemy1.max_hp-s.units.enemy1.hp==roundi(float(hits[0].amount)*.5) and s.opening_events.any(func(x):return x.kind=="local_wood_guard"),"opening respects boss armor")
	var copy=Book.new();b.snapshot_for_battle(copy)
	copy.encounter.units[4].hp=1;copy.encounter.units[4].spd=999999
	s=Sim.new().setup(copy);s.start(p,17);ck(s.units.enemy1.hp==0 and s.actor!="enemy1" and s.result=="" and s.round_no==1,"first initiative killed during entry, choose living actor without consuming a round")
	copy.encounter.units[5].hp=1
	s.start(p,17);ck(s.result=="win" and s.actor=="" and s.opening_events[-1].kind=="end","opening-only victory settles through standard result")
	# Config validation in this isolated HOME, not editing live project.
	var f=FileAccess.open(Passive.LOCAL,FileAccess.WRITE);f.store_string('{"targets":{"10":1}}');f.close()
	ck(Passive.settings().is_empty(),"invalid local target count refuses admission")
	var loaded=School.new().setup_school(5);ck(loaded.load_source(src).ok and not loaded.rows.has(id) and loaded.granted(p)==["501001"],"disabled bad new rule leaves existing earned skill")
	f=FileAccess.open(Passive.LOCAL,FileAccess.WRITE);f.store_string('{"targets":{"80":10}}');f.close()
	ck(Passive.settings().targets["80"]==10 and Passive.settings().targets["0"]==2,"partial valid override and defaults")
	evidence={"counts":counts,"normal_hits":hits,"source_status":"50001101","profile_unchanged":true}
	finish()
