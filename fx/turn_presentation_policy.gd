extends RefCounted
## Local presentation preference only. No simulator, save-slot, clocks or rewards.
const BASE="res://rules/presentation_policy.json"
const LOCAL="user://presentation.local.json"
const ENV="KX_PRESENTATION_MODE"
const SCHEMA="kx.local-battle-presentation/1"
const DEFAULT={"schema":SCHEMA,"mode":"native","tail_ms":240,"fast_ms":420,"missing_ms":420,"max_hold_ms":12000}
const LIMITS={"tail_ms":[100,1000],"fast_ms":[240,1200],"missing_ms":[240,1500],"max_hold_ms":[5000,20000]}
const Disk=preload("res://app/persistence.gd")

static func valid_patch(data:Variant)->bool:
	if not data is Dictionary:return false
	for key in data:
		var v=data[key]
		if key=="schema":
			if v!=SCHEMA:return false
		elif key=="mode":
			if v not in ["native","fast"]:return false
		elif LIMITS.has(key):
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)) or floor(float(v))!=float(v) or int(v)<LIMITS[key][0] or int(v)>LIMITS[key][1]:return false
		else:return false
	return true

static func _read(path:String,required:bool)->Dictionary:
	if not FileAccess.file_exists(path):return {"ok":not required,"data":{}}
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>2048:return {"ok":false}
	var j=JSON.new()
	if j.parse(f.get_as_text())!=OK or not valid_patch(j.data):return {"ok":false}
	# The packaged baseline always declares its schema. The unified local
	# tuning tool emits a field-only patch; an explicit schema must still
	# match (already checked by valid_patch).
	if required and j.data.get("schema","")!=SCHEMA:return {"ok":false}
	return {"ok":true,"data":j.data}

static func settings(use_override:bool=true)->Dictionary:
	var cfg=DEFAULT.duplicate(true)
	var b=_read(BASE,true);var dir=DirAccess.open("user://")
	var local={"ok":false} if dir!=null and dir.is_link(LOCAL.get_file()) else _read(LOCAL,false)
	var reason=""
	if not b.ok or b.get("data",{}).size()!=DEFAULT.size():reason="演出基表异常；使用明确安全默认。"
	else:cfg.merge(b.data,true)
	if not local.ok:reason="本机演出参数无效，未覆盖该文件；使用安全默认。";cfg=DEFAULT.duplicate(true)
	else:cfg.merge(local.data,true)
	cfg.valid=reason.is_empty()
	cfg.note=reason
	cfg.override=false
	if use_override and OS.has_environment(ENV):
		var value=OS.get_environment(ENV)
		if value in ["native","fast"]:cfg.mode=value;cfg.override=true
		else:cfg.valid=false;cfg.note="KX_PRESENTATION_MODE 只接受 native 或 fast；未使用该覆盖。"
	return cfg

static func save_mode(mode:String)->bool:
	if mode not in ["native","fast"]:return false
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(LOCAL.get_file()) or not Disk.slot_path_problem(LOCAL).is_empty():return false
	var local=_read(LOCAL,false)
	if not local.ok:return false
	var data=local.data.duplicate(true)
	data.mode=mode
	return Disk.write_json(LOCAL,data).get("ok",false)
