extends RefCounted
## Explicit, user-authored encounter. No scripts, network, spawn inference, extra rewards or bundled client files.
const FILE="user://custom_fields.local.json"
const SCHEMA="kx.custom-fields/1"
const Native=preload("res://game/native_roster_discovery.gd")
const NativeStarter=preload("res://units/native_starter_models.gd")
const Reader=preload("res://world/source_reader.gd")
const Audit=preload("res://world/map_terrain_check.gd")
var phase:="new"
var why:=""
var map_id:=""
var root_path:=""
var extra_path:=""
var ids:Array=[]
var cfg_sig:=""
var probe
var pool
var art_hash:Dictionary={}
var looks:Array=[]
func stop(s:String)->bool:
	phase="failed";why=s;return false
static func read_cfg()->Dictionary:
	var base=DirAccess.open("user://")
	if base==null or not FileAccess.file_exists(FILE):return {"enabled":false,"maps":{},"error":""}
	if base.is_link(FILE.get_file()):return {"error":"配置只接受存档目录内的普通文件。"}
	var f=FileAccess.open(FILE,FileAccess.READ)
	if f==null or f.get_length()<2 or f.get_length()>32768:return {"error":"配置无法读取或超过32KiB。"}
	var raw=f.get_as_text();var d=JSON.parse_string(raw)
	if not d is Dictionary or d.size()!=3 or d.get("schema")!=SCHEMA or not d.get("enabled") is bool or not d.get("maps") is Dictionary or d.maps.size()>32:return {"error":"需要 schema、布尔 enabled 及至多32张 maps；不接收奖励、脚本或路径字段。"}
	var reader=Reader.new()
	for key in d.maps:
		var v=d.maps[key]
		if not reader.valid_stem(key) or key in ["fixture","training"] or not v is Array or v.size()!=2:return {"error":"填写物理地图名及两个原物种ID。"}
		for id in v:
			if not id is String or not id.is_valid_int() or id.length()>8 or int(id)<1 or str(int(id))!=id:return {"error":"物种ID须以字符串填写正整数，不能有路径、符号或前导零。"}
		if v[0]==v[1]:return {"error":"不能两次选择同一物种。"}
	return {"enabled":d.enabled,"maps":d.maps,"sig":raw.sha256_text(),"error":""}
static func hint(id:String)->Dictionary:
	var cfg=read_cfg()
	if cfg.get("error","")!="":return {"ok":false,"message":str(cfg.error)}
	if not cfg.enabled:return {"ok":false,"message":"自编遭遇已关闭。"}
	if not cfg.maps.has(id):return {"ok":false,"message":"此图未指定自编遭遇；普通探索不变。"}
	return {"ok":true,"ids":cfg.maps[id],"sig":cfg.sig}
func start(src:String,supplement:String,id:String)->bool:
	map_id=id;root_path=src;extra_path=supplement;art_hash.clear();looks.clear();why=""
	var cfg=hint(id)
	if not cfg.ok:return stop(cfg.message)
	ids=cfg.ids.duplicate();cfg_sig=cfg.sig
	var reader=Reader.new();reader.open(src,supplement)
	if id not in reader.ids():return stop("当前数据根没有实体 DMAP；表中提到、只有缩略图或仅在补充包都不能新增普通战。")
	probe=Audit.new();probe.begin(reader,id)
	if probe.phase=="failed":return stop(probe.why)
	phase="terrain";return true
