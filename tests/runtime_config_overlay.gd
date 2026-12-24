extends SceneTree
const Path=preload("res://runtime/local_path.gd")
const Camera=preload("res://fx/source_camera_track.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const HUD=preload("res://app/battle_hud.gd")
var good=0;var bad=[]
func ck(v,msg):if v:good+=1
else:bad.append(msg);printerr("CLEAR_FILE_FAIL ",msg)
func _initialize():call_deferred("go")
func go():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var h=OS.get_environment("HOME");var root=h.path_join("layout")
	if not h.get_file().begins_with("kx-runtime-overlay-") or not src.is_absolute_path() or not DirAccess.dir_exists_absolute(root):quit(2);return
	var original={}
	for rel in ["ini/RoleCreateSel.dat","ini/GodLevelType.dat","ini/EudemonType.ini","ini/CameraTrack.ini","ini/HotKeySetting.ini","ini/sdb_tsv/MagicType.tsv"]:
		var p=Path.file(src,rel);if p=="":ck(false,"missing authorized fixture "+rel);done();return
		var clear=rel in ["ini/GodLevelType.dat","ini/EudemonType.ini","ini/HotKeySetting.ini","ini/sdb_tsv/MagicType.tsv"]
		var dst=root.path_join(rel.replace("ini/","ini_明文/") if clear else rel)
		original[rel]=FileAccess.get_sha256(p)
		if DirAccess.copy_absolute(p,dst)!=OK:ck(false,"isolated fixture copy "+rel);done();return
		if clear:
			var f=FileAccess.open(root.path_join(rel),FileAccess.WRITE);f.store_buffer(PackedByteArray([0,0,0,0,0,0]));f.close()
		var picked=Path.file(root,rel)
		ck(picked==dst and FileAccess.get_sha256(picked)==original[rel],"exact original read from split "+rel)
	var cap=preload("res://app/capture_page.gd").new();cap.root_path=root;cap.index_portraits()
	ck(cap.type_looks.size()>100 and cap.type_looks.get("301800")=="534","real capture screen portrait indexing uses 5670 overlay species -> appearance")
	cap.free();var c=Camera.new()
	ck(c.open(root).ok and not c.entries.is_empty() and c.skill_links.has("100003") and c.skill_links["100003"].size()==2,"real skill camera opens base route plus overlay 5670 table with actual I keys")
	ck(Yuan.read(root,"ini/GodLevelType.dat")==FileAccess.get_file_as_bytes(Path.file(src,"ini/GodLevelType.dat")) and Yuan.read(root,"ini/RoleCreateSel.dat")==FileAccess.get_file_as_bytes(Path.file(src,"ini/RoleCreateSel.dat")),"actual gameplay reader picks per-file sibling DAT + base DAT")
	var qb=FileAccess.get_file_as_bytes(Path.file(root,"ini/HotKeySetting.ini"))
	ck(qb.size()>10 and HUD.summon_default_key(qb.get_string_from_ascii())==HUD.summon_default_key(FileAccess.get_file_as_bytes(Path.file(src,"ini/HotKeySetting.ini")).get_string_from_ascii()),"actual summon-hotkey parser consumes original")
	for rel in original:
		ck(original[rel]==FileAccess.get_sha256(Path.file(src,rel)),"private source unchanged "+rel)
	for rel in ["ini","ini_明文","ini/sdb_tsv","ini/../version.dat","ini//CameraTrack.ini","ini/./CameraTrack.ini","ini/x:y","ini\\GodLevelType.dat"]:
		ck(Path.file(root,rel)=="","reject path/directory "+rel)
	for rel in ["ini/cross.dat","ini/wrong.dat","ini/linked.dat","ini/directorylink/b.dat","ini/duplicate.dat","ini/wrongfolder/b.dat"]:
		ck(Path.file(root,rel)=="","unsafe candidate must not choose base "+rel)
	ck(Path.file(root,"ani/unchanged.ani")==root.path_join("ani/unchanged.ani"),"non-ini file not redirected")
	ck(not Path.file(root,"ini/sdb_tsv/MagicType.tsv").begins_with(root.path_join("ini/")),"base binary remains base and intact")
	print("OVERLAY_CAMERA_ACTUAL ",JSON.stringify({"route_keys":c.entries.size(),"skill100003":c.skill_links.get("100003",[]),"sha":original["ini/sdb_tsv/MagicType.tsv"]}))
	done()
func done():print("RUNTIME_CONFIG_OVERLAY ",JSON.stringify({"passed":good,"errors":bad}));quit(0 if bad.is_empty() else 1)
