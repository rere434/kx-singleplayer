extends "res://tests/school_recovery_logic.gd"
const Healing=preload("res://game/school_healing_ranks.gd")
func finish():print("SCHOOL_HEALING_RANKS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func ordered(s):
	if not s.units.has("pet1"):return
	var first=["hero1","pet1"]
	for id in s.units:
		if id not in first:first.append(id)
	s.order=first;focus(s,"hero1")
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-healing-ranks-logic-"),"isolated actual client source"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup();b.load_school_training(src);var m=b.school_training
	if not ck(["200020","200024","200007","200032"].all(func(id):return m.rank_limit(id)==12) and m.rank_limit("200083")==5 and "253" in m.rank_problem("200083"),"four complete original chains and strict dew V: "+str(m.healing.gaps)):finish();return
	var fxd=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	if not ck(fxd is Dictionary and fxd.get("routes") is Dictionary,"real native private cache route index"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	# Experienced test formation includes its actual two known petals;
	# default formal host below separately uses only earned ones.
	var p=role.candidate(g,2,0,"医疗精修").profile;p.level=200;p.gold=100000
	for id in ["200022","200005"]:
		if not ck(learn(m,p,id),"actual source first course "+id):finish();return
	for id in Healing.HEAL_IDS:
		var maxrank=m.rank_limit(id);var d=Healing.SPEC[id]
		for tier in range(1,maxrank+1):
			var row=m.rank_row(id,tier);var turns=int(Healing.DURATION[tier-1]) if id in ["200024","200083","200007"] else 0
			var targets=int(Healing.TARGETS[tier-1]) if id in ["200083","200007"] else 1
			if not ck(row.level==d.levels[tier-1] and row.cost==d.mp[tier-1] and row.percent==d.pct[tier-1] and row.targets==targets and row.turns==turns,"real original grade numbers "+id+"/"+str(tier)):finish();return
			var old=p.duplicate(true);var low=p.duplicate(true);low.level=int(row.level)-1
			ck(not m.quote(low,id).ok,"original insufficient grade")
			var q=m.quote(p,id);var fee=m.tuition(id,tier)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old,"atomic write failure"):finish();return
			q=m.quote(p,id);m.cancel();ck(not m.commit(p,q.token,func(_x):return {"ok":true}).ok and p==old,"cancel no debit")
			q=m.quote(p,id)
			if not ck(q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok and p.gold==old.gold-int(fee) and int(m.read(p).known[id])==tier and not m.commit(p,q.token,func(_x):return {"ok":true}).ok,"exact one grade fee and no repeated receipt"):finish();return
			p=JSON.parse_string(JSON.stringify(p))
			var s=Sim.new().setup(b);s.start(p,61);ordered(s)
			var u=s.units.hero1;var v=s.units.hero2;var current=s._skill(id);var mp=u.mp
			var old_body=u.source_appearance;var record={}
			if id=="200020":
				v.max_hp=100000;v.hp=1000
				var r=s.act(id,"hero2");var events=r.events.filter(func(x):return x.kind=="heal" and x.skill==id)
				var want=mini(int(d.cap[tier-1]),roundi(v.max_hp*.01*int(row.percent)))
				if not ck(r.ok and u.mp==mp-row.cost and v.hp==1000+want and events.size()==1 and events[0].rank==tier and events[0].source_body==old_body and events[0].amount==want,"actual direct original by rank, base no officer bonus"):finish();return
				record={"actual_heal":want,"events":events.size(),"state_omitted":row.get("state_omitted",false)}
			elif id=="200032":
				v.hp=0;v.mp=37
				var want=roundi(v.max_hp*.01*int(row.percent));var body=v.source_appearance;var r=s.act(id,"hero2")
				var events=r.events.filter(func(x):return x.kind=="revive" and x.skill==id)
				if not ck(r.ok and u.mp==mp-row.cost and v.hp==want and v.mp==37 and v.source_appearance==body and events.size()==1 and int(events[0].rank)==tier and events[0].source_body==old_body,"actual same corpse original revive and no free MP"):finish();return
				record={"actual_revive":want}
			elif id=="200007":
				var r=s.act(id,"hero2");var events=r.events.filter(func(x):return x.kind=="buff" and x.skill==id)
				var count=mini(targets,s.units.values().filter(func(x):return x.side=="ally" and x.hp>0).size())
				if not ck(r.ok and u.mp==mp-row.cost and events.size()==count and events.all(func(x):return x.rank==tier and x.source_body==old_body and x.amount==turns),"actual ward affects only legal alive seats and original state rank"):finish();return
				var st=Support.state(v,id);ck(int(st.rank)==tier and st.turns==turns and int(st.percent)==int(row.percent),"stored ward rank and actual source")
				var before=v.hp;var want=roundi(100*(1.-.01*row.percent));s._apply([],s.units.enemy1,v,"attack",100)
				ck(before-v.hp==want,"actual direct damage diminished by current real grade")
				for i in turns:Support.age(v)
				ck(Support.state(v,id).is_empty(),"actual ward expires after original personal count")
				record={"raw100_to":want,"targets":count,"turns":turns}
			else:
				v.max_hp=100000;v.hp=1000;var r=s.act(id,"hero2")
				var events=r.events.filter(func(x):return x.kind=="buff" and x.skill==id)
				var count=mini(targets,s.units.values().filter(func(x):return x.side=="ally" and x.hp>0).size());var st=Support.state(v,id)
				if not ck(r.ok and u.mp==mp-row.cost and v.hp==1000 and events.size()==count and events.all(func(x):return x.rank==tier and x.source_body==old_body) and st.rank==tier and st.turns==turns,"actual initial source state, no immediate heal or stale rank"):finish();return
				var cap=int(row.cap);var want=roundi(v.max_hp*.01*row.percent);if cap>0:want=mini(want,cap)
				var stored_rank=int(st.rank)
				# A controlled later current-row change cannot rewrite the
				# previously applied source state or its actor identity.
				s._school_rows[id].rank=99;u.source_appearance="later_body_fixture"
				var ticks=[]
				for i in turns:R.tick(s,ticks,v);Support.age(v)
				if not ck(v.hp==1000+want*turns and ticks.size()==turns and ticks.all(func(x):return x.kind=="heal" and x.phase=="tick" and x.rank==stored_rank and x.source_body==old_body and x.amount==want) and Support.state(v,id).is_empty(),"actual stored current-grade heal each own turn, source identity not recomputed later"):finish();return
				record={"per_tick":want,"targets":count,"turns":turns}
			var k=id+":"+str(tier)
			ck(current.rank==tier and fxd.routes.has(k) and Healing.exact_route(current.route_proof,fxd.routes[k]),"exact own original group/audio/action "+k)
			if tier in [1,5,6,9,12]:evidence[k]=record
		ck(not m.quote(p,id).ok,"verified end or strict conflict stops next grade")
	var bad=p.duplicate(true);bad.penglai_lessons.known["200020"]=13
	ck(m.granted(bad).is_empty(),"unknown grade fails, no silent downgrade")
	bad=p.duplicate(true);bad.penglai_lessons.known.erase("200024")
	ck(m.granted(bad).is_empty(),"missing native prerequisite denies")
	# Both optional interpretations explicitly selected, not default. The
	# true raw route/MP and textual MP remain distinct.
	for mode in ["client_table","historical_guide"]:
		var cfg=FileAccess.open(Healing.LOCAL_RANK,FileAccess.WRITE);cfg.store_string(JSON.stringify({"dew_conflict_mode":mode}));cfg.close()
		var model=P.new();model.load_source(src)
		var six=model.rank_row("200083",6);var ten=model.rank_row("200083",10)
		if not ck(model.rank_limit("200083")==12 and six.source_mp==253 and six.guide_mp==235 and six.cost==(253 if mode=="client_table" else 235) and ten.cap==(0 if mode=="client_table" else 3000),"explicit conflict option verified entire source "+mode):finish();return
		var copy=p.duplicate(true)
		for tier in range(6,13):
			if not ck(learn(model,copy,"200083") and int(model.read(copy).known["200083"])==tier,"optional each original sequential grade after deliberate rule "+mode+"/"+str(tier)):finish();return
		var bb=Book.new();bb.setup();bb.load_school_training(src);var s=Sim.new().setup(bb);s.start(copy,67);ordered(s)
		var v=s.units.hero2;v.max_hp=100000;v.hp=1000;var u=s.units.hero1;var mp=u.mp
		var r=s.act("200083","hero2");var wanted=18000 if mode=="client_table" else 3000
		var tick=[];R.tick(s,tick,v)
		ck(r.ok and u.mp==mp-360 and tick.size()==1 and tick[0].amount==wanted and tick[0].rank==12,"actual optional cap/no cap differences, same native rank XII source")
		evidence[mode]={"VI_mp":six.cost,"XII_per_turn":wanted,"XII_cap":ten.cap}
	var cfg=FileAccess.open(Healing.LOCAL_RANK,FileAccess.WRITE);cfg.store_string('{"dew_conflict_mode":"unknown"}');cfg.close()
	var a=Healing.new();a.load_policy()
	ck(a.price.is_empty() and a.decision=="strict","bad policy does not silently unlock conflicts")
	finish()
