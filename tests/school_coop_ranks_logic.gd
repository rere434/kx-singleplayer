extends "res://tests/school_assistance_logic.gd"
const Up=preload("res://game/school_coop_ranks.gd")
func finish():print("SCHOOL_COOP_RANKS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-coop-ranks-logic-"),"isolated actual source fixture"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"native original tables"):finish();return
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	if not ck(fx is Dictionary and fx.get("routes") is Dictionary,"actual privately derived native FX route index"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var c=Book.new();b.snapshot_for_battle(c);Form.extend(c.encounter,10)
	for sid in [1,6]:
		var m=b.combat_school_advanced[sid]
		if not ck(Up.SCHOOL[sid].all(func(id):return m.rank_for(id).limit.get(id)==12),"all continuous source ranks "+str(m.coop_ranks.gap)):finish();return
		var p=role.candidate(g,sid,0,"精修真修","adventure").profile;p.level=200;p.gold=100000
		for id in (["100001","100708"] if sid==1 else ["600008","600005"]):
			if not ck(learn(m,p,id),"base lawful precursor "+id):finish();return
		# Actual primary remains 80 sampled local stars; no creature forged
		# into the source identity. This is a controlled high-star boundary.
		p.pets.starter.total_stars=80
		for id in Up.SCHOOL[sid]:
			var spec=Up.SPEC[id]
			for tier in range(1,13):
				var row=m.rank_row(id,tier)
				if not ck(row.level==spec.levels[tier-1] and row.cost==spec.mp[tier-1] and row.percent==spec.damage[tier-1] and (id!="600003" or row.secondary_pct==spec.drain[tier-1]),"exact real source grade values "+id+"/"+str(tier)):finish();return
				var low=p.duplicate(true);low.level=row.level-1
				ck(not m.quote(low,id).ok,"real insufficient level refuses")
				var old=p.duplicate(true);var fee=m.cfg.fees[id] if tier==1 else m.rank_for(id).fee(id,tier);var q=m.quote(p,id)
				if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old,"atomic failed write leaves grade and wallet"):finish();return
				q=m.quote(p,id);m.cancel();ck(not m.commit(p,q.token,func(_x):return {"ok":true}).ok and p==old,"cancel no debit")
				q=m.quote(p,id)
				if not ck(q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok and p.gold==old.gold-int(fee) and int(p.martial_lessons.known[id])==tier and not m.commit(p,q.token,func(_x):return {"ok":true}).ok,"success single exact debit, no repeat"):finish();return
				p=JSON.parse_string(JSON.stringify(p))
				var s=Sim.new().setup(c);s.start(p,33);focus(s,"hero1")
				var u=s.units.hero1;var pet=s.units.pet1;var actor_=pet if id=="100007" else u;var mana=u.mp;var pm=pet.mp
				var count=1 if id=="600003" else 7
				var primary="enemy2";var picks=[primary]
				for target in s.targets(id):
					if target!=primary and picks.size()<count:picks.append(target)
				var hp={};var expected=[];var before=s.rng.state
				for target in picks:
					var v=s.units[target];v.hp=100000;v.max_hp=100000;hp[target]=v.hp
					expected.append(maxi(1,roundi(s._damage(actor_,v,1.)*.01*float(row.percent))))
				u.hp=maxi(1,u.max_hp-1000);var missing=u.max_hp-u.hp;var oldhp=u.hp
				s.rng.state=before
				ck(not s.act(id,"hero2").ok and u.mp==mana and s.rng.state==before,"illegal side no cost or randomness")
				var r=s.act(id,primary);var hits=r.events.filter(func(x):return x.kind=="damage" and x.skill==id)
				if not ck(r.ok and r.events[0].rank==tier and u.mp==mana-row.cost and pet.mp==pm and hits.map(func(x):return x.target)==picks and hits.map(func(x):return x.amount)==expected and hits.all(func(x):return x.actor==actor_.id),"actual current grade cast exact HP and payer "+id+"/"+str(tier)):finish();return
				var routed=r.events[0].source_route;var k=id+":"+str(tier)
				ck(fx.routes.has(k) and Up.exact_route(routed,fx.routes[k]) and routed==m.rank_row(id,1).route_proof,"exact same original visual groups, timing, sounds by tier "+k)
				if id=="600003":
					var heal=r.events.filter(func(x):return x.kind=="heal" and x.skill==id)
					var want=mini(missing,roundi(float(expected[0])*float(row.secondary_pct)*.01))
					ck(heal.size()==1 and heal[0].actual_initial_loss==expected[0] and heal[0].amount==want and u.hp-oldhp==want,"real current drain percent and actual missing HP")
				else:ck(r.events[0].target_count==7 and r.events[0].main_pet_key=="starter" and r.events[0].main_pet_stars==80,"actual owned primary controls count, no rank-based target expansion")
				if tier in [1,6,12]:evidence[k]={"level":row.level,"mp":row.cost,"pct":row.percent,"damage":expected,"drain_pct":row.get("secondary_pct",0),"target_count":count}
			ck(not m.quote(p,id).ok and m.rank_row(id,13).is_empty(),"XIII blocked")
		var bad=p.duplicate(true);bad.martial_lessons.known[Up.SCHOOL[sid][0]]=13
		ck(m.granted(bad).is_empty(),"bad grade fails closed and retained")
	var f=FileAccess.open(Up.LOCAL_RANK,FileAccess.WRITE);f.store_string('{"pricing":{"600003":[2,4]}}');f.close()
	var mod=Up.new();mod.load_policy();ck(mod.fee("600003",3)==6 and mod.fee("600007",2)==8,"partial configurable tuition")
	f=FileAccess.open(Up.LOCAL_RANK,FileAccess.WRITE);f.store_string('{"pricing":{"600003":[-1,0]}}');f.close()
	mod.load_policy();ck(mod.fee("600003",2)<0,"invalid local rules refuse")
	finish()
