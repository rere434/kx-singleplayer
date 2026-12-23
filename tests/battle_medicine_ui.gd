extends SceneTree
const SLOT="user://slot-01.json"
const K="singleplayer_medicine"
var app
var checks=0
var fails=[]
var evidence={}
func ck(v:bool,what:String)->bool:
	checks+=1
	if not v:fails.append(what);printerr("MED_UI_FAIL ",what)
	return v
func finish():
	if is_instance_valid(app):app.free()
	print("MEDICINE_UI ",JSON.stringify({"checks":checks,"fails":fails,"receipts":evidence}));quit(0 if fails.is_empty() else 1)
func _initialize():call_deferred("go")
func disk():
	if not FileAccess.file_exists(SLOT):return {}
	return JSON.parse_string(FileAccess.get_file_as_string(SLOT))
func host()->bool:
	app=load("res://app/main.tscn").instantiate();root.add_child(app);var timeout=Time.get_ticks_msec()+45000
	while app.scan_result.is_empty() and Time.get_ticks_msec()<timeout:await process_frame
	if app.block_save or not app.scan_result.get("ok",false):return false
	for b in app.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;return app.screen=="world"
	return false
func choose(hud,med,id:String)->bool:
	hud.open_mode("assist")
	var btn=hud.find_child("MedicineCommand",true,false)
	if btn==null or btn.disabled:return false
	btn.pressed.emit()
	for i in med.rows.item_count:
		if med.rows.get_item_metadata(i)==id:med.rows.select(i);med.rows.item_selected.emit(i);return med.window.visible
	return false
