extends "res://tests/captured_individuals.gd"
const Relief=preload("res://game/pet_relief.gd")
func wait_for_owner()->bool:
	var until=Time.get_ticks_msec()+60000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		await process_frame
		var hud=ui.stage.get_node("BattleHUD")
		if ui.sim.actor=="hero1" and not hud.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud.cast_lock:click("防御")
	return false
func owner_swap(k:String)->bool:
	var hud=ui.stage.get_node("BattleHUD");var pick=hud.get_node_or_null("PetReliefPicker")
	if pick==null or not pick.available():return false
	if not hud.has_method("open_relief") or not click("辅助") or not click("召唤"):return false
	if not pick.visible or not k in pick.keys:return false
	pick.choice.select(pick.keys.find(k));pick.get_ok_button().pressed.emit()
	await process_frame;return ui.sim.units.pet1.source_pet_id==k
func finish():
	if is_instance_valid(ui):ui.free()
	print("PET_RELIEF_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"sample":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-relief-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh home"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and click("捕兽与出征"),"name new normal character and open roster"):finish();return
	var cp=view(ui.body,"taming_requested");cp.select_tab(2)
	if not ck(pick_pet(cp,"pet2") and click("登记为候补副将") and disk().profile.pets.pet2[Relief.KEY]==1 and not disk().profile.pets.pet2.deployed,"first tree deputy recorded as reserve, not permanently deployed"):finish();return
	if not ck(pick_pet(cp,"feed1") and click("登记为候补副将") and disk().profile.pets.feed1[Relief.KEY]==2,"second fire deputy is separate identified specimen"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold restart and enter normal rewarded combat"):finish();return
	var sim=ui.sim;var rot=sim.relief
	if not ck(rot!=null and rot.keys==["pet2","feed1"] and sim.units.pet1.source_pet_id=="starter" and sim.units.pet2.source_pet_id=="pet1","two available deputy bodies; original starter and companion still untouched"):finish();return
	if not ck(await wait_for_owner(),"owner's first actual manual command"):finish();return
	var first=sim.units.pet1.duplicate(true);var old_mem=FileAccess.get_file_as_bytes(SLOT);var q=rot.ticket(sim);var round_no=sim.round_no;var ab=sim.actor
	var picker=ui.stage.get_node("BattleHUD/PetReliefPicker");var alt=InputEventKey.new();alt.keycode=KEY_C;alt.pressed=true;alt.alt_pressed=true
	ui.stage.get_node("BattleHUD")._unhandled_key_input(alt)
	if not ck(picker.visible,"actual ALT+C binding opens popup"):finish();return
	picker.get_cancel_button().pressed.emit();await process_frame
	ck(sim.actor==ab and sim.round_no==round_no and sim.units.pet1==first and old_mem==FileAccess.get_file_as_bytes(SLOT),"cancelled preview spends no turn/HP/MP/write")
	if not ck(await owner_swap("pet2"),"manual summon at owner's action through visible confirmation"):finish();return
	ck(sim.units.pet1.source_appearance=="monster_146" and sim.units.pet1.source_type=="311700" and sim.units.pet1.name=="BOSS树妖" and sim.units.pet1.skills!=first.skills and sim.units.pet2.source_pet_id=="pet1","genuine tree stats, skills and skin, stable other pet")
	ck(not rot.manual(sim,"feed1",q).ok and not sim.actor=="pet1" and old_mem==FileAccess.get_file_as_bytes(SLOT),"stale confirm rejected; incoming pet gets no instant extra move, no write")
	if sim.actor=="hero1":
		if not ck(not rot.ready(sim),"free deputy summon still limited to one per owner round"):finish();return
		ui.handle_turn(sim.act("defend","hero1"))
	if not ck(await wait_for_owner(),"next owner command"):finish();return
	ck(ui.stage.actors.pet1.unit_id=="monster_146" and ui.stage.loaded.pet1 and ui.stage.actor_sources.pet1=="monster_146","verified original tree mesh actually replaced previous projected avatar")
	var tree=sim.units.pet1.duplicate(true);var prev_r=sim.round_no
	if not ck(await owner_swap("starter"),"recall original named starter via same visible form"):finish();return
	ck(sim.units.pet1.hp==first.hp and sim.units.pet1.mp==first.mp and sim.units.pet1.get("bleed",0)==first.bleed and rot.bank.pet2.hp==tree.hp and rot.bank.pet2.mp==tree.mp,"return restores exact individual values, not a newly spawned heal")
	ck(rot.entered==["starter","pet2"] and sim.snapshot().relief_participants==rot.entered,"participation unique by individual, not number of swaps")
	var example={"original":first.name,"new":tree.name,"round1":round_no,"round2":prev_r,"hp_before":first.hp,"hp_return":sim.units.pet1.hp}
	if not ck(click("自动 / 手动"),"normal battle resumed via real auto control"):finish();return
	for i in 350:
		if sim.result!="":break
		ui.auto_t.timeout.emit();await process_frame
	if not ck(sim.result=="win" and int(ui.profile.wins)==1 and int(disk().profile.gold)==72 and not ui.profile.pets.pet2.deployed,"ordinary win once, saved 72 silver; permanent formation untouched"):finish();return
	var delta=int(ui.profile.pets.pet2.xp)+int(ui.profile.pets.starter.xp)
	ck(delta==int(ui.book.values.pet_xp) and int(ui.profile.pets.feed1.xp)==0,"one capped shared pet1 XP pool, unused reserve gets nothing")
	ui.refresh_battle();ck(int(ui.profile.wins)==1 and int(ui.profile.gold)==72,"repeat end refresh not double reward")
	# Deterministic control probes, separate from preceding unguided normal battle.
	if not ck(click("返回地图") and click("进入斗法"),"second fresh ordinary fight"):finish();return
	sim=ui.sim;rot=sim.relief
	# Runtime stress: damage, spend mana, apply a timed condition; no regeneration or cleansing on a round trip.
	var homehp=sim.units.pet1.hp;sim.units.pet1.hp-=99;sim.units.pet1.mp-=72;sim.units.pet1.sleep=2
	var aff=sim.units.pet1.duplicate(true);sim.actor="hero1";sim.pos=sim.order.find("hero1")
	var away=rot.manual(sim,"pet2",rot.ticket(sim));sim.actor="hero1";sim.pos=sim.order.find("hero1");sim.round_no+=1
	var back=rot.manual(sim,"starter",rot.ticket(sim));ck(away.ok and back.ok and sim.units.pet1.hp==aff.hp and sim.units.pet1.mp==aff.mp and sim.units.pet1.sleep==aff.sleep,"hurt, mana spent, status duration all preserved after a controlled swap out and back")
	sim.units.pet1.hp=1;var foe=sim.units.enemy1;foe.atk=500
	sim.actor="enemy1";sim.pos=sim.order.find("enemy1")
	var ko=sim.act("attack","pet1")
	ck(ko.ok and sim.units.pet1.source_pet_id=="pet2" and rot.bank.starter.hp==0 and not rot.options(sim).any(func(o):return o.key=="starter") and ko.events.any(func(e):return e.kind=="pet_swap" and e.reason=="defeat"),"lethal first main hit triggers first deputy; dead pet cannot be summoned and never revives")
	sim.units.pet1.hp=1;sim.actor="enemy1";sim.pos=sim.order.find("enemy1");var ko2=sim.act("attack","pet1")
	ck(ko2.ok and sim.units.pet1.source_pet_id=="feed1" and rot.bank.pet2.hp==0,"then second deputy not a restored dead one")
	ck(click("返回地图") and int(ui.profile.gold)==72 and int(ui.profile.wins)==1,"second battle quit yields no award")
	var on_disk=FileAccess.get_file_as_bytes(SLOT);var permanent=ui.profile.duplicate(true)
	if not ck(click("资源台") and click("自选演武 · 无奖励") and click("开始演武"),"enter actual nonreward sparring from same account"):finish();return
	ck(ui.sim.relief==null and ui.stage.get_node("BattleHUD").get_node_or_null("PetReliefPicker")==null and not ui.stage.get_node("BattleHUD").relief_available(),"sparring has no real roster intervention, cannot summon owned pets")
	if not ck(click("返回资源台") and permanent==ui.profile and FileAccess.get_file_as_bytes(SLOT)==on_disk,"no money or roster writes after exiting separate sparring"):finish();return
	var malformed=ui.profile.duplicate(true);malformed.pets.feed1[Relief.KEY]=1
	ck(not Relief.register(ui.profile,"feed1",func(_p):return {"ok":false}).ok and ui.profile.pets.feed1[Relief.KEY]==2,"failed saving reserve change leaves registration intact")
	ck(Relief.ranked(malformed).is_empty() and not Relief.register(malformed,"feed1",func(_x):return {"ok":true}).ok,"duplicate deputy ranks refused")
	var pseudo={"level":15};ck(not Relief.eligible(pseudo,{"level":26,"loyalty":90}) and not Relief.eligible(pseudo,{"level":25,"loyalty":59}) and Relief.eligible(pseudo,{"level":25,"loyalty":60}),"original +10 and loyalty 60 inclusive boundaries")
	ck(Relief.experience(ui.profile,["starter","starter","pet2"],40).is_empty(),"malformed list cannot duplicate XP")
	var handle=FileAccess.open(Relief.OVERRIDE,FileAccess.WRITE);handle.store_string('{"manual":0}');handle.close();ck(Relief.policy_data().is_empty(),"invalid local switch blocks system")
	handle=FileAccess.open(Relief.OVERRIDE,FileAccess.WRITE);handle.store_string('{"consume_owner_turn":false,"auto_on_ko":false}');handle.close()
	var cfg=Relief.policy_data();ck(not cfg.is_empty() and cfg.manual and not cfg.auto_on_ko and not cfg.consume_owner_turn,"local switches independently validated; no change to source eligibility")
	measures=example;measures.gold=ui.profile.gold;measures.reward_xp=delta;measures.order=rot.entered;measures.first_ko_hp=homehp;finish()
