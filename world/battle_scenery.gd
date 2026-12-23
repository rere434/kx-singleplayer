extends RefCounted
## World→stage is an editable local art decision, not an original encounter claim.
const Paths=preload("res://runtime/local_path.gd")
const CFG="res://rules/battle_scenery.json"
const PATCH="user://battle_scenery.local.json"
const MAPS=["bamboo","southgate","hou-pk01","5topure05-01"]
const STAGES={"6000":[20001,2,"草地河岸"],"6010":[20004,3,"晶霞洞"],"6910":[20024,3,"蓬莱莲池"],"6990":[20030,3,"擂台"]}
static func load_selection(world:String)->Dictionary:
	var patch=null
	if FileAccess.file_exists(PATCH):
		var file=FileAccess.open(PATCH,FileAccess.READ)
		if not file or file.get_length()>4096:return {"ok":false,"error":"战场配置文件无法读取或过大"}
		patch=JSON.parse_string(file.get_as_text())
		if not patch is Dictionary:return {"ok":false,"error":"战场配置文件格式错误"}
	return select(world,JSON.parse_string(FileAccess.get_file_as_string(CFG)),patch)
static func select(world:String,cfg,patch=null)->Dictionary:
	if not cfg is Dictionary or cfg.get("schema")!="kx.battle-scenery/1" or not cfg.get("maps") is Dictionary or cfg.maps.size()!=MAPS.size():return {"ok":false,"error":"基础战场配置无效"}
	var maps=cfg.maps.duplicate()
	for m in MAPS:
		if not maps.has(m) or not STAGES.has(maps[m]):return {"ok":false,"error":"基础战场编号无效"}
	if patch!=null:
		if not patch is Dictionary or patch.size()!=2 or patch.get("schema")!="kx.battle-scenery/1" or not patch.get("maps") is Dictionary:return {"ok":false,"error":"本机覆盖格式无效"}
		for m in patch.maps:
			if not m in MAPS or not STAGES.has(patch.maps[m]):return {"ok":false,"error":"本机覆盖含未知地图或战场"}
			maps[m]=patch.maps[m]
	if world!="" and not world in MAPS:return {"ok":false,"error":"没有地图对应的战场"}
	var id=str(maps.get(world,"6000"))
	return {"ok":true,"id":id,"bg":STAGES[id][0],"parts":STAGES[id][1],"title":STAGES[id][2],"world":world}
static func checked_pair(root:String,id:String)->bool:
	if not STAGES.has(id):return false
	var pl="map/battle/"+id
	var m=Paths.file(root,pl+".bmap");var i=Paths.file(root,pl+".bini")
	if m=="" or i=="":return false
	var bf=FileAccess.open(m,FileAccess.READ);var inf=FileAccess.open(i,FileAccess.READ)
	if not bf or not inf or bf.get_length()<72 or bf.get_length()>16777216 or inf.get_length()<32 or inf.get_length()>524288:return false
	var b=bf.get_buffer(64);var head=inf.get_buffer(32).get_string_from_ascii().replace("\r","").split("\n")
	return b.slice(0,8)==PackedByteArray([84,81,68,77,65,80,0,0]) and b.decode_u32(8)==1 and b.decode_u32(28)==STAGES[id][0] and b.decode_u32(56)==11 and b.decode_u32(60)==17 and head.size()>=3 and head[0]=="[Bg]" and head[1]==str(STAGES[id][0])

# A legacy sample shipped only grassland geometry and no battle map directory.
# Preserve that exact mode, not a fallback for corrupt/scoped other stages.
static func legacy_no_folder(root:String)->bool:
	var dir=DirAccess.open(root)
	if dir==null:return false
	for component in ["map","battle"]:
		var matches=[]
		for n in dir.get_directories()+dir.get_files():
			if n.to_lower()==component:matches.append(n)
		if matches.is_empty():return true
		if matches.size()!=1 or dir.is_link(matches[0]) or not dir.dir_exists(matches[0]):return false
		dir=DirAccess.open(dir.get_current_dir().path_join(matches[0]))
		if dir==null:return false
	return false

# Only a single full-area track/no title is verified for these four source sections.
# Multi-region/multi-track variants need separate handling; never borrow another area's song.
static func music(root:String,id:String,paired:bool)->String:
	if not STAGES.has(id) or root.is_empty():return ""
	if not paired and id=="6000" and legacy_no_folder(root):
		return "music/BGM-Battle-grassland.ogg" # Old four-mesh/texture example's documented sole cue
	var reg=preload("res://world/region_music.gd").new()
	reg.reader.open(root)
	var sections=reg._ini("ini/MusicRegion.ini",true);var chosen="";var count=0
	for row in sections.values():
		if str(row.get("mapid",""))!=id:continue
		count+=1
		var r=reg._region(row)
		if r.is_empty() or r.rect!=Rect2i(0,0,1000,1000) or r.intro!="" or r.names.size()!=1:continue
		var file=Paths.file(root,r.names[0])
		if not file.is_empty():chosen="music/"+file.get_file()
	reg.free()
	return chosen if count==1 else ""