func go():
	var h=OS.get_environment("KX_MEDICINE_UI_HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-medicine-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated never existing profile"):finish();return
	if not ck(await host(),"main.tscn home → actual exploration"):finish();return
	app.enter_battle();var hud=app.stage.get_node("BattleHUD");var med=hud.get_node("BattleMedicine")
	if not ck(med.authorized() and choose(hud,med,"1100000") and med.window.visible,"ordinary battle assist → real four medicines"):finish();return
	ck(med.kit_btn.disabled and med.use_btn.disabled and med.rows.item_count==4 and not app.profile.has(K),"cannot receive or spend before win")
	med.window.hide();var count=0
	while app.sim.result=="" and count<700:
		var res=app.sim.auto_step()
		if not res.ok:break
		app.handle_turn(res);count+=1
	if not ck(app.sim.result=="win" and app.profile.wins==1 and app.profile.claimed.size()==1 and med.post.visible,"actual ordinary victory / settlement and visible kit"):finish();return
	med.post.pressed.emit()
	if not ck(med.window.visible and not med.kit_btn.disabled and med.use_btn.disabled,"postbattle inventory, cannot consume"):finish();return
	var raw=FileAccess.get_file_as_string(SLOT);var before=app.profile.duplicate(true)
	med.write_override=func(_p):return {"ok":false}
	med.kit_btn.pressed.emit();ck(FileAccess.get_file_as_string(SLOT)==raw and not app.profile.has(K) and app.profile==before,"failed disk cannot award kit")
	med.write_override=Callable();med.kit_btn.pressed.emit()
	var receipt=disk();var granted=receipt.profile.inventory.duplicate(true)
	ck(app.slot_revision==FileAccess.get_sha256(SLOT),"ordinary first-win medicine uses same revision guard")
	for id in ["1100000","1100001","1100006","1100007"]:ck(int(granted.get(id,0))==1 and int(app.profile.inventory.get(id,0))==1,"durable awarded real item "+id)
	ck(med.kit_btn.disabled and receipt.profile[K].kit and not med.post.visible,"only claimed once, durable flag")
	med.claim();ck(disk()==receipt,"repeated API cannot double grant")
	med.window.hide();app.exit_battle();app.enter_battle()
	hud=app.stage.get_node("BattleHUD");med=hud.get_node("BattleMedicine")
	# Make the first hero cast one real MP-costing move, then advance with actual legal turns until next injured/depleted human.
	var which="";var who="";var pre=0;var n=0;var spent=false
	while n<60 and app.sim.result=="":
		var actor=str(app.sim.actor);var u=app.sim.units[actor]
		if actor in ["hero1","hero2"]:
			if int(u.mp)<int(u.max_mp):which="1100006";who=actor;pre=int(u.mp);break
			if not spent:
				var taken=false
				for act in app.sim.actions():
					var targets=app.sim.targets(act.id)
					if act.enabled and act.cost>0 and not targets.is_empty():
						app.handle_turn(app.sim.act(act.id,targets[0]));spent=true;taken=true;break
				if taken:n+=1;continue
		app.handle_turn(app.sim.auto_step());n+=1
	if not ck(which=="1100006" and who!="" and spent,"a human used MP in a genuine turn before medicine"):finish();return
	hud.execution_until=0;hud._process(0.001)
	if not ck(choose(hud,med,which) and not med.use_btn.disabled,"assist → supplied MP medicine → legal preview"):finish();return
	var tok=med.key;raw=FileAccess.get_file_as_string(SLOT);before=app.profile.duplicate(true);var combat_before=app.sim.snapshot();var expected=int(app.sim.units[who].max_mp)
	med.write_override=func(_p):return {"ok":false};med.use_btn.pressed.emit()
	ck(med.window.visible and FileAccess.get_file_as_string(SLOT)==raw and app.profile==before and app.sim.snapshot()==combat_before,"save failure on real combat does not spend / heal / advance")
	med.write_override=Callable();med.use_btn.pressed.emit()
	ck(not med.window.visible and not app.profile.inventory.has(which) and int(app.sim.units[who].mp)==expected and disk().profile[K].last_turn==tok,"real actor MP filled, item consumed, receipt written")
	ck(app.sim.snapshot().actor!=who and not disk().profile.inventory.has(which) and int(disk().profile.inventory["1100000"])==1,"single turn, other meds retained")
	ck(app.slot_revision==FileAccess.get_sha256(SLOT),"combat medicine advances revision for later ordinary writes")
	before=app.profile.duplicate(true);combat_before=app.sim.snapshot();med.use();ck(before==app.profile and combat_before==app.sim.snapshot(),"double-click after turn is harmless")
	app.exit_battle();app.free();app=null;await process_frame
	if not ck(await host(),"restart main, open same stored character"):finish();return
	ck(app.profile[K].kit and app.profile[K].last_turn==tok and not app.profile.inventory.has(which) and int(app.profile.inventory["1100007"])==1,"restore exact counts and spent receipt")
	app.home();app.sparring_page()
	var ids=app.sparring_catalog.rows.keys() if app.sparring_catalog!=null else []
	if not ck(ids.size()>=2,"real enemy options for no-reward practice"):finish();return
	raw=FileAccess.get_file_as_string(SLOT);before=app.profile.duplicate(true);app.sparring_start(ids.slice(0,2))
	if not ck(app.screen=="battle" and not app.sparring_backup.is_empty(),"opened actual no-reward sparring"):finish();return
	hud=app.stage.get_node("BattleHUD");med=hud.get_node("BattleMedicine");hud.open_mode("assist")
	ck(not med.authorized() and hud.find_child("MedicineCommand",true,false)==null and not med.post.visible,"no medicine button in no-reward scene")
	med.open();med.claim();med.use();ck(not med.window.visible and FileAccess.get_file_as_string(SLOT)==raw and before==app.profile,"no-reward scene cannot access/award/spend stock by API")
	app.exit_battle();app.start_training();app.enter_battle()
	hud=app.stage.get_node("BattleHUD");med=hud.get_node("BattleMedicine");hud.open_mode("assist")
	ck(app.training and not med.authorized() and hud.find_child("MedicineCommand",true,false)==null and FileAccess.get_file_as_string(SLOT)==raw,"actual no-original practice cannot use original inventory")
	evidence={"first_win_actions":count,"mana_actor":who,"mp_before":pre,"mp_after":expected,"second_fight_actions_before_item":n,"original_allowance":1500,"no_practice_save":true}
	finish()
