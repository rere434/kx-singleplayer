extends SceneTree
const C=preload("res://game/school_immortal_compound.gd")
const GP=preload("res://game/god_power.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const Caps=preload("res://game/school_vital_layers.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Support=preload("res://game/school_support.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const School=preload("res://game/martial_school.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,m:String)->bool:
	if v:passed+=1
	else:errors.append(m);printerr("COMPOUND_FAIL ",m)
	return v
func finish():
	print("IMMORTAL_COMPOUND_GUARD ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(v:Dictionary):
	var f=FileAccess.open(C.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func state_for(id:String,n:int)->Dictionary:
	var d=C.FACT[id];var p=-d.pct[n-1]
	return {"skill":id,"turns":3,"percent":p,"compound_stats":{d.stats[0]:p,d.stats[1]:p},"scope":d.scope,"rank":n,"status_group":"buff507","tick_group":"NULL","source_id":"hero1","source_body":"heroA","source_appearance":"heroA","source_seat":"hero1","target_body":"monsterA","target_seat":"enemy1","scale":1.0,"hit_scope":"all_direct","rounding":"nearest"}
func layers():
	var a={"id":"enemy1","hp":1000,"max_hp":1000,"mp":500,"max_mp":500,"atk":200,"def":100,"spd":100}
	var z=state_for("300101",12)
	ck(Accuracy.set_status(a,"300101",z,true).ok,"dual accuracy layer accepted")
	ck(Accuracy.chance_terms(a,{},"attack").accuracy==-65. and Accuracy.chance_terms({},a,"attack").dodge==-65.,"both actual direct hit terms move once")
	var r=Accuracy.set_status(a,"300101",state_for("300101",1),false)
	ck(not r.refreshed and r.state.rank==12 and r.state.source_body=="heroA","no-refresh preserves actual old rank and identity")
	Support.age(a);Accuracy.age(a);ck(Accuracy.state(a,"300101").turns==2,"single recipient ageing")
	Support.age(a);Accuracy.age(a);Support.age(a);Accuracy.age(a)
	ck(Accuracy.state(a,"300101").is_empty(),"expires after 3 recipient turns")
	z=state_for("300102",12)
	ck(Dual.set_status(a,z,true).ok and a.atk==150 and a.def==75,"two actual attack/defense attributes changed")
	ck(Dual.set_status(a,z,true).ok and a.atk==150 and a.def==75,"repeat does not multiply")
	var low=Dual.set_status(a,state_for("300102",1),false)
	ck(not low.refreshed and low.state.rank==12 and a.atk==150 and a.def==75,"nonrefresh preserves both older values")
	Support.age(a);Dual.age(a);ck(Dual.state(a).turns==2,"dual stat no double age")
	ck("300102" in Recovery.cleanse(a,true) and a.atk==200 and a.def==100,"cleanse restores both from permanent base")
	ck(Dual.set_status(a,z,true).ok,"reapply before death")
	Dual.clear(a);ck(a.atk==200 and a.def==100 and Dual.state(a).is_empty(),"death removes permanent delta")
	z=state_for("300103",12)
	ck(Caps.set_status(a,"300103",3,-25,true,z).ok and a.max_hp==750 and a.max_mp==375 and a.hp==750 and a.mp==375,"two caps atomically reduce, current clamp only")
	ck(Caps.set_status(a,"300000",3,-20,true).ok and a.max_hp==550 and a.max_mp==375,"ordinary HP curse independent additive layer")
	ck(Caps.set_status(a,"200115",3,20,true).ok and a.max_hp==750 and a.max_mp==475 and a.hp==550 and a.mp==375,"spring plus negative independent, no free recovery")
	Support.age(a);Caps.age(a);ck(Support.state(a,"300103").turns==2,"max layer no double age")
	Support.age(a);Caps.age(a);Support.age(a);Caps.age(a)
	ck(a.max_hp==1000 and a.max_mp==500 and a.hp==550 and a.mp==375 and Support.state(a,"300103").is_empty(),"expiry restores both maxima without free healing")
	ck(Caps.set_status(a,"300103",3,-25,true,z).ok and "300103" in Recovery.cleanse(a,true) and a.max_hp==1000 and a.max_mp==500,"negative status removal restores caps")
func run():
	var src="";var actual=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):actual=arg.trim_prefix("--profile=")
	layers()
	var original=FileAccess.get_file_as_bytes(actual);var decoded=JSON.parse_string(original.get_string_from_utf8())
	if not ck(decoded is Dictionary and decoded.get("profile") is Dictionary,"real prior rank source"):finish();return
	var p=decoded.profile;var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"original school source loaded"):finish();return
	var m=b.combat_school_advanced[3]
	for id in C.IDS:
		var q=C.FACT[id]
		for n in range(1,13):
			var r=m.rank_row(id,n)
			if not ck(r.get("rank")==n,"source actual rank "+id+":"+str(n)):print("GAPS ",m.immortal_compound.gap," LIMITS ",m.immortal_compound.limit);finish();return
			ck(r.cost==q.mp and r.gp_cost==500 and r.targets==q.target[n-1] and r.percent==-q.pct[n-1] and r.turns==3 and r.required_god_rank==q.rank and r.source_needgod==q.need and r.compound_stats==state_for(id,n).compound_stats and r.source_contribution==(180 if n==1 else 0),"original cost/stat/count/grade")
			ck(r.route_proof.actions.uAtkDelay=="1800" and r.route_proof.actions.uAtkAction=="612" and r.route_proof.actions.uHitCount=="1" and r.status_group=="buff507" and r.tick_group=="NULL","strict original media route")
		ck(C.eligible(p,src,m.rank_row(id,12)).is_empty()==(int(GP.authority(p,src).rank)<int(q.rank)),"strict real rank admission")
		ck(m.rank_row(id,13).is_empty(),"extra tier rejected")
	put({"gate_mode":"first_ascension_local"})
	if not ck(C.IDS.all(func(id):return m.rank_row(id,1).is_empty()),"changed policy invalidates stale proof"):finish();return
	m.load_source(src)
	for id in C.IDS:
		var r=m.rank_row(id,12);var s=Sim.new().setup(b);s.start(p,146);s._school_rows[id]=r
		if not ck(s.enable_god_power(p,src),"controlled real earned GP owner"):finish();return
		var u=s.units.hero1;s.actor="hero1";s.pos=s.order.find("hero1");u.mp=2000;u.max_mp=2000
		# Detached six-enemy fixture, clearly not an actual saved battle or win.
		for i in range(3,7):
			var v=s.units.enemy1.duplicate(true);v.id="enemy"+str(i);s.units[v.id]=v
		var legal=s.targets(id);var before=int(u.god_power)
		if not ck(legal.size()==6 and before>=500 and not s.act(id,"hero2").ok and u.mp==2000,"six controlled targets/wrong side refused"):finish();return
		var out=s.act(id,"enemy6");var cast=out.get("events",[]).filter(func(x):return x.kind=="cast" and x.skill==id);var hits=out.get("events",[]).filter(func(x):return x.kind=="debuff" and x.skill==id)
		if not ck(out.ok and cast.size()==1 and cast[0].target_count==5 and cast[0].gp_before==before and cast[0].gp_after==before-500 and cast[0].immortal_compound_targets[0]=="enemy6" and hits.size()==5,"controlled exact selected cap/one GP"):finish();return
		ck(hits.all(func(x):return x.rank==12 and x.attempt_rank==12 and x.compound_stats==r.compound_stats and x.target in cast[0].immortal_compound_targets and x.source_body==u.source_appearance and x.target_body==s.units[x.target].source_appearance and x.source_status_group=="buff507" and x.amount==3),"actual compound accepted identities")
		ck(u.mp==2000-r.cost and s.god_context.spend==500 and not out.events.any(func(x):return x.kind in ["damage","defeat"] and x.skill==id),"one MP/GP and no hidden attack")
		ck(GP.reconcile({id:1},500,1) and not GP.reconcile({id:2},500,2),"GP exact accounting")
	ck(FileAccess.get_file_as_bytes(actual)==original,"real source archive untouched")
	finish()
