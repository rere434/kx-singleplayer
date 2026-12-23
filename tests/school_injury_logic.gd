extends "res://tests/trio_branch_logic.gd"
const Wound=preload("res://game/school_injury.gd")
const Support=preload("res://game/school_support.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Aid=preload("res://game/school_assistance.gd")
func finish():print("SCHOOL_INJURY_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-injury-logic-"),"isolated source fixture"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"original files"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	for sid in [4,6]:
		var m=b.combat_school_advanced[sid];var id=Wound.COURSES[sid][0];var fact=Wound.FACT[id]
		if not ck(m.rows.has(id),"real new course "+id+" "+m.injury.error):finish();return
		var row=m.rows[id];var p=role.candidate(g,sid,0,"真修门人").profile;p.level=80;p.gold=1000
		var paths=["400028","400027"] if sid==4 else ["600008","600005","600007"]
		for skill in paths:
			if not ck(learn(m,p,skill),"actual exact earlier course "+skill):finish();return
		var low=p.duplicate(true);low.level=row.level-1
		ck(not m.quote(low,id).ok,"exact source level")
		var q=m.quote(p,id);var prev=p.duplicate(true)
		if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==prev and learn(m,p,id),"real tuition atomic and once"):finish();return
		var s=Sim.new().setup(b);s.start(p,23);focus(s,"hero1")
		var u=s.units.hero1;var v=s.units.enemy2;var enemy=s.units.enemy1
		var mp=int(u.mp);var oldhp=int(v.hp);var rng=s.rng.state
		ck(not s.act(id,"hero2").ok and u.mp==mp and s.rng.state==rng and not id in s.units.hero2.skills,"hostile only, true owner, no RNG/MP")
		var expect=maxi(1,roundi(s._damage(u,v,1.)*.01*row.percent));s.rng.state=rng
		u.hp-=200;var start_hp=u.hp;var result_=s.act(id,"enemy2")
		var hits=result_.events.filter(func(e):return e.kind=="damage" and e.skill==id and e.get("phase","")!="tick")
		if not ck(result_.ok and u.mp==mp-row.cost and oldhp-v.hp==expect and hits.size()==1 and hits[0].target=="enemy2" and result_.events[0].source_route==row.route_proof,"true initial damage, source cost/route, no extra hits"):finish();return
		if sid==4:
			var want=mini(50,roundi(expect*.05));var status=Support.state(v,id)
			if not ck(status.turns==3 and status.power==want and status.initial_damage==expect and v.hp>0 and Support.state(enemy,id).is_empty(),"actual initial HP loss binds one enemy and expected cap"):finish();return
			var before=v.hp;var events=[]
			# Force each recipient's actual legal initiative via one preceding guard.
			s.order=["hero1","enemy2","hero2","pet1","pet2","enemy1"]
			for i in 3:
				focus(s,"hero1")
				var act=s.act("defend","hero1");var tick=act.events.filter(func(x):return x.kind=="damage" and x.skill==id and x.get("phase","")=="tick")
				if not ck(tick.size()==1 and tick[0].amount==want and tick[0].target=="enemy2" and tick[0].source_body==u.source_appearance,"one true recipient turn injury tick "+str(i+1)):finish();return
				events.append(tick[0].amount);s.act("defend","enemy2")
			ck(before-v.hp==want*3 and Support.state(v,id).is_empty(),"only three ticks, not double age")
			focus(s,"hero1");var four=s.act("defend","hero1")
			ck(not four.events.any(func(x):return x.skill==id),"fourth turn no injury")
			# Controlled probes of actual dealt amount rather than requested pre-mitigation.
			s.start(p,45);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy2;v.hp=100000;v.max_hp=100000;u.atk=5000
			s.act(id,"enemy2");ck(Support.state(v,id).power==50,"source cap50 actual clipping")
			var hp_before=v.hp;var st=Support.state(v,id)
			v.hg_turns=2;v.hg_pct=100;v.socket_reduce_pct=80
			var e=[];Wound.tick(s,e,v)
			ck(hp_before-v.hp==50 and e[0].amount==50,"derived stored wound not remultiplied by direct buffs/mitigation")
			var removed=Recovery.cleanse(v,true)
			ck(id in removed and Support.state(v,id).is_empty(),"supported cleanse ends wound")
			focus(s,"hero1");s.act(id,"enemy2");var first=Support.state(v,id).duplicate(true)
			Wound.tick(s,[],v);focus(s,"hero1");s._school_rows[id].refresh=false;s.act(id,"enemy2")
			ck(Support.state(v,id).turns==first.turns-1,"no refresh mode preserves existing nonstacked wound")
			focus(s,"hero1");s._school_rows[id].refresh=true;s.act(id,"enemy2");ck(Support.state(v,id).turns==3,"refresh replaces old duration")
			v.hp=1;var fatal=[];Wound.tick(s,fatal,v)
			ck(v.hp==0 and fatal.size()==2 and fatal[1].kind=="defeat" and fatal[1].phase=="tick" and Support.state(v,id).is_empty(),"actual lethal tick clips and clears state")
			s.start(p,45);focus(s,"hero1");v=s.units.enemy2;v.hp=1
			var kill=s.act(id,"enemy2");ck(v.hp==0 and not kill.events.any(func(z):return z.kind=="debuff" and z.skill==id),"no injury on dead enemy")
			evidence[id]={"initial":expect,"ticks":events,"sum":events.reduce(func(a,b_):return a+b_,0)}
		else:
			var got=result_.events.filter(func(e):return e.kind=="heal" and e.skill==id)
			var want=roundi(expect*.05)
			ck(got.size()==1 and got[0].amount==want and got[0].actual_initial_loss==expect and got[0].target=="hero1" and got[0].phase=="drain" and u.hp-start_hp==want,"one exact actual damage based recovery")
			s.start(p,45);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy2;u.hp=u.max_hp-100;v.hp=1;var before=u.hp
			var fatal=s.act(id,"enemy2").events.filter(func(e):return e.kind=="heal")
			ck(v.hp==0 and fatal.size()==1 and fatal[0].actual_initial_loss==1 and fatal[0].amount==0 and u.hp==before,"overkill never heals raw damage")
			s.start(p,45);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy2
			var full=s.act(id,"enemy2").events.filter(func(e):return e.kind=="heal")
			ck(full.size()==1 and full[0].amount==0 and u.hp==u.max_hp,"full health not overflowing")
			s.start(p,45);focus(s,"hero1");u=s.units.hero1;v=s.units.enemy2;u.hp-=1
			var cap=s.act(id,"enemy2").events.filter(func(e):return e.kind=="heal")
			ck(cap.size()==1 and cap[0].amount==1 and u.hp==u.max_hp,"missing HP cap")
			evidence[id]={"initial":expect,"recovery":want}
	for patch in [{"enabled":0},{"refresh":1},{"rounding":"junk"},{"fees":{"400001":-1}}]:
		var f=FileAccess.open(Wound.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(patch));f.close()
		ck(Wound.settings().is_empty(),"unknown invalid local rules reject")
	var f=FileAccess.open(Wound.LOCAL,FileAccess.WRITE);f.store_string('{"refresh":false,"rounding":"ceil","fees":{"400001":1}}');f.close()
	var cfg=Wound.settings();ck(not cfg.refresh and cfg.rounding=="ceil" and cfg.fees["400001"]==1 and Wound.percent_loss(1,5,"ceil")==1,"valid configurable model")
	finish()
