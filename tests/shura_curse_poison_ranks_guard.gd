extends "res://tests/school_assistance_logic.gd"
const R=preload("res://game/shura_curse_poison_ranks.gd")
const Sup=preload("res://game/school_support.gd")
const P=preload("res://game/school_poison.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
func finish():print("SHURA_DOT_GRADE_GUARD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func put(d:Dictionary):
	var out=FileAccess.open(R.OVER,FileAccess.WRITE);out.store_string(JSON.stringify(d));out.close()
func go():
	var h=OS.get_environment("HOME").simplify_path();var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if not ck(h.get_file().begins_with("kx-m61-shura-dot-guard-") and not FileAccess.file_exists(R.OVER),"isolated controlled fixture"):finish();return
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual native source"):finish();return
	var m=b.combat_school_advanced[3];var role=Role.new();role.load_local(src);var g=Growth.new().setup(b)
	var p=role.candidate(g,3,0,"毒咒受控","adventure").profile;p.gold=10000;p.level=193
	for id in ["300005","300526","300054"]:
		if not ck(learn(m,p,id),"source legal prior "+id):finish();return
	var mag=Table.new().table(m.files[2],R.IDS,false,{"300042":Array(range(81,92))})
	var sts=Table.new().table(m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]),R.IDS,true,{"300042":Array(range(81,92))})
	if not ck(range(81,92).all(func(n):return mag.has("300042%02d"%n) and sts.has("300042%02d"%n)) and m.rank_row("300042",81).is_empty(),"11 special native 81–91 rows not actual learning grades"):finish();return
	for id in [R.CURSE,R.SWARM,R.BLOOD]:
		var data=[]
		for n in range(1,13):
			var i=n-1;var row=m.rank_row(id,n);var key=id+"%02d"%n
			var turns=R.CAP[i] if id==R.CURSE else R.BLOOD_TURNS[i] if id==R.BLOOD else 3
			if not ck(row.rank==n and row.cost==R.COST[id][i] and row.percent==R.PERCENT[id][i] and row.turns==turns and R.exact_route(row.route_proof,mag[key].route),"exact original grade route/MP/pct/turns "+key):finish();return
			if id==R.BLOOD:ck(row.cap==R.BLOOD_CAP[i] and row.secondary_pct==row.percent,"original blood cap "+key)
			if id==R.SWARM:ck(row.secondary_pct==R.GROUP_DOT[i] and row.turns==3,"separate original derived wound percentage "+key)
			var before=p.duplicate(true);var low=p.duplicate(true);low.level=row.level-1;var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before and not m.quote(low,id).ok and learn(m,p,id) and m.read(p).known[id]==n,"atomic legal controlled tuition "+key):finish();return
			data.append([row.cost,row.turns,row.percent])
		ck(m.rank_row(id,13).is_empty() and not m.quote(p,id).ok,"ordinary XII ends "+id);evidence[id]=data
	var saved=p.duplicate(true);var old=b.encounter.duplicate(true)
	if not ck(Form.extend(b.encounter,10),"controlled ten-target field"):finish();return
	p.pets.starter.total_stars=20
	var sim=Sim.new().setup(b);sim.start(p,131);b.encounter=old;focus(sim,"hero1")
	var who=sim.units.hero1;var mp=who.mp;var choices=sim.targets(R.CURSE)
	var curse=sim.act(R.CURSE,choices.back());var accepted=curse.events.filter(func(e):return e.kind=="debuff" and e.skill==R.CURSE);var cast=curse.events.filter(func(e):return e.kind=="cast" and e.skill==R.CURSE)
	if not ck(curse.ok and accepted.size()==5 and cast.size()==1 and cast[0].target_count==5 and who.mp==mp-140 and accepted.all(func(e):return e.rank==12 and e.attempt_rank==12 and e.target in cast[0].curse_targets and e.target_body==sim.units[e.target].source_appearance),"five accepted enemy bodies, actual rank/identity cost"):finish();return
	var target=sim.units[accepted[0].target];var state=Sup.state(target,R.CURSE)
	if not ck(state.turns in [4,5] and state.source_turns==3 and state.guide_turns==5 and state.rank==12 and Sup.incoming(target,"attack",100)==125,"default source dispute visible and 25% shared strongest actual vulnerability"):finish();return
	target.hg_turns=2;target.hg_pct=40
	ck(Sup.incoming(target,"attack",100)==140,"Firecloud and curse use stronger, not multiply")
	for i in 5:Sup.age(target)
	ck(Sup.state(target,R.CURSE).is_empty(),"five true recipient ages")
	# Controlled survivability only: add HP for cap duration observations,
	# not an actual playthrough or a claim the sample enemy has this HP.
	sim.start(p,132);focus(sim,"hero1");var u=sim.units.hero1;var v=sim.units.enemy2
	v.hp=200000;v.max_hp=200000
	var old_hp=v.hp;mp=u.mp
	var blood=sim.act(R.BLOOD,v.id);var initial=blood.events.filter(func(e):return e.kind=="damage" and e.skill==R.BLOOD and e.phase=="initial");var during=blood.events.filter(func(e):return e.kind=="damage" and e.skill==R.BLOOD and e.phase=="tick");var dots=blood.events.filter(func(e):return e.kind=="debuff" and e.skill==R.BLOOD)
	if not ck(blood.ok and u.mp==mp-160 and initial.size()==1 and initial[0].phase=="initial" and initial[0].rank==12 and initial[0].amount==24000 and old_hp-v.hp==24000*(1+during.size()) and dots.size()==1 and dots[0].rank==12 and dots[0].damage_per_turn==24000,"one original blood damage capped at 24000, recipient dot receipt"):finish();return
	var x=Sup.state(v,R.BLOOD)
	ck(x.rank==12 and x.turns==5-during.size() and x.target_body==v.source_appearance and x.status_group=="buff_542" and x.tick_group=="NULL","exact stored victim rank and null native periodic event")
	for i in int(x.turns):
		var hp=v.hp;var events=[]
		if not ck(not P.tick(sim,events,v) and hp-v.hp==24000 and events.size()==1 and events[0].phase=="tick" and events[0].rank==12 and events[0].target_body==v.source_appearance and events[0].source_status_group=="buff_542" and events[0].source_event_group=="NULL","personal original blood tick "+str(i+1)):finish();return
	ck(Sup.state(v,R.BLOOD).is_empty(),"five and only five ticks")
	old=b.encounter.duplicate(true);Form.extend(b.encounter,10);sim.start(p,133);b.encounter=old;focus(sim,"hero1");u=sim.units.hero1
	var pet=sim.units.pet1;var sk=sim._skill(R.SWARM)
	if not ck(sk.rank==12 and sk.targets==3 and pet.assist_stars==20,"controlled 20-star actual-source shaped main pet"):finish();return
	choices=sim.targets(R.SWARM)
	for k in choices:sim.units[k].hp=200000;sim.units[k].max_hp=200000
	mp=u.mp;var pet_mp=pet.mp;var group=sim.act(R.SWARM,choices[0]);var hits=group.events.filter(func(e):return e.kind=="damage" and e.skill==R.SWARM and e.phase=="initial");dots=group.events.filter(func(e):return e.kind=="debuff" and e.skill==R.SWARM)
	if not ck(group.ok and u.mp==mp-170 and pet.mp==pet_mp and hits.size()==mini(3,choices.size()) and dots.size()==hits.size() and hits.all(func(e):return e.rank==12 and e.source_body==pet.source_appearance and e.actor=="pet1" and e.phase=="initial"),"group true payer/main actor, one actual initial hit per target despite two source beats"):finish();return
	for hit in hits:
		v=sim.units[hit.target];var r=Sup.state(v,R.SWARM)
		ck(r.power==roundi(hit.amount*.13) and r.rank==12 and r.turns in [2,3] and r.source_pet_uid==pet.assist_uid and r.target_body==v.source_appearance,"derived once from actual HP loss, exact owner")
		for i in int(r.turns):
			var es=[];var hp=v.hp
			ck(not P.tick(sim,es,v) and hp-v.hp==roundi(hit.amount*.13) and es.size()==1 and es[0].actor=="pet1" and es[0].rank==12 and es[0].source_event_group=="NULL","single actual recipient tick "+str(i+1))
		ck(Sup.state(v,R.SWARM).is_empty(),"group 3 ticks ends")
	put({"curse_duration":"strict"})
	ck(not m.shura_dot_ranks.unchanged(m,R.CURSE),"configuration invalidates stale stage")
	m.shura_dot_ranks.parse_ranks(m)
	ck(m.rank_for(R.CURSE).limit[R.CURSE]==3 and m.rank_row(R.CURSE,4).is_empty() and m.rank_row(R.BLOOD,12).rank==12 and m.rank_row(R.SWARM,12).rank==12,"strict dispute only blocks curse chain, not other families")
	ck(m.read(saved).known[R.CURSE]==12,"current strict variant preserves earned stored XII")
	put({"curse_duration":"client_state"});m.shura_dot_ranks.parse_ranks(m)
	ck(m.rank_row(R.CURSE,4).turns==2 and m.rank_row(R.CURSE,12).turns==3 and m.rank_row(R.CURSE,12).guide_turns==5,"explicit alternative client state day")
	finish()
