extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
const Potion=preload("res://game/double_experience_potion.gd")
const Batch=preload("res://game/spirit_shop_proof_batch.gd")
var calls=0
var failures=[]
var checks=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures.append(label);printerr("MALL_SOURCE_FAIL ",label)
	return ok
func done():
	print("MALL_SOURCE_GUARD ",JSON.stringify({"checks":checks,"errors":failures,"writes":calls}))
	quit(0 if failures.is_empty() else 1)
func _initialize():call_deferred("run")
func writer(_profile:Dictionary)->Dictionary:
	calls+=1;return {"ok":true}
func copy_overlay(root:String,file:String)->bool:
	var dir=root.path_join("ini_明文")
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_absolute(dir)!=OK:return false
	var old=root.path_join("ini").path_join(file);var target=dir.path_join(file)
	if FileAccess.file_exists(target):return false
	return DirAccess.copy_absolute(old,target)==OK
func run():
	var src="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-mall-bench-") and src.get_file().begins_with("kx-mall-scale-") and src.begins_with("/tmp/") and not DirAccess.dir_exists_absolute(src.path_join("ini_明文")),"isolated disposable source copy; no writes to real root"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var saved=p.duplicate(true)
	var b=Book.new();b.setup()
	if not ck(b.load_accessories(src).ok and b.load_quality(src).ok and b.load_additions(src) and b.load_sockets(src),"real verified sample tables in isolated copy"):done();return
	var model=Mall.new();var first=Batch.new(src)
	ck(first.socket_reusable(b.socket_source) and first.checked.size()==5,"full main+children proof dedup by five logical source files")
	if not ck(model.prepare(src,true,b) and is_same(model.socket.facts,b.socket_source) and model.goods.size()==431 and model.goods[Potion.LARGE_ID].route=="potion","verified reuse and actual route"):done();return
	var q=model.quote(p,Potion.LARGE_ID)
	if not ck(q.ok and copy_overlay(src,"EmoneyShop.dat"),"actual valid quote then exact same bytes new clear overlay"):done();return
	if not ck(not model.fresh(false) and not model.fresh(true) and not model.commit(p,q.token,writer).ok and p==saved and calls==0,"new relevant path invalidates purchase even when old file remains unchanged"):done();return
	if not ck(model.prepare(src,true,b) and model.source_files[1].path.contains("ini_明文") and model.fresh(true),"new legitimate overlay is freshly admitted"):done();return
	q=model.quote(p,Potion.LARGE_ID)
	if not ck(q.ok and copy_overlay(src,"statustype_outside_battle.ini"),"actual second valid quote then only consumer overlay"):done();return
	if not ck(model.fresh(true) and model.potion.fresh() and not model.commit(p,q.token,writer).ok and p==saved and calls==0,"consumer resolves current path, not merely old absolute file SHA"):done();return
	if not ck(model.prepare(src,true,b) and model.goods[Potion.LARGE_ID].route=="potion","fresh version of legitimate consumer source"):done();return
	var balance=Mall.ledger(p).balance;var old_quantity=p.inventory.get(Potion.LARGE_ID,0);q=model.quote(p,Potion.LARGE_ID)
	if not ck(q.ok and model.commit(p,q.token,writer).ok and Mall.ledger(p).balance==balance-29 and p.inventory[Potion.LARGE_ID]==old_quantity+1 and calls==1 and not model.commit(p,q.token,writer).ok and calls==1,"deep checked one actual consumer/debit; writer once; repeated token refused (in-memory controlled, original QA file untouched)"):done();return
	done()
