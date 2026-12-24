extends "res://tests/three_schools_logic.gd"
const Follow=preload("res://game/trio_followup_lessons.gd")
const Branch=preload("res://game/trio_branch_lessons.gd")
const Yuan=preload("res://game/yuan_ying.gd")
func finish():print("TRIO_FOLLOWUP_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func learn(m,p,id)->bool:
	var q=m.quote(p,id);return q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok
func fixed_order(sim):
	sim.units.hero1.spd=100;sim.units.hero2.spd=120;sim.units.enemy1.spd=80;sim.units.enemy2.spd=70
	if sim.units.has("pet1"):sim.units.pet1.spd=60
	if sim.units.has("pet2"):sim.units.pet2.spd=60
	sim.order=sim.units.keys()
	sim.order.sort_custom(func(a,b):return sim.units[a].spd>sim.units[b].spd if sim.units[a].spd!=sim.units[b].spd else str(a)<str(b))
	focus(sim,"hero1")
func next_turn(sim)->Array:
	var events=[]
	# True legal actions on all other combatants, no timer changes. Controlled
	# units are advanced by the actual sim's own initiative, not by this helper.
	for i in 15:
		if sim.actor=="hero1" or sim.result!="":break
		var r=sim.act("defend",sim.actor);events.append_array(r.events)
	return events
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-trio-followup-logic-"),"isolated test root"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"verified sources"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var shura=b.combat_school_advanced[3];var chan=b.combat_school_advanced[4]
	if not ck(shura.visible_ids().slice(0,3)==["300005","300526","300054"] and chan.visible_ids().slice(0,3)==["400028","400027","400020"],"both actual source follow-ups load: "+shura.followup.error+" / "+chan.followup.error):finish();return
	var p=role.candidate(g,3,0,"修罗研习").profile;p.level=13;p.gold=72
	var q=role.candidate(g,4,0,"禅宗研习").profile;q.level=33;q.gold=72
	ck(not shura.quote(p,"300054").ok and not chan.quote(q,"400020").ok,"both actual preceding skills required")
	if not ck(learn(shura,p,"300526") and learn(shura,p,"300054") and learn(chan,q,"400028") and learn(chan,q,"400027"),"legitimate prerequisite and attack unlock"):finish();return
	var low=q.duplicate(true);low.level=32
	ck(not chan.quote(low,"400020").ok and not chan.quote(p,"400020").ok,"real source Lv33 and own faction")
	var prev=q.duplicate(true);var offer=chan.quote(q,"400020")
	if not ck(offer.ok and not chan.commit(q,offer.token,func(_x):return {"ok":false}).ok and q==prev and learn(chan,q,"400020"),"charge skill transaction atomic"):finish();return
	ck(not chan.quote(q,"400020").ok and not chan.quote(q,"300054").ok,"II requires level 43 and is refused at 33; foreign skill still refused")
	var s=Sim.new().setup(b);s.start(p,83);focus(s,"hero1")
	var a=s.units.enemy1;var z=s.units.enemy2;var actor=s.units.hero1;var mp=actor.mp;var state=s.rng.state
	var expected=[roundi(s._damage(actor,z,1.)*.45),roundi(s._damage(actor,a,1.)*.45)];s.rng.state=state
	var r=s.act("300054","enemy2");var hits=r.events.filter(func(e):return e.kind=="damage" and e.skill=="300054")
	if not ck(r.ok and actor.mp==mp-1 and hits.map(func(e):return e.amount)==expected and hits.map(func(e):return e.target)==["enemy2","enemy1"],"genuine two target 45percent, primary first"):finish();return
	evidence.wind={"hits":expected,"source":r.events[0].source_route}
	s=Sim.new().setup(b);s.start(q,91);fixed_order(s)
	var u=s.units.hero1;var en=s.units.enemy1;var before=en.hp;var mana=u.mp
	ck(s.targets("400020")==["hero1"] and not s.act("400020","enemy1").ok and u.mp==mana,"source self-target charge rejects enemy")
	var charge=s.act("400020","hero1")
	if not ck(charge.ok and u.mp==mana-23 and en.hp==before and charge.events[0].phase=="charge" and charge.events[0].has("source_route") and charge.events.filter(func(e):return e.kind=="charge").size()==1 and Follow.pending(u),"real charge consumes own turn and mana, no HP hit"):finish();return
	next_turn(s)
	if not ck(s.actor=="hero1" and s.round_no==2 and s.order[0]=="hero1" and u.spd==100 and Follow.initiative(u,s.round_no)==130 and s._skill("400020").target_kind=="enemy" and s._skill("400020").cost==0,"next own action +30percent temporary initiative reorder"):finish();return
	# Next target has guarded; source wording conflict is made configurable while
	# the flat amount respects common guard factor and shared damage pipeline.
	var rng=s.rng.state;before=en.hp;var base=s._damage(u,en,1.);s.rng.state=rng;var flat=roundi(130*s._v.guard_factor) if en.guard else 130
	var release=s.act("400020","enemy1");hits=release.events.filter(func(x):return x.kind=="damage" and x.skill=="400020")
	if not ck(release.ok and release.events[0].phase=="release" and not release.events[0].has("source_route") and u.mp==mana-23 and hits.size()==1 and hits[0].amount==base+flat and en.hp==before-base-flat and not Follow.pending(u),"one release, no second mana, no charge-route replay or damage multiplication"):finish();return
	next_turn(s)
	ck(s.round_no==3 and s.order[0]=="hero2" and u.spd==100,"ordinary next initiative restored")
	evidence.thunder={"first_round":"charge","release_round":2,"base":base,"extra":flat,"hp_loss":base+flat,"speed_base":100,"speed_charged":130}
	# Control interruption and explicit defend cancellation use actual actions.
	s=Sim.new().setup(b);s.start(q,92);fixed_order(s);s.act("400020","hero1")
	u=s.units.hero1;u.bind=1;var steps=next_turn(s)
	ck(not Follow.pending(u) and steps.any(func(e):return e.kind=="charge_cancel") and s.round_no>=3,"controlled release cancels with actual skipped turn")
	s=Sim.new().setup(b);s.start(q,93);fixed_order(s);s.act("400020","hero1");next_turn(s)
	u=s.units.hero1;s.act("defend","hero1")
	ck(not Follow.pending(u),"defend consumes charge rather than saving an indefinite hit")
	# Verify the other interpretation, preserving independent old config.
	var f=FileAccess.open(Follow.FollowOverride,FileAccess.WRITE);f.store_string('{"thunder_damage_mode":"total","thunder_cancel_on_control":false,"fees":{"300054":13}}');f.close()
	chan=School.new().setup_school(4);b.combat_school_advanced[4]=chan
	if not ck(chan.load_source(src).ok and chan.rows["400020"].charge_mode=="total" and not chan.rows["400020"].charge_cancel_on_control and Follow.settings().fees["400020"]==22,"independent mode and partial fee override"):finish();return
	s=Sim.new().setup(b);s.start(q,94);fixed_order(s);s.act("400020","hero1");u=s.units.hero1;u.bind=1
	steps=next_turn(s)
	if not ck(s.round_no==3 and Follow.ready_release(u,3),"control postponement local option holds only next eligible release"):finish();return
	en=s.units.enemy1;flat=roundi(130*s._v.guard_factor) if en.guard else 130;var result=s.act("400020","enemy1");hits=result.events.filter(func(e):return e.skill=="400020" and e.kind=="damage")
	ck(hits.size()==1 and hits[0].amount==flat,"alternate 130 total local mode is actual HP result")
	# Yuan activator isolated gate33; use actual profile candidate and source,
	# not a foreign body or copied charge. Owner/Yuan ordinary mana stay separate.
	f=FileAccess.open(Yuan.OVERRIDE,FileAccess.WRITE);f.store_string('{"unlock_level":13}');f.close()
	offer=Yuan.quote(q,src)
	if not ck(offer.ok and Yuan.commit(q,src,offer,func(_x):return {"ok":true}).ok,"source Yuan same formal player"):finish();return
	s=Sim.new().setup(b);s.start(q,95);fixed_order(s);s.enable_yuanying(q,src)
	s.act("400020","hero1");next_turn(s)
	if not ck(s.actor=="hero1" and s.yuan_switch_obstacle()!="" and not s.switch_yuanying() and s.yuan_active=="hero","no accelerated-action transfer to Yuan"):finish();return
	s.act("defend","hero1");next_turn(s)
	ck(s.switch_yuanying() and s.yuan_active=="yuan" and not Follow.pending(s.units.hero1) and not Follow.pending(s.yuan_reserve),"regular free switch after charge spent/cancelled")
	# If initiative was not advanced, normal free switch cancels old body's
	# pending state. This also demonstrates no double use after recall.
	s=Sim.new().setup(b);s.start(q,96);fixed_order(s);s.units.hero2.spd=60;s.enable_yuanying(q,src)
	s.act("400020","hero1");next_turn(s);var old_body=xbody(s.units.hero1)
	ck(s.switch_yuanying() and s.yuan_active=="yuan" and not Follow.pending(s.units.hero1) and not Follow.pending(s.yuan_reserve) and int(s.yuan_reserve.mp)==int(old_body.mp),"unchanged initiative allows switch, original charge consumed, owner MP not refunded")
	ck(s.switch_yuanying() and not Follow.pending(s.units.hero1) and s._skill("400020").phase=="charge" and s._skill("400020").cost==23,"switch-back cannot resurrect stored discharge")
	# Controlled fixture of death before an accelerated turn. The untouched
	# native reserve is slower; only unacted suffix may reorder.
	s=Sim.new().setup(b);s.start(q,97);fixed_order(s)
	s.units.hero2.spd=140;s.units.enemy1.spd=120;s.enable_yuanying(q,src);s.yuan_reserve.spd=70
	s.act("400020","hero1")
	for i in 15:
		if s.round_no==2 and s.actor=="hero2":break
		s.act("defend",s.actor)
	if ck(s.round_no==2 and s.actor=="hero2" and s.order.slice(s.pos+1)[0]=="hero1","boosted owner would act before enemy on round2"):
		s.units.hero1.hp=0;s._check_end()
		ck(s.yuan_active=="yuan" and s.order.slice(s.pos+1)[0]=="enemy1" and not Follow.pending(s.units.hero1) and not Follow.pending(s.yuan_reserve),"automatic death switch reorders only pending actors, no inherited speed/charge")
	f=FileAccess.open(Follow.FollowOverride,FileAccess.WRITE);f.store_string('{"enabled":false}');f.close()
	chan=School.new().setup_school(4)
	ck(chan.load_source(src).ok and "400028" in chan.visible_ids() and "400027" in chan.visible_ids() and "400020" not in chan.visible_ids() and chan.granted(q)==["400028","400027"] and q.martial_lessons.known.has("400020"),"optional follow-up disabled without corrupting old skills or learned record")
	finish()
func xbody(b:Dictionary)->Dictionary:return b.duplicate(true)
