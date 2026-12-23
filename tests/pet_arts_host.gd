extends "res://tests/field_encounter_host.gd"
const Art=preload("res://game/pet_arts.gd")
func click_for(text:String):
	for b in ui.body.find_children("*","Button",true,false):
		if b.text==text and b.is_visible_in_tree() and not b.disabled:return b
	return null
func until_pet(id:String)->bool:
	for i in 80:
		if ui.sim.result!="":return false
		if not await active():continue
		if ui.sim.actor==id:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame
		else:
			if not click("防御"):return false
	return false
func launch_skill(k:String,s:String,target:String)->bool:
	if not click("法术") or not click(s) or ui.stage.get_node("BattleHUD").chosen!=k:return false
	ui.stage.target_picked.emit(target)
	return true
func capture_view():
	for n in ui.body.find_children("*","Control",true,false):
		if n.has_signal("taming_requested"):return n
	return null
func twin_trial():
	var b=FileAccess.get_file_as_bytes(SLOT);var before=ui.profile.duplicate(true)
	if not ck(click("资源台") and click("自选演武 · 无奖励") and click("借宠试神技") and ui.screen=="battle","actual resource menu → original species trial, independent of owned team"):return
	var sim=ui.sim
	if not ck(sim.battle_id=="" and sim.units.pet1.source_type=="200110" and sim.units.pet2.source_type=="211300" and ui.stage.actors.pet2.unit_id=="monster_443" and ui.stage.loaded.pet1 and ui.stage.loaded.pet2,"matching native models, never saved to actual roster"):return
	if not ck(await until_pet("pet1"),"first guest can act"):return
	var m=sim.units.pet1.mp;var hp0=[sim.units.enemy1.hp,sim.units.enemy2.hp]
	if not ck(launch_skill("6101374","化骨伤筋　·　500 法力","enemy2"),"board fire daoist selects real 500-MP spell and clicks enemy2"):return
	ck(sim.units.pet1.mp==m-500 and sim.units.enemy1.hg_turns==2 and sim.units.enemy2.hg_turns==2 and hp0==[sim.units.enemy1.hp,sim.units.enemy2.hp],"curse spends 500, no direct damage, both enemy statuses active")
	if not ck(await until_pet("pet2"),"next genuine monkey turn"):return
	var m2=sim.units.pet2.mp;var hp=int(sim.units.enemy2.hp)
	if not ck(launch_skill("6101342","力斩千钧　·　900 法力","enemy2"),"true monkey chooses 900-MP strike by real HUD"):return
	ck(sim.units.pet2.mp==m2-900 and sim.units.enemy2.hp<hp and sim.units.enemy1.hp==hp0[0],"one real hit on explicitly chosen enemy, unselected target unchanged")
	evidence.guest={"fire_mp":m-500,"monkey_mp":m2-900,"hit":hp-int(sim.units.enemy2.hp)}
	# Deterministic turn-logic probes isolated from the UI session; repeat the same original loaner match, never a real account write.
	var probe=preload("res://game/pet_art_trial.gd").make(ui.sparring_catalog,ui.book,before,["300800","412600"],23)
	if not ck(probe.ok,"independent original loaners for mechanical A/B"):return
	var z=probe.sim;z._v.crit_chance=0.;z._v.damage_variation=0.;var who="pet2";var who_t="enemy2";var v=z.units[who_t];var attacker=z.units[who]
	var normal=z._damage(attacker,v,1.);var dmg=roundi(1.4*normal);v.hg_turns=2;var me_hp=v.hp;var start_mp=attacker.mp
	z.actor=who;z.pos=z.order.find(who)
	var seeded=RandomNumberGenerator.new();var seed_=0
	# _damage consumes one crit roll + one damage variation roll even if chance is 0.
	for n in 300:
		seeded.seed=n;seeded.randf();seeded.randf_range(1.,1.)
		if seeded.randi_range(1,100)<=20:seed_=n;break
	z.rng.seed=seed_
	var result=z.act("6101342",who_t);var st=result.events.filter(func(a):return a.kind=="stun")
	if not ck(result.ok and st.size()==1 and st[0].amount==2 and st[0].chance_pct==40 and int(me_hp-v.hp)==roundi(dmg*1.1) and attacker.mp==start_mp-900,"measured 140% ordinary physical hit then 110% incoming, source 40% against verified monster; +stun"):return
	var skips=0
	for step in 60:
		if z.result!="" or (skips>=2 and int(v.hg_turns)==0 and z.actor==who_t):break
		if z.actor==who_t:break
		var rr=z.act("defend",z.actor);if not ck(rr.ok,"valid intervening guarded turn"):return
		for ev in rr.events:
			if ev.kind=="skip" and ev.skill=="6101342" and ev.actor==who_t:skips+=1
	ck(skips==2 and z.actor==who_t and v.pet_stun==0 and v.hg_turns==0,"exactly two skipped recipient turns, both curse and stun expire, enemy can act on its third slot")
	z.actor=who;z.pos=z.order.find(who);attacker.mp=899;var ss=z.snapshot();ck(not z.act("6101342",who_t).ok and ss==z.snapshot(),"not enough mana, no cost/turn/RNG movement")
	var inert=preload("res://game/pet_arts.gd").new();ck(not inert.load_local("").ok and inert.rows.is_empty(),"no material: no skill grants")
	var invalid_pet=before.pets.pet1.duplicate(true);invalid_pet.type_id="841100";invalid_pet.avatar="monster_101"
	invalid_pet[Art.KEY]={"schema":"kx.pet-art/local1","skill_id":"6101374","type_id":"841100","level":1}
	ck(ui.book.pet_arts.pet_row(invalid_pet).is_empty(),"same-look alternate species cannot inherit skill")
	ck(click("返回资源台") and ui.screen=="home" and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==b,"trial abort does not mutate any save, acquired record, coin, or ordinary XP")
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-pet-art-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated home"):done();return
	if not ck(await start_host() and ui.book.pet_arts.rows.size()==2,"runtime local 5670 source verification read both independently"):done();return
	if not ck(click("进入斗法") and not "6101374" in ui.sim.units.pet1.skills and await win() and click("返回地图"),"real no-skill default → win / earn 72 ordinary silver"):done();return
	if not ck(click("捕兽与出征"),"owned formation page"):done();return
	var cp=capture_view()
	if not ck(cp!=null and cp.picked_pet=="pet1" and click("研习本宠神技") and cp.art_confirm.visible and cp.art_confirm.dialog_text.contains("不赋予飞升"),"selected individual, explicit local school and price dialog"):done();return
	cp.art_confirm.get_cancel_button().pressed.emit();await process_frame
	ck(ui.profile.gold==72 and not ui.profile.pets.pet1.has(Art.KEY),"cancel does not charge")
	if not ck(click("研习本宠神技"),"new quote after cancel"):done();return
	var original_quote=cp.art_quote.duplicate(true);var gold0=ui.profile.gold
	ck(not ui.book.pet_arts.learn(ui.profile,original_quote,func(_p):return {"ok":false}).ok and ui.profile.gold==gold0 and not ui.profile.pets.pet1.has(Art.KEY),"simulated write failure cannot grant or charge")
	cp.art_confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(disk().profile.gold==36 and disk().profile.pets.pet1[Art.KEY].skill_id=="6101374" and not click("研习本宠神技") and not ui.book.pet_arts.learn(ui.profile,original_quote,func(_p):return {"ok":true}).ok,"exactly one 36-silver lesson on this pet only; second confirm rejected"):done();return
	if not ck(click("返回探索") and await reload_host() and ui.profile.gold==36 and click("进入斗法") and await until_pet("pet1"),"actual cold restart, ordinary encounter, real deployed fire daoist gets turn"):done();return
	var mp0=int(ui.sim.units.pet1.mp)
	if not ck(launch_skill("6101374","化骨伤筋　·　500 法力","enemy1") and ui.sim.units.pet1.mp==mp0-500 and int(ui.sim.units.enemy2.hg_turns)>0,"owned learned skill works in ordinary play, not just a menu or stat card"):done();return
	if not ck(click("返回地图") and ui.profile.gold==36,"unwon ordinary battle paid nothing"):done();return
	await twin_trial();done()
