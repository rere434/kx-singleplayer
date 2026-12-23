extends "res://tests/journey_ui.gd"
# Playback through ordinary Godot buttons and real battle data. Isolated player folder required.
func pet_id_to_item(picker:ItemList,id:String)->bool:
	for i in picker.item_count:
		if str(picker.get_item_metadata(i))==id:
			picker.select(i);picker.item_selected.emit(i);return true
	return false
func cap_control(n:Node):
	if n.has_signal("profile_changed") and n.has_method("open_cage"):return n
	for child in n.get_children():
		var o=cap_control(child)
		if o!=null:return o
	return null
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("FIELD_UI_TEST ",JSON.stringify({"passed":passed,"failed":failures,"receipt":stations}))
	quit(0 if failures.is_empty() else 1)
func press_release(pg)->bool:
	if not pg.btn_open.is_visible_in_tree() or pg.btn_open.disabled:return false
	pg.btn_open.pressed.emit();return true
func run()->void:
	root.size=Vector2i(1280,800)
	var isolation=OS.get_environment("KX_FIELD_UI_HOME").simplify_path()
	var safe:bool=isolation.is_absolute_path() and isolation.get_file().begins_with("kx-field-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(isolation+"/") and OS.get_environment("HOME").simplify_path()==isolation
	if not ck(safe and not FileAccess.file_exists(SLOT) and not FileAccess.file_exists("user://connection.json"),"refuse existing/nonisolated save"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path() and DirAccess.dir_exists_absolute(external),"explicit external root"):finish();return
	if not ck(await start_host(),"entered genuine map UI"):finish();return
	if not ck(click("捕兽与出征") and ui.screen=="capture","world to capture panel"):finish();return
	var pg=cap_control(ui.body);if not ck(pg!=null and pg.attached and not pg.model_evidence.is_empty(),"real local capture model loaded"):finish();return
	if not ck(click("捕兽演练") and click("开始演练") and click("安抚目标") and click("安抚目标"),"weaken twice"):finish();return
	# Exercise the actual UI RNG; no forged profile, seed or victory.
	for _i in 30:
		if pg.system.training_state().get("result","")=="caught":break
		if not click("尝试捕捉"):break
	if not ck(pg.system.training_state().get("result","")=="caught" and pg.cage_rows.size()==1,"captured through real button"):finish();return
	var id:String=pg.cage_rows[0].id
	ck(disk().profile.capture.cages.has(id) and not disk().profile.pets.has(id),"capture saves cage only")
	if not ck(click("查看刚捕获的牢笼  →") and press_release(pg) and not disk().profile.capture.cages.has(id),"cage used and persisted"):finish();return
	ck(disk().profile.pets.has(id) and not disk().profile.pets[id].deployed,"released pet is reserve")
	if not ck(click("查看储备 / 出征  →") and pet_id_to_item(pg.pet_picker,"pet1"),"select predeployed high-level pet1"):finish();return
	pg.btn_recall.pressed.emit()
	ck(pg.confirm_recall=="pet1" and disk().profile.pets.pet1.deployed,"one recall click only warns for underlevel owner")
	if not ck(pet_id_to_item(pg.pet_picker,"pet2"),"switch away cancels unsafe recall"):finish();return
	pg.btn_recall.pressed.emit()
	ck(disk().profile.pets.pet1.deployed and not disk().profile.pets.pet2.deployed,"safe recall persisted; underlevel pet unchanged")
	if not ck(pet_id_to_item(pg.pet_picker,id) and not pg.btn_deploy.disabled,"captured pet can deploy"):finish();return
	pg.btn_deploy.pressed.emit()
	ck(disk().profile.pets[id].deployed and disk().profile.pets[id].field_slot=="pet2","set second real fight slot")
	if not ck(click("返回探索") and await reload_host(),"restored recruited lineup after process reconstruction"):finish();return
	if not ck(click("进入斗法") and ui.screen=="battle","enter battle"):finish();return
	var actor:Dictionary=ui.sim.units.get("pet2",{})
	ck(actor.get("source_pet_id")==id and actor.get("source_appearance")=="monster_101" and int(actor.get("max_hp",0))==int(ui.profile.pets[id].attrs.hp),"actual captured pet data instead of formerly seated tree")
	ck(ui.stage.loaded.get("pet2",false) and ui.stage.actors.pet2.info().get("id","")=="monster_101","renderer loaded actual pet avatar")
	if not ck(click("自动 / 手动"),"real auto battle"):finish();return
	var steps=0
	while ui.sim.result=="" and steps<180:
		ui.auto_t.timeout.emit();steps+=1;await process_frame
	ck(ui.sim.result=="win" and disk().profile.wins>=1,"new party won and saved reward")
	ck(click("返回地图") and ui.screen=="world","back to same map")
	stations.append({"captured_type":"200110","actual_model":actor.get("source_appearance"),"second_slot_hp":actor.get("max_hp"),"combat_steps":steps})
	finish()
