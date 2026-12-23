extends "res://tests/school_assistance_logic.gd"
const Sword=preload("res://game/school_native_sword.gd")
const Acc=preload("res://game/school_accuracy.gd")
func finish():print("NATIVE_SWORD_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-native-sword-logic-"),"isolated real sources"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual source loaded"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src);var m=b.combat_school_advanced[1]
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")));var id=Sword.ID
	if not ck(m.rows.has(id) and m.supports_rank(id) and m.rank_for(id).limit.get(id)==12,"exact twelve distinct original grade rows "+str(m.sword.gap)):finish();return
	var p=role.candidate(g,1,0,"御剑精修","adventure").profile;p.level=193;p.gold=10000
	var s=Sim.new().setup(b);s.start(p,55);focus(s,"hero1")
	if not ck(not id in s.units.hero1.skills and not s.act(id,"enemy1").ok and not m.quote(p,id).ok,"named adventure cannot borrow old demonstration spell, prerequisites mandatory"):finish();return
	for k in ["100001","100701"]:
		if not ck(learn(m,p,k),"real source prerequisite "+k):finish();return
	var out=[]
	for tier in range(1,13):
		var row=m.rank_row(id,tier)
		if not ck(row.rank==tier and row.level==Sword.LEVELS[tier-1] and row.cost==Sword.MP[tier-1] and row.percent==Sword.DAMAGE[tier-1] and row.targets==1 and row.hits==1 and row.learned_sword and row.require_formation and fx.routes.has(id+":"+str(tier)) and Sword.exact_route(row.route_proof,fx.routes[id+":"+str(tier)]) and row.route_proof.actions.uHitCount=="3" and row.route_proof.actions.uHitInterval=="800" and row.source_camera.strCameraTrack_0=="Camera21" and row.source_camera.strCameraTrack_2=="Camera20","original stage rank/level/target/mana/damage, original source action and camera"):finish();return
		var low=p.duplicate(true);low.level=row.level-1
		ck(not m.quote(low,id).ok,"real required level "+str(tier))
		var q=m.quote(p,id);var before=p.duplicate(true)
		if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before,"failed store doesn't charge "+str(tier)):finish();return
		var fee=row.branch_fee if tier==1 else m.rank_for(id).fee(id,tier)
		if not ck(learn(m,p,id) and int(p.martial_lessons.known[id])==tier and p.gold==before.gold-fee,"actual sequential source grade payment "+str(tier)):finish();return
		s.start(p,60);focus(s,"hero1")
		var u=s.units.hero1;var v=s.units.enemy1;var mp=u.mp;var rng_before=s.rng.state
		ck(not s.act(id,v.id).ok and s.targets(id).is_empty() and u.mp==mp and s.rng.state==rng_before,"formal requires current actual sword formation, no cost on invalid")
		if not ck(s.act("100001","hero1").ok and u.formation>0,"actual prior source sword formation cast"):finish();return
		focus(s,"hero1")
		mp=u.mp;var raw_hp=v.hp;var other_hp=s.units.enemy2.hp
		var saved=s.rng.state;var raw=s._damage(u,v,1.);s.rng.state=saved
		var wanted=mini(raw_hp,maxi(1,roundi(raw*.01*row.percent)))
		var r=s.act(id,v.id);var hits=r.events.filter(func(x):return x.kind=="damage" and x.skill==id)
		if not ck(r.ok and u.mp==mp-row.cost and hits.size()==1 and hits[0].target==v.id and int(hits[0].amount)==wanted and raw_hp-v.hp==wanted and s.units.enemy2.hp==other_hp and hits[0].rank==tier and hits[0].learned_sword,"one true single enemy actual damage formula, not three multiplied hits"):finish();return
		ck(r.events[0].rank==tier and r.events[0].learned_sword and r.events[0].source_route==row.route_proof and r.events[0].source_camera==row.source_camera,"exact true cast route/grade/camera")
		out.append({"rank":tier,"raw":raw,"amount":wanted,"mp":row.cost})
		if tier==12:
			ck(not m.quote(p,id).ok,"above 12 rejects no fee")
			# Deliberately controlled test, not normal source balance or host:
			# a genuine one-HP enemy only loses its remaining HP once.
			s.start(p,61);focus(s,"hero1");s.act("100001","hero1");focus(s,"hero1");v=s.units.enemy1;v.hp=1
			var fatal=s.act(id,v.id);var actual=fatal.events.filter(func(x):return x.kind=="damage" and x.skill==id)
			ck(fatal.ok and actual.size()==1 and actual[0].amount==1 and v.hp==0 and fatal.events.filter(func(x):return x.kind=="defeat" and x.skill==id).size()==1,"terminal actual damage exactly one, no later overkill")
	evidence.grades=out
	# Same rank after literal serialization, as a named profile.
	var cold=JSON.parse_string(JSON.stringify(p))
	ck(m.current_row(cold,id).rank==12 and m.current_row(cold,id).cost==170,"serialized known rank remains exact")
	# A borrowed demo profile does not acquire formal flags or gate from
	# another profile in the same BattleSim.
	var demo=g.new_profile();s.start(demo,65);focus(s,"hero1")
	if not ck(id in s.units.hero1.skills and not s._skill(id).get("learned_sword",false) and s.units.hero1.formation<=0 and not s.targets(id).is_empty(),"legacy borrowed action remains separate and unchanged"):finish();return
	var old=s.act(id,"enemy1");var legacy=old.events.filter(func(x):return x.kind=="damage" and x.skill==id)
	ck(old.ok and legacy.size()==3 and not old.events[0].get("learned_sword",false),"old demonstration still three shared HP chunks, no formal rank proof")
	# Explicit local no-formation alternative, not original default.
	var f=FileAccess.open(Sword.OVERRIDE,FileAccess.WRITE);f.store_string('{"require_formation":false}');f.close()
	b=Book.new();b.setup();b.load_school_training(src);m=b.combat_school_advanced[1];s=Sim.new().setup(b);s.start(cold,66);focus(s,"hero1")
	ck(not m.current_row(cold,id).require_formation and not s.targets(id).is_empty() and s.act(id,"enemy1").ok,"explicit local variant only, same source tradeoff")
	f=FileAccess.open(Sword.OVERRIDE,FileAccess.WRITE);f.store_string('{"fee":-1}');f.close()
	ck(Sword.settings().is_empty(),"invalid configuration never silently substitutes")
	finish()
