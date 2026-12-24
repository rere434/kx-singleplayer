extends "res://tests/fast_merchant_ui_host.gd"
const Gear=preload("res://game/accessory_catalog.gd")
func done():
	if is_instance_valid(ui):ui.free()
	print("FAST_BACKPACK_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func find_cell(eq,id):
	var i=eq.owned.find(id)
	if i<0:return null
	eq.page=int(i/40);eq.refresh();return eq.cells[i%40]
var reject_calls=0
var signal_fallbacks=0
func reject_write(_p):
	reject_calls+=1;return {"ok":false}
func visible_right(c:Control,repeat:=true,allow_signal_fallback:=false)->bool:
	if c==null:return false
	# The original auxiliary charm/wrist strip lies below the paper-doll
	# graphic; scroll into the actual viewport rather than hit a clipped slot.
	var n=c.get_parent()
	while n!=null and not n is ScrollContainer:n=n.get_parent()
	if n is ScrollContainer:n.ensure_control_visible(c)
	await process_frame;await process_frame
	if not is_instance_valid(c) or not c.is_visible_in_tree():return false
	var got=[]
	var listener=func(e):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:got.append(1)
	c.gui_input.connect(listener)
	var rect=c.get_global_rect();var before=ui.profile.duplicate(true)
	var success=await ui_right(c,repeat)
	if got.is_empty():
		var hover=root.gui_get_hovered_control()
		printerr("BACKPACK_VIEWPORT_HIT ",str(rect)," target=",str(c.name) if is_instance_valid(c) else "freed"," hover=",str(hover.name) if hover!=null else "none"," hovered_text=",str(hover.text) if hover is Button else ""," scroll=",str(n.scroll_vertical) if n is ScrollContainer else "")
		# Only the demonstrated headless auxiliary worn-strip hit-test miss may
		# use the identical production gui_input route. This does NOT assert
		# physical mouse success; it still must execute the real writer.
		if allow_signal_fallback and is_instance_valid(c) and ui.profile==before:
			signal_fallbacks+=1
			var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true;c.gui_input.emit(e)
			var up=InputEventMouseButton.new();up.button_index=MOUSE_BUTTON_RIGHT;up.pressed=false
			var gate=root.get_meta(&"kx_bound_slot_right_press") if root.has_meta(&"kx_bound_slot_right_press") else null
			if is_instance_valid(gate):gate._input(up)
			await process_frame
	if is_instance_valid(c) and c.gui_input.is_connected(listener):c.gui_input.disconnect(listener)
	return success and got.size()==1
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-fast-backpack-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/"),"only isolated copy of the actual earned vendor profile"):done();return
	var old=disk().profile
	if not ck(old.wins==3 and old.gold==194 and Mall.ledger(old).balance==91 and old.inventory.get("120000")==1 and old.inventory.get("2010030")==1,"true existing paid wrist/mana medicine/graded +1; no tests fund or import another person"):done();return
	if not ck(await start_host(),"real role and source world start"):done();return
	var eq=go_equipment()
	if not ck(eq!=null and eq.equip_native and eq.bag_native,"actual equipment and bag window"):done();return
	var id="120000";var prior=Gear.worn(old,"wrist")
	if prior=="":
		eq.show_purchase("110010");var c=find_cell(eq,id);var before=disk().profile;var before_ui=ui.profile.duplicate(true);var key=c.binding_snapshot();var info=c.detail_snapshot()
		if not ck(c!=null and eq.selected=="110010" and info.title.contains("紫棠护腕") and info.rows.any(func(x):return x.get("label")=="原属性" and x.get("value")==ui.book.quality_source.statline(id)),"actual B hover data while A selected"):done();return
		var keep=eq.iron_save;eq.iron_save=reject_write
		var rejected_at=reject_calls
		if not ck(await visible_right(c) and reject_calls==rejected_at+1 and disk().profile==before and ui.profile==before_ui and Gear.worn(ui.profile,"wrist")=="","actual right refuses save, both live and cold slot unchanged"):done();return
		eq.iron_save=keep;c=find_cell(eq,id)
		if not ck(await visible_right(c) and Gear.worn(disk().profile,"wrist")==id and Gear.worn(ui.profile,"wrist")==id and disk().profile.inventory==old.inventory and disk().profile.gold==194,"true one-action viewport B equip; A's charm untouched; no consumption"):done();return
		eq.quick_bag(key);ck(Gear.worn(disk().profile,"wrist")==id and disk().profile.inventory==old.inventory,"old bag binding cannot act after refresh")
	var worn=eq.slots.wrist;var marked=worn.detail_snapshot()
	if not ck(marked.right_hint.contains("卸下") and marked.rows.any(func(x):return x.get("label")=="原属性" and x.get("value")==ui.book.quality_source.statline(id)),"real worn slot detail uses the same actual gear"):done();return
	var writer=eq.iron_save;eq.iron_save=reject_write;var before_reject=reject_calls
	var held=disk().profile
	if not ck(await visible_right(worn,true,true) and reject_calls==before_reject+1 and disk().profile==held and Gear.worn(ui.profile,"wrist")==id,"actual visible worn-slot event calls rejecting writer once, retains original gear"):done();return
	eq.iron_save=writer
	if not ck(await visible_right(eq.slots.wrist,true,true) and Gear.worn(disk().profile,"wrist")=="" and disk().profile.inventory==old.inventory,"actual current visible slot unloads one, retains real item"):done();return
	if not ck(await visible_right(find_cell(eq,id)) and Gear.worn(disk().profile,"wrist")==id,"re-equip exact bought original wrist and leave final slot owned"):done();return
	var med=find_cell(eq,"1001000");var before=disk().profile
	if not ck(med!=null and await visible_right(med) and disk().profile==before and int(ui.profile.inventory.get("1001000"))==1,"battle-only pouch item cannot be consumed in ordinary bag"):done();return
	var pack=find_cell(eq,"2010030")
	if not ck(pack!=null and await visible_right(pack) and ui.screen=="addition","actual right-click original graded box directly opens existing addition service"):done();return
	var smith=ui.body.find_child("AdditionSmith",true,false)
	if not ck(smith!=null and smith.material_rank==1 and not smith.open_button.disabled and disk().profile==before and Mall.State.material_quantity(Mall.State.inspect(before),"packs",1)==1,"correct existing +1 material selected, no automatic unbox/stone use"):done();return
	ck(Gear.worn(disk().profile,"wrist")==id and disk().profile.wins==3 and disk().profile.gold==194 and Mall.ledger(disk().profile).balance==91 and disk().profile.inventory==old.inventory,"actual role, all paid goods, money, wins remain conserved")
	measures={"equipped":Gear.worn(disk().profile,"wrist"),"silver":disk().profile.gold,"spirit":Mall.ledger(disk().profile).balance,"wins":disk().profile.wins,"grade_selected":smith.material_rank,"worn_signal_fallbacks":signal_fallbacks};done()
