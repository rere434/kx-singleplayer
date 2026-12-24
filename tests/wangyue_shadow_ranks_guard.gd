extends "res://tests/school_assistance_logic.gd"
const Up=preload("res://game/school_coop_ranks.gd")
const SKILL="500052"
func finish():
	print("WANGYUE_SHADOW_RANKS_GUARD ",JSON.stringify({"passed":passed,"errors":failures,"evidence":evidence,"scope":"source/controlled combat, not natural rank or stars"}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-m58-shadow-ranks-guard-"),"isolated controlled fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual 5670 skill source"):finish();return
	var g=Growth.new().setup(b);g.load_birth_source(src,"");var role=Role.new();role.load_local(src)
	var m=b.combat_school_advanced[5];var up=m.rank_for(SKILL)
	if not ck(up.limit.get(SKILL)==12 and up.gap.get(SKILL,"")=="","all 12 continuous source rows: "+str(up.gap)):finish();return
	var p=role.candidate(g,5,0,"影袭验证","adventure").profile;p.level=210;p.gold=100000
	for id in ["501001","500011"]:
		if not ck(learn(m,p,id),"controlled actual prerequisite "+id):finish();return
	var sb=Book.new();b.snapshot_for_battle(sb);Form.extend(sb.encounter,10)
	var spec=Up.SPEC[SKILL];var route=m.rank_row(SKILL,1).route_proof
	for tier in range(1,13):
		var row=m.rank_row(SKILL,tier)
		if not ck(row.rank==tier and row.level==spec.levels[tier-1] and row.cost==spec.mp[tier-1] and row.percent==spec.damage[tier-1] and row.route_proof==route and (tier==1 or row.requires==["50001101",SKILL+"%02d"%(tier-1)]),"precise original rank/tree/mana/route "+str(tier)):finish();return
		var low=p.duplicate(true);low.level=row.level-1
		ck(not m.quote(low,SKILL).ok,"real level gate rejected "+str(tier))
		var old=p.duplicate(true);var fee=int(m.cfg.fees[SKILL] if tier==1 else up.fee(SKILL,tier));var q=m.quote(p,SKILL)
		if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old,"failed write atomic"):finish();return
		q=m.quote(p,SKILL);m.cancel();ck(not m.commit(p,q.token,func(_x):return {"ok":true}).ok and p==old,"cancel with no change")
		q=m.quote(p,SKILL)
		if not ck(q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok and p.gold==old.gold-fee and p.martial_lessons.known[SKILL]==tier and not m.commit(p,q.token,func(_x):return {"ok":true}).ok,"single paid rank, repeat token refused"):finish();return
		p=JSON.parse_string(JSON.stringify(p))
		# Controlled star boundary (never claimed as actual grown pet).
		for star in [0,10,20,40,60,80] if tier in [1,12] else [20]:
			p.pets.starter.total_stars=star
			var s=Sim.new().setup(sb);s.start(p,33);focus(s,"hero1")
			var u=s.units.hero1;var pet=s.units.pet1;var picks=["enemy2"];var legal=s.targets(SKILL);var n=Aid.count(star,2)
			for who in legal:
				if who not in picks and picks.size()<n:picks.append(who)
			var expected=[];var rng=s.rng.state
			for target in picks:
				var v=s.units[target];v.hp=100000;v.max_hp=100000;expected.append(maxi(1,roundi(s._damage(pet,v,1.)*.01*row.percent)))
			s.rng.state=rng;var mp=u.mp;var pm=pet.mp
			if not ck(not s.act(SKILL,"hero2").ok and u.mp==mp and s.rng.state==rng,"wrong side leaves MP and rng"):finish();return
			var r=s.act(SKILL,"enemy2");var hits=r.events.filter(func(e):return e.kind=="damage" and e.skill==SKILL)
			if not ck(r.ok and u.mp==mp-row.cost and pet.mp==pm and r.events[0].rank==tier and r.events[0].main_pet_stars==star and r.events[0].target_count==n and r.events[0].source_route==route and hits.map(func(x):return x.target)==picks and hits.map(func(x):return x.amount)==expected and hits.all(func(x):return x.actor=="pet1"),"exact actual rank"+str(tier)+"/controlled main stars"+str(star)):finish();return
			if tier in [1,12] and star in [0,80]:evidence[str(tier)+"/"+str(star)]={"cost":row.cost,"pct":row.percent,"targets":picks,"loss":expected}
	ck(m.rank_row(SKILL,13).is_empty() and not m.quote(p,SKILL).ok,"no phantom XIII")
	var broken=p.duplicate(true);broken.martial_lessons.known[SKILL]=13
	ck(m.granted(broken).is_empty(),"invalid grade fails closed")
	var f=FileAccess.open(Up.LOCAL_RANK,FileAccess.WRITE)
	f.store_string('{"pricing":{"500052":[13,3]}}');f.close()
	var rules=Up.new();rules.load_policy()
	ck(rules.fee(SKILL,2)==13 and rules.fee(SKILL,12)==43 and rules.fee("600007",2)==8,"new price independently configurable, prior local values preserved")
	f=FileAccess.open(Up.LOCAL_RANK,FileAccess.WRITE);f.store_string('{"pricing":{"500052":[-1,0]}}');f.close()
	rules.load_policy();ck(rules.fee(SKILL,2)<0,"invalid price refused")
	finish()
