extends "res://tests/school_assistance_logic.gd"
const L=preload("res://game/school_trap_lessons.gd")
const Grid=preload("res://game/trap_grid.gd")
const Traps=preload("res://game/school_traps.gd")
const Recovery=preload("res://game/school_recovery.gd")
func finish():print("SCHOOL_TRAPS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-traps-logic-"),"isolated test source"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"real source tables"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var p=role.candidate(g,5,0,"陷阱真修","adventure").profile;p.level=180;p.gold=10000
	var m=b.combat_school_advanced[5]
	if not ck(L.IDS.all(func(id):return m.rows.has(id) and m.trap_lessons.limit[id]==9),"actual18 grades "+str(m.trap_lessons.gap)):finish();return
	ck(not m.quote(p,L.ICE).ok and not m.quote(p,L.FIRE).ok,"source prerequisite cannot bypass")
	if not ck(learn(m,p,"501001"),"real first prerequisite"):finish();return
	for id in L.IDS:
		for rank in range(1,10):
			var r=m.rank_row(id,rank);var low=p.duplicate(true);low.level=r.level-1
			ck(r.rank==rank and r.cost==L.FACT[id].mp[rank-1] and r.target_kind=="ground" and not m.quote(low,id).ok,"original rank "+id+"/"+str(rank))
			var before=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before and learn(m,p,id),"actual rank transaction"):finish();return
		ck(not m.quote(p,id).ok and m.current_row(JSON.parse_string(JSON.stringify(p)),id).rank==9,"cold exact ninth only")
	var s=Sim.new().setup(b)
	var victory_=b.encounter.duplicate(true)
	for count in range(2,11):
		b.encounter=victory_.duplicate(true);preload("res://game/local_battle_formation.gd").extend(b.encounter,count)
		s.start(p,4)
		var occ=Grid.occupied(s.units)
		if not ck(occ.size()==s.units.size() and Grid.available(s.units,{}).all(func(id):return not Grid.coords(id) in occ.values()),"actual formation unique ground cells "+str(count)):finish();return
		for uid in s.units:
			if s.units[uid].side!="enemy":continue
			for dst in ["hero1","hero2"]:
				var path=Grid.path(s.units,uid,dst)
				ck(path.all(func(id):return not Grid.coords(id) in occ.values()),"actual path avoids other occupied seats")
	b.encounter=victory_
	# Actual rank IX freeze; no point-target, no hit at placement, one legal
	# path is entered; choose deterministic seed by genuine native chance,
	# only this independent fixture controls RNG.
	for id in L.IDS:
		s.start(p,11);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
		var u=s.units.hero1;var v=s.units.enemy1;var hp=v.hp;var mp=u.mp;var route=Grid.path(s.units,v.id,"hero2")
		var legal=s.targets(id);var chosen=""
		for cell in route:
			if cell in legal:chosen=cell;break
		if not ck(chosen!="" and not v.id in legal and not s.act(id,v.id).ok and u.mp==mp and s.traps.is_empty(),"real path cell only, reject enemy target without cost"):finish();return
		var before=s.rng.state;var out=s.act(id,chosen)
		if not ck(out.ok and s.traps.has(chosen) and u.mp==mp-L.FACT[id].mp[8] and v.hp==hp and out.events.any(func(x):return x.kind=="trap_place") and not out.events.any(func(x):return x.kind=="damage") and s.rng.state==before,"actual ground placement no direct damage or RNG"):finish();return
		# A standing target or guard cannot trip the tile.
		focus(s,"hero2");var standing=s.act("defend","hero2")
		ck(s.traps.has(chosen) and not standing.events.any(func(x):return x.kind=="trap_trigger"),"standing actor does not trigger ground trap")
		focus(s,v.id)
		# Use a known actual 90% successful roll in the isolated logic
		# fixture; production host runs naturally without a forced draw.
		if id==L.ICE:
			for z in range(1,100):
				s.rng.seed=z;var old=s.rng.state;var rr=s.rng.randf();s.rng.state=old
				if rr<.90:break
		var actual=s.act("attack","hero2")
		var hit=actual.events.filter(func(x):return x.kind=="trap_trigger" and x.target==v.id)
		if not ck(actual.ok and hit.size()==1 and hit[0].cell==chosen and not s.traps.has(chosen) and actual.events.any(func(x):return x.kind=="trap_move" and chosen in x.cells),"actual route enters selected tile then consumes one trap"):finish();return
		evidence[id]={"cell":chosen,"route":route,"events":actual.events}
		if id==L.ICE:
			ck(v.hp==hp and actual.events.any(func(x):return x.kind=="freeze" and x.current_attack_cancelled) and not actual.events.any(func(x):return x.kind=="cast" and x.actor==v.id),"successful actual freeze interrupts current attack without direct harm")
			ck("501224" in Recovery.removable(v,true),"new actual freeze cleanseable")
			var thaw=[]
			Traps.thaw(s,thaw,v)
			ck(not v.has(Traps.FROZEN) and thaw.size()==1,"actual same actor next opportunity restored")
		else:
			var raw=mini(5000,roundi(v.max_hp*.16))
			ck(hp-v.hp==raw and v[Traps.BURN].turns==3 and v[Traps.BURN].power==raw,"true percent/cap and table3 not tooltip5")
			var ticks=[]
			for n in 3:Traps.tick(s,ticks,v)
			ck(ticks.filter(func(x):return x.kind=="damage").size()==3 and hp-v.hp==raw*4 and not v.has(Traps.BURN),"three actual per-turn losses exactly and expiry")
			evidence[id].ticks=ticks
	# An actual route missing the chosen cell cannot explode it; sound/shape
	# absent does not substitute an enemy-target cast.
	s.start(p,17);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
	var u=s.units.hero1;var v=s.units.enemy1;var route=Grid.path(s.units,v.id,"hero2")
	var off=s.targets(L.ICE).filter(func(id):return not id in route)[0]
	ck(s.act(L.ICE,off).ok,"actual legal off-route trap")
	focus(s,v.id);var miss=s.act("attack","hero2")
	ck(s.traps.has(off) and not miss.events.any(func(x):return x.kind=="trap_trigger"),"real ordinary unrelated route never detonates")
	# Same actual trap contact only when the incoming body has the verified
	# near-attack flag (M47 actual 431/500 source cases tested separately).
	s.start(p,18);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
	u=s.units.hero1;v=s.units.enemy1;route=Grid.path(s.units,v.id,"hero2");var near=s.targets(L.ICE).filter(func(id):return id in route)[0]
	ck(s.act(L.ICE,near).ok,"actual legal route trap")
	v.erase("local_counter_melee");focus(s,v.id);miss=s.act("attack","hero2")
	ck(s.traps.has(near) and not miss.events.any(func(x):return x.kind=="trap_trigger"),"fixture no eligible near movement, no trap trigger")
	# Actual TTL and no same occupied cell stacking.
	s.start(p,10);focus(s,"hero1");var tile=s.targets(L.ICE)[0];var sk=s._school_rows[L.ICE]
	var temp=[];ck(Traps.place(s,temp,s.units.hero1,tile,sk) and not tile in s.targets(L.ICE),"actual placed tile cannot overlap")
	var end=s.traps[tile].ends_round;s.round_no=end-1;Traps.expire(s,temp);ck(s.traps.has(tile),"before expiry still active")
	s.round_no=end;Traps.expire(s,temp);ck(not s.traps.has(tile) and temp[-1].kind=="trap_expire","real global duration expires exactly")
	# Original high-rank tooltip duration conflict can be explicitly selected.
	var f=FileAccess.open(L.LOCAL_TRAPS,FileAccess.WRITE);f.store_string('{"burn_duration_mode":"guide_text"}');f.close()
	m.load_source(src)
	ck(m.rank_row(L.FIRE,9).ticks==5 and m.rank_row(L.FIRE,1).ticks==3,"explicit historical text mode without silent change")
	finish()
