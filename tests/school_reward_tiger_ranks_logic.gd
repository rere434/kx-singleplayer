extends "res://tests/school_assistance_logic.gd"
const L=preload("res://game/school_reward_tiger_ranks.gd")
const I=preload("res://game/school_injury.gd")
const Support=preload("res://game/school_support.gd")
func finish():print("REWARD_TIGER_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-reward-tiger-logic-"),"isolated real logic fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual original source"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src);var profiles={}
	for sid in [1,2,4,6]:
		var model=b.school_training if sid==2 else b.combat_school_advanced[sid]
		var p=role.candidate(g,sid,0,"练功真修","adventure").profile;p.level=193;p.gold=10000
		var pri=["100001"] if sid==1 else ["200022","200640"] if sid==2 else ["400028"] if sid==4 else ["600008","600005"]
		for pre in pri:
			if not ck(learn(model,p,pre),"actual source prerequisite "+pre):finish();return
		for id in L.IDS.filter(func(k):return L.FACT[k].sid==sid):
			var d=L.FACT[id]
			if not ck(model.reward_tiger.limit.get(id,0)==12,"source 12 actual "+id+" "+str(model.reward_tiger.gap)):finish();return
			for tier in range(1,13):
				var r=model.rank_row(id,tier);var low=p.duplicate(true);low.level=r.level-1
				ck(r.rank==tier and r.level==d.level[tier-1] and r.percent==d.percent[tier-1] and r.cost==d.mp[tier-1] and not model.quote(low,id).ok,"actual grade fields and level")
				var old=p.duplicate(true);var q=model.quote(p,id)
				if not ck(q.ok and not model.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old and learn(model,p,id),"actual paid grade with failed write rollback"):finish();return
				if id in L.PASSIVES:ck(r.passive and not r.has("route_proof"),"no passive animation stub")
				if id==L.TIGER:ck(r.turns==3 and r.secondary_pct==d.dot[tier-1] and r.cap==d.cap[tier-1],"original true DoT values")
				if id in [L.HIT,L.TIGER]:ck(r.route_proof.actions.uHitCount=="1","single original real visual beat")
			ck(model.current_row(JSON.parse_string(JSON.stringify(p)),id).rank==12 and not model.quote(p,id).ok,"cold rank XII and no XIII")
		if sid==1:
			ck(learn(model,p,"100007"),"real extra sword precondition")
			for i in 12:
				if not ck(learn(model,p,"100709"),"actual coexisting money rank"):finish();return
		profiles[sid]=p
	var s=Sim.new().setup(b)
	for sid in [1,2,6]:
		var p=profiles[sid];var id=L.XP_SWORD if sid==1 else L.XP_PENGLAI if sid==2 else L.MONEY
		s.start(p,37)
		ck(id not in s.units.hero1.skills,"passive not available in active list")
		if not ck(victory(s,["100001"] if sid==1 else []),"actual ordinary win with rules"):finish();return
		var receipt=s.snapshot();var proof=receipt[Aid.REWARD_KEY]
		if not ck(proof.reward_rank==12 and proof.skill==id and (proof.formation_used==(sid==1)),"actual rank proven at battle receipt"):finish();return
		var bad=receipt.duplicate(true);bad[Aid.REWARD_KEY].reward_rank=11
		var before=p.duplicate(true);var cold=p.duplicate(true)
		ck(not g.claim_reward(cold,bad,true).ok and cold==before,"wrong source rank atomic refusal")
		bad[Aid.REWARD_KEY].erase("reward_rank")
		ck(not g.claim_reward(cold,bad,true).ok and cold==before,"legacy I proof cannot pay XII")
		var award=g.claim_reward(cold,receipt,true);var no=p.duplicate(true);var baseline=g.claim_reward(no,receipt,false)
		var xp=int(b.values.reward_xp)+(6 if sid in [1,2] else 0);var gold=int(b.values.reward_gold)+(5 if sid==1 else 26 if sid==6 else 0)
		if not ck(award.ok and award.xp==xp and award.gold==gold and baseline.xp==45 and baseline.gold==72 and not g.claim_reward(cold,receipt,true).ok,"actual base reward one time correct, nonordinary unaffected"):finish();return
		evidence[id]={"actual_gold":gold,"actual_xp":xp,"proof":proof}
		if sid==1:ck(proof.money_rank==12 and proof.money_skill=="100709","one real receipt combines the two independent percentages")
		if sid==2:
			var nurse=p.duplicate(true);ck(Brewer.change(nurse,true,func(_x):return {"ok":true}).ok,"actual breeder on")
			s.start(nurse,37);ck(victory(s),"real breeder victory")
			var routed=g.claim_reward(nurse,s.snapshot(),true)
			ck(routed.ok and routed.breeder_xp==51 and routed.xp==0,"one boosted base pool routes to breeder only")
	var p=profiles[4];s.start(p,23);focus(s,"hero1");var u=s.units.hero1;var v=s.units.enemy1
	var before=s.rng.state;var pow=s._damage(u,v,1.);s.rng.state=before
	var mp=u.mp;v.hp=7000;v.max_hp=7000
	var direct=s.act(L.HIT,v.id)
	var impact=direct.events.filter(func(z):return z.kind=="damage" and z.skill==L.HIT)
	if not ck(direct.ok and u.mp==mp-105 and impact.size()==1 and impact[0].amount==roundi(pow*1.55) and impact[0].rank==12 and impact[0].source_body==u.source_appearance,"true 155% single damage and exact grade media"):finish();return
	evidence[L.HIT]=direct.events
	s.start(p,23);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy1;v.hp=7000;v.max_hp=7000;mp=u.mp
	var initial=s.act(L.TIGER,v.id)
	var hits=initial.events.filter(func(z):return z.kind=="damage" and z.skill==L.TIGER and z.get("phase")=="initial")
	if not ck(initial.ok and u.mp==mp-170 and hits.size()==1 and hits[0].rank==12,"true 145% initial only"):finish();return
	var st=Support.state(v,L.TIGER);var power=mini(1500,roundi(hits[0].amount*.16))
	if not ck(not st.is_empty() and st.rank==12 and st.power==power and st.source_body==u.source_appearance and st.status_group=="buff_542" and st.tick_group=="beat_300","actual initial loss owns rank/body, exact cap and historical state"):finish();return
	var ticks=initial.events.filter(func(z):return z.kind=="damage" and z.skill==L.TIGER and z.get("phase")=="tick")
	for n in 64:
		if ticks.size()==3:break
		var ev=s.act("defend",s.actor)
		if not ev.ok:break
		ticks.append_array(ev.events.filter(func(z):return z.kind=="damage" and z.skill==L.TIGER and z.get("phase")=="tick"))
	if not ck(ticks.size()==3 and ticks.all(func(z):return z.rank==12 and z.amount==power and z.source_body==u.source_appearance and z.target_body==v.source_appearance and z.source_status_group=="buff_542" and z.source_event_group=="beat_300") and Support.state(v,L.TIGER).is_empty(),"three real personal turns with historical rank and no extra age"):finish();return
	evidence[L.TIGER]={"initial":hits,"ticks":ticks}
	s.start(p,21);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy1
	# Controlled isolated extreme verifies cap against true initial HP
	# damage, not the uncapped attacker value or an invented second hit.
	u.atk=100000;v.hp=50000;v.max_hp=50000
	var ev=s.act(L.TIGER,v.id)
	ck(ev.ok and not ev.events.any(func(z):return z.kind=="debuff" and z.skill==L.TIGER),"real overkill never attaches injury to dead body")
	s.start(p,21);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy1;u.atk=100000;v.hp=500000;v.max_hp=500000
	ev=s.act(L.TIGER,v.id);st=Support.state(v,L.TIGER)
	ck(ev.ok and st.power==1500 and st.initial_damage>9375,"true high loss capped at 1500")
	finish()
