extends SceneTree
## Small read-only copy of owner-supplied original portrait/config files,
## not a source tree modification; actual earned seed used without mutation.
const A=preload("res://game/appearance_design.gd")
const W=preload("res://game/local_spirit_shop.gd")
const DB=preload("res://runtime/content_db.gd")
var checks=0;var errors=[]
func _initialize():call_deferred("run")
func ck(b:bool,t:String)->bool:
	if b:checks+=1
	else:errors.append(t)
	return b
func fail_write(_next:Dictionary)->Dictionary:return {"ok":false}
func done():
	print("APPEARANCE_LOGIC ",JSON.stringify({"passed":checks,"failed":errors}));quit(0 if errors.is_empty() else 1)
func run():
	var src="";var seed="";var dst=OS.get_environment("KX_APPEARANCE_FIXTURE")
	for t in OS.get_cmdline_user_args():
		if t.begins_with("--source="):src=t.trim_prefix("--source=")
		if t.begins_with("--seed="):seed=t.trim_prefix("--seed=")
	if not ck(dst.is_absolute_path() and dst.get_file().begins_with("kx-appearance-fixture-") and DirAccess.get_files_at(dst).is_empty() and DirAccess.get_directories_at(dst).is_empty(),"new private fixture"):done();return
	var source=DB.new();source.root_path=src;var data=JSON.parse_string(FileAccess.get_file_as_string(seed));var p=data.profile
	var original=p.duplicate(true)
	if not ck(W.ledger(p).balance==172 and not p.has(A.KEY),"actual earned seed"):done();return
	for rel in ["version.dat","ini/ChangeLook.ini","ini/RoleDIYLook.dat","ini/HairBuyInfo.dat","ani/PlayerFace.Ani","data/playerface/203.dds"]:
		var path=source._safe_file(Array(rel.split("/")));DirAccess.make_dir_recursive_absolute(dst.path_join(rel.get_base_dir()))
		if not ck(path!="" and DirAccess.copy_absolute(path,dst.path_join(rel))==OK,"read-only source copy "+rel):done();return
	var m=A.new()
	if not ck(m.load_local(dst,p) and m.faces.size()==16 and m.faces[203].texture!=null and m.faces[206].get("texture")==null,"exact 203 file decoded; 206 missing not borrowed"):done();return
	var q=m.quote(p,203)
	if not ck(q.ok and q.price==138 and not m.quote(p,206).ok and not m.quote(p,13).ok,"only correct actual portrait and original price"):done();return
	ck(not m.apply(p,q,fail_write).ok and p==original,"failed writer unchanged wallet/portrait")
	var fake=q.duplicate(true);fake.price=1
	ck(not m.apply(p,fake,fail_write).ok and p==original,"tampered quote refused; no cheaper service")
	var price_path=dst.path_join("ini/ChangeLook.ini");var raw=FileAccess.get_file_as_bytes(price_path)
	var f=FileAccess.open(price_path,FileAccess.WRITE);f.store_buffer(raw);f.store_string("\n; local fixture change");f.close()
	ck(not m.apply(p,q,fail_write).ok and p==original,"source changes invalidate already quoted cost")
	f=FileAccess.open(price_path,FileAccess.WRITE);f.store_buffer(raw);f.close()
	var dds_path=dst.path_join("data/playerface/203.dds");var im=FileAccess.get_file_as_bytes(dds_path)
	f=FileAccess.open(dds_path,FileAccess.WRITE);f.store_buffer(im);f.store_8(1);f.close()
	ck(not m.apply(p,q,fail_write).ok and p==original,"image changes invalidate previously quoted face")
	f=FileAccess.open(dds_path,FileAccess.WRITE);f.store_buffer(im);f.close()
	# The exact project supports separate plaintext ini overlay. Never mutate real resources.
	DirAccess.make_dir_recursive_absolute(dst.path_join("ini_明文"));var effective=dst.path_join("ini_明文/ChangeLook.ini")
	DirAccess.copy_absolute(price_path,effective)
	f=FileAccess.open(price_path,FileAccess.WRITE);f.store_buffer(PackedByteArray([0,1,2]));f.close()
	var fresh=A.new()
	ck(fresh.load_local(dst,p) and fresh.quote(p,203).ok and fresh.stamps["ini/ChangeLook.ini"].path==effective,"local plaintext overlay wins; ciphertext not altered")
	ck(not m.apply(p,q,fail_write).ok and p==original,"old effective path change invalidates quote")
	var same=p.duplicate(true);same[A.KEY]={"v":1,"owner":"some other role","face":203,"path":"data/playerface/203.dds","source_version":"5670"}
	ck(not fresh.quote(same,203).ok,"invalid preexisting owner receipt not overwritten")
	var malformed=p.duplicate(true);malformed[W.KEY].purchase["kind"]="unknown_external_service"
	ck(W.ledger(malformed).is_empty(),"new wallet service kinds allowlist only")
	var settings=FileAccess.open(A.LOCAL,FileAccess.WRITE);settings.store_string('{"enabled":false}');settings.close()
	ck(not fresh.quote(p,203).ok and not A.new().load_local(dst,p),"disabled configuration does not debit")
	done()
