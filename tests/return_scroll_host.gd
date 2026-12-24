extends "res://tests/adventure_first_pet.gd"
const Scroll=preload("res://game/return_scroll.gd")
const Store=preload("res://game/grocery_shop.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("RETURN_SCROLL "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func open_shop():
	if not click("幻兽与装备") or not click("装备与战利品") or not click("杂货商 · 战斗补给"):return null
	return ui.find_child("GroceryShop",true,false)
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path();var fixture="--fixture" in OS.get_cmdline_user_args()
	if not ck(h.get_file().begins_with("kx-scroll-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"private empty slot"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference"):finish();return
	if not ck(await new_adventure() and click("进入斗法") and await auto_win() and click("返回地图") and int(ui.profile.gold)==72,"actual ordinary first win funds real source shop"):finish();return
	var p=Scroll.new()
	var verified=p.discover(ui.source,ui.supplement)
	if not ck(p.rows.keys().size()==2 and p.rows["2010014"].price==1000 and p.city=="centercity03","two original distinct IDs and exact city1000 identity, "+p.why):finish();return
	var pg=open_shop()
	if not ck(pg!=null and pg.system.loaded and pg.system.ids[6]=="2010014","actual shop original item slot"):finish();return
	pg.shelf_buttons[6].pressed.emit()
	if not fixture:
		var c=disk().profile.duplicate(true);c.inventory[Scroll.SHOP_ID]=1
		ck(not verified and p.why.contains("centercity03.dmap") and pg.buy.disabled and pg.system.quote(ui.profile,Scroll.SHOP_ID).code=="display_only" and not p.candidate(c,Scroll.SHOP_ID).ok,"real partial sample: not bought or used even if a copied profile holds scroll")
		ck(disk().profile.gold==72 and not disk().profile.inventory.has(Scroll.SHOP_ID),"real original sample save unchanged")
		measures={"fixture":false,"city":p.city,"reason":p.why};finish();return
	if not ck(verified and p.finish_check() and p.phase=="ready" and not pg.buy.disabled and pg.system.price(Scroll.SHOP_ID)==10,"explicit synthetic city fixture only: real original table and 1%-scaled cash purchase, "+p.why):finish();return
	pg.buy.pressed.emit();pg.cancel.pressed.emit()
	ck(disk().profile.gold==72 and not disk().profile.inventory.has(Scroll.SHOP_ID),"cancel genuine shop quote no debit")
	pg.buy.pressed.emit();pg.confirm.pressed.emit()
	if not ck(disk().profile.gold==62 and disk().profile.inventory[Scroll.SHOP_ID]==1 and pg.buy.disabled,"actual purchase writes inventory and bounded stack"):finish();return
	pg.back.pressed.emit();await process_frame
	var equip=null
	for pg_ in ui.body.find_children("*","VBoxContainer",true,false):
		if pg_.has_method("_set_model"):equip=pg_;break
	if not ck(equip!=null and equip.owned.has(Scroll.SHOP_ID),"owned original scroll in real equipment bag"):finish();return
	equip.show_purchase(Scroll.SHOP_ID)
	var i=equip.owned.find(Scroll.SHOP_ID)%40
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;equip._right_click(ev,i)
	await process_frame
	var host_=ui.world_view.find_child("ReturnScrollHost",true,false)
	if not ck(host_!=null and ui.screen=="world","real backpack right click opens original-bound map confirmation"):finish();return
	var end=Time.get_ticks_msec()+30000
	while host_.plan.phase=="checking" and Time.get_ticks_msec()<end:await process_frame
	if not ck(host_.plan.phase=="ready" and not host_.confirm.disabled,"fixture physical diagram and actual visible landing admitted: "+host_.plan.why):finish();return
	var last=disk().duplicate(true)
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("fixture save lock");lock.close()
	host_.confirm.pressed.emit()
	if not ck(ui.world_view.state().map=="bamboo" and disk()==last and ui.profile.inventory[Scroll.SHOP_ID]==1,"atomic storage lock prevents both debit and teleport"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	host_.confirm.pressed.emit()
	var post=disk()
	if not ck(ui.world_view.state().map=="centercity03" and ui.world_view.state().known_travel_domain=="1000" and post.world.logical_arrival=="1000" and not post.profile.inventory.has(Scroll.SHOP_ID) and post.profile.gold==62 and post.profile.wins==1,"single true state change to explicitly synthetic city + consumption, no extra rewards"):finish();return
	ck(await reload_host() and ui.world_view.state().map=="centercity03" and ui.world_view.state().known_travel_domain=="1000" and not disk().profile.inventory.has(Scroll.SHOP_ID),"cold resume actual saved domain1000, never 9000 alias")
	var f=FileAccess.open(Scroll.LOCAL,FileAccess.WRITE);f.store_string('{"landing_cell":[999,999]}');f.close()
	var probe=Scroll.new()
	ck(probe.discover(ui.source) and not probe.finish_check() and not p.fresh(),"explicit out of bounds config and stale old proof rejected")
	measures={"fixture":true,"city":post.world.map,"domain":post.world.logical_arrival,"landing":post.world.cell,"scroll_cost":10,"silver":post.profile.gold}
	finish()