func step():
	if phase=="terrain":
		probe.step(5,4000)
		if probe.phase=="failed":stop(probe.why);return
		if probe.phase!="ready":return
		pool=Native.new()
		# Never trust a user-writable result cache for an economic battle. Decode selected source art fresh.
		var begun=pool.begin(root_path,false)
		if not begun.ok:stop(begun.message);return
		for f in ["EudemonType.ini","monstertype.ini"]:
			var p=pool._codec._safe_file(["ini",f]);art_hash[p]=FileAccess.get_sha256(p)
		phase="index";return
	if phase=="index":
		pool.step(5)
		if pool.phase=="error":stop(pool.error);return
		if pool.phase!="ready":return
		for id in ids:
			if not pool.source_types.has(id) or pool.duplicate_types.has(id) or not pool.linked.has(id):stop("物种 "+id+" 在明文物种/怪物表中缺少唯一交叉记录。");return
			var t=pool.source_types[id]
			if t.look!=t.second_look:stop("物种 "+id+" 两项原外观不一致，不猜。");return
			var g=pool.local_groups.get(t.look,{})
			if g.is_empty() or not g.reasons.is_empty() or not id in g.eligible:stop("物种 "+id+" 缺原模型目录或源映射有冲突。");return
			if t.look in looks:stop("两席指向同一原外观；请选不同模型。");return
			looks.append(t.look)
			if not NativeStarter.applies(t.look):
				var files=["1.c3","1.dds"];for code in Native.CODES.values():files.append(str(code)+".c3")
				for n in files:
					var p=pool._codec._safe_file(["c3","monster",str(g.folder),n])
					if p.is_empty():stop("物种 "+id+" 缺少原网格/贴图/动作："+n);return
					var size_=FileAccess.get_size(p)
					if size_<1 or size_>Native.FILE_CAP:stop("物种 "+id+" 的文件大小不受支持："+n);return
					art_hash[p]=FileAccess.get_sha256(p)
			if not pool.enqueue(t.look):stop("原动作校验未能排入。");return
		phase="models";return
	if phase!="models":return
	pool.step(5)
	if pool.phase!="ready":return
	for type_id in ids:
		if not pool.rows.has(type_id):
			var t=pool.source_types[type_id];var g=pool.local_groups[t.look]
			stop("物种 %s：%s %s；拒绝临时替身。"%[type_id,str(g.get("why","")),str(g.get("missing",[]))]);return

	phase="ready";why="两个原主体、贴图与各自全部必需原动作均已实解。"
func current(src:String,supplement:String,id:String)->bool:
	if phase!="ready" or src!=root_path or supplement!=extra_path or id!=map_id:return stop("地点或资源已切换，请重新核验。")
	var cfg=hint(id)
	if not cfg.ok or cfg.sig!=cfg_sig or cfg.ids!=ids:return stop("自编配置已变化或关闭，未开战。")
	if not probe.unchanged():return stop("原地图或地表文件已变化，请重新核验。")
	for look in looks:
		if NativeStarter.applies(look) and not pool.source_current(look):return stop("原生首选身体/动作或来源选择表已变化，未开战。")
	var safe_reader=Reader.new();safe_reader.open(src,supplement)
	for path in art_hash:
		var rel=str(path).trim_prefix(src.trim_suffix("/")+"/")
		if safe_reader.locate(rel)!=path or FileAccess.get_sha256(path)!=art_hash[path]:return stop("明文物种、原模型、贴图或动作已变化，未开战。")
	return true
func make_battle(book,profile:Dictionary,sim,seed_:int,src:String,supplement:String,id:String,entry_environment:Dictionary={})->Dictionary:
	if not current(src,supplement,id):return {"ok":false,"message":why}
	if book==null or book.encounter.is_empty() or not profile.get("pets") is Dictionary:return {"ok":false,"message":"普通战角色与规则不可用。"}
	var next=preload("res://rules/rule_book.gd").new();book.snapshot_for_battle(next)
	if ids.size() not in [2,3] or not preload("res://game/local_battle_formation.gd").extend(next.encounter,ids.size()):return {"ok":false,"message":"不受支持的本机编队。"}
	for i in ids.size():
		var row=pool.rows[ids[i]];var foe=next.encounter.units[4+i]
		foe.name=row.name;foe.source_type=row.type_id;foe.source_appearance=row.avatar;foe.skills=[]
		if row.practice_skill!="" and next.catalog.skills.has(row.practice_skill):foe.skills=[row.practice_skill]
		next.encounter.enemy_auto[foe.id]=foe.skills+["attack"]
	var err=next._validate_encounter(next.encounter,next.catalog,ids.size())
	if not err.is_empty():return {"ok":false,"message":"普通战规则不兼容："+str(err)}
	sim.setup(next);sim.start(profile.duplicate(true),seed_,0,true,preload("res://game/pet_star_environment.gd").band_for_map(entry_environment,id))
	var avatars={};for who in sim.units:avatars[who]=sim.units[who].source_appearance
	var labels=[];for t in ids:labels.append(str(pool.rows[t].name))
	phase="consumed"
	return {"ok":true,"sim":sim,"avatars":avatars,"names":labels,"label":"玩家自编遭遇 · "+id+"　"+" / ".join(labels)}
