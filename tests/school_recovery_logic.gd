extends "res://tests/school_support_logic.gd"
const R=preload("res://game/school_recovery.gd")
func finish():print("SCHOOL_RECOVERY_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-recovery-logic-"),"isolated recovery tests"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup();b.load_school_training(src)
	var m=b.school_training;var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	if not ck(R.RECOVERY_IDS.all(func(id):return m.rows.has(id)),"true three new source records "+m.recovery.error):finish();return
	var p=role.candidate(g,2,0,"召魂师").profile;p.level=130;p.gold=10000
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	for id in R.RECOVERY_IDS:
		var row=m.rows[id]
		ck(RankProof.exact_route(row.route_proof,fx.routes[id+":1"]),"true original recovery route "+id)
		ck(not m.quote(p,id).ok,"source prerequisite initially locked")
		var low=p.duplicate(true);low.level=row.level-1
		ck(not m.quote(low,id).ok,"original learning level gate")
	if not ck(learn(m,p,"200022") and learn(m,p,"200020") and learn(m,p,"200005") and learn(m,p,"200007"),"real precursor transactions"):finish();return
	for id in R.RECOVERY_IDS:
		var low=p.duplicate(true);low.level=m.rows[id].level-1;ck(not m.quote(low,id).ok,"actual prerequisite held but original level too low")
		var q=m.quote(p,id);var old=p.duplicate(true);var fee=int(m.cfg.fees[id])
		ck(q.ok and not m.commit(p,q.token,func(_v):return {"ok":false}).ok and p==old,"failed store no fee")
		q=m.quote(p,id)
		if not ck(q.ok and m.commit(p,q.token,func(_v):return {"ok":true}).ok and int(p.gold)==int(old.gold)-fee and int(m.read(p).known[id])==1 and not m.commit(p,q.token,func(_v):return {"ok":true}).ok,"one legitimate grade and no repeated receipt"):finish();return
	p=JSON.parse_string(JSON.stringify(p))
	var sim=Sim.new().setup(b);sim.start(p,19);focus(sim,"hero1")
	var u=sim.units.hero1;var v=sim.units.hero2;var enemy=sim.units.enemy1;var base=v.duplicate(true)
	var mana=u.mp;var died=v.hp
	ck(sim.targets("200032").is_empty() and not sim.act("200032","hero2").ok and u.mp==mana,"living unit not revive target")
	# Controlled real direct lethal damage, not creating a new simulated body.
	v.mp=37;v.sleep=2;v.formation=2;v["hg_turns"]=2
	sim._apply([],enemy,v,"attack",v.hp*5)
	if not ck(v.hp==0 and sim.targets("200032")==["hero2"] and not sim.act("200020","hero2").ok and not sim.act("200024","hero2").ok and not sim.act("200012","hero2").ok,"exact current allied corpse only; other recovery spells refuse"):finish();return
	var r=sim.act("200032","hero2");var actual=maxi(1,roundi(v.max_hp*.05))
	if not ck(r.ok and v.hp==actual and u.mp==mana-34 and v.mp==37 and v.source_appearance==base.source_appearance and v.id==base.id and v.source_pet_id==base.source_pet_id,"same body with source five percent life and no MP restore"):finish();return
	ck(r.events.filter(func(e):return e.kind=="revive" and e.target=="hero2" and e.amount==actual).size()==1 and v.sleep==0 and v.formation==0 and not v.has("hg_turns"),"actual one revive and local temporary-state clearing")
	focus(sim,"hero1");ck(not sim.act("200032","hero2").ok,"no duplicate revive on already alive unit")
	# Do not resurrect reserve/unknown placeholders. Existing field pet's
	# same stored key remains the only eligible pet if truly down.
	var key=sim.units.pet1.source_pet_id;var av=sim.units.pet1.source_appearance
	ck(key!="" and av!="","actual owned starter source identity")
	var invalid=sim.units.pet1.duplicate(true);invalid.hp=0;invalid.source_appearance=""
	ck(not R.dead_eligible(invalid),"no pretend placeholder corpse")
	sim._apply([],enemy,sim.units.pet1,"attack",sim.units.pet1.hp*5);focus(sim,"hero1");u.mp=u.max_mp
	ck(sim.targets("200032")==["pet1"],"real still-present owned dead pet only")
	r=sim.act("200032","pet1");ck(r.ok and sim.units.pet1.source_pet_id==key and sim.units.pet1.source_appearance==av,"revive same owned pet not another individual")
	# Real owner and ally different turns. Controlled HP fixture for cap
	# checks; every tick comes through _advance on recipient own turn.
	sim.start(p,21);focus(sim,"hero1");u=sim.units.hero1;v=sim.units.hero2
	sim.order=["hero1","pet1","hero2","enemy1","enemy2"];focus(sim,"hero1")
	v.max_hp=10000;v.hp=100;u.mp=u.max_mp;mana=u.mp
	r=sim.act("200024","hero2")
	if not ck(r.ok and v.hp==100 and u.mp==mana-62 and Support.state(v,"200024").turns==2,"HoT casts one real buff, no immediate heal"):finish();return
	r=sim.act("defend","pet1")
	if not ck(r.ok and v.hp==1600 and Support.state(v,"200024").turns==1 and r.events.any(func(e):return e.kind=="heal" and e.phase=="tick" and e.amount==1500),"true recipient turn 1 capped tick"):finish();return
	focus(sim,"pet1");r=sim.act("defend","pet1")
	if not ck(v.hp==3100 and Support.state(v,"200024").is_empty(),"recipient turn 2 and expiry"):finish();return
	focus(sim,"pet1");sim.act("defend","pet1");ck(v.hp==3100,"third recipient turn no tick")
	# Controlled prior status plus actual cleanse command, preserve buffs,
	# self cost punishment and unrelated gear attributes.
	focus(sim,"hero1");u.mp=u.max_mp;v.sleep=2;v.bind=1;v.pet_stun=1;v.weak=2;v.huabing=1;v.huabing_pct=10;v.shura_sleep=1;v.shura_escape_pct=15;v.hg_turns=2;v.hg_pct=12;v.bleed=2;v.bleed_power=50
	v.fatigue_phase=2;v.fatigue_pct=20;v.socket_reduce_pct=15;v.formation=2
	v[Support.SKEY]={"200007":{"turns":2,"percent":10,"scope":"physical"},"300067":{"turns":2,"percent":10,"scope":"physical"}}
	mana=u.mp;r=sim.act("200012","hero2")
	var ce=r.events.filter(func(e):return e.kind=="cleanse")
	if not ck(r.ok and u.mp==mana-141 and ce.size()==1 and ce[0].amount==9 and ce[0].removed.has("300067") and ce[0].removed.has("bleed"),"actual selected cleanse reports all removed supported statuses"):finish();return
	ck(R.removable(v,true).is_empty() and Support.state(v,"200007").turns==2 and v.fatigue_phase==2 and v.socket_reduce_pct==15 and v.formation==2,"preserves positive ward/formation/equipment and self cost")
	# Repeated cleanse with no condition emits zero, not fake removed.
	focus(sim,"hero1");u.mp=u.max_mp;r=sim.act("200012","hero2");ck(r.ok and r.events.filter(func(e):return e.kind=="cleanse")[0].amount==0,"nothing to clean sends truthful zero")
	# A fatal earlier bleed prevents HoT from executing on a dead unit.
	sim.start(p,37);u=sim.units.hero1;v=sim.units.hero2;sim.order=["hero1","pet1","hero2","enemy1","enemy2"];focus(sim,"hero1")
	v.hp=1;v.bleed=2;v.bleed_power=2
	sim.act("200024","hero2");r=sim.act("defend","pet1")
	ck(v.hp==0 and not r.events.any(func(e):return e.kind=="heal" and e.target=="hero2"),"fatal earlier bleed not a hidden revive")
	# Config alternatives on a separate rules load, never original files.
	var f=FileAccess.open(R.LOCAL,FileAccess.WRITE);f.store_string('{"hot_refresh":false,"revive_clear_temp":false,"cleanse_bleed":false}');f.close()
	var bb=Book.new();bb.setup();bb.load_school_training(src);var s=Sim.new().setup(bb);s.start(p,82);s.order=["hero1","pet1","hero2","enemy1","enemy2"]
	focus(s,"hero1");var h=s.units.hero1;var pt=s.units.hero2;pt.hp=0;pt.sleep=1;pt.mp=8
	r=s.act("200032","hero2");ck(r.ok and pt.hp>0 and pt.sleep==1 and pt.mp==8,"explicit no-clear choice preserves old status and mana")
	focus(s,"hero1");h.mp=h.max_mp;pt.bleed=2;pt.bleed_power=3;pt.weak=2
	r=s.act("200012","hero2");ck(r.ok and pt.bleed==2 and pt.weak==0,"explicit exclude bleed choice")
	focus(s,"hero1");h.mp=h.max_mp;s.act("200024","hero2");R.tick(s,[],pt);var n=int(Support.state(pt,"200024").get("turns",0))
	focus(s,"hero1");h.mp=h.max_mp;r=s.act("200024","hero2");ck(r.ok and n==1 and Support.state(pt,"200024").turns==1,"no refresh retains actual remaining tick")
	f=FileAccess.open(R.LOCAL,FileAccess.WRITE);f.store_string('{"revive_clear_temp":"invalid"}');f.close()
	var off=P.new();ck(off.load_source(src).ok and not off.rows.has("200032") and off.granted(p).has("200020") and off.granted(p).has("200007"),"invalid recovery policy preserves old source lessons")
	evidence={"base_revive_hp":actual,"original_hp":died,"hot_ticks":[1500,1500],"cleansed":ce[0].removed,"mp_retained":37}
	finish()
