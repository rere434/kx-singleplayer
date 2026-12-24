extends SceneTree
## Same actual prior crystal+egg profile; old two already-hatched reward
## species independently cold-read as legacy guard. Full original pet menu
## actual entry to stone synthesis; no purchase or ascension here.
const S=preload("res://game/pet_expedition.gd")
const E=preload("res://game/egg_package.gd")
const L=preload("res://game/pet_stone_ledger.gd")
const Disk=preload("res://app/persistence.gd")
var ui
var passed=0;var failed=[]
var slot=Disk.slot_path(1)
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:failed.append(t)
	print("STONE_HOST ",t," ",v);return v
func done():
	if is_instance_valid(ui):ui.free()
	print("STONE_HOST_DONE ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
func run():
	var source="";var legacy=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--legacy="):legacy=a.trim_prefix("--legacy=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-stone-proof-") and FileAccess.file_exists(slot),"actual isolated mixed cold slot"):done();return
	var prev=Disk.unpack_slot(JSON.parse_string(FileAccess.get_file_as_string(legacy))).profile
	var model=S.new()
	if not ck(model.prepare(source) and not model.ledger(prev).is_empty() and not prev.has(L.KEY),"legacy actual no-stone-history reward account still valid"):done();return
	var egg=E.source(source,model.camp.births,true)
	var receipt=egg.secret_supply(prev,prev[E.KEY].receipts)
	ck(egg.secret_bindings.size()==10 and not egg.ledger(prev).is_empty() and receipt.count==2 and receipt.started==2 and prev.pets["hatched_31"].type_id=="100200" and prev.pets["hatched_32"].type_id=="100300","all ten actual source routes and earlier real crocodile/Bubu distinct hatched UID histories unchanged")
	root.size=Vector2i(1280,760);ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+180000
	while (ui.scanning!=null or not ui.scan_result.get("ok",false) or ui.screen!="world") and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.screen=="world" and ui.scan_result.get("ok",false),"real same previous role resumes full game"):done();return
	await process_frame;await process_frame
	ui.pet_page();await process_frame
	var revision=FileAccess.get_sha256(slot)
	var entry=ui.body.find_child("PetParadiseEntry",true,false)
	if not ck(entry!=null and not entry.disabled,"real pet menu paradise button"):done();return
	entry.pressed.emit();await process_frame
	var hub=ui.body.find_child("PetParadisePage",true,false)
	if not ck(hub!=null and hub.is_visible_in_tree(),"real full main paradise visible"):done();return
	hub.buttons["3"].pressed.emit();await process_frame
	if not ck(not hub.enter_button.disabled,"real previous paid stone facility available"):done();return
	hub.enter_button.pressed.emit();await process_frame
	var page=ui.body.find_child("PetStonePage",true,false)
	if not ck(ui.screen=="pet_stone" and page!=null and page.is_visible_in_tree() and page.board.find_child("StoneGrade0",true,false)!=null and page.board.find_child("StoneMerge",true,false)!=null,"actual player click opens original synthesis controls, same stone inventory"):done();return
	var b
	for control in page.board.find_children("*","Button",true,false):
		if control.text=="幻兽飞升原条件":b=control;break
	if not ck(b!=null,"actual switch ascent preview"):done();return
	b.pressed.emit();await process_frame
	ck(page.board.find_child("PetAscentLocked",true,false).disabled and page.pet_id=="starter" and FileAccess.get_sha256(slot)==revision and not page.logic.pet_preview(ui.profile,"starter").gate,"original90-star gate actual visible locked; no write or ascend")
	done()
