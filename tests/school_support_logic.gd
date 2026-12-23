extends "res://tests/trio_branch_logic.gd"
const Support=preload("res://game/school_support.gd")
const RankProof=preload("res://game/martial_ranks.gd")
const P=preload("res://game/penglai_ranks.gd")
const PetArt=preload("res://game/pet_arts.gd")
func finish():print("SCHOOL_SUPPORT_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-support-logic-"),"isolated source tests"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup();b.load_native_traits(src);b.load_school_training(src)
	var m=b.school_training;var sm=b.combat_school_advanced[3]
	if not ck(m.rows.has("200020") and m.rows.has("200007") and sm.rows.has("300067"),"three actual original source/status rows "+str(m.support.error)+" "+str(sm.support.error)):finish();return
	var cachedata=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var p=role.candidate(g,2,0,"护医门人").profile;p.gold=600;p.level=35
	var q=role.candidate(g,3,0,"诅咒门人").profile;q.gold=600;q.level=35
	var owners={"200020":[m,p,"200022"],"200007":[m,p,"200005"],"300067":[sm,q,"300005"]}
	for id in owners:
		var set_=owners[id];var model=set_[0];var person=set_[1];var pre=set_[2]
		var row=model.rows[id]
		if not ck(RankProof.exact_route(row.route_proof,cachedata.routes[id+":1"]),"all exact source effects/action/audio metadata "+id):finish();return
		ck(not model.quote(person,id).ok,"original prerequisite gate "+id)
		ck(not model.quote(q if id!="300067" else p,id).ok,"cross sect rejected "+id)
		if not ck(learn(model,person,pre),"legal first prelesson"):finish();return
		var low=person.duplicate(true);low.level=row.level-1;ck(not model.quote(low,id).ok,"original level gate")
		var snap=person.duplicate(true);var r=model.quote(person,id)
		ck(r.ok and not model.commit(person,r.token,func(_x):return {"ok":false}).ok and person==snap,"failed transaction atomic")
		if not ck(learn(model,person,id) and model.granted(person).has(id) and int(person.gold)==int(snap.gold)-int(model.cfg.fees[id]),"one actual tuition and grant"):finish();return
		ck(not model.quote(person,id).ok,"no duplicate or unproven higher rank")
	ck(not m.check(g.new_profile(),"200020").ok,"legacy auditor cannot learn real new sect course")
	p=JSON.parse_string(JSON.stringify(p));q=JSON.parse_string(JSON.stringify(q))
	var sim=Sim.new().setup(b);sim.start(p,31);focus(sim,"hero1")
	var u=sim.units.hero1;var v=sim.units.hero2;var mp=u.mp;var old=v.hp
	v.max_hp=40000;v.hp=100
	var other=u.hp
	var rr=sim.act("200020","hero2")
	if not ck(rr.ok and u.mp==mp-18 and v.hp==7100 and u.hp==other and rr.events.filter(func(x):return x.kind=="heal").size()==1,"real single heal with 7000 source cap"):finish();return
	focus(sim,"hero1");v.max_hp=1000;v.hp=900;u.mp=u.max_mp
	rr=sim.act("200020","hero2");ck(rr.ok and v.hp==1000 and rr.events.filter(func(x):return x.kind=="heal")[0].amount==100,"clamp actual healing to missing HP")
	focus(sim,"hero1");u.mp=u.max_mp;rr=sim.act("200020","hero2");ck(rr.ok and rr.events.filter(func(x):return x.kind=="heal")[0].amount==0,"full HP emits truthful zero heal")
	focus(sim,"hero1");u.mp=u.max_mp;v.hp=0;var p0=u.mp;ck(not sim.act("200020","hero2").ok and u.mp==p0,"no healing/resurrection dead patient")
	v.hp=700;u.hp=700;mp=u.mp
	rr=sim.act("200007","hero1")
	if not ck(rr.ok and u.mp==mp-23 and Support.state(u,"200007").turns==2 and Support.state(v,"200007").turns==2 and rr.events.filter(func(x):return x.kind=="buff" and x.stat=="incoming_reduction").size()==2,"real two living recipient states, self cast preserves fresh timer"):finish();return
	var foe=sim.units.enemy1
	var e=[];var before=v.hp;sim._apply(e,foe,v,"attack",100)
	ck(before-v.hp==90,"actual target protection reduces direct damage")
	v.socket_reduce_pct=20;before=v.hp;sim._apply([],foe,v,"attack",100)
	ck(before-v.hp==72,"real gem and skill incoming modifiers compose in sequence")
	v.erase("socket_reduce_pct")
	focus(sim,"hero2");sim.act("defend","hero2");ck(Support.state(v,"200007").turns==1 and Support.state(u,"200007").turns==2,"separate recipient personal timers")
	focus(sim,"hero2");sim.act("defend","hero2");ck(Support.state(v,"200007").is_empty(),"only own second action removes buff")
	focus(sim,"hero1");u.mp=u.max_mp;rr=sim.act("200007","hero1")
	ck(rr.ok and Support.state(u,"200007").turns==2 and Support.state(v,"200007").turns==2,"default refresh not additive")
	var s=Sim.new().setup(b);s.start(q,82);focus(s,"hero1");u=s.units.hero1
	var a=s.units.enemy1;var z=s.units.enemy2;mp=u.mp;var hp=a.hp
	rr=s.act("300067","enemy2")
	if not ck(rr.ok and u.mp==mp-15 and a.hp==hp and Support.state(a,"300067").turns==2 and Support.state(z,"300067").turns==2 and rr.events.filter(func(x):return x.kind=="debuff" and x.stat=="incoming_damage" and x.scope=="physical").size()==2,"actual curse two enemies no initial damage"):finish();return
	hp=a.hp;s._apply([],u,a,"attack",100);ck(hp-a.hp==110,"physical direct actual 10% vulnerability")
	hp=a.hp;s._apply([],u,a,"300054",100);ck(hp-a.hp==100,"unknown/non-physical source not silently included")
	a.hg_turns=2;a.hg_pct=20;hp=a.hp;s._apply([],u,a,"attack",100);ck(hp-a.hp==120,"firecloud and new vulnerability use one maximum")
	hp=a.hp;s._apply([],u,a,"300054",100);ck(hp-a.hp==120,"existing firecloud still applies to old magics")
	a.hg_pct=10;hp=a.hp;s._apply([],u,a,"attack",100);ck(hp-a.hp==110,"same percentage never doubles")
	a[Support.SKEY]["200007"]={"turns":2,"percent":10,"scope":"physical"};a.socket_reduce_pct=10;s.local_boss_armor_pct=40
	hp=a.hp;e=[];s._apply(e,u,a,"attack",100);ck(hp-a.hp==53 and e.any(func(x):return x.kind=="local_wood_guard"),"max vulnerability → ten percent ward → gem → real wood guard")
	# Plain legacy Firecloud path stays exact in every grade when no new state.
	for n in [1,123,877]:
		var fake={"hg_turns":2,"hg_pct":20};ck(Support.incoming(fake,"anything",n)==PetArt.incoming(fake,n),"legacy direct damage identical")
	var sc=s.units.enemy2;focus(s,"enemy2");s.act("defend","enemy2")
	ck(Support.state(sc,"300067").turns==1 and Support.state(a,"300067").turns==2,"curse ages on recipient turn only")
	focus(s,"enemy2");s.act("defend","enemy2");ck(Support.state(sc,"300067").is_empty(),"curse expires after second recipient action")
	# Explicit configuration alternatives and local condition failures.
	var f=FileAccess.open(Support.LOCAL,FileAccess.WRITE);f.store_string('{"refresh":false,"curse_scope":"all_direct","fees":{"300067":15}}');f.close()
	var bb=Book.new();bb.setup();bb.load_school_training(src)
	var new=Sim.new().setup(bb);new.start(q,82);focus(new,"hero1");new.act("300067","enemy2");var v2=new.units.enemy2
	ck(Support.incoming(v2,"300054",100)==110,"explicit all-direct alternative")
	Support.age(v2);focus(new,"hero1");new.units.hero1.mp=new.units.hero1.max_mp
	var met=new.act("300067","enemy2");ck(Support.state(v2,"300067").turns==1 and met.events.any(func(x):return x.kind=="debuff" and x.target=="enemy2" and not x.refreshed),"no-refresh uses remaining original effect")
	f=FileAccess.open(Support.LOCAL,FileAccess.WRITE);f.store_string('{"curse_scope":"unknown"}');f.close()
	var off=P.new();ck(off.load_source(src).ok and not off.rows.has("200020") and off.granted(p)==["200022","200005"],"invalid support config preserves old earned skills")
	evidence={"capped_heal":7000,"overheal_actual":100,"physical":[100,110],"magic":[100,100],"same_family_max_pct":20,"ward_plus_socket":72,"combined_gem_wood":53}
	finish()
