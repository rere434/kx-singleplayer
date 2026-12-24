extends RefCounted
## The original cave (10089) and desert (2080) have domain-level adjacency
## hints but non-reciprocal route indices. This is a named LOCAL quest link,
## never an original server door. Exact domain and actual terrain are mandatory.
const Reader=preload("res://world/source_reader.gd")
const Native=preload("res://world/native_gate.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Maps=preload("res://world/map_labels.gd")
const Travel=preload("res://game/local_travel.gd")
const C="10089"
const D="2080"
const CAVE="5topure05-01"
const DESERT="newdesert"
const IDS=["3604","3605","3561","3558","3559"]
const CFG="res://rules/desert_story_link.json"
const LOCAL="user://desert_story_link.local.json"
var root=""
var extra=""
var reader
var native
var flags
var policy={}
var maps={}
var proof={}
var ready=false
var why=""
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not d is Dictionary or d.size()!=3 or d.get("schema")!="kx.local-desert-story-link/1":return {}
	var dir=DirAccess.open("user://")
	if not dir or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var p=JSON.parse_string(f.get_as_text())
		if not p is Dictionary:return {}
		for k in p:
			if k not in ["enabled","radius"]:return {}
			d[k]=p[k]
	if not d.get("enabled") is bool or not preload("res://game/role_creation.gd")._exact_int(d.get("radius"),1,12):return {}
	d.radius=int(d.radius);return d
func fail(s:String)->bool:ready=false;why=s;return false
func prepare(source:String,supplement:String,admitted:Dictionary,required:Dictionary,reuse:Dictionary={})->bool:
	root=source;extra=supplement;ready=false;why="";maps={};proof={};policy=config()
	if policy.is_empty() or not policy.enabled:return fail("本机剧情行旅关闭或参数无效；不改变原任务。")
	if admitted.get(C)!=CAVE or admitted.get(D)!=DESERT:return fail("古洞及西栖潭必须分别取得正式地图入口。")
	reader=Reader.new();reader.open(root,extra)
	var primary=Reader.new();primary.open(root)
	for id in [CAVE,DESERT]:
		if primary.locate("map/map/"+id+".dmap")=="" or id not in primary.ids():return fail("缺原主根实体 "+id+".dmap；不能以另图替换。")
	native=Native.new()
	if not native.read_tables(root) or native.maps.get(C)!=CAVE or native.maps.get(D)!=DESERT or native.by_file.get(CAVE,[])!=[C]:return fail("原古洞/沙漠域或三原表未通过。")
	var domains=native.by_file.get(DESERT,[]).duplicate();domains.sort()
	if domains!=["11321",D]:return fail("同实体原域集合有变化；不猜目标实例。")
	# Same existing reviewed link as 3551–3553. These two directional anchors
	# do NOT reciprocate by route index; keep explicit local route semantics.
	if native.proof.routes.get("10089-0",{})!={"cellx":"34","celly":"11","routeamount":"1","mapid0":"2080","routeindex0":"0"} or native.proof.routes.get("2080-5",{})!={"cellx":"184","celly":"126","routeamount":"1","mapid0":"10089","routeindex0":"5"}:return fail("原古洞↔2080域线索或原坐标变了；无新的原门证据。")
	flags=Maps.new();flags.scan(root)
	if not flags.fresh():return fail("原地图/NPC旗标无法复核。")
	for pair in [[C,CAVE,Vector2i(34,11)],[D,DESERT,Vector2i(184,126)]]:
		var dom=pair[0];var id=pair[1];var terrain=reuse.get(id)
		if terrain==null or terrain.id!=id or terrain.reader.root!=reader.root or terrain.reader.extra!=reader.extra or terrain.phase!="ready" or not terrain.unchanged():
			terrain=Terrain.new();terrain.begin(reader,id)
			while terrain.phase=="checking":terrain.step(256,100000)
		if terrain.phase!="ready" or not terrain.unchanged():return fail("原 "+id+" 地表未逐块通过："+terrain.why)
		var avoid=[]
		for f in flags.flags.get(dom,[]):avoid.append(f.cell)
		for f in terrain.raw.get("props",[]):avoid.append(f.get("at",Vector2i(-1,-1)))
		for table in [native.proof.route_cells,native.proof.steps]:
			for k in table:
				if k.get_slice(":",0)!=dom:continue
				var xy=k.get_slice(":",1).split(",")
				avoid.append(Vector2i(int(xy[0]),int(xy[1])))
		var goals=required.get(dom,[])
		if not goals is Array or goals.size()>4:return fail("原任务目标格集合无效。")
		for goal in goals:
			if not goal is Vector2i or not Native.valid_landing(terrain.raw,goal):return fail("原任务目标脚格不可安全抵达。")
		var m={"id":id,"terrain":terrain,"anchor":pair[2],"avoid":avoid,"goals":goals.duplicate()}
		maps[dom]=m
		if not station(dom,m):return fail("原 "+id+" 没有通向原目标与本机正常入口的可见安全站位。")
	ready=true;why="原古洞和西栖潭地表、任务目标与域已核。本机剧情行旅，非原R门。";return true
func station(dom:String,m:Dictionary)->bool:
	var raw=m.terrain.raw;var nav=Travel.new();var cache={};var need=[m.terrain.start]
	for point in m.goals:
		if point not in need:need.append(point)
	for ring in range(1,int(policy.radius)+1):
		for dy in range(-ring,ring+1):
			for dx in range(-ring,ring+1):
				if maxi(absi(dx),absi(dy))!=ring:continue
				var pos=m.anchor+Vector2i(dx,dy)
				if not Native.valid_landing(raw,pos) or m.avoid.any(func(a):return Travel.nearby(pos,a,1)):continue
				var stamps={};var ok=true
				for goal in need:
					var path=Travel.path(raw,pos,goal)
					if path.is_empty() or not nav._leg_visible(raw,reader,path,cache,stamps):ok=false;break
				if not ok:continue
				var file=reader.locate("map/map/"+m.id+".dmap")
				var digest=FileAccess.get_sha256(file) if file!="" else ""
				if digest=="":return false
				proof[dom]={"station":pos,"digest":digest,"pixels":stamps};return true
	return false
func fresh()->bool:
	if not ready or policy!=config() or proof.size()!=2 or not flags.fresh():return false
	var t=Native.new()
	if not t.read_tables(root) or t.tables!=native.tables:return false
	var current=Reader.new();current.open(root,extra)
	for dom in maps:
		var m=maps[dom];var rec=proof[dom];var path=current.locate("map/map/"+m.id+".dmap")
		if path=="" or FileAccess.get_sha256(path)!=rec.digest or not m.terrain.unchanged():return false
		for file in rec.pixels:
			var rel=""
			for base in [current.root,current.extra]:
				if base!="" and str(file).begins_with(base+"/"):rel=str(file).trim_prefix(base+"/");break
			if rel=="" or current.locate(rel)!=file or FileAccess.get_sha256(file)!=rec.pixels[file]:return false
	return true
static func domain(w:Dictionary)->String:
	if w.get("map","")==CAVE and w.get("known_travel_domain","") in ["",C]:return C
	if w.get("map","")==DESERT and w.get("known_travel_domain","")==D:return D
	return ""
static func needs(w:Dictionary,dest:String)->bool:
	if dest==D:return domain(w)!=D
	return dest==C and domain(w)==D
func decision(w,target:String)->Dictionary:
	var state:Dictionary=w.state()
	if not needs(state,target):return {"mode":"normal","ok":true}
	var cargo=w.auxiliary_move_reason("local_story") if w.has_method("auxiliary_move_reason") else ""
	if cargo!="":return {"mode":"blocked","ok":false,"reason":cargo}
	if not ready:return {"mode":"blocked","ok":false,"reason":why}
	if state.get("source","")!=root or state.get("supplement_root","").replace("\\","/").trim_suffix("/")!=extra.replace("\\","/").trim_suffix("/") or not state.get("external",false) or state.get("tour",true) or state.get("engaged",false) or state.get("steps_left",-1)!=0:return {"mode":"blocked","ok":false,"reason":"请在原图站定，再办理本机剧情行旅。"}
	var from=domain(state)
	if from=="":
		# Selecting a shared physical newdesert file cannot establish 2080.
		# Re-enter through the unique cave and explicitly confirmed local link.
		return {"mode":"via_cave","ok":target==D and w._available.has(CAVE) and w._travel_allowed(CAVE),"to":CAVE}
	var dest=maps[target].id
	if w._loaded_dmap!=proof[from].digest or not w._available.has(dest) or not w._travel_allowed(dest):return {"mode":"blocked","ok":false,"reason":"来源地图指纹或目标地图正式入口不符。"}
	var pt:Vector2i=proof[from].station
	if not w.is_reachable_cell(pt):return {"mode":"blocked","ok":false,"reason":"原当前连通区不能步行到本机行旅站。"}
	var here=state.cell==[pt.x,pt.y] and state.get("poi_cell",[])==[pt.x,pt.y] and state.get("poi_domain","")==from and state.get("poi_npc_id","")==""
	return {"mode":"cross" if here else "walk","ok":true,"from":from,"to":dest,"target":target,"station":[pt.x,pt.y]}
func route(w,target:String)->bool:
	var d=decision(w,target)
	if not d.ok or d.mode!="walk" or not fresh():return false
	var pt=Vector2i(d.station[0],d.station[1])
	if not w.move_to_cell(pt):return false
	w._apply_poi(d.from,pt,"◇ 本机剧情行旅（非原门）","");return true
func transfer(w,target:String)->bool:
	var d=decision(w,target)
	if not d.ok or d.mode!="cross" or not fresh() or not w._travel_persist.is_valid():return false
	var m=maps[target];var pos:Vector2i=proof[target].station
	var record={"map":m.id,"cell":[pos.x,pos.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":target}
	return w._install_map(m.id,pos,target,m.terrain.raw,w._travel_persist.bind(record),reader,proof[target].digest,false)
