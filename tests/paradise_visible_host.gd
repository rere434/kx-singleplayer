extends SceneTree
## Full actual player menu/buttons; measurements stop after the requested
## control is visible. No spending or changing source. Godot4.6 headless.
const Disk=preload("res://app/persistence.gd")
var ui
var failed=[]
var passes=0
var slot=Disk.slot_path(1)
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:passes+=1
	else:failed.append(s)
	print("VISIBLE_CHECK ",s," ",v);return v
func elapsed(t:int)->float:return (Time.get_ticks_usec()-t)/1000.0
func done():
	if is_instance_valid(ui):ui.free()
	print("VISIBLE_DONE ",JSON.stringify({"passed":passes,"failed":failed}));quit(0 if failed.is_empty() else 1)
func button(root_:Node,caption:String):
	for b in root_.find_children("*","Button",true,false):
		if b.text==caption:return b
	return null
func run():
	var legacy=false
	for a in OS.get_cmdline_user_args():
		if a=="--legacy":legacy=true
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-paradise-perf-") and FileAccess.file_exists(slot),"isolated genuine old playable profile"):done();return
	root.size=Vector2i(1280,760)
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var timeout=Time.get_ticks_msec()+180000
	while (ui.scanning!=null or not ui.scan_result.get("ok",false) or ui.screen!="world") and Time.get_ticks_msec()<timeout:await process_frame
	if not ck(ui.screen=="world" and ui.scan_result.get("ok",false),"actual full main prior role in game world"):done();return
	await process_frame;await process_frame
	ui.pet_page();await process_frame
	if not ck(ui.screen=="pets","actual existing full character pet menu"):done();return
	var original_sha=FileAccess.get_sha256(slot);var entry=ui.body.find_child("PetParadiseEntry",true,false)
	if not ck(entry!=null and not entry.disabled and entry.is_visible_in_tree(),"actual original pet menu facility entry exists"):done();return
	var t=Time.get_ticks_usec();entry.pressed.emit();await process_frame
	var hub=ui.body.find_child("PetParadisePage",true,false)
	if not ck(ui.screen=="pet_paradise" and hub!=null and hub.is_visible_in_tree(),"actual entry click shows full paradise"):done();return
	print("VISIBLE_HUB_ENTRY ",JSON.stringify({"legacy":legacy,"click_ms":elapsed(t)}))
	for run in range(2):
		t=Time.get_ticks_usec();hub.buttons["7"].pressed.emit();await process_frame
		var selected_ms=elapsed(t)
		if not ck(not hub.enter_button.disabled,"actual already built original secret entrance "+str(run)):done();return
		t=Time.get_ticks_usec();hub.enter_button.pressed.emit();await process_frame
		var page=ui.body.find_child("PetExpeditionPage",true,false)
		var entry_ms=elapsed(t)
		if not ck(ui.screen=="pet_expedition" and page!=null and page.is_visible_in_tree(),"actual facility click opens visible expedition "+str(run)):done();return
		var r=button(page,"奖励仓 / 乐园币")
		t=Time.get_ticks_usec();r.pressed.emit();await process_frame
		var reward_ms=elapsed(t)
		var controls=page.wrap.find_children("SecretOpen*","Button",true,false)
		ck(controls.size()==3 and controls.all(func(x):return not x.disabled),"actual full main reward tab shows three original available packs "+str(run))
		var item=page.wrap.find_child("SecretOpenCroc",true,false)
		t=Time.get_ticks_usec();item.pressed.emit();await process_frame
		var quote_ms=elapsed(t)
		ck(page.confirm.visible and page.pending.get("q",{}).get("parcel")=="2014870" and page.pending.get("op")=="egg","actual original reward click opens correct fresh nested confirmation, not committed "+str(run))
		page.confirm.get_cancel_button().pressed.emit();page.confirm.hide();await process_frame
		ck(FileAccess.get_sha256(slot)==original_sha,"actual cancel and navigation do not write exact old slot "+str(run))
		print("VISIBLE_ACTUAL_CLICKS ",JSON.stringify({"legacy":legacy,"run":run,"select_building_ms":selected_ms,"enter_page_ms":entry_ms,"reward_tab_ms":reward_ms,"quote_modal_ms":quote_ms}))
		button(page,"×").pressed.emit();await process_frame
		hub=ui.body.find_child("PetParadisePage",true,false)
		if not ck(ui.screen=="pet_paradise" and hub!=null and hub.is_visible_in_tree(),"actual back navigation to paradise "+str(run)):done();return
	done()
