extends "res://tests/return_scroll_host.gd"
const Bless=preload("res://game/blessing_experience.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("BLESSING_COUNTER_SCROLL ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures,"city_visual":"explicit authored city, not original"}));quit(0 if failures.is_empty() else 1)
func run():
	var home=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(home.get_file().begins_with("kx-bless-scroll-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"saved unmistakably disposable role copy"):finish();return
	var old=disk();var p=old.profile;var scroll=Scroll.SHOP_ID
	if not ck(p.wins==6 and p.level==72 and int(p.gold) in [432,422] and p.get(Bless.Practice.KEY,{}).get("id")=="2001142","same real previously earned blessing and six wins; no fixture funds/qualifications"):finish();return
	if not ck(await start_host(),"start original saved player, map and ownership"):finish();return
	var b=Bless.cached(ui.source);var now=Bless.Rest.now()
	if not ck(b!=null and b.practice.inspect(ui.profile,now).active and (ui.profile.has(Bless.KEY) or b.available(ui.profile,now).ok),"actual still-current membership and day gate"):finish();return
	if ui.world_view.state().map=="bamboo":
		if ui.profile.gold==432:
			var pg=open_shop()
			if not ck(pg!=null and pg.system.loaded and pg.system.ids[6]==scroll and pg.system.price(scroll)==10,"native shelf scroll/existing 1% rate only"):finish();return
			pg.shelf_buttons[6].pressed.emit()
			if not ck(not pg.buy.disabled and pg.system.catalog.scroll.fresh(),"authored target ground fully admitted before first debit"):print(pg.system.catalog.scroll.why if pg.system.catalog.scroll else "-");finish();return
			pg.buy.pressed.emit();pg.confirm.pressed.emit()
			if not ck(disk().profile.gold==422 and disk().profile.inventory.get(scroll)==1,"first actual 10 silver paid exactly once"):finish();return
			pg.back.pressed.emit();await process_frame
		else:
			if not ck(ui.profile.inventory.get(scroll)==1 and click("幻兽与装备") and click("装备与战利品"),"resume bought real roll without repurchase"):finish();return
		var eq=null
		for i in ui.body.find_children("*","VBoxContainer",true,false):
			if i.has_method("_set_model"):eq=i;break
		if not ck(eq!=null and eq.owned.has(scroll),"real unconsumed scroll selected from bag"):finish();return
		eq.show_purchase(scroll);var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;eq._right_click(ev,eq.owned.find(scroll)%40);await process_frame
		var portal=ui.world_view.find_child("ReturnScrollHost",true,false);if not ck(portal!=null,"confirmed right click opens actual travel UI"):finish();return
		var dead=Time.get_ticks_msec()+120000
		while portal.plan.phase=="checking" and Time.get_ticks_msec()<dead:await process_frame
		if not ck(portal.plan.phase=="ready" and not portal.confirm.disabled,"fully visible legal landing in authored city: "+portal.plan.why):finish();return
		portal.confirm.pressed.emit();await process_frame
	if not ck(ui.world_view.state().map=="centercity03" and ui.world_view.state().known_travel_domain=="1000" and disk().world.logical_arrival=="1000" and ui.profile.gold==422 and not ui.profile.inventory.has(scroll),"actual same-player atomic scroll consumption enters explicit domain1000"):finish();return
	var w=ui.world_view;var target=Vector2i(306,260)
	if w.state().cell!=[306,260]:
		if not ck(w.move_to_cell(target),"genuine traversable path from scroll's safety-verified footprint"):finish();return
		for i in 3000:
			w._process(.13)
			if w.state().steps_left==0:break
	if not ck(w.state().cell==[306,260] and w.request_source_quest() and w._merchant.current.id=="1693" and not w._merchant.shop.disabled,"actually walk and press F at 1693 on same character"):finish();return
	w._merchant.shop.pressed.emit();var counter=w._merchant.page
	if not ck(counter!=null and counter.model!=null,"real site controller and common signed claim service"):finish();return
	if not ui.profile.has(Bless.KEY):
		if not ck(not counter.claim.disabled,"same original six-win owner eligible"):finish();return
		var frozen=FileAccess.get_file_as_bytes(SLOT);counter.claim.pressed.emit();counter.cancel.pressed.emit()
		ck(frozen==FileAccess.get_file_as_bytes(SLOT) and not ui.profile.has(Bless.KEY),"cancel: real current saved bytes intact")
		counter.claim.pressed.emit();counter.confirm.pressed.emit()
	if not ck(disk().profile.has(Bless.KEY) and disk().profile[Bless.KEY].end-disk().profile[Bless.KEY].start==3600 and counter.claim.disabled and disk().profile.gold==422 and disk().profile.wins==6,"single common actual UTC daily saved, no second fee or item"):finish();return
	var sp=disk().profile;ck(sp[Bless.KEY].source==sp[Bless.Practice.KEY].source and not b.grant(ui.profile,Bless.Rest.now()).ok,"same exact blessing evidence and ordinary claim rejects duplicate")
	measures={"wins":sp.wins,"gold":sp.gold,"map":disk().world.map,"cell":disk().world.cell,"seconds":sp[Bless.KEY].end-sp[Bless.KEY].start,"member":"2001142"};finish()
