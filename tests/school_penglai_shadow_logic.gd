extends "res://tests/school_assistance_logic.gd"
const Flame=preload("res://game/school_penglai_offense.gd")
const Shade="500052"
func finish():print("PENGLAI_SHADOW_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-penglai-shadow-logic-"),"isolated source root"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual original school and wild tables"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src);var model=b.school_training
	if not ck(model.rows.has(Flame.FLAME) and model.rows.has(Flame.XP) and model.offense.ghost_reviewed.size()==13,"real original attack/passive and 13 exact reviewed type row digests "+model.offense.error):finish();return
	var p=role.candidate(g,2,0,"星焰真修","adventure").profile;p.level=40;p.gold=1000
	var outsider=role.candidate(g,1,0,"别派").profile;outsider.level=40;outsider.gold=1000
	ck(not model.quote(outsider,Flame.FLAME).ok and not model.quote(p,Flame.FLAME).ok and not model.quote(p,Flame.XP).ok,"no outsider or orphan new lesson")
	if not ck(learn(model,p,"200022") and learn(model,p,Flame.FLAME),"paid original forelesson then attack"):finish();return
	var low=p.duplicate(true);low.level=33;ck(not model.quote(low,Flame.XP).ok,"original lv34")
	if not ck(learn(model,p,Flame.XP),"actual passive tuition"):finish();return
	var s=Sim.new().setup(b);s.start(p,33);focus(s,"hero1")
	var u=s.units.hero1;var a=s.units.enemy1;var v=s.units.enemy2;var sk=s._school_rows[Flame.FLAME];var mp=u.mp;var rng=s.rng.state
	ck(sk.targets==2 and not Flame.XP in u.skills and not s.act(Flame.XP,"hero1").ok,"original text two targets, passive never callable")
	v.airborne=true;ck(s.targets(Flame.FLAME)==["enemy1"] and not s.act(Flame.FLAME,"enemy2").ok and u.mp==mp and s.rng.state==rng,"explicit airborne target refusal before cost")
	v.erase("airborne")
	# Reviewed body/row exact separate from actual current field sample.
	# Use a controlled source-ID fixture for a known, nonrendered wild ghost
	# mapped in the actual 5670 table, no assertion of an available model.
	var key="300400";var look=str(sk.ghost_reviewed[key]);var x=a.duplicate(true);x.source_type=key;x.source_appearance="monster_"+look
	ck(Flame.is_ghost(x,sk) and not Flame.is_ghost(a,sk) and not Flame.is_ghost(v,sk),"only reviewed actual type and exact original body; unlisted regular monster no bonus")
	var wrong=x.duplicate(true);wrong.source_type="300800";ck(not Flame.is_ghost(wrong,sk),"a prefix alone is never an enabled reviewed family")
	wrong=x.duplicate(true);wrong.source_appearance="monster_101";ck(not Flame.is_ghost(wrong,sk),"no body borrowing")
	ck(is_equal_approx(Flame.hit_ratio(x,sk),.4725) and is_equal_approx(Flame.hit_ratio(a,sk),.45),"default extra5% of actual source base ratio")
	sk.ghost_bonus_mode="points";ck(is_equal_approx(Flame.hit_ratio(x,sk),.5),"config second source interpretation")
	sk.ghost_bonus_mode="relative";var expect=[]
	for z in [v,a]:expect.append(maxi(1,roundi(s._damage(u,z,1.)*.45)))
	s.rng.state=rng;var actual=s.act(Flame.FLAME,"enemy2");var hits=actual.events.filter(func(e):return e.kind=="damage" and e.skill==Flame.FLAME)
	if not ck(actual.ok and u.mp==mp-1 and hits.map(func(e):return e.amount)==expect and hits.all(func(e):return not e.ghost_bonus) and actual.events[0].source_route==sk.route_proof,"actual two ordinary visible monsters have exact base damage not invented ghost label"):finish();return
	evidence.flame=expect
	s.start(p,33);focus(s,"hero1");a=s.units.enemy1;u=s.units.hero1;a.source_type=key;a.source_appearance="monster_"+look
	var state=s.rng.state;var ghost_expect=maxi(1,roundi(s._damage(u,a,1.)*.4725));s.rng.state=state
	var spell=s.act(Flame.FLAME,"enemy1")
	ck(spell.events.filter(func(e):return e.kind=="damage" and e.target=="enemy1" and e.skill==Flame.FLAME and e.ghost_bonus and e.amount==ghost_expect).size()==1,"actual runtime damage branch for exact reviewed ghost source record")
	# Genuine ordinary reward with known passive (no special cast or officer).
	s.start(p,33)
	if not ck(victory(s),"actual ordinary battle win using legitimate actor"):finish();return
	var snap=s.snapshot();var raw=p.duplicate(true);var paid=p.duplicate(true)
	ck(snap[Aid.REWARD_KEY].skill==Flame.XP and not snap[Aid.REWARD_KEY].formation_used,"actual normal victory only once proof")
	var a_=g.claim_reward(paid,snap,true);var base_=g.claim_reward(raw,snap,false)
	ck(a_.ok and a_.xp==46 and a_.gold==72 and base_.xp==45 and base_.gold==72 and a_.pet_xp_awarded==base_.pet_xp_awarded and not g.claim_reward(paid,snap,true).ok,"actual Penglai 2% ordinary XP pool and no duplicate or pet bonus")
	var forged=snap.duplicate(true);forged[Aid.REWARD_KEY].skill="100708";forged[Aid.REWARD_KEY].formation_used=true;var gone=p.duplicate(true)
	ck(not g.claim_reward(gone,forged,true).ok and gone==p,"cannot stack or borrow other school")
	var breeder=p.duplicate(true);Brewer.change(breeder,true,func(_x):return {"ok":true})
	ck(g.claim_reward(breeder,snap,true).breeder_xp==46 and breeder.level==p.level,"actual ordinary 46 XP to exclusive breeder")
	var y=p.duplicate(true);y.level=70;var quote=Infant.quote(y,src)
	if not ck(quote.ok and Infant.commit(y,src,quote,func(_x):return {"ok":true}).ok,"actual source Yuan record"):finish();return
	s.start(y,33);if not ck(s.enable_yuanying(y,src) and victory(s),"ordinary Yuan-present battle"):finish();return
	var yr=g.claim_reward(y,s.snapshot(),true);ck(yr.ok and yr.xp==36 and yr.yuan_xp==13,"same one actual adjusted XP route")
	evidence.penglai_xp={"ordinary":a_.xp,"other":base_.xp,"yuan":[yr.xp,yr.yuan_xp]}
	var moon=b.combat_school_advanced[5];var pet_owner=role.candidate(g,5,0,"月影真修").profile;pet_owner.level=40;pet_owner.gold=1000
	if not ck(moon.rows.has(Shade) and not moon.quote(pet_owner,Shade).ok and learn(moon,pet_owner,"501001") and learn(moon,pet_owner,"500011") and learn(moon,pet_owner,Shade),"actual native arrow/passive/assist source chain "+moon.assistance.error):finish();return
	for pair in [[0,2],[10,3],[20,4],[40,5],[60,6],[80,7]]:
		pet_owner.pets.starter.total_stars=pair[0];var before=b.encounter.duplicate(true);Form.extend(b.encounter,10);s.start(pet_owner,33);b.encounter=before;focus(s,"hero1")
		u=s.units.hero1;var pet=s.units.pet1;var pmp=pet.mp;mp=u.mp
		var r=s._skill(Shade)
		if not ck(r.targets==pair[1] and pet.assist_stars==pair[0],"official true star target threshold"):finish();return
		rng=s.rng.state;expect=[];var picks=["enemy2"]
		for id in s.targets(Shade):
			if id!="enemy2" and picks.size()<r.targets:picks.append(id)
		for id in picks:expect.append(maxi(1,roundi(s._damage(pet,s.units[id],1.)*.3)))
		s.rng.state=rng;var hit=s.act(Shade,"enemy2");hits=hit.events.filter(func(e):return e.kind=="damage" and e.skill==Shade)
		if not ck(hit.ok and u.mp==mp-18 and pet.mp==pmp and hit.events[0].assist_actor=="pet1" and hit.events[0].main_pet_key=="starter" and hit.events[0].main_pet_appearance==pet.source_appearance and hits.map(func(e):return e.target)==picks and hits.map(func(e):return e.amount)==expect and hits.all(func(e):return e.actor=="pet1"),"once per true target, real contributing pet, player MP only"):finish();return
		if pair[0]==80:evidence.shadow=expect
	pet_owner.pets.starter.total_stars=0;s.start(pet_owner,33);focus(s,"hero1");s.units.pet1.hp=0;ck(s.targets(Shade).is_empty() and not s.act(Shade,"enemy1").ok,"dead main cannot use living companion")
	var f=FileAccess.open(Flame.LOCAL,FileAccess.WRITE);f.store_string('{"target_mode":"table_one","ghost_bonus_mode":"points","reward_rounding":"floor"}');f.close()
	var separate=preload("res://game/penglai_ranks.gd").new()
	ck(separate.load_source(src).ok and separate.rows[Flame.FLAME].targets==1 and separate.rows[Flame.FLAME].ghost_bonus_mode=="points" and separate.rows[Flame.XP].rounding=="floor","actual alternate config reaches real source rows")
	f=FileAccess.open(Aid.LOCAL,FileAccess.WRITE);f.store_string('{"base_targets":3}');f.close()
	var sm=School.new().setup_school(5);ck(sm.load_source(src).ok and sm.rows[Shade].base_targets==2,"明确原暗影两敌不会被别术未证范围覆盖")
	finish()
