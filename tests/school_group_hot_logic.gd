extends "res://tests/school_recovery_logic.gd"
func finish():print("GROUP_HOT_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-group-hot-logic-"),"isolated actual fixture"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup();b.load_school_training(src)
	var m=b.school_training;var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var id=R.GROUP_HOT
	if not ck(m.rows.has(id),"original group source including true state "+m.recovery.error):finish();return
	var row=m.rows[id];var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	ck(row.level==94 and row.cost==192 and row.targets==2 and row.turns==2 and row.percent==10 and row.cap==0 and row.prerequisite==R.HOT,"actual source tree and group treatment, no made-up cap")
	ck(fx is Dictionary and fx.routes.has(id+":1") and RankProof.exact_route(row.route_proof,fx.routes[id+":1"]),"exact real original route")
	var p=role.candidate(g,2,0,"甘露真修").profile;p.level=94;p.gold=10000
	ck(not m.quote(p,id).ok,"true prelesson required")
	for k in ["200022","200020",R.HOT]:
		if not ck(learn(m,p,k),"legit precursor "+k):finish();return
	var low=p.duplicate(true);low.level=93;ck(not m.quote(low,id).ok,"actual 94 gate")
	var q=m.quote(p,id);var old=p.duplicate(true)
	ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old,"failed write no fee")
	if not ck(learn(m,p,id) and p.gold==old.gold-50 and not m.quote(p,id).ok,"exact single group payment"):finish();return
	p=JSON.parse_string(JSON.stringify(p))
	var s=Sim.new().setup(b);s.start(p,33)
	s.order=["hero1","pet1","hero2","pet2","enemy1","enemy2"];focus(s,"hero1")
	var u=s.units.hero1;var v=s.units.hero2;var off=s.units.pet1
	for x in [u,v,off]:x.max_hp=10000;x.hp=1000
	var mp=u.mp;var rr=s.act(id,"hero2");var statuses=rr.events.filter(func(x):return x.kind=="buff" and x.skill==id)
	if not ck(rr.ok and u.mp==mp-192 and statuses.map(func(x):return x.target)==["hero2","hero1"] and u.hp==1000 and v.hp==1000 and off.hp==1000,"two nearest living bodies selected, no immediate HP gain"):finish();return
	var t1=s.act("defend","pet1")
	if not ck(v.hp==2000 and u.hp==1000 and int(Support.state(v,id).turns)==1 and int(Support.state(u,id).turns)==2 and t1.events.any(func(x):return x.kind=="heal" and x.phase=="tick" and x.skill==id and x.target=="hero2" and x.amount==1000),"actual next recipient's own turn, other ally unchanged"):finish();return
	focus(s,"pet1");s.act("defend","pet1")
	ck(v.hp==3000 and Support.state(v,id).is_empty() and u.hp==1000,"second actual turn exactly and expires, owner pending")
	focus(s,"enemy2");s.act("defend","enemy2")
	ck(u.hp==2000 and int(Support.state(u,id).turns)==1,"owner later turn")
	focus(s,"enemy2");s.act("defend","enemy2")
	ck(u.hp==3000 and Support.state(u,id).is_empty(),"owner second independent turn")
	ck(off.hp==1000 and Support.state(off,id).is_empty(),"third field ally never gets benefit")
	s.start(p,33);u=s.units.hero1;v=s.units.hero2;v.hp=0;focus(s,"hero1")
	var before=u.mp;ck(not s.act(id,"hero2").ok and u.mp==before,"dead ally no revive or cost")
	# With shared source buff, independent recorded remaining turns but
	# default strongest potential amount each recipient turn only.
	s.start(p,33);s.order=["hero1","pet1","hero2","pet2","enemy1","enemy2"];focus(s,"hero1");u=s.units.hero1;v=s.units.hero2
	v.max_hp=10000;v.hp=1000
	s.act(R.HOT,"hero2");focus(s,"hero1");s.act(id,"hero2")
	var events=[];R.tick(s,events,v)
	ck(v.hp==2500 and events.size()==2 and events[0].kind=="heal" and events[0].skill==R.HOT and events[0].amount==1500 and events[1].kind=="hot_suppressed" and events[1].skill==id and int(Support.state(v,R.HOT).turns)==1 and int(Support.state(v,id).turns)==1,"same original group no extra heal default, both expire independently")
	v.max_hp=20000;var prev=v.hp;events=[];R.tick(s,events,v)
	ck(v.hp-prev==2000 and events.any(func(x):return x.kind=="heal" and x.skill==id and x.amount==2000) and Support.state(v,id).is_empty() and Support.state(v,R.HOT).is_empty(),"group wins when actual uncapped potential exceeds original single cap")
	# Positive HoT not removed by ordinary harmful-status cleanse, only
	# config revive clear or natural recipient durations.
	focus(s,"hero1");u.mp=u.max_mp;s.act(id,"hero2")
	ck(not Support.state(v,id).is_empty() and R.cleanse(v,true).is_empty() and not Support.state(v,id).is_empty(),"positive group status protected from cleanse")
	s._apply([],s.units.enemy1,v,"attack",v.hp*5);events=[];R.tick(s,events,v)
	ck(v.hp==0 and events.is_empty(),"dead body cannot receive even group tick")
	R.clear_on_revive(v);ck(Support.state(v,id).is_empty(),"revive temp clear removes both HoTs")
	# The independently stacking local mode is explicit; actual heal
	# events contain true amount, including zero when full.
	var f=FileAccess.open(R.LOCAL,FileAccess.WRITE);f.store_string('{"hot_stack":"independent"}');f.close()
	var bb=Book.new();bb.setup();bb.load_school_training(src);s=Sim.new().setup(bb);s.start(p,33)
	s.order=["hero1","pet1","hero2","pet2","enemy1","enemy2"];focus(s,"hero1");u=s.units.hero1;v=s.units.hero2
	v.max_hp=10000;v.hp=1000;s.act(R.HOT,"hero2");focus(s,"hero1");s.act(id,"hero2")
	events=[];R.tick(s,events,v)
	ck(v.hp==3500 and events.size()==2 and events.all(func(x):return x.kind=="heal") and events[0].amount==1500 and events[1].amount==1000,"only configured independent overlap adds both actual heals")
	v.hp=v.max_hp;events=[];R.tick(s,events,v)
	ck(v.hp==v.max_hp and events.size()==2 and events.all(func(x):return x.amount==0 and x.kind=="heal"),"full HP no overflow in either actual tick")
	f=FileAccess.open(R.LOCAL,FileAccess.WRITE);f.store_string('{"hot_stack":"bad"}');f.close()
	ck(R.settings().is_empty(),"invalid overlap reject, no silent default")
	evidence={"two_target_per_turn":1000,"default_overlap":1500,"larger_group":2000,"independent":2500}
	finish()
