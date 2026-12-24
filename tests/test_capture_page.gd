extends SceneTree
## UI integration test; in-memory profile only. Pass owner's asset root to require a real C3 model.
const UI=preload("res://app/capture_page.gd")
const Core=preload("res://game/capture_system.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var warnings=[]
var checks=0
var dirty=0
var backs=0
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	checks+=1
	if not v:warnings.append(label);printerr("CAPTURE_UI_FAIL ",label)
func press(b)->bool:
	if b.disabled or not b.is_visible_in_tree():return false
	b.pressed.emit();return true
func choose(l:ItemList,id:String)->bool:
	for i in l.item_count:
		if l.get_item_metadata(i)==id:l.select(i);l.item_selected.emit(i);return true
	return false
func seed_for(success:bool,threshold:int)->int:
	var r=RandomNumberGenerator.new()
	for n in 400:
		r.seed=n
		if (r.randi_range(0,9999)<threshold)==success:return n
	return -1
func run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	var p=Growth.new().setup(b).new_profile()
	var u=UI.new();root.size=Vector2i(1100,700);root.add_child(u);u.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logic=Core.new();u.profile_changed.connect(func():dirty+=1);u.back_requested.connect(func():backs+=1)
	var ready_=u.setup(p,src,logic)
	ck(ready_.ok and dirty==0 and not p.has("capture") and u.tab_idx==2,"first attach is read-only; no empty legacy cage save")
	await process_frame;await process_frame
	ck(u.panels[2].visible and u.seat_buttons[0].get_meta("pet_id")=="pet1" and u.seat_buttons[1].get_meta("pet_id")=="pet2","opens with two actual field seats, not five fictional groups")
	ck(press(u.seat_buttons[1]) and u.picked_pet=="pet2","click visible deputy portrait selects tree")
	ck(press(u.tabs[0]) and u.tab_idx==0,"left capture navigation")
	ck(u.btn_capture.disabled and not u.btn_begin.disabled,"capture cannot start outside a turn")
	var mesh={}
	if src!="":
		mesh=u.model_evidence
		ck(u.type_looks["200110"]=="101" and u.type_looks["311700"]=="146" and u.faces["101"]=="data/eudemonface/00101.dds" and u.faces["146"]=="data/eudemonface/00146.dds","both local types map via the actual face ANI sections")
		ck(u.seat_buttons[0].icon!=null and u.seat_buttons[1].icon!=null and u.seat_buttons[0].icon!=u.seat_buttons[1].icon and u.seat_buttons[0].icon.get_width()==64,"two different real DDS party portraits")
		ck(u.control_textures[0]!=null and u.control_textures[0].get_width()>20 and u.control_faces.Frame0=="data/interface/public/usebtnnormal.dds","native cage release button traced from control ANI")
		ck(mesh.get("native",false) and mesh.id=="monster_101" and mesh.path.ends_with("/101/100.c3") and mesh.parts.size()==1 and mesh.parts[0].vertices>0,"original mesh, proper idle clip and material loaded")
		ck(u.avatar._parts[0].material.albedo_texture.get_width()>0,"original DDS used")
		var f0=u.avatar.info().frame;await create_timer(.20).timeout
		ck(u.avatar.info().frame!=f0,"real model motion advances in page")
	else:ck(not u.avatar.visible and u.model_note.text.contains("未载入"),"model missing explicit, no substitute")
	ck(press(u.btn_begin) and u.turn_caption.text.contains("1") and u.chance_label.text.contains("45%"),"begin local encounter")
	logic._rng.seed=seed_for(false,4500)
	ck(press(u.btn_capture) and u.response.code=="miss" and u.status.text.contains("挣脱") and u.cage_rows.is_empty() and dirty==0,"shown miss with no charge or cage")
	ck(press(u.btn_weaken) and u.chance_label.text.contains("65%") and u.chance_label.text.contains("已安抚 1/2"),"weakening raise")
	ck(press(u.btn_weaken) and u.btn_weaken.disabled and u.chance_label.text.contains("85%"),"weakening cap")
	logic._rng.seed=seed_for(true,8500)
	ck(press(u.btn_capture) and u.response.code=="caught" and u.cage_rows.size()==1 and dirty==1,"success creates single saved cage")
	var id=str(u.picked_cage);ck(not p.pets.has(id) and u.btn_capture.disabled and u.btn_next.visible,"caught is not owned yet")
	ck(press(u.btn_next) and u.tab_idx==1 and u.cage_stats.text.contains("火云老道"),"see selected cage identity")
	ck(u.cage_grid.get_child_count()==6 and u.cage_capacity_label.text.contains("1 / 6") and press(u.cage_grid.get_child(0).get_child(0)) and u.picked_cage==id,"actual six-cell grid chooses captured pet, empty cells disabled")
	ck(press(u.btn_open) and u.cage_rows.is_empty() and not p.pets[id].deployed and dirty==2,"selected cage moves to reserves only")
	ck(press(u.btn_roster) and u.tab_idx==2 and u.picked_pet==id and u.btn_deploy.disabled and u.pet_reason.text.contains("已满"),"captured reserve preselected; full slots visibly blocked")
	ck(choose(u.pet_picker,"pet1") and press(u.btn_recall) and u.btn_recall.text=="仍要召回" and dirty==2 and p.pets.pet1.deployed,"unsafe-to-redeploy starter requires second confirmation")
	ck(choose(u.pet_picker,"pet2") and press(u.btn_recall) and not p.pets.pet2.deployed and dirty==3,"other starter recalled without removing pet")
	ck(choose(u.pet_picker,id) and press(u.btn_deploy) and p.pets[id].deployed and dirty==4,"captured reserve deploys")
	ck(u.deployed_slots.get(id)=="出征②","captured pet visibly occupies restored battle slot two")
	ck(press(u.back) and backs==1,"back signal delivered")
	var saved=JSON.parse_string(JSON.stringify(p))
	var u2=UI.new();root.add_child(u2);u2.profile_changed.connect(func():dirty+=1)
	ck(u2.setup(saved,"").ok and dirty==4,"existing save opens without rewrite")
	u2.select_tab(2);ck(choose(u2.pet_picker,id) and not u2.btn_recall.disabled and u2.pet_reason.text.contains("当前出征中"),"capture team persists through JSON and reopening")
	u2.select_tab(0);ck(press(u2.btn_begin) and press(u2.btn_leave) and u2.status.text.contains("退出") and dirty==4,"leave training no phantom pet")
	var bad=saved.duplicate(true);bad.capture.version=999;var before=bad.duplicate(true)
	ck(not u2.setup(bad,"").ok and not u2.panels[0].visible and dirty==4 and bad==before,"malformed profile refused without action or save")
	print("CAPTURE_UI ",JSON.stringify({"checks":checks,"failed":warnings,"profile_changed":dirty,"back_signal":backs,"trained_actor":u.avatar.unit_id if src!="" else "none","vertices":mesh.get("parts",[{"vertices":0}])[0].vertices,"frames":mesh.get("frames",0)}))
	u.free();u2.free();quit(0 if warnings.is_empty() else 1)
