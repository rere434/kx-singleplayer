extends SceneTree
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
var passed=0;var failed=[]
func ck(ok:bool,msg:String):
	if ok:passed+=1
	else:failed.append(msg)
func _initialize():run.call_deferred()
func run():
	var source=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
	var proof=Role.new();proof.load_local(source)
	if proof.schools.size()!=6:ck(false,"requires six actual original source schools");done();return
	var tmp=DirAccess.create_temp("kx-local-plaintext-overlay-fixture-")
	if tmp==null:ck(false,"new isolated test dir");done();return
	var root=tmp.get_current_dir();var original=Codec.new();original.root_path=source
	for rel in ["ini","ini_明文","ani","data/eudemonface","ini_明文/sdb_tsv"]:
		tmp.make_dir_recursive(rel)
	var copied=[]
	for rel in ["version.dat","ani/EudemonFace.ani","ini/UserManualPointConfigScenario.ini","ini/EudemonType.ini","data/eudemonface/00482.dds","data/eudemonface/00536.dds","data/eudemonface/00404.dds","data/eudemonface/00414.dds","data/eudemonface/00533.dds","data/eudemonface/00251.dds"]:
		var path=original._safe_file(Array(rel.split("/")))
		if path=="" or DirAccess.copy_absolute(path,root.path_join(rel))!=OK:ck(false,"copy authorized fixture "+rel);done();return
	for name_ in ["RoleCreateSel.dat","RoleCreateEudemonSel.dat"]:
		var rel="ini/"+name_;var path=original._safe_file(Array(rel.split("/")))
		if path=="" or DirAccess.copy_absolute(path,root.path_join("ini_明文/"+name_))!=OK:ck(false,"copy exact plaintext fixture "+name_);done();return
		var f=FileAccess.open(root.path_join(rel),FileAccess.WRITE)
		if f==null:ck(false,"temporary binary stand-in");done();return
		var b=PackedByteArray();b.resize(int(FileAccess.get_file_as_bytes(path).size()));b.fill(0);f.store_buffer(b);f.close();copied.append(rel)
	var db=Codec.new();db.root_path=root
	var before={}
	for rel in copied:before[rel]=FileAccess.get_sha256(root.path_join(rel))
	var r=Role.new();var result=r.load_local(root)
	ck(result.ok and r.schools.size()==6,"real original six school admissions from sibling, ignoring binary placeholders")
	for rel in copied:ck(r.diagnostics.files[rel].resolved_source=="ini_明文" and r.diagnostics.files[rel].status=="readable" and before[rel]==FileAccess.get_sha256(root.path_join(rel)),"exact plaintext selected, original binary unchanged "+rel)
	ck(r.diagnostics.files["ini/EudemonType.ini"].resolved_source=="ini" and r.diagnostics.files["ini/UserManualPointConfigScenario.ini"].resolved_source=="ini","no sibling file means native plain ini fallback per file")
	ck(db._safe_file(["ani","EudemonFace.ani"]).ends_with("/ani/EudemonFace.ani") and db._safe_file(["ini","..","version.dat"])=="","non-config paths unchanged, traversal denied")
	var path=original._safe_file(["ini","sdb_tsv","MagicType.tsv"])
	if path=="" or DirAccess.copy_absolute(path,root.path_join("ini_明文/sdb_tsv/MagicType.tsv"))!=OK:ck(false,"actual original skill table fixture");done();return
	ck(db._safe_file(["ini","sdb_tsv","MagicType.tsv"]).ends_with("/ini_明文/sdb_tsv/MagicType.tsv"),"original TSV logical path resolves sibling")
	# Only mutate the isolated fixture. Raw binary must remain rejected if the
	# known plaintext source is not available; no invented defaults or cipher.
	tmp.rename("ini_明文/RoleCreateSel.dat","ini_明文/RoleCreateSel.dat.fixture-disabled")
	var missing=Role.new();missing.load_local(root)
	ck(missing.schools.is_empty() and missing.diagnostics.files["ini/RoleCreateSel.dat"].status=="binary_or_utf16" and missing.diagnostics.files["ini/RoleCreateSel.dat"].resolved_source=="ini","missing actual plaintext leaves original source gated")
	ck(not r.report_text().contains(root) and not r.report_text().contains(source),"diagnostic no absolute paths")
	done()
func done():
	print("LOCAL_PLAINTEXT_OVERLAY ",JSON.stringify({"passed":passed,"failed":failed,"scope":"original source read-only + isolated binary stand-ins, no client decryption or save mutation"}))
	quit(0 if failed.is_empty() else 1)
