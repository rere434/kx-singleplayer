extends SceneTree
## All reviewed source rows, actual second source reward, actual already-existing
## crocodile receipt carried forward intact; real four-family hatch again.
const S=preload("res://game/pet_expedition.gd")
const E=preload("res://game/egg_package.gd")
const F=preload("res://game/family_incubator.gd")
const W=preload("res://game/local_spirit_shop.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var slot=Disk.slot_path(1);var sha=""
var page;var win;var passes=0;var failed=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passes+=1
	else:failed.append(t)
	print("REVIEW_BATCH_CHECK ",t," ",v);return v
func writer(c:Dictionary)->Dictionary:
	var r=Disk.write_json_if_sha(slot,Disk.pack_slot(c,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func done():
	if is_instance_valid(win):win.free()
	if is_instance_valid(page):page.free()
	print("REVIEW_BATCH_DONE ",JSON.stringify({"passed":passes,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"wallet":W.ledger(p).get("balance"),"gold":p.get("gold"),"rewards":p.get(E.SECRET_KEY,{})}));quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-secret-batch-proof-") and not FileAccess.file_exists(slot),"isolated real previously claimed reward slot"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sha=FileAccess.get_sha256(slot)
	var u=Disk.unpack_slot(Disk.read_json(slot).value);p=u.profile;world=u.world
	var old=p[E.SECRET_KEY].receipts.duplicate(true);var nonce=old.keys()[0];var old_uid=old[nonce].hatch_uid;var wallet=int(W.ledger(p).balance);var gold=int(p.gold);var count=p.pets.size()
	if not ck(old.size()==1 and old[nonce].hatch_serial==31 and p.pets["hatched_31"].birth6.uid==old_uid and wallet==14,"real old reviewed crocodile full receipt already completed"):done();return
	f=FileAccess.open(S.LOCAL,FileAccess.WRITE);f.store_string('{"time_divisor":225,"probability_denominator":1,"star_bonus_bp_per_star":0}');f.close()
	f=FileAccess.open(F.OVER,FileAccess.WRITE);f.store_string('{"seconds":2}');f.close()
	root.size=Vector2i(1120,665);page=preload("res://app/pet_expedition_page.gd").new();root.add_child(page);page.size=Vector2(1100,640);page.persist_profile=writer;page.setup(p,source,null,true);await process_frame
	var m=E.source(source,page.logic.camp.births,true)
	if not ck(m.secret_bindings.size()==10 and not m.secret_bindings.has("2014878") and not m.ledger(p).is_empty() and m.secret_binding.proof==old[nonce].proof,"all ten strict reviewed bindings, no Zhuge guess, old Bawang proof exact same"):print(m.secret_bindings.keys());done();return
	for parcel in E.SECRET_ROUTES:
		var a=m.secret_bindings[parcel];var r=E.SECRET_ROUTES[parcel];var fct=m.facts[a.egg]
		ck(a.egg==r[1] and a.type==r[2] and fct.name==r[3] and m.portrait(a.egg)!=null and m.direct_rows.has(a.egg) and a.basis.contains("no original parcel foreign key"),"live unique original fact, portrait and old-control reviewed "+parcel+" -> "+a.egg)
	ck(not page.logic.egg_quote(p,"2014878").ok and not page.logic.egg_quote(p,"2014870").ok,"unmapped parcel and already-consumed old one both refused")
	# Real new exploration path original row3 awards one Bubu parcel under explicit
	# local successful test policy; never insert parcel by setting its count.
	page.wrap.find_child("SecretTask3",true,false).pressed.emit();await process_frame
	var key="hatched_21";var b=page.wrap.find_child("SecretPet_"+key,true,false)
	if not ck(b!=null and page.logic.rows["3"].chance_parcels=={"2014876":1},"actual resident Bubu and original task3 source reward"):done();return
	b.button_pressed=true;page.start_btn.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var d=page.logic.ledger(p);var uid=d.active.keys()[0]
	await create_timer(4.5).timeout;page.rebuild();await process_frame
	page.wrap.find_child("SecretSettle_"+uid,true,false).pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	d=page.logic.ledger(p)
	if not ck(d.parcels.get("2014876")==1 and d.last.result=="success" and int(d.coins)==9 and int(d.stones.get("0"))==3 and p[E.SECRET_KEY].receipts==old,"actual completed task3 generates exact new Bubu parcel, old redemption untouched"):print(page.feedback);done();return
	page._tab("rewards");await process_frame
	var action=page.wrap.find_child("SecretOpen_2014876",true,false)
	if not ck(action!=null and not action.disabled,"new actual reviewed reward control"):done();return
	action.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var receipts=p[E.SECRET_KEY].receipts
	if not ck(receipts.size()==2 and receipts[nonce]==old[nonce] and int(p.inventory.get("10100300",0))==1 and not p.inventory.has("10100200") and not m.ledger(p).is_empty(),"actual one new parcel consumes to correct other egg, old receipt/stock intact"):print(page.feedback);done();return
	var new_nonce=""
	for n in receipts:
		if n!=nonce:new_nonce=n
	var m2=E.source(source,page.logic.camp.births,true)
	ck(receipts[new_nonce].parcel=="2014876" and receipts[new_nonce].egg=="10100300" and E.secret_nonce(p,"10100300")==new_nonce and E.secret_nonce(p,"10100200")=="","separate species earned receipts and source-specific selection")
	win=preload("res://app/family_hatch_window.gd").new();root.add_child(win);win.open(p,source,page.logic.camp.births,writer);await process_frame
	win.use_one_held("10100300","confirm_first")
	if not ck(not win.quote.is_empty() and win.quote.get("price")==0,"actual existing family UI recognizes held Bubu egg"):print(win.msg.text);done();return
	win.confirm.pressed.emit();await process_frame
	var serial=int(p[E.SECRET_KEY].receipts[new_nonce].hatch_serial);var id="hatched_"+str(serial);var bay=""
	for k in win.hub.state(p).slots:
		if win.hub.state(p).slots[k].id==id:bay=k
	if not ck(bay!="" and serial==32 and not p.inventory.has("10100300"),"actual single new earned bay and serial32"):print(win.msg.text);done();return
	var job=win.hub.state(p).slots[bay]
	await create_timer(2.5).timeout
	win.show_family("海洋系");win.pick_cell(int(bay.get_slice(":",1)));win.claim.pressed.emit();await process_frame
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile
	var earned=m2.secret_supply(cold,cold[E.KEY].receipts)
	ck(cold.pets[id].type_id=="100300" and cold.pets[id].birth6.uid==job.pet.birth6.uid and cold.pets[id].birth6.acquired.secret_parcel_receipt==new_nonce and cold.pets["hatched_31"].birth6.uid==old_uid and cold.pets.size()==count+1 and int(cold.gold)==gold and int(W.ledger(cold).balance)==wallet and earned.count==2 and earned.started==2,"real new Bubu UID cold, prior real crocodile stays, both separate earned supply and unchanged wallet")
	ck(not page.logic.egg_quote(cold,"2014876").ok and not win.hub.collect(cold,bay,id,job.pet.birth6.uid).ok and not m2.ledger(cold).is_empty(),"repeat new parcel and hatch claim refused with old paid compatibility")
	done()
