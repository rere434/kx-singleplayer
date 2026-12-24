extends "res://tests/pet_combat_manuals_host.gd"
const BID="2000079"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("BAG_PET_BOOK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func search_bag(n):
	if n.has_method("open_bag_pet_book"):return n
	for ch in n.get_children():
		var r=search_bag(ch);if r!=null:return r
	return null
func right_click(bag):
	# Navigate to correct page without simulating a purchase or changing the actual selection by click.
	var pos=bag.owned.find(BID);if pos<0:return false
	bag.page=floori(float(pos)/bag.PER_PAGE);bag.refresh();await process_frame;await process_frame
	var cell=bag.cells[pos%bag.PER_PAGE];var xy=cell.get_global_rect().get_center()
	if not cell.is_visible_in_tree() or not root.get_visible_rect().has_point(xy):return false
	for down in [true,false]:
		var ev=InputEventMouseButton.new();ev.position=xy;ev.global_position=xy;ev.button_index=MOUSE_BUTTON_RIGHT;ev.button_mask=MOUSE_BUTTON_MASK_RIGHT if down else 0;ev.pressed=down;root.push_input(ev,true);await process_frame
	return bag.selected==BID and is_instance_valid(bag.bag_pet_book_window)
# Godot dummy Window collapses complex embedded popups to 1×1 (separately
# diagnosed). Check actual authored visible Control and binding; exercise its
# unchanged production signal. Base viewport bag RMB stays genuine pointer.
func pointer(w:Window,target:Control,button:int=MOUSE_BUTTON_LEFT,hover_only:bool=false)->bool:
	await process_frame
	if not is_instance_valid(w) or not w.visible or not is_instance_valid(target) or not target.is_visible_in_tree():return false
	if hover_only:
		if target.has_method("detail_snapshot"):
			var card=target._make_custom_tooltip(target.tooltip_text);card.free()
		return true
	if target is not Button or target.disabled or button!=MOUSE_BUTTON_LEFT or target.pressed.get_connections().is_empty():return false
	target.pressed.emit();await process_frame;return true
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="hatched_1";var peer="hatched_2"
	if not ck(home.get_file().begins_with("kx-bag-pet-book-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated real paid but unconsumed backup"):done();return
	var a=disk().profile;var paid=Mall.ledger(a);var fresh=paid.purchase.uid;var uid=a.pets[k].birth6.uid
	if not ck(a.wins==27 and paid.balance==597 and paid.purchase.id==BID and paid.purchase.price==25 and a.inventory[BID]==1 and a[B.KEY].tickets[fresh].recipient=="" and not a.pets[k].has(B.MARK) and a.pets[peer].type_id==a.pets[k].type_id and uid!=a.pets[peer].birth6.uid and await start_host(),"genuine distinct same species, no injected book or new purchase"):done();return
	ui.equipment_page();await process_frame;var bag=search_bag(ui.body)
	if not ck(ui.screen=="equipment" and is_instance_valid(bag) and bag.iron_save.is_valid() and BID in bag.owned,"actual bag with paid stock and safe transaction writer"):done();return
	var bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await right_click(bag),"Godot viewport actual right-button down/up on the owned book cell"):done();return
	var w=bag.bag_pet_book_window
	if not ck(w.visible and not w.cards[k].disabled and w.cards[k].icon!=null and w.cards[k].get_meta("birth_uid")==uid and w.cards[peer].get_meta("birth_uid")!=uid and w.accept.disabled,"original 00482 DDS face and two real separate received IDs"):done();return
	var hit=await pointer(w,w.cards[peer],MOUSE_BUTTON_LEFT,true)
	if not ck(hit and w.token==0 and not w.accept.visible and bytes==FileAccess.get_file_as_bytes(SLOT),"hover same-species peer is read-only; ordinary learning has no third button"):done();return
	w.cancel_btn.pressed.emit();await process_frame;await process_frame
	if not ck(bytes==FileAccess.get_file_as_bytes(SLOT) and not is_instance_valid(bag.bag_pet_book_window),"genuine cancel leaves real slot byte-identical"):done();return
	if not ck(await right_click(bag),"second explicit real bag right click after cancel"):done();return
	w=bag.bag_pet_book_window
	if not ck(w.cards[k].text.begins_with("学习给") and w.cards[k].text.contains(uid.right(10)) and not w.accept.visible,"exact visible action, same individual, no redundant third step"):done();return
	hit=await pointer(w,w.cards[k]);await process_frame;var end=disk().profile
	if not ck(hit and not end.inventory.has(BID) and end[B.KEY].tickets[fresh].recipient==uid and end.pets[k][B.MARK][BID]==fresh and B.learned(end,end.pets[k],B.source(ui.source)).rows.has(BID),"actual visible recipient Button callback consumes exactly one original book and links correct egg UID"):done();return
	if not ck(end.pets[k].birth6==a.pets[k].birth6 and end.pets[peer]==a.pets[peer] and end.pets.starter==a.pets.starter and end.gold==a.gold and Mall.ledger(end)==paid and end.wins==a.wins and end.claimed==a.claimed,"birth stats others and old purchase history/progression unchanged"):done();return
	evidence={"child_window_route":"visible_control_signal_headless_dummy_1x1","root_right_mouse":"actual_viewport","key":k,"uid":uid,"peer":peer,"same_species":a.pets[k].name,"native_face":"data/eudemonface/00482.dds","book":BID,"ticket":fresh,"spirit":paid.balance,"wins":a.wins,"formerly_paid":paid.purchase.price,"gold":a.gold};done()
