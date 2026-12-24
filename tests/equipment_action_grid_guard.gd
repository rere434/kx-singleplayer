extends "res://tests/fast_merchant_ui_host.gd"
const Gear=preload("res://game/accessory_catalog.gd")
var refusals=0;var evidence=[]
func refuse(_p):refusals+=1;return {"ok":false}
func done():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_ACTION_GRID_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"geometry":evidence,"write_attempts_denied":refusals}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-grid-layout-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/"),"only isolated existing role copy"):done();return
	var old=disk().profile
	if not ck(Gear.worn(old,"wrist")=="120000" and old.gold==194 and Mall.ledger(old).balance==91 and old.wins==3,"already true worn wrist, no new gear or funds"):done();return
	if not ck(await start_host(),"actual existing full app and original source"):done();return
	var eq=go_equipment()
	if not ck(eq!=null and eq.equip_native and eq.bag_native,"production equipment page, authentic native art"):done();return
	var bar=ui.body.find_child("EquipmentActions",true,false)
	var bar_view=ui.body.find_child("EquipmentActionsViewport",true,false)
	if not ck(bar is GridContainer and bar_view is ScrollContainer and bar.get_parent()==bar_view and bar_view.clip_contents,"actual production toolbar is bounded independent viewport"):done();return
	eq.iron_save=refuse;ui.block_save=true;var baseline=disk().profile;var live=ui.profile.duplicate(true);var hash=FileAccess.get_sha256(SLOT)
	var n=0
	for resolution in [Vector2i(1280,800),Vector2i(1120,665),Vector2i(980,600)]:
		root.size=resolution;bar.request_fit()
		for frame in 7:await process_frame
		var sc=eq.get_child(0)
		if not ck(sc is ScrollContainer,"actual equipment scrolling area remains independent"):done();return
		var wrist=eq.slots.wrist;sc.ensure_control_visible(wrist)
		for frame in 5:await process_frame
		var rect=wrist.get_global_rect();var panel=bar_view.get_global_rect();var scroll_rect=sc.get_global_rect()
		var pos=wrist.get_global_transform_with_canvas()*Vector2(wrist.size.x/2,wrist.size.y/2)
		var motion=InputEventMouseMotion.new();motion.position=pos;motion.global_position=pos;root.push_input(motion,true);await process_frame
		var hit=root.gui_get_hovered_control()
		var targeted=hit==wrist or (hit!=null and wrist.is_ancestor_of(hit))
		evidence.append({"requested":str(resolution),"actual":str(root.size),"columns":bar.columns,"wrist":str(rect),"toolbar":str(panel),"scroll_rect":str(scroll_rect),"scroll":sc.scroll_vertical,"hit":str(hit.name) if hit!=null else "none","button":str(hit.text) if hit is Button else ""})
		if not ck(not rect.intersects(panel) and scroll_rect.has_point(rect.get_center()) and targeted,"actual mouse target is the original auxiliary wrist, not the smith shortcut at "+str(resolution)):done();return
		var before=refusals
		if not ck(await ui_right(wrist,true) and refusals==before+1 and ui.profile==live and disk().profile==baseline and FileAccess.get_sha256(SLOT)==hash,"real button invokes only rejecting writer once, no wear/coins changed at "+str(resolution)):done();return
		n+=1
	ck(n==3 and refusals==3 and Gear.worn(disk().profile,"wrist")=="120000","same already-paid gear, three actual GUI hit checks in one loaded game, no real writes")
	done()
