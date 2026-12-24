extends SceneTree
## Genuine completed expedition parcel, original real hatch UI; no fabricated fee/egg or direct pet.
const S=preload("res://game/pet_expedition.gd")
const E=preload("res://game/egg_package.gd")
const W=preload("res://game/local_spirit_shop.gd")
const F=preload("res://game/family_incubator.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var slot=Disk.slot_path(1);var revision=""
var page;var win;var passed=0;var failed=[];var writes=0
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:failed.append(t)
	print("REWARD_EGG_CHECK ",t," ",v);return v
func writer(candidate:Dictionary)->Dictionary:
	writes+=1;var r=Disk.write_json_if_sha(slot,Disk.pack_slot(candidate,world,"5670"),revision)
	if r.ok:revision=r.sha256
	return r
func done():
	if is_instance_valid(win):win.free()
	if is_instance_valid(page):page.free()
	print("REWARD_EGG_DONE ",JSON.stringify({"passed":passed,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"writes":writes,"gold":p.get("gold"),"wallet":W.ledger(p).get("balance"),"redemptions":p.get(E.SECRET_KEY,{})}));quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-secret-egg-proof-") and not FileAccess.file_exists(slot),"isolated actual expedition reward slot"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();revision=FileAccess.get_sha256(slot)
	var u=Disk.unpack_slot(Disk.read_json(slot).value);p=u.profile;world=u.world
	var before=p.duplicate(true);var gold=int(p.gold);var balance=int(W.ledger(p).balance);var pets=p.pets.size()
	if not ck(p[S.KEY].parcels.get(E.SECRET_PARCEL)==1 and not p.has(E.SECRET_KEY) and not p.inventory.has(E.SECRET_EGG) and not p[S.KEY].has("parcel_history"),"genuine one original unopened parcel on old secret schema, no paid crocodile egg"):done();return
	root.size=Vector2i(1120,665);page=preload("res://app/pet_expedition_page.gd").new();root.add_child(page);page.size=Vector2(1100,640);page.persist_profile=writer;page.setup(p,source,null,false);page._tab("rewards");await process_frame
	var model=E.source(source,page.logic.camp.births,true)
	if not ck(not model.secret_binding.is_empty() and model.secret_binding.egg==E.SECRET_EGG and model.secret_binding.type==E.SECRET_TYPE and model.secret_binding.basis.contains("no original parcel foreign key"),"actual reviewed old mapped package + identical description + original egg type evidence"):print(model.secret_binding);done();return
	var button=page.wrap.find_child("SecretOpenCroc",true,false)
	if not ck(button!=null and not button.disabled and not model.ledger(p).is_empty(),"actual reward control and old paid egg ledger both valid"):done();return
	button.pressed.emit();await process_frame;ck(page.confirm.visible,"actual review confirmation")
	page.confirm.get_cancel_button().pressed.emit();page.confirm.hide();await process_frame
	ck(p==before and writes==0,"cancel no parcel or egg moved")
	button.pressed.emit();await process_frame
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(slot)+".writing")
	page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot)+".writing")
	ck(p==before and writes==1,"actual disk lock preserves old parcel")
	page.wrap.find_child("SecretOpenCroc",true,false).pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var d=page.logic.ledger(p);var m=E.source(source,page.logic.camp.births,true)
	if not ck(d.parcels.is_empty() and p.inventory.get(E.SECRET_EGG)==1 and d.parcel_history.opened.get(E.SECRET_PARCEL)==1 and not m.ledger(p).is_empty() and int(p.gold)==gold and int(W.ledger(p).balance)==balance and p.pets.size()==pets,"actual 1 real parcel→1 actual inventory egg, no wallet or direct pet grant"):print(page.feedback,m.secret_binding,m.ledger(p));done();return
	var rd=p[E.SECRET_KEY]
	var nonce=rd.receipts.keys()[0]
	ck(E.secret_nonce(p,E.SECRET_EGG)==nonce and rd.receipts[nonce].hatch_serial==0 and not page.logic.egg_quote(p).ok,"exact receipt, consumed parcel cannot open again")
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile
	ck(not m.ledger(cold).is_empty() and cold.inventory.get(E.SECRET_EGG)==1 and m.secret_supply(cold,cold[E.KEY].receipts).count==1,"cold actual earned held inventory validates separate provenance")
	var fake=cold.duplicate(true);fake[E.SECRET_KEY].receipts[nonce].proof="c".repeat(64)
	ck(m.ledger(fake).is_empty(),"wrong reviewed proof rejected, no fake paid conversion")
	fake=cold.duplicate(true);fake.inventory[E.SECRET_EGG]=2
	ck(m.ledger(fake).is_empty(),"duplicate earned egg stock rejected")
	f=FileAccess.open(F.OVER,FileAccess.WRITE);f.store_string('{"seconds":2}');f.close()
	win=preload("res://app/family_hatch_window.gd").new();root.add_child(win);win.open(p,source,page.logic.camp.births,writer);await process_frame
	if not ck(win.hub.eligible_family(E.SECRET_EGG)=="海洋系","actual existing original four-family hatcher recognizes earned stock"):done();return
	win.use_one_held(E.SECRET_EGG,"confirm_first");await process_frame
	if not ck(not win.quote.is_empty() and win.quote.get("price")==0 and win.quote.get("route")=="held" and win.quote.get("egg")==E.SECRET_EGG,"real family hatch UI quote only consumes actual held item, not spirit"):print(win.msg.text);done();return
	win.confirm.pressed.emit();await process_frame
	var state=win.hub.state(p);var serial=int(p[E.SECRET_KEY].receipts[nonce].hatch_serial);var id="hatched_"+str(serial);var key=""
	for k in state.slots:
		if state.slots[k].id==id:key=k
	if not ck(key!="" and serial>0 and not p.inventory.has(E.SECRET_EGG) and int(p.gold)==gold and int(W.ledger(p).balance)==balance,"one earned egg consumed once into one actual original family bay"):print(win.msg.text);done();return
	var j=state.slots[key]
	ck(j.pet.birth6.acquired.secret_parcel_receipt==nonce and j.pet.birth6.uid==p[E.SECRET_KEY].receipts[nonce].hatch_uid and win.model.receipt_valid(p,j),"exact same redemption nonce bound to unique real hatch UID")
	var started=win.model.secret_supply(p,p[E.KEY].receipts)
	ck(int(started.count)==1 and int(started.started)==1 and not win.hub.quote(p,"海洋系",E.SECRET_EGG,1,"held").ok,"one original reward supply already consumed")
	await create_timer(2.5).timeout
	win.show_family("海洋系");win.pick_cell(int(key.get_slice(":",1)));win.claim.pressed.emit();await process_frame
	cold=Disk.unpack_slot(Disk.read_json(slot).value).profile
	if not ck(cold.pets.has(id) and cold.pets[id].type_id==E.SECRET_TYPE and cold.pets[id].birth6.uid==j.pet.birth6.uid and cold.pets[id].birth6.acquired.secret_parcel_receipt==nonce and cold.pets.size()==pets+1 and not cold.inventory.has(E.SECRET_EGG) and int(cold.gold)==gold and int(W.ledger(cold).balance)==balance,"cold actually incubated and claimed identical unique real Bawang pet, no direct gift or paid source"):print(win.msg.text);done();return
	ck(not win.hub.collect(cold,key,id,j.pet.birth6.uid).ok and not page.logic.egg_quote(cold).ok and not win.model.ledger(cold).is_empty(),"no duplicate parcel/egg/claim across existing paid ledger")
	done()
