extends "res://tests/school_assistance_logic.gd"
const Venom=preload("res://game/school_poison.gd")
const Guard=preload("res://game/school_support.gd")
const Heal=preload("res://game/school_recovery.gd")
func finish():print("SCHOOL_POISON_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-poison-logic-"),"isolated actual source fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual original skill sources"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src);var m=b.combat_school_advanced[3]
	if not ck(m.rows.has(Venom.GROUP) and m.rows.has(Venom.BLOOD),"both complete source rank1 entries: "+m.poison.error):finish();return
	var p=role.candidate(g,3,0,"群魔真修","adventure").profile;p.level=44;p.gold=144
	ck(not m.quote(p,Venom.GROUP).ok and not m.quote(p,Venom.BLOOD).ok,"prerequisite not granted")
	for id in ["300526","300054",Venom.GROUP,Venom.BLOOD]:
		if not ck(learn(m,p,id),"legally paid course "+id):finish();return
	ck(int(m.rows[Venom.GROUP].route_proof.actions.uHitCount)==2 and int(m.rows[Venom.BLOOD].route_proof.actions.uHitCount)==1 and m.rows[Venom.BLOOD].cap==7000,"source presentation counts separate, blood cap")
	var s=Sim.new().setup(b)
	for pair in [[0,1],[10,2],[20,3],[80,3]]:
		p.pets.starter.total_stars=pair[0]
		var old=b.encounter.duplicate(true);Form.extend(b.encounter,10);s.start(p,37);b.encounter=old;focus(s,"hero1")
		var u=s.units.hero1;var pet=s.units.pet1
		var targets=s.targets(Venom.GROUP)
		if not ck(s._skill(Venom.GROUP).targets==pair[1] and targets.size()==10,"actual individual stars and native 10-seat fixture"):finish();return
		var chosen=["enemy2"]
		for id in targets:
			if id!="enemy2" and chosen.size()<pair[1]:chosen.append(id)
		var mp=u.mp;var pm=pet.mp
		var expected=[];var before=s.rng.state
		for id in chosen:
			s.units[id].hp=100000;s.units[id].max_hp=100000
			expected.append(roundi(s._damage(pet,s.units[id],1.)*.55))
		s.rng.state=before
		var r=s.act(Venom.GROUP,"enemy2")
		var hits=r.events.filter(func(x):return x.kind=="damage" and x.skill==Venom.GROUP and x.get("phase","")!="tick")
		var statuses=r.events.filter(func(x):return x.kind=="debuff" and x.skill==Venom.GROUP)
		if not ck(r.ok and u.mp==mp-16 and pet.mp==pm and hits.map(func(x):return x.target)==chosen and hits.map(func(x):return x.amount)==expected and hits.all(func(x):return x.actor=="pet1"),"one actual main pet hit per target, not two animation beats"):finish();return
		ck(r.events[0].main_pet_key=="starter" and r.events[0].main_pet_appearance==pet.source_appearance and r.events[0].target_count==pair[1] and statuses.size()==pair[1] and statuses.all(func(x):return str(x.stat)=="group_injury"),"source identity and actual debuffs")
		var v=s.units.enemy2;var st=Guard.state(v,Venom.GROUP)
		# Ticks are a stored independent effect of actual initial loss, not raw or newly calculated attack.
		var power=roundi(expected[0]*.05);var before_hp=v.hp
		var count=int(st.turns);ck(count in [2,3] and st.initial_damage==expected[0] and st.power==power,"initial loss stored")
		pet.atk=999999;v.hg_turns=3;v.hg_pct=100;v.socket_reduce_pct=80
		var e=[]
		for j in count:
			Venom.tick(s,e,v);Guard.age(v)
		ck(before_hp-v.hp==power*count and Guard.state(v,Venom.GROUP).is_empty() and e.size()==count and e.all(func(evt):return evt.get("phase")=="tick" and evt.amount==power and evt.source_body==pet.source_appearance),"stored tick exactly once per recipient, no reapply buffs")
		Venom.tick(s,e,v);ck(e.size()==count,"no fourth tick")
		evidence["group_"+str(pair[0])]={"targets":chosen,"actual":expected,"three_turn_power":power}
	s.start(p,37);focus(s,"hero1");var u=s.units.hero1;var v=s.units.enemy2
	s.units.pet1.hp=0;var mp=u.mp;var before=s.rng.state
	ck(s.targets(Venom.GROUP).is_empty() and not s.act(Venom.GROUP,"enemy2").ok and s.rng.state==before and u.mp==mp,"no live real main means no cast, MP or RNG")
	# Explicit large controlled opponent for cap, separate from actual unmodified host.
	s.start(p,37);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy2;v.hp=100000;v.max_hp=100000;u.mp=200;u.max_mp=200
	var cast=s.act(Venom.BLOOD,"enemy2");var hit=cast.events.filter(func(x):return x.kind=="damage" and x.skill==Venom.BLOOD and x.get("phase","")!="tick")
	var st=Guard.state(v,Venom.BLOOD)
	if not ck(cast.ok and hit.size()==1 and hit[0].amount==7000 and hit[0].actor=="hero1" and st.power==7000 and u.mp==168,"blood uses true capped maximum HP, not attack statistic"):finish();return
	var hp=v.hp;var n=int(st.turns);var ticks=[]
	v.max_hp=50000;v.atk=999999
	for j in n:Venom.tick(s,ticks,v);Guard.age(v)
	ck(v.hp==hp-7000*n and ticks.size()==n and Guard.state(v,Venom.BLOOD).is_empty(),"original cast max-HP basis, exact three-personal-turn duration")
	# Existing prior status refresh is nonstacking, both different toxins may coexist.
	s.start(p,37);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy2;v.hp=100000;v.max_hp=100000;u.mp=200
	s.act(Venom.BLOOD,"enemy2")
	var old=Guard.state(v,Venom.BLOOD).duplicate(true);Venom.tick(s,[],v);focus(s,"hero1")
	s._school_rows[Venom.BLOOD].refresh=false;s.act(Venom.BLOOD,"enemy2")
	ck(Guard.state(v,Venom.BLOOD).turns<=old.turns-1,"refresh disabled holds prior duration")
	focus(s,"hero1");s._school_rows[Venom.BLOOD].refresh=true;s.act(Venom.BLOOD,"enemy2");ck(Guard.state(v,Venom.BLOOD).turns in [2,3],"refresh restarts, not stacking")
	focus(s,"hero1");s.act(Venom.GROUP,"enemy2")
	ck(not Guard.state(v,Venom.GROUP).is_empty() and not Guard.state(v,Venom.BLOOD).is_empty(),"different actual negative statuses coexist")
	var removed=Heal.cleanse(v,true)
	ck(Venom.GROUP in removed and Venom.BLOOD in removed and Guard.state(v,Venom.BLOOD).is_empty() and Guard.state(v,Venom.GROUP).is_empty(),"real cleanse removes both")
	focus(s,"hero1");u.mp=200;s.act(Venom.BLOOD,"enemy2");v.hp=1
	var fatal=[];Venom.tick(s,fatal,v)
	ck(v.hp==0 and fatal.size()==2 and fatal[0].amount==1 and fatal[1].kind=="defeat" and fatal[1].phase=="tick" and Guard.state(v,Venom.BLOOD).is_empty(),"lethal tick clips and clears, source metadata")
	s.start(p,37);focus(s,"hero1");v=s.units.enemy2;v.hp=1
	cast=s.act(Venom.GROUP,"enemy2")
	ck(v.hp==0 and Guard.state(v,Venom.GROUP).is_empty() and not cast.events.any(func(x):return x.kind=="debuff" and x.skill==Venom.GROUP and x.target=="enemy2"),"no poison on killed body")
	evidence.blood={"initial":7000,"next_each":7000,"remaining_probe":n}
	var f=FileAccess.open(Venom.LOCAL,FileAccess.WRITE);f.store_string('{"base_targets":2,"blood_basis":"actual_loss","rounding":"floor"}');f.close()
	var cfg=Venom.settings();ck(int(cfg.base_targets)==2 and cfg.blood_basis=="actual_loss" and Venom.target_count(0,2)==2,"documented local override")
	f=FileAccess.open(Venom.LOCAL,FileAccess.WRITE);f.store_string('{"base_targets":3}');f.close()
	ck(Venom.settings().is_empty(),"invalid override rejected")
	finish()
