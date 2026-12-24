extends "res://tests/food_market_trip_host.gd"
const Merchant=preload("res://world/merchant_host.gd")
const Proof=preload("res://world/shop_proof.gd")
var h;var at=Vector2i(224,269)
func goto(cell:Vector2i)->bool:
	if not w.move_to_cell(cell):return false
	for i in 900:
		w._process(.13)
		if w.state().steps_left==0:break
	return w.state().cell==[cell.x,cell.y]
func run():
	if not OS.get_environment("HOME").get_file().begins_with("kx-forge-district-"):quit(3);return
	src=OS.get_cmdline_user_args()[0];p=disk().profile;save_hash=FileAccess.get_sha256(S)
	var start=disk().world;var orig=p.duplicate(true);root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(p.wins==13 and start.logical_arrival=="1000" and w.setup(src,"centercity03") and w._install_map("centercity03",Vector2i(start.cell[0],start.cell[1]),"1000"),"recover genuine role and 1000 original-domain foot in authored terrain"):done();return
	if p.gold==666:
		offer("6977");for i in 220:dialog._process(.02)
		if not ck(dialog.plan.phase=="prepared","strict full two-map component preflight"):done();return
		dialog.go.pressed.emit()
		if not ck(dialog.plan.phase=="away" and dialog.walk_to_shop(),"confirmed offline Fuzhou trip, never invent native route"):done();return
		for i in 150:dialog.visitor._process(.1)
		if not ck(dialog.visitor.request_source_quest() and dialog.blocked(),"walk→F opens 6977"):done();return
		var counter=dialog.counter
		for i in 200:
			counter._process(.01)
			if counter.audit.phase!="checking":break
		counter.select("4222010")
		if not ck(counter.quantity.max_value==2,"2 affordable originals, no discount"):done();return
		counter.quantity.value=2;counter.ask();ck(counter.ticket>0 and counter.message.text.contains("500"),"two native wheat total visible before paying")
		fail_write=true;counter.pay();fail_write=false;ck(p==orig and disk().profile.gold==666,"unwritable receipt leaves all wheat and silver unchanged")
		counter.select("4222010");counter.quantity.value=2;counter.ask();counter.pay()
		if not ck(p.gold==166 and p.inventory.get("4222010")==3 and p[dialog.plan.service.KEY].last.qty==2 and p[dialog.plan.service.KEY].n==3 and p[dialog.plan.service.KEY].paid==750,"one fresh two-unit order, legacy single order never replayed"):done();return
		counter.queue_free();await process_frame;ck(dialog.leave(),"return actually restores previous city and position");await process_frame
		dialog=null
	if not ck(p.gold==166 and p.inventory.get("4222010")==3 and p.inventory.get("4240040")==1 and p.wins==13,"resume confirmed paid checkpoint without rebuying"):done();return
	var held=p.duplicate(true);h=Merchant.new();root.add_child(h);h.setup(w,p,src,write)
	if not ck(goto(Vector2i(231,274)) and h.offer() and h.current.get("id")=="11964" and p==held,"the Lu icon is not his shop: a different evidenced non-sales provider is at this cell"):done();return
	h.close()
	if not ck(goto(at) and w.request_source_quest() and h.blocked() and h.current.id=="2910" and h.current.cell==[224,269],"walk to original native navigation then F finds only 2910"):done();return
	ck(h.chat.disabled and h.shop.text.contains("修理"),"no fabricated mission")
	h.shop.pressed.emit();var pg=h.page
	if not ck(is_instance_valid(pg) and pg.system.loaded and pg.system.ids==Proof.RACK_2910 and pg.repair_counter_name()=="鲁师傅","real seven goods not whole sixteen-good inventory"):done();return
	ck(not pg.system.quote(p,"8003040").ok and p==held,"cannot purchase binding item from wrong shop")
	pg.select_shelf(0);var cost=pg.system.price("1000000");pg.preview()
	ck(cost>0 and pg.token!=0 and p==held,"exact existing local medicine price and confirm only")
	pg.pay()
	if not ck(p.gold==166-cost and p.inventory.get("1000000",0)==1 and disk().profile.gold==p.gold and disk().profile.wins==13,"actually paid existing price for native healing medicine"):done();return
	var after=p.duplicate(true);pg._enter_ordinary_repair();var rp=pg.repair_view
	if not ck(is_instance_valid(rp) and rp.ordinary_shop and rp.counter_name=="鲁师傅" and not rp.special_button.visible,"specific ordinary-only service, cannot special repair or grant nonexistent UID"):done();return
	rp.request("special");ck(rp.token==0 and p==after,"invalid special mode leaves original UID and gold unchanged")
	var stale=rp.persist_profile;rp.close();ck(is_same(h.page,pg) and not stale.call(p).ok,"closed repair token cannot write and returns to same shop")
	h.close();ck(not h.blocked() and w.state().cell==[224,269] and disk().world.logical_arrival=="1000" and p.inventory.get("4135103")==1,"paid original location persisted; no herbs or quest state changed")
	h.free();done()
