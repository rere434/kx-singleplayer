extends RefCounted
## All user data is written under the project data folder, never in the asset root.
const VERSION := 1
static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {"ok":false,"absent":true,"message":"文件不存在"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {"ok":false,"message":"无法读取：" + path.get_file()}
	var j := JSON.new()
	if j.parse(f.get_as_text()) != OK: return {"ok":false,"message":"JSON 第 %d 行：%s" % [j.get_error_line(),j.get_error_message()]}
	if not j.data is Dictionary: return {"ok":false,"message":"预期 JSON 对象"}
	return {"ok":true,"value":j.data}
static func slot_artifacts(path:String)->bool:
	var full=ProjectSettings.globalize_path(path)
	return FileAccess.file_exists(full) or FileAccess.file_exists(full+".bak") or FileAccess.file_exists(full+".next") or DirAccess.dir_exists_absolute(full+".writing")
static func write_json(path:String,data:Dictionary)->Dictionary:
	return _guarded(path,data,false)
static func write_first_slot(path:String,data:Dictionary)->Dictionary:
	if slot_artifacts(path):return {"ok":false,"message":"本机已有角色、备份或待恢复的写档；没有覆盖。"}
	return _guarded(path,data,true)
static func _guarded(path:String,data:Dictionary,first:bool)->Dictionary:
	var at=ProjectSettings.globalize_path(path)
	var d=DirAccess.make_dir_recursive_absolute(at.get_base_dir())
	if d!=OK:return {"ok":false,"message":"无法建立存档父目录。"}
	# An atomic per-path directory guard is shared by creation and ordinary saves.
	var lockdir=at+".writing"
	if DirAccess.make_dir_absolute(lockdir)!=OK:return {"ok":false,"message":"已有写入或上次写入中断。请关闭其它实例，检查本机存档和 .writing 目录；未覆盖。"}
	var r:Dictionary
	if first and (FileAccess.file_exists(at) or FileAccess.file_exists(at+".bak") or FileAccess.file_exists(at+".next")):
		r={"ok":false,"message":"检测到已有档案或备份，拒绝首次建档。"}
	else:r=_write_locked(path,data)
	DirAccess.remove_absolute(lockdir)
	return r
static func _write_locked(path: String, data: Dictionary) -> Dictionary:
	var actual := ProjectSettings.globalize_path(path)
	var dir_err := DirAccess.make_dir_recursive_absolute(actual.get_base_dir())
	if dir_err != OK: return {"ok":false,"message":"不能创建本机存档目录"}
	var tmp := actual + ".next"
	var bak := actual + ".bak"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if f == null: return {"ok":false,"message":"不能写入临时文件"}
	f.store_string(JSON.stringify(data,"\t")); f.flush(); f.close()
	if not read_json(tmp).ok: return {"ok":false,"message":"临时文件复读未通过，没有覆盖现存文件"}
	if FileAccess.file_exists(actual):
		if FileAccess.file_exists(bak) and DirAccess.remove_absolute(bak)!=OK: return {"ok":false,"message":"旧备份不能更新"}
		if DirAccess.rename_absolute(actual,bak)!=OK: return {"ok":false,"message":"旧文件备份失败，不覆盖"}
	if DirAccess.rename_absolute(tmp,actual)!=OK:
		if FileAccess.file_exists(bak): DirAccess.rename_absolute(bak,actual)
		return {"ok":false,"message":"写入失败，已尝试恢复旧文件"}
	return {"ok":true}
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
	return {"ok":true,"profile":p,"world":v.world}
