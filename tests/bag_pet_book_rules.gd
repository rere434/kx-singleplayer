extends "res://tests/pet_book_source_rules.gd"
const Pick=preload("res://app/bag_pet_book_window.gd")
const ID="2000079"
var who="hatched_1";var other="hatched_2";var scene=null
func done():
	if is_instance_valid(scene):scene.free()
	print("BAG_PET_BOOK_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():call_deferred("test")
func test():
	var path="";var seed=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):path=x.trim_prefix("--asset-root=")
		elif x.begins_with("--seed="):seed=x.trim_prefix("--seed=")
	if not ck(path.is_absolute_path() and FileAccess.file_exists(seed),"real native sample plus paid unspent backup"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var original=p.duplicate(true);var l=Birth.new();l.open(path);var uid=p.pets[who].birth6.uid;var fresh=p.local_spirit_shop.purchase.uid
	if not ck(p.inventory[ID]==1 and p[B.KEY].tickets[fresh].recipient=="" and p.local_spirit_shop.purchase.price==25 and Mall.ledger(p).balance==597 and p.wins==27,"actual unconsumed item not another synthetic entry"):done();return
	ck(uid!=p.pets[other].birth6.uid and p.pets[who].type_id==p.pets[other].type_id and p.pets[who].name==p.pets[other].name,"two distinct born same-species peers")
	scene=Pick.new();root.add_child(scene);scene.open(p,ID,path,l,null,func(_x):return {"ok":false})
	if not ck(scene.cards.has(who) and scene.cards.has(other) and not scene.cards[who].disabled,"real confirmed carried candidates selected by stable uid"):done();return
	ck(scene.cards[who].get_meta("birth_uid")==uid and scene.cards[other].get_meta("birth_uid")!=uid and scene.cards[who].text.contains(uid.right(10)),"visible labels distinguish same species")
	ck(scene.looks.get("402700")=="537" and scene.faces.get("face537")=="data/eudemonface/00482.dds" and scene.cards[who].icon!=null,"original face537 resolves to truly loaded 00482.dds")
	ck(scene.portrait({"type_id":"unmapped"})==null,"unmapped actor no borrowed bitmap")
	ck(scene.accept.disabled and not scene.accept.visible and scene.token==0 and p==original,"opening and hover data do not purchase or learn")
	var old_card=scene.cards[who];var old_generation=scene.revision
	scene.select(who,p.pets[other].birth6.uid);ck(scene.accept.disabled and scene.token==0 and p==original,"replaced body UID denied")
	scene.cards[who].pressed.emit();ck(scene.accept.disabled and scene.token==0 and p==original and scene.hint.text.contains("失败"),"one ordinary click invokes actual failed writer; retains stock and recipient")
	scene.writer=func(_x):return {"ok":true}
	old_card.pressed.emit();ck(p==original and scene.revision!=old_generation,"queued stale ID/epoch callback after refresh cannot learn")
	scene.sku="2000041";ck(scene.needs_review(),"expensive special book retains one review");scene.sku=ID
	ck(not scene.needs_review(),"ordinary held25 direct")
	scene.cancel_btn.pressed.emit();ck(scene.closed and p==original,"cancel before click retains entire profile");await process_frame
	scene=Pick.new();root.add_child(scene);scene.open(p,ID,path,l,null,func(_x):return {"ok":true})
	var selected=scene.cards[who];var unused_generation=scene.revision
	scene.cards[who].pressed.emit()
	ck(scene.closed and p.pets[who][B.MARK][ID]==fresh and p[B.KEY].tickets[fresh].recipient==uid and not p.inventory.has(ID),"one explicit ordinary avatar click consumes exact pre-owned book once")
	var after_=p.duplicate(true);selected.pressed.emit();scene.select(who,uid,unused_generation);ck(p==after_,"same callback replay and closed window cannot bind again")
	ck(p.pets[other]==original.pets[other] and p.pets.starter==original.pets.starter and Mall.ledger(p)==Mall.ledger(original) and p.gold==original.gold and p.wins==original.wins,"other two same-species and old payments/achievements untouched")
	var after=p.duplicate(true);scene.submit();ck(p==after,"double confirmation does not rebind another UID")
	await process_frame;scene=Pick.new();root.add_child(scene);scene.open(p,ID,path,l,null,func(_x):return {"ok":true});ck(scene.cards.is_empty() and scene.accept.disabled,"used item no more choices or confirmation");scene.free()
	p=original.duplicate(true);p.inventory[ID]=2;scene=Pick.new();root.add_child(scene);scene.open(p,ID,path,l,null,func(_x):return {"ok":true});ck(scene.cards.is_empty() and scene.accept.disabled,"unsigned extra inventory count fails closed");done()
