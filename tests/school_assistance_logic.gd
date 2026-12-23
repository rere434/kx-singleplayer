extends "res://tests/trio_branch_logic.gd"
const Aid=preload("res://game/school_assistance.gd")
const Form=preload("res://game/local_battle_formation.gd")
const Rescue=preload("res://game/pet_relief.gd")
const Reg=preload("res://game/source_encounters.gd")
const Brewer=preload("res://game/breeder_policy.gd")
const Infant=preload("res://game/yuan_ying.gd")
func finish():print("SCHOOL_ASSISTANCE_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func victory(s,cast_array:Array=[])->bool:
	for id in cast_array:
		focus(s,"hero1");var t=s.targets(id)
		if t.is_empty() or not s.act(id,t[0]).ok:return false
	for i in 500:
		if s.result!="":break
		var who=s.actor
		var ts=s.targets("attack")
		if ts.is_empty() or not s.act("attack",ts[0]).ok:return false
	return s.result=="win"
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-assistance-logic-"),"isolated private fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"real original skill data"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var fixtures={}
	for sid in [1,6]:
		var m=b.combat_school_advanced[sid];var ids=m.BASE_COURSES[sid]+Aid.COURSES[sid];var active=Aid.COURSES[sid][1];var passive=Aid.COURSES[sid][0]
		if not ck(m.rows.has(active) and m.rows.has(passive),"both native lessons proven "+str(sid)+": "+m.assistance.error):finish();return
		var p=role.candidate(g,sid,0,"协攻真修").profile;p.gold=10000;p.level=40
		var not_enough=p.duplicate(true);not_enough.level=m.rows[passive].level-1
		ck(not m.quote(not_enough,passive).ok and not m.quote(p,active).ok,"level and prerequisite")
		for id in ids:
			if not ck(learn(m,p,id),"real single paid lesson "+id):finish();return
		fixtures[sid]=p
		ck(m.granted(p)==ids and m.rows[passive].passive and not m.rows[passive].has("route_proof") and int(m.rows[active].cost)==18,"actual passive source no cast route")
		for pair in [[0,2],[10,3],[20,4],[40,5],[60,6],[80,7]]:
			p.pets.starter.total_stars=pair[0]
			var oldroster=b.encounter.duplicate(true)
			if not ck(Form.extend(b.encounter,10),"10-target controlled fixture"):finish();return
			var s=Sim.new().setup(b);s.start(p,33);b.encounter=oldroster;focus(s,"hero1")
			var u=s.units.hero1;var pet=s.units.pet1;var pm=pet.mp;var mp=u.mp
			if not ck(pet.assist_stars==pair[0] and not passive in u.skills and s._skill(active).targets==pair[1] and not s.actions().any(func(x):return x.id==passive),"actual main individual's star count, active UI only"):finish();return
			var before=s.rng.state
			ck(not s.act(passive,"hero1").ok and not s.act(active,"hero2").ok and s.rng.state==before and u.mp==mp,"passive and wrong targets no cost")
			var actor_:Dictionary=pet if sid==1 else u;var expected=[]
			var picks=["enemy2"]
			for k in s.targets(active):
				if k!="enemy2" and picks.size()<int(pair[1]):picks.append(k)
			for k in picks:expected.append(mini(s.units[k].hp,maxi(1,roundi(s._damage(actor_,s.units[k],1.)*.01*int(m.rows[active].percent)))))
			s.rng.state=before;var ev=s.act(active,"enemy2")
			var hits=ev.events.filter(func(x):return x.kind=="damage" and x.skill==active)
			if not ck(ev.ok and u.mp==mp-18 and pet.mp==pm and hits.map(func(x):return x.target)==picks and hits.map(func(x):return x.amount)==expected and hits.all(func(x):return x.actor==actor_.id),"one real damage per target; payer and hitter correct "+active+"/"+str(pair[0])):finish();return
			ck(ev.events[0].main_pet_key=="starter" and ev.events[0].main_pet_appearance==pet.source_appearance and ev.events[0].target_count==pair[1] and ev.events[0].source_route==m.rows[active].route_proof,"exact cast provenance")
			if pair[0]==80:evidence[active]={"actual_targets":picks,"actual_loss":expected,"mp":18,"source_hits":m.rows[active].route_proof.actions.uHitCount}
		p.pets.starter.total_stars=0
		var s=Sim.new().setup(b);s.start(p,21);focus(s,"hero1");var oldmp=s.units.hero1.mp;var nowrng=s.rng.state
		s.units.pet1.hp=0
		ck(s.units.pet2.hp>0 and not s.act(active,"enemy2").ok and s.units.hero1.mp==oldmp and s.rng.state==nowrng,"dead actual primary never borrows companion")
		var malformed=p.duplicate(true);malformed.pets.starter.total_stars="80"
		s.start(malformed,21);focus(s,"hero1")
		ck(Aid.main_pet(s).is_empty() and s.targets(active).is_empty(),"unverified stars reject")
		# Same effective record path for reserve, current main and actual KO promotion.
		var reg=Reg.new();reg.load_local(src)
		p.pets.pet2.total_stars=80;p.pets.pet2.avatar="monster_146"
		var check=Rescue.register(p,"pet2",func(_x):return {"ok":true})
		var oldroster=b.encounter.duplicate(true);Form.extend(b.encounter,10);s.start(p,45);b.encounter=oldroster
		var r=Rescue.new()
		if not ck(check.ok and r.prepare(s,p,reg) and s.units.pet1.assist_stars==0 and r.bank.pet2.assist_stars==80,"real named reserve candidate own record"):finish();return
		s.relief=r;s.units.pet1.hp=1;focus(s,"enemy1");var ko=s.act("attack","pet1")
		if not ck(ko.ok and s.units.pet1.source_pet_id=="pet2" and s.units.pet1.assist_stars==80 and ko.events.any(func(e):return e.kind=="pet_swap"),"actual KO promotes exact different individual"):finish();return
		focus(s,"hero1");var swap=s.act(active,"enemy2")
		ck(swap.ok and swap.events[0].main_pet_key=="pet2" and swap.events[0].main_pet_appearance=="monster_146" and swap.events[0].target_count==7,"promoted own stars change real target count")
		# Normal reward path: use genuine battle, not a handcrafted victory.
		var formal=role.candidate(g,sid,0,"实奖门人","adventure").profile;formal.level=40;formal.gold=10000
		for id in ids:
			if not ck(learn(m,formal,id),"formal normal lesson "+id):finish();return
		s=Sim.new().setup(b);s.start(formal,33)
		if not ck(victory(s,["100001"] if sid==1 else []),"actual ordinary victory after legitimate source formation if required"):finish();return
		var snap=s.snapshot();var noaward=formal.duplicate(true);var farm=formal.duplicate(true)
		var bad=snap.duplicate(true);bad[Aid.REWARD_KEY].battle_id="wrong"
		var beforebad=farm.duplicate(true)
		ck(not g.claim_reward(farm,bad,true).ok and farm==beforebad,"mismatched reward proof atomically rejected")
		var result_=g.claim_reward(farm,snap,true);var a=g.claim_reward(noaward,snap,false)
		if not ck(result_.ok and a.ok and result_.xp==int(b.values.reward_xp)+(1 if sid==1 else 0) and result_.gold==int(b.values.reward_gold)+(4 if sid==6 else 0) and a.xp==int(b.values.reward_xp) and a.gold==int(b.values.reward_gold) and result_.pet_xp_awarded==a.pet_xp_awarded,"one adjusted ordinary pool, no bonus for other routes or pet XP"):finish();return
		ck(not g.claim_reward(farm,snap,true).ok,"repeat receipt cannot pay again")
		if sid==1:
			var breeder=formal.duplicate(true)
			if not ck(Brewer.change(breeder,true,func(_x):return {"ok":true}).ok,"real formal breeder active"):finish();return
			var pool=g.claim_reward(breeder,snap,true)
			ck(pool.ok and pool.breeder_xp==46 and pool.xp==0 and breeder.level==formal.level and breeder.xp==formal.xp,"ordinary enhanced pool routed once to breeder")
			var infant=formal.duplicate(true);infant.level=70
			var q=Infant.quote(infant,src)
			if not ck(q.ok and Infant.commit(infant,src,q,func(_x):return {"ok":true}).ok,"formal actual source Yuan record"):finish();return
			s.start(infant,33)
			if not ck(s.enable_yuanying(infant,src) and victory(s,["100001"]),"actual owner formation and real win with Yuan reserve"):finish();return
			var ysnap=s.snapshot();var conflict=infant.duplicate(true);Brewer.change(conflict,true,func(_x):return {"ok":true})
			var frozen=conflict.duplicate(true)
			ck(not g.claim_reward(conflict,ysnap,true).ok and conflict==frozen,"mixed breeder/Yuan ticket rejects")
			var ypool=g.claim_reward(infant,ysnap,true)
			ck(ypool.ok and ypool.xp==36 and ypool.yuan_xp==13 and int(Infant.status(infant).data.xp)==13,"current enhanced46 pool uses existing owner/Yuan split once")
			s.start(formal,33)
			if not ck(victory(s) and not s.snapshot().has(Aid.REWARD_KEY),"learned but never cast sword formation grants no proof"):finish();return
			var base_=g.claim_reward(formal,s.snapshot(),true);ck(base_.ok and base_.xp==45,"no formation no bonus")
		evidence[passive]={"xp":result_.xp,"gold":result_.gold,"pet_awards":result_.pet_xp_awarded,"nonordinary":[a.xp,a.gold]}
	for v in [{"base_targets":1},{"reward_rounding":"invalid"},{"fees":{"100007":-1}},{"unknown":true}]:
		var f=FileAccess.open(Aid.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
		ck(Aid.settings().is_empty(),"bad configurable rules reject")
	var f=FileAccess.open(Aid.LOCAL,FileAccess.WRITE);f.store_string('{"base_targets":3,"reward_rounding":"floor","fees":{"100007":1}}');f.close()
	var conf=Aid.settings();ck(conf.base_targets==3 and Aid.count(0,3)==3 and conf.fees["100007"]==1 and Aid.add_percent(45,2,"floor")==0 and Aid.add_percent(72,5,"ceil")==4,"explicit local tuning")
	finish()
