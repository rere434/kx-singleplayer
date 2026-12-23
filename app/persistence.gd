extends RefCounted
## All user data is written under the project data folder, never in the asset root.
const VERSION := 1
# A number chooses a fixed path, never a player-supplied filename.
static func slot_path(i:int)->String:
	return "user://slot-%02d.json"%i if i>=1 and i<=6 else ""
static func _slot_arg(a:String)->bool:
	var n=a.strip_edges().to_lower().replace("_","-")
	return n.begins_with("--save-slot") or n.begins_with("-save-slot") or n.begins_with("-slot") or n.begins_with("--slot")
static func select_slot(user_args:PackedStringArray,engine_args:PackedStringArray)->Dictionary:
	var issue="档位参数无效。请只指定一次 --save-slot=1 至 6；Godot 参数须放在 -- 之后。没有读取或写入角色档。"
	for a in engine_args:
		if _slot_arg(a):return {"ok":false,"message":issue}
	var n:=1;var seen:=false
	for a in user_args:
		if not _slot_arg(a):continue
		if seen or not a.begins_with("--save-slot="):return {"ok":false,"message":issue}
		seen=true
		var value:=a.trim_prefix("--save-slot=")
		if value not in ["1","2","3","4","5","6","01","02","03","04","05","06"]:return {"ok":false,"message":issue}
		n=int(value)
	return {"ok":true,"number":n,"path":slot_path(n)}
static func slot_path_problem(path:String)->String:
	# Do not consume a redirected role/backup/temp/lock or truncate a stale .next.
	var dir=DirAccess.open("user://")
	if dir==null:return "无法打开本机存档目录。"
	var fname=path.get_file()
	for suffix in ["",".bak",".next",".writing"]:
		if dir.is_link(fname+suffix):return "档位文件或备份是重定向链接；没有读取或写入角色档。"
	if FileAccess.file_exists(path+".next") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)+".next"):return "检测到此档位上次未完成的临时文件 .next；没有覆盖。"
	if FileAccess.file_exists(path+".writing") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)+".writing"):return "当前档位正在写入或上次写入中断；请先退出其他实例检查此档，不操作其他档位。"
	return ""
static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {"ok":false,"absent":true,"message":"文件不存在"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {"ok":false,"message":"无法读取：" + path.get_file()}
	# The revision describes the VERY SAME bytes parsed, not a second open of a file
	# another process could have replaced between reading and hashing.
	var n=f.get_length();var raw=f.get_buffer(n);f.close()
	if raw.size()!=n:return {"ok":false,"message":"档案读取不完整；没有采用部分数据。"}
	var j := JSON.new()
	if j.parse(raw.get_string_from_utf8()) != OK: return {"ok":false,"message":"JSON 第 %d 行：%s" % [j.get_error_line(),j.get_error_message()]}
	if not j.data is Dictionary: return {"ok":false,"message":"预期 JSON 对象"}
	var h=HashingContext.new()
	if h.start(HashingContext.HASH_SHA256)!=OK or h.update(raw)!=OK:return {"ok":false,"message":"无法核对读取版本。"}
	return {"ok":true,"value":j.data,"sha256":h.finish().hex_encode()}
static func slot_artifacts(path:String)->bool:
	var full=ProjectSettings.globalize_path(path)
	return FileAccess.file_exists(full) or FileAccess.file_exists(full+".bak") or FileAccess.file_exists(full+".next") or FileAccess.file_exists(full+".writing") or DirAccess.dir_exists_absolute(full) or DirAccess.dir_exists_absolute(full+".bak") or DirAccess.dir_exists_absolute(full+".next") or DirAccess.dir_exists_absolute(full+".writing")
static func write_json(path:String,data:Dictionary)->Dictionary:
	return _guarded(path,data,false)
static func write_first_slot(path:String,data:Dictionary)->Dictionary:
	if slot_artifacts(path):return {"ok":false,"message":"本机已有角色、备份或待恢复的写档；没有覆盖。"}
	return _guarded(path,data,true)
static func _digest_valid(s:String)->bool:
	if s.length()!=64:return false
	for c in s:
		if c not in "0123456789abcdef":return false
	return true
## CAS under the SAME existing writer guard. Empty expected SHA means the
## slot was observed absent; never reinterpret it as "any version".
static func write_json_if_sha(path:String,data:Dictionary,expected_sha:String)->Dictionary:
	var valid=false
	for i in range(1,7):
		if path==slot_path(i):valid=true;break
	if not valid or (expected_sha!="" and not _digest_valid(expected_sha)):
		return {"ok":false,"code":"revision","message":"档位或已读取版本无效，没有覆盖。"}
	return _guarded(path,data,false,expected_sha)
static func _guarded(path:String,data:Dictionary,first:bool,expected_sha:Variant=null)->Dictionary:
	for i in range(1,7):
		if path==slot_path(i):
			var reason=slot_path_problem(path)
			if not reason.is_empty():return {"ok":false,"message":reason}
			break
	var at=ProjectSettings.globalize_path(path)
	var d=DirAccess.make_dir_recursive_absolute(at.get_base_dir())
	if d!=OK:return {"ok":false,"message":"无法建立存档父目录。"}
	# An atomic per-path directory guard is shared by creation and ordinary saves.
	var lockdir=at+".writing"
	if DirAccess.make_dir_absolute(lockdir)!=OK:return {"ok":false,"message":"已有写入或上次写入中断。请关闭其它实例，检查本机存档和 .writing 目录；未覆盖。"}
	var r:Dictionary
	if first and (FileAccess.file_exists(at) or FileAccess.file_exists(at+".bak") or FileAccess.file_exists(at+".next") or DirAccess.dir_exists_absolute(at) or DirAccess.dir_exists_absolute(at+".bak") or DirAccess.dir_exists_absolute(at+".next")):
		r={"ok":false,"message":"检测到已有档案或备份，拒绝首次建档。"}
	else:r=_write_locked(path,data,expected_sha)
	DirAccess.remove_absolute(lockdir)
	return r
static func _regular_absent(path:String)->bool:
	var d=DirAccess.open(path.get_base_dir())
	return d!=null and not d.is_link(path.get_file()) and not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path)
