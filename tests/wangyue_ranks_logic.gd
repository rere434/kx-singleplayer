extends "res://tests/trio_branch_logic.gd"
const Moon=preload("res://game/wangyue_ranks.gd")
const Formation=preload("res://game/local_battle_formation.gd")
func finish():print("WANGYUE_RANKS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-wangyue-ranks-logic-"),"isolated temp home"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup();if not ck(b.load_school_training(src).ok,"actual native source tables"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var m=b.combat_school_advanced[5]
	if not ck(m.rank_catalog.limit.get("501001")==12 and m.rank_catalog.limit.get("501003")==12,"two complete source chains "+str(m.rank_catalog.gap)):finish();return
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	if not ck(fx is Dictionary and fx.get("routes") is Dictionary,"actual privately extracted source FX routes indexed"):finish();return
	var p=role.candidate(g,5,0,"望月精修").profile;p.level=130;p.gold=100000
	var c=Book.new();b.snapshot_for_battle(c);Formation.extend(c.encounter,3)
	for id in Moon.IDS:
		var spec=Moon.SPEC[id]
		for rank_ in range(1,13):
			var row=m.rank_row(id,rank_);var wanted=3 if id=="501001" and rank_>=4 else 2 if id=="501001" else 1
			if not ck(row.level==spec.levels[rank_-1] and row.cost==spec.costs[rank_-1] and row.percent==spec.percents[rank_-1] and row.targets==wanted,"exact true level/mana/targets/damage "+id+"/"+str(rank_)):finish();return
			var low=p.duplicate(true);low.level=row.level-1;ck(not m.quote(low,id).ok,"original grade restriction")
			var alien=role.candidate(g,2,0,"别派").profile;alien.level=130;alien.gold=100000
			ck(not m.quote(alien,id).ok,"foreign class denied")
			var q=m.quote(p,id);var old=p.duplicate(true);var fee=m.cfg.fees[id] if rank_==1 else m.rank_catalog.fee(id,rank_)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old,"atomic failure preserves existing grade and wallet"):finish();return
			q=m.quote(p,id);m.cancel();ck(not m.commit(p,q.token,func(_x):return {"ok":true}).ok and p==old,"cancel confirms no debit")
			q=m.quote(p,id)
			if not ck(q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok and int(p.gold)==int(old.gold)-int(fee) and int(p.martial_lessons.known[id])==rank_ and not m.commit(p,q.token,func(_x):return {"ok":true}).ok,"single rank fee and one receipt"):finish();return
			p=JSON.parse_string(JSON.stringify(p));var sim=Sim.new().setup(c);sim.start(p,33);focus(sim,"hero1")
			var u=sim.units.hero1;var mana=u.mp;var state=sim.rng.state
			ck(not sim.act(id,"hero2").ok and sim.rng.state==state and u.mp==mana,"illegal target preserves mana and RNG")
			var choices=["enemy3","enemy1","enemy2"].slice(0,wanted);var expected=[];var hp={}
			for target in choices:
				var v=sim.units[target];hp[target]=v.hp;expected.append(mini(v.hp,maxi(1,roundi(sim._damage(u,v,1.)*float(row.percent)*.01))))
			sim.rng.state=state
			var got=sim.act(id,"enemy3");var hits=got.events.filter(func(x):return x.kind=="damage")
			if not ck(got.ok and mana-u.mp==row.cost and hits.map(func(x):return x.target)==choices and hits.map(func(x):return x.amount)==expected and got.events[0].rank==rank_,"actual one selected action exact HP changes and mana, source grade"):finish();return
			for i in hits.size():ck(hp[choices[i]]-sim.units[choices[i]].hp==expected[i],"real committed damage")
			var route=got.events[0].source_route;var key=id+":"+str(rank_)
			ck(fx.routes.has(key) and Moon.exact_route(route,fx.routes[key]),"exact source route with all action/phase/sound fields "+key)
			var same=Moon.exact_route(route,m.rank_row(id,1).route_proof)
			ck(same==(rank_<=4),"no lower group reuse after grade4")
			if rank_ in [1,4,5,9,12]:evidence[key]={"level":row.level,"cost":row.cost,"ratio":row.percent,"targets":wanted,"actual_hp":expected,"groups":route.groups}
		ck(not m.quote(p,id).ok,"cannot exceed original XII")
	var bad=p.duplicate(true);bad.martial_lessons.known.erase("501001")
	ck(m.granted(bad).is_empty(),"missing predecessor canonical record rejected after cold save")
	bad=p.duplicate(true);bad.martial_lessons.known["501001"]=13
	ck(m.granted(bad).is_empty(),"unknown grade never silently downgrades")
	# No impact on already restored passive; an invalid pricing file does
	# not erase or rebase acquired grades.
	ck(m.rank_row("500011",9).get("opening_cap")==1200 and m.rank_row("500011",10).is_empty(),"separate passive only reaches unconflicted source grade IX")
	var f=FileAccess.open(Moon.LOCAL_RANK,FileAccess.WRITE);f.store_string('{"pricing":{"501001":[2,4]}}');f.close()
	var mod=Moon.new();mod.load_policy();ck(mod.fee("501001",3)==6 and mod.fee("501003",2)==25,"partial independent local pricing")
	f=FileAccess.open(Moon.LOCAL_RANK,FileAccess.WRITE);f.store_string('{"pricing":{"501001":[-1,0]}}');f.close()
	mod.load_policy();ck(mod.fee("501001",2)<0,"invalid price not silent default")
	finish()
