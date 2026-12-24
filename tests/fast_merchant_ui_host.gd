extends "res://tests/golden_purse_host.gd"
const Jewel=preload("res://app/jewelry_shop_page.gd")
const Gro=preload("res://app/grocery_shop_page.gd")
func done():
	if is_instance_valid(ui):ui.free()
	print("FAST_VENDOR_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func ui_right(c:Control,repeat:=false,button:int=MOUSE_BUTTON_RIGHT)->bool:
	await process_frame;await process_frame
	if not is_instance_valid(c) or not c.is_visible_in_tree():return false
	var at=c.get_global_transform_with_canvas()*Vector2(c.size.x/2,c.size.y/2)
	var motion=InputEventMouseMotion.new();motion.position=at;motion.global_position=at;root.push_input(motion,true);await process_frame
	var e=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=button;e.button_mask=MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT;e.pressed=true;root.push_input(e,true);await process_frame
	if repeat:
		var again=InputEventMouseButton.new();again.position=at;again.global_position=at;again.button_index=button;again.button_mask=MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT;again.pressed=true;root.push_input(again,true);await process_frame
	var up=InputEventMouseButton.new();up.position=at;up.global_position=at;up.button_index=button;up.pressed=false;root.push_input(up,true);await process_frame
	return true
func vendor(script_):
	for c in ui.body.find_children("*","VBoxContainer",true,false):
		if c.get_script()==script_:return c
	return null
func spot(pg,id:String):
	var i=pg.item_ids().find(id)
	if i<0:return null
	pg.page=int(i/15);pg.refresh();return pg.cards.get_node_or_null("SpiritItem"+id)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME");if not ck(h.get_file().begins_with("kx-fast-vendor-paid-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/"),"isolated true character copy"):done();return
	var f=disk().profile;var w=Mall.ledger(f)
	if not ck(int(f.wins)==3 and int(f.gold) in [216,203,194] and int(w.balance) in [103,91],"strict actual prior wallet and recovery stage"):done();return
	if not ck(await start_host(),"actual offline host world"):done();return
	if int(disk().profile.inventory.get("120000",0))==0:
		if not ck(go_equipment()!=null and click("饰品铺 · 单机试营业"),"actual native-style ordinary gear vendor"):done();return
		var pg=vendor(Jewel);var id="120000";var i=pg.shelf_ids().find(id) if pg!=null else -1
		if not ck(i>=0 and pg.source_unchanged(),"verified original shelf and fee"):done();return
		pg.shelf_buttons[0].pressed.emit();var selected=pg.chosen;var b=pg.shelf_buttons[i];var d=b.detail_snapshot();var old=disk().profile
		if not ck(selected!=id and d.title==pg.system.items[id].name and pg.system.price(id)==13 and pg.token==0 and await ui_right(b,true),"actual viewport motion + right down/repeat/up over B while A selected"):done();return
		var end=disk().profile
		if not ck(end.gold==old.gold-13 and end.inventory.get(id)==1 and pg.last_bought==id and pg.chosen==selected and pg.token==0,"paid B by actual viewport event only once; no selection or additional confirmation"):done();return
		pg.back.pressed.emit();await process_frame
		if not ck(click("返回探索"),"actual return after purchase"):done();return
	if int(disk().profile.inventory.get("1001000",0))==0:
		if not ck(go_equipment()!=null and click("杂货商 · 战斗补给"),"actual native grocery"):done();return
		var pg=vendor(Gro);var i=pg.shelf_ids().find("1001000") if pg!=null else -1
		if not ck(i>=0 and pg.system.price("1001000")==9,"actual nine-silver mana medicine"):done();return
		pg.shelf_buttons[0].pressed.emit();var b=pg.shelf_buttons[i];var old=disk().profile;var keep=pg.persist_profile;pg.persist_profile=func(_p):return {"ok":false}
		if not ck(await ui_right(b) and disk().profile==old and pg.token==0,"actual right-click with rejected writer leaves true money and items"):done();return
		pg.persist_profile=keep
		if not ck(await ui_right(pg.shelf_buttons[i],true),"actual right-click same low-price mana medicine"):done();return
		if not ck(disk().profile.gold==194 and disk().profile.inventory.get("1001000")==1 and pg.chosen=="1000000" and pg.last_bought=="1001000" and not pg.confirm.visible,"grocery B not A, one legitimate nine silver payment"):done();return
		pg.back.pressed.emit();await process_frame
		if not ck(click("返回探索"),"actual world return"):done();return
	if int(Mall.ledger(disk().profile).balance)==103:
		if not ck(open_mall(),"actual original spirit shop"):done();return
		var pg=page_();pg.choose_group("500");pg.choose_sub("503")
		var premium=spot(pg,"110013");var old=disk().profile
		if not ck(premium!=null and await ui_right(premium,false,MOUSE_BUTTON_LEFT) and pg.token>0 and pg.modal.find_child("ConfirmSpiritBuy",true,false)!=null and disk().profile==old,"explicit left review of ordinary original 98 has one confirmation, no payment"):done();return
		pg.dismiss();pg.choose_sub("501")
		var hi=spot(pg,"2010037")
		if not ck(hi!=null and await ui_right(hi) and pg.token==0 and disk().profile==old,"real wallet cannot buy expensive +8 and stays intact"):done();return
		var b=spot(pg,"2010030")
		if not ck(b!=null and pg.model.goods["2010030"].price==12 and await ui_right(b,true),"actual viewport one-click original +1"):done();return
		if not ck(Mall.ledger(disk().profile).balance==91 and disk().profile.inventory.get("2010030")==1 and pg.token==0 and pg.modal==null and not ui.profile.inventory.has("2010037"),"one real 12 spirit purchase and proper original ranked pack; no duplicate or +8"):done();return
		pg.back_requested.emit();await process_frame
	var end=disk().profile
	ck(end.wins==3 and end.gold==194 and Mall.ledger(end).balance==91 and end.inventory.get("120000")==1 and end.inventory.get("1001000")==1 and end.inventory.get("2010030")==1,"same actual role and all three independent purchase paths without new wins")
	measures={"silver":end.gold,"spirit":Mall.ledger(end).balance,"wins":end.wins,"purchases":["120000","1001000","2010030"]};done()