static func _same_original(actual:String,had_old:bool,old_sha:String)->bool:
	return FileAccess.get_sha256(actual)==old_sha if had_old else _regular_absent(actual)
static func _failed_own_temp(actual:String,tmp:String,had_old:bool,old_sha:String,tmp_sha:String,msg:String)->Dictionary:
	# This helper is ONLY called after this transaction created a formerly absent
	# temp under its own lock. Delete neither a preexisting artifact nor uncertain
	# recovery material. The old slot and exact temp bytes must still be intact.
	var d=DirAccess.open(tmp.get_base_dir())
	if _same_original(actual,had_old,old_sha) and _digest_valid(tmp_sha) and d!=null and not d.is_link(tmp.get_file()) and FileAccess.get_sha256(tmp)==tmp_sha:
		if DirAccess.remove_absolute(tmp)==OK:return {"ok":false,"message":msg+"；本次临时文件已安全清理，可在原界面重试。"}
	var suffix="；无法确认可安全清理，保留已有恢复文件，先检查本机档案。" if FileAccess.file_exists(tmp) or not _same_original(actual,had_old,old_sha) else ""
	return {"ok":false,"message":msg+suffix}
static func _write_locked(path:String,data:Dictionary,expected_sha:Variant=null)->Dictionary:
	var actual:=ProjectSettings.globalize_path(path);var tmp:=actual+".next";var bak:=actual+".bak"
	var d=DirAccess.open(actual.get_base_dir())
	if d==null or d.is_link(actual.get_file()) or d.is_link(bak.get_file()) or DirAccess.dir_exists_absolute(actual) or not _regular_absent(tmp):
		return {"ok":false,"message":"档位、备份或其他临时文件存在冲突；没有覆盖。"}
	var had_old=FileAccess.file_exists(actual);var old_sha=FileAccess.get_sha256(actual) if had_old else ""
	if had_old and not _digest_valid(old_sha):return {"ok":false,"message":"原文件不可读，未写入。"}
	if expected_sha!=null and (old_sha!=str(expected_sha) or (not had_old and not _regular_absent(bak))):
		return {"ok":false,"code":"conflict","message":"这个档位已在别处变动；未覆盖。请关闭其他实例并重新打开本档读取最新记录。"}
	var body=JSON.stringify(data,"	");var new_sha=body.sha256_text()
	var f:=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null:return {"ok":false,"message":"不能写入临时文件"}
	f.store_string(body);f.flush();var err=f.get_error();f.close()
	var tmp_sha=FileAccess.get_sha256(tmp)
	if err!=OK or tmp_sha!=new_sha or not read_json(tmp).ok:
		return _failed_own_temp(actual,tmp,had_old,old_sha,tmp_sha,"临时文件复读未通过，没有提交")
	if not _same_original(actual,had_old,old_sha):
		return _failed_own_temp(actual,tmp,had_old,old_sha,tmp_sha,"写入过程中原档出现外部改动，没有提交")
	if had_old:
		# Godot 4.6 rename replaces a regular destination when permitted. Do not
		# delete a good prior backup BEFORE attempting its replacement.
		if DirAccess.dir_exists_absolute(bak) or DirAccess.rename_absolute(actual,bak)!=OK:
			return _failed_own_temp(actual,tmp,had_old,old_sha,tmp_sha,"旧文件备份失败，不覆盖")
	if DirAccess.rename_absolute(tmp,actual)!=OK:
		# Restore only our exact previous slot and only if the target is vacant.
		if had_old and _regular_absent(actual) and FileAccess.get_sha256(bak)==old_sha:
			DirAccess.rename_absolute(bak,actual)
		return _failed_own_temp(actual,tmp,had_old,old_sha,tmp_sha,"写入失败，已检查旧文件恢复")
	return {"ok":true,"sha256":new_sha}
static func pack_slot(profile: Dictionary, world: Dictionary, root_version: String="") -> Dictionary:
	# Store logical asset names, never a machine-specific absolute root.
	return {"format":"kx.offline.save","format_version":VERSION,"saved_unix":int(Time.get_unix_time_from_system()),"asset_version":root_version,"profile":profile.duplicate(true),"world":world.duplicate(true)}
static func unpack_slot(v: Dictionary) -> Dictionary:
	if v.get("format","")!="kx.offline.save" or int(v.get("format_version",0))!=VERSION:
		return {"ok":false,"message":"无法识别的存档版本；已保留原文件"}
	if not v.get("profile") is Dictionary or not v.get("world") is Dictionary:
		return {"ok":false,"message":"缺少角色或世界字段；不会覆盖此档"}
	var p:Dictionary=v.profile
	if not p.get("pets") is Dictionary or not p.get("inventory") is Dictionary or not p.get("claimed") is Array or int(p.get("version",0))!=1:
		return {"ok":false,"message":"角色数据缺损或版本不兼容"}
	if p.has("created_role") and preload("res://game/role_creation.gd").get_role(p).is_empty():
		return {"ok":false,"message":"本机角色身份与门派/原生宠不符；原档已保留，不以示范队代替。"}
	var curve=preload("res://game/experience_progression.gd").marker(p)
	if not curve.ok:return {"ok":false,"message":curve.message}
	return {"ok":true,"profile":p,"world":v.world}
