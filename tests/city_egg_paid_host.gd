extends "res://tests/forge_district_host.gd"
const Birth=preload("res://game/pet_birth_stats.gd")
const P=preload("res://game/egg_package.gd")
const Trade=preload("res://game/city_egg_trade.gd")
const Chooser=preload("res://app/egg_package_window.gd")
const FamilyUI=preload("res://app/family_hatch_window.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Book=preload("res://rules/rule_book.gd")
var model
func opt(path:String,v:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func run():
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-city-eggs-") or not ProjectSettings.globalize_path(S).begins_with(home+"/"):quit(3);return
	src=OS.get_cmdline_user_args()[0];p=disk().profile;save_hash=FileAccess.get_sha256(S)
	var pos=disk().world;var old=p.duplicate(true);var b=Birth.new()
	if not ck(p.wins==28 and pos.logical_arrival=="1000" and b.open(src,"").ok,"genuine prior 28-win city owner, source birth ledger"):done();return
	var book=Book.new();book.attach_egg_source(src,b);model=P.source(src,b,true)
	root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(w.setup(src,"centercity03") and w._install_map("centercity03",Vector2i(int(pos.cell[0]),int(pos.cell[1])),"1000"),"load previous earned city foot on declared component terrain"):done();return
	h=Merchant.new();root.add_child(h);h.setup(w,p,src,write,book)
	if not ck(goto(Vector2i(255,232)) and h.offer() and not h.blocked(),"map flag only hints; no remote or wrong vendor"):done();return
	if not ck(goto(Vector2i(258,232)) and w.request_source_quest() and h.current.id=="4860" and h.shop.text.contains("金币") and h.chat.text.contains("不和陌生人"),"original 4860 F and two historical choices"):done();return
	h.shop.pressed.emit();var shop_=h.page
	if not ck(is_instance_valid(shop_) and shop_.shelf.choices==P.City.STOCK and shop_.model.city_rows.size()==2,"original shelf ordering includes 3rd locked parcel"):done();return
	shop_.shelf.pick("2014662");shop_.check();ck(shop_.q.is_empty() and shop_.inspect.disabled and p==old,"unmapped third remains visible only")
	var first=not p.has(Trade.KEY)
	if first:
		if not ck(p.gold==723 and not FileAccess.file_exists(Trade.LOCAL),"untouched earned 723, production mode 1:1"):done();return
		shop_.shelf.pick("2001213");shop_.check();ck(shop_.q.is_empty() and shop_.note.text.contains("50000") and p==old,"ordinary price genuinely insufficient, no mint")
	opt(Trade.LOCAL,{"price_divisor":200});opt("user://family_hatch.local.json",{"seconds":1})
	var boxes=["2001213","2001215"]
	for i in boxes.size():
		var box=boxes[i];if int(Trade.ledger(p,model.city_rows).get("counts",{}).get(box,0))==1:continue
		shop_.shelf.pick(box);shop_.check()
		if not ck(shop_.q.get("price")==250 and shop_.q.get("gold")==723-250*i,"isolated local 50000/200, same actual wallet"):done();return
		if i==0:
			fail_write=true;shop_.confirm();fail_write=false;ck(disk().profile.gold==723 and not p.has(Trade.KEY),"failed write cannot issue a parcel")
		shop_.confirm()
		if not ck(int(p.inventory.get(box,0))==1 and int(p.gold)==723-250*(i+1) and int(disk().profile.gold)==int(p.gold),"real in-world purchase persisted once: "+box):done();return
		shop_.pick(box);shop_.check();ck(shop_.q.is_empty(),"nonstackable unopened parcel not sold twice "+box)
	h.close();h.free()
	for box in boxes:
		if int(p.inventory.get(box,0))!=1:continue
		var egg=P.City.ROUTES[box][1];var bag=Chooser.new();root.add_child(bag);bag.open(p,src,b,box,write)
		if not ck(bag.selection.item_count==1 and bag.selection.get_item_metadata(0)==egg and bag.selection.get_item_icon(0)!=null,"fixed true original face and unique output"):done();return
		bag.preview.pressed.emit();if not ck(bag.quote.get("egg")==egg and bag.quote.get("qty")==1,"preview exactly one native egg"):done();return
		bag.confirm.pressed.emit();await process_frame
		if not ck(int(p.inventory.get(egg,0))==1 and not p.inventory.has(box) and p.gold==223,"consumed actual pre-paid box once, did not charge on opening"):done();return
	var win=FamilyUI.new();root.add_child(win);win.open(p,src,b,write)
	for box in boxes:
		var egg=P.City.ROUTES[box][1];var sid=P.City.ROUTES[box][0];var fam="海洋系" if box==boxes[0] else "灵兽系"
		if p.pets.values().any(func(pet):return pet.get("type_id")==sid):continue
		var slot=fam+":0"
		if not p.get(FamilyUI.Service.KEY,{}).get("slots",{}).has(slot):
			if not ck(int(p.inventory.get(egg,0))==1 and not win.hub.quote(p,"人形系",egg,1,"held").ok,"cannot move real egg into foreign family"):done();return
			win.use_one_held(egg,"place_one")
		var s=win.hub.state(p);var job=s.get("slots",{}).get(slot,{})
		if not ck(not job.is_empty() and job.get("pet",{}).get("type_id")==sid and job.pet.birth6.acquired.city_coin_receipt.length()==64 and not p.inventory.has(egg) and job.paid==0 and int(p.gold)==223,"one legal physical egg → correct family → lifetime purchase binding"):done();return
		var old_claim=job.pet.birth6.uid;var f=win.hub.families.by_egg[egg]
		ck(f.origin=="source_gold_package" and f.family==fam,"family comes from original package not name")
		var deadline=Time.get_ticks_msec()+5000
		while win.hub.now()<int(job.due) and Time.get_ticks_msec()<deadline:await process_frame
		win.show_family(fam);win.pick_cell(0);win.claim.pressed.emit()
		var pet=p.pets.get(job.id,{})
		if not ck(not pet.is_empty() and pet.birth6.uid==old_claim and pet.type_id==sid and not pet.deployed and pet.total_stars==0 and b.inspect(pet).ok and disk().profile.pets.has(job.id),"paid native original pet born exactly once into reserve with original six stats"):done();return
		if not ck(book.egg_catalog.combat_pet(pet).is_empty(),"missing actual original body is not substituted "+sid):done();return
		var again=win.hub.collect(p,slot,job.id,old_claim);ck(not again.ok,"cannot reclaim matured slot a second time")
	var rec=Trade.ledger(p,model.city_rows)
	ck(p.gold==223 and rec.data.spent==500 and rec.data.receipts.size()==2 and rec.data.receipts[0].uid!=rec.data.receipts[1].uid and not p.has(P.DIRECT_KEY) and model.ledger(p).receipts.size()==2,"two distinct coin purchases, two births, zero spirit and unchanged ordinary wins")
	ck(Hatch.valid_save(disk().profile) and disk().profile.wins==28 and int(disk().world.cell[0])==258 and int(disk().world.cell[1])==232 and disk().world.logical_arrival=="1000","cold native on-site coordinate/account survives")
	win.free();done()
