extends "res://tests/school_assistance_logic.gd"
const L=preload("res://game/school_advanced_dot_lessons.gd")
const D=preload("res://game/school_advanced_dots.gd")
const Support=preload("res://game/school_support.gd")
const OldPoison=preload("res://game/school_poison.gd")
const Recovery=preload("res://game/school_recovery.gd")
const T=preload("res://game/school_traps.gd")
func finish():print("ADVANCED_DOTS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-advanced-dots-logic-"),"isolated real source test"):finish();return
	var src="";var medicine=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a=="--with-medicine":medicine=true
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual original source"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var fields={}
	for id in L.IDS:
		var f=L.FACT[id];var m=b.combat_school_advanced[f.sid]
		var p=role.candidate(g,f.sid,0,"续修实证","adventure").profile;p.level=180;p.gold=10000
		if not ck(m.rows.has(id) and m.advanced_lessons.limit[id]==12,"actual source 12 ranks "+id+" "+str(m.advanced_lessons.gap)):finish();return
		ck(not m.quote(p,id).ok,"actual exact prior required")
		var prev=["300526","300054","300072","300042"] if id==L.POISON else ["501001","501003"] if id==L.ARROW else ["100001","100708","100007"]
		for pre in prev:
			if not ck(learn(m,p,pre),"actual prerequisite "+pre):finish();return
		for tier in range(1,13):
			var r=m.rank_row(id,tier);var low=p.duplicate(true);low.level=r.level-1
			ck(r.rank==tier and r.level==f.levels[tier-1] and not m.quote(low,id).ok,"true source rank/gate "+id+"/"+str(tier))
			var before=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before and learn(m,p,id),"actual failed write rollback and paid rank"):finish();return
			if id==L.MONEY:ck(r.rate_permille==f.rates[tier-1] and r.cost==0 and r.passive,"verified half-percent passive")
			else:ck(r.cost==f.mp[tier-1] and r.turns==f.status_turns[tier-1] and r.percent==f.percent[tier-1] and r.cap==f.cap[tier-1],"verified actual duration/damage")
		if not ck(m.current_row(JSON.parse_string(JSON.stringify(p)),id).rank==12 and not m.quote(p,id).ok,"cold exact twelve"):finish();return
		fields[id]=p
	var s=Sim.new().setup(b);var original=b.encounter.duplicate(true)
	# Original max-HP poison on five actual targets, percentage cap and real
	# elapsed per-body ticks. Existing source state survives failed refresh.
	preload("res://game/local_battle_formation.gd").extend(b.encounter,7)
	s.start(fields[L.POISON],73);b.encounter=original;focus(s,"hero1")
	var u=s.units.hero1;var v=s.units.enemy1;var mp=u.mp;var legal=s.targets(L.POISON)
	var old={}
	for k in legal:old[k]=s.units[k].hp
	var r=s.act(L.POISON,v.id);var burns=r.events.filter(func(x):return x.kind=="debuff" and x.skill==L.POISON)
	var impact=r.events.filter(func(x):return x.kind=="damage" and x.skill==L.POISON)
	if not ck(r.ok and u.mp==mp-175 and burns.size()==5 and impact.size()==5 and not burns.any(func(x):return x.target=="enemy6" or x.target=="enemy7"),"five actual targets, once each and origin MP"):finish();return
	for z in impact:
		var target=s.units[z.target];var amount=mini(12000,roundi(target.max_hp*.11))
		ck(old[z.target]-target.hp==amount and z.amount==amount and z.rank==12,"individual actual capped HP percentage")
		var st=Support.state(target,L.POISON);ck(st.power==amount and st.turns==5 and st.rank==12 and st.source_body==u.source_appearance,"actual status source/body/rank")
		var ticks=[]
		for i in 5:D.tick(s,ticks,target)
		ck(ticks.size()==5 and ticks.all(func(a):return a.amount==amount and a.rank==12 and a.phase=="tick") and old[z.target]-target.hp==6*amount and Support.state(target,L.POISON).is_empty(),"five personal periodic actual losses")
	evidence.poison={"cost":175,"impacts":impact,"states":burns}
	# An original blood poison can be replaced only by another successful
	# true application. Validate both directions on actual source actions.
	s.start(fields[L.POISON],21);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy1
	ck(s.act("300042",v.id).ok and not Support.state(v,"300042").is_empty(),"actual old single blood poison")
	focus(s,"hero1");ck(s.act(L.POISON,v.id).ok and Support.state(v,"300042").is_empty() and not Support.state(v,L.POISON).is_empty(),"replace actual other poison family on new success")
	focus(s,"hero1");ck(s.act("300042",v.id).ok and Support.state(v,L.POISON).is_empty() and not Support.state(v,"300042").is_empty(),"old successful blood poison replaces new")
	# Original cap remains after the ordinary direct modifier stage.
	s.start(fields[L.POISON],21);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
	u=s.units.hero1;v=s.units.enemy1;v.max_hp=200000;v.hp=200000
	var over=s.act(L.POISON,v.id)
	ck(over.events.any(func(z):return z.kind=="damage" and z.skill==L.POISON and z.target==v.id and z.amount==12000) and Support.state(v,L.POISON).power==12000,"actual high-HP controlled fixture cap for initial and periodic")
	# Optional joint test on the QA source-backed dose implementation.
	# Its original purchase/use/UID source transaction was independently
	# verified; this is a deliberately isolated cross-faction combat fixture.
	if medicine:
		var path="res://game/sleep_draughts.gd"
		if not ck(ResourceLoader.exists(path),"real integrated QA source"):finish();return
		var helper=load(path)
		s.start(fields[L.POISON],21);u=s.units.enemy1;v=s.units.pet1
		var uid=str(v.get("assist_uid",""))
		if not ck(uid!="" and v.get("source_pet_id","")!="","actual formal owned pet birth UID"):finish();return
		v["poison_draught"]={"item":"1100070","roster":v.source_pet_id,"uid":uid,"points":20,"pct":100,"started":1,"expires":12}
		if not ck(helper.bonus_pct(v,1,"poison")==100,"actual QA validates original 20pt saturated configured dose"):finish();return
		var old_status={"turns":2,"power":4,"cap":7000,"source_id":u.id,"source_body":u.source_appearance}
		v[Support.SKEY]={"300042":old_status.duplicate(true)}
		var before=v.hp;var e=[];var mirror=RandomNumberGenerator.new();mirror.state=s.rng.state;mirror.randf()
		D.cast(s,e,u,L.POISON,v.id,[v.id],s._school_rows[L.POISON])
		ck(before>v.hp and e.any(func(x):return x.kind=="resist" and x.skill==L.POISON and x.get("poison_draught_pct",0)==100) and Support.state(v,L.POISON).is_empty() and Support.state(v,"300042")==old_status and s.rng.state==mirror.state,"true new poison initial damage retained, one QA roll, old state kept")
	# Actual arrow one real total, following actual loss; use a legitimate
	# strong-target fixture to leave enough HP for three individual burns.
	s.start(fields[L.ARROW],17);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy1
	v.hp=6000;v.max_hp=6000;mp=u.mp;var before_rng=s.rng.state
	var raw=s._damage(u,v,1.);s.rng.state=before_rng
	r=s.act(L.ARROW,v.id)
	var hit=r.events.filter(func(x):return x.kind=="damage" and x.skill==L.ARROW)
	if not ck(r.ok and u.mp==mp-180 and hit.size()==1 and hit[0].amount==roundi(raw*1.35),"one actual total despite three source visual beats"):finish();return
	var st=Support.state(v,L.ARROW);var power=mini(1300,roundi(hit[0].amount*.16))
	ck(st.rank==12 and st.turns==3 and st.power==power and st.initial_damage==hit[0].amount,"actual initial HP loss burn")
	var ticks=[]
	for i in 3:D.tick(s,ticks,v)
	ck(ticks.size()==3 and ticks.all(func(z):return z.amount==power and z.rank==12) and 6000-v.hp==hit[0].amount+power*3 and Support.state(v,L.ARROW).is_empty(),"exact actual three subsequent arrow burns")
	evidence.arrow={"hit":hit[0],"ticks":ticks}
	# True complete personal turn lifecycle: ordinary act() aging must
	# never count a second duration in addition to Advanced.tick().
	for id in D.IDS:
		s.start(fields[id],23);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
		v=s.units.enemy1;v.max_hp=6000;v.hp=6000
		var sk=s._school_rows[id];var rr=s.act(id,v.id)
		var count=rr.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.target==v.id and z.get("phase")=="tick").size()
		var raw_hp=v.hp;var st2=Support.state(v,id);var per=int(st2.power)
		for n in 64:
			if count==int(sk.turns):break
			var ev=s.act("defend",s.actor)
			if not ev.ok:break
			count+=ev.events.filter(func(z):return z.kind=="damage" and z.skill==id and z.target==v.id and z.get("phase")=="tick").size()
		ck(count==int(sk.turns) and raw_hp-v.hp==per*count and Support.state(v,id).is_empty(),"true ordinary actor-turn path exactly one duration aging per actual tick "+id)
	# Actual formation qualifies ordinary reward once. Never manufacture a
	# win snapshot or duplicate it across XP/gold.
	var p=fields[L.MONEY]
	s.start(p,37)
	if not ck(victory(s,["100001"]),"actual real ordinary victory after formation"):finish();return
	var snap=s.snapshot();var proof=snap[Aid.REWARD_KEY]
	ck(proof.skill=="100708" and proof.money_skill==L.MONEY and proof.money_rank==12 and proof.formation_used,"same actual ordinary receipt records both roles")
	var cold=JSON.parse_string(JSON.stringify(p));var noaward=cold.duplicate(true);var oldgold=cold.gold
	var bad=snap.duplicate(true);bad[Aid.REWARD_KEY].money_rank=11
	var prev=cold.duplicate(true)
	ck(not g.claim_reward(cold,bad,true).ok and cold==prev,"forged newer rank receipt rejects atomically")
	var award=g.claim_reward(cold,snap,true);var other=g.claim_reward(noaward,snap,false)
	var gain=int(b.values.reward_gold)+D.money_bonus(int(b.values.reward_gold),65,"nearest")
	ck(award.ok and award.gold==gain and cold.gold==oldgold+gain and award.xp==int(b.values.reward_xp)+1 and other.ok and other.gold==int(b.values.reward_gold) and other.xp==int(b.values.reward_xp),"normal real same base silver+XP once, nonordinary no boost")
	ck(not g.claim_reward(cold,snap,true).ok,"same actual receipt cannot pay again")
	s.start(p,37);ck(victory(s) and not s.snapshot().has(Aid.REWARD_KEY),"learned but no real formation prohibits either bonus")
	evidence.money={"proof":proof,"ordinary_gold":gain,"ordinary_xp":award.xp,"nonordinary_gold":other.gold}
	# Original source-table durations vs explicit textual choice.
	var ff=FileAccess.open(L.LOCAL_DOTS,FileAccess.WRITE);ff.store_string('{"poison_duration_mode":"guide_text","arrow_duration_mode":"guide_text","arrow_burn_chance":75,"money_rounding":"floor","poison_overlap":"independent","burn_overlap":"independent"}');ff.close()
	for sid in [3,5,1]:b.combat_school_advanced[sid].load_source(src)
	ck(b.combat_school_advanced[3].rank_row(L.POISON,1).turns==3 and b.combat_school_advanced[5].rank_row(L.ARROW,1).turns==3 and b.combat_school_advanced[5].rank_row(L.ARROW,1).burn_chance==75 and b.combat_school_advanced[1].rank_row(L.MONEY,12).rounding=="floor","actual declared local conflict choices")
	finish()
