extends SceneTree
## Independently mount actual production appearance page and persist an isolated real earned save.
## No test-only fund/portrait insertion, no original source modifications.
const A=preload("res://game/appearance_design.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var page;var slot=Disk.slot_path(1);var sig=""
var checks=0;var failed=[]
func _initialize():call_deferred("run")
func ck(ok:bool,t:String)->bool:
	if ok:checks+=1
	else:failed.append(t)
	return ok
func writer(candidate:Dictionary)->Dictionary:
	var r=Disk.write_json_if_sha(slot,Disk.pack_slot(candidate,world,"5670"),sig)
	print("APPEARANCE_WRITE ",JSON.stringify(r))
	if r.ok:sig=r.sha256
	return r
func done():
	if is_instance_valid(page):page.free()
	print("APPEARANCE_PAGE ",JSON.stringify({"passed":checks,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"receipt":A.state(p),"balance":Wallet.ledger(p).get("balance",-1)}));quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="):source=arg.trim_prefix("--source=")
		if arg.begins_with("--seed="):seed=arg.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-appearance-page-") and not FileAccess.file_exists(slot),"isolated test slot"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sig=FileAccess.get_sha256(slot)
	var cold=Disk.unpack_slot(Disk.read_json(slot).value);p=cold.profile;world=cold.world;var before_inventory=p.inventory.duplicate(true)
	if not ck(Wallet.ledger(p).balance==172 and not p.has(A.KEY),"real earned seed with no appearance"):done();return
	root.size=Vector2i(1280,760);page=preload("res://app/appearance_design_page.gd").new();root.add_child(page);page.size=Vector2(1200,730);page.persist_profile=writer;page.setup(p,source,"")
	await process_frame
	print("APPEARANCE_PAGE_FACES ",JSON.stringify({"decoded":page.originals_ready,"rows":page.ids.size(),"gaps":page.logic.faces.keys().filter(func(k):return page.logic.faces[k].get("texture")==null),"error":page.logic.error}))
	if not ck(page.originals_ready==16 and page.ids.size()==16 and page.logic.prices.face==138 and page.portrait.texture!=null and page.logic.faces[273].grey_declared_path=="data/playerface/273gray.dds","actual 16 unique female face DDS and 138 price"):done();return
	var male=p.duplicate(true);male.created_role.leader=1;male.created_role.avatar="player_0003";var m=A.new();var count=0
	if m.load_local(source,male):
		for id in m.faces:
			if m.faces[id].get("texture")!=null:count+=1
	if not ck(count==20 and m.faces[13].creation_flags==[0,1] and m.hair.size()==5,"actual20 male DDS; original duplicated13 retained flags without duplicate choice"):done();return
	page.next.pressed.emit();var id:int=page.ids[page.selected]
	if not ck(not page.save_btn.disabled and FileAccess.get_sha256(slot)==sig,"actual browsing is read-only"):done();return
	page.save_btn.pressed.emit()
	if not ck(page.verify.visible,"actual control requests confirmation"):done();return
	page.verify.get_cancel_button().pressed.emit();page.verify.hide();await process_frame
	if not ck(FileAccess.get_sha256(slot)==sig and Wallet.ledger(p).balance==172,"cancel preserves wallet and disk"):done();return
	page.save_btn.pressed.emit();await process_frame;var raw=FileAccess.get_sha256(slot)
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(slot)+".writing")
	page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot)+".writing")
	if not ck(FileAccess.get_sha256(slot)==raw and Wallet.ledger(p).balance==172,"actual lock no debit"):done();return
	page.save_btn.pressed.emit();await process_frame;print("APPEARANCE_PENDING ",JSON.stringify(page.pending));page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	print("APPEARANCE_RESULT_NOTE ",page.note.text)
	var current=Disk.unpack_slot(Disk.read_json(slot).value).profile;var wallet=Wallet.ledger(current)
	if not ck(wallet.balance==34 and wallet.purchase.id==str(id) and wallet.purchase.kind=="appearance_portrait" and A.state(current).face==id and current.inventory==before_inventory,"actual earned172→34 one charge, persists correct DDS, inventory unchanged"):done();return
	if not ck(page.save_btn.disabled and A.saved_texture(source,current,0)!=null and A.saved_texture(source,current,1)==null,"cold portrait source ready only for actual owner; already selected cannot pay"):done();return
	page.next.pressed.emit()
	ck(page.save_btn.disabled and FileAccess.get_sha256(slot)==sig,"remaining34 no alternative purchase")
	done()
