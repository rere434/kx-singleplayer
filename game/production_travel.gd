extends RefCounted
## Explicit single-player production-only link, not a server portal or an
## inferred NPC. Shared physical maps never grant the required logical domain.
const City=preload("res://game/native_production_counter.gd")
const Raw=preload("res://game/raw_collection.gd")
const Move=preload("res://game/cargo_movement.gd")
const Drop=preload("res://game/cargo_loss.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Reader=preload("res://world/source_reader.gd")
const Gate=preload("res://world/native_gate.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Maps=preload("res://world/map_labels.gd")
const Travel=preload("res://game/local_travel.gd")
const CFG="res://rules/production_travel.json"
const LOCAL="user://production_travel.local.json"
const C="1000"
const A="10481"
const PHYSICAL={"1000":"centercity03","10481":"pet021"}
const ALIASES={"1000":["1000","9000"],"10481":["10481","520","520000"]}
var root=""
var extra=""
var policy={}
var phase="idle"
var why=""
var missing=[]
var reader
var native
var flags
var processor
var raw
var terrains={}
var proof={}
var todo=[]
var checking=""
var candidate_index=0
var candidates=[]
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.size()!=4 or c.get("schema")!="kx.local-production-travel/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>1024:return {}
		var text=f.get_as_text();var a=JSON.parse_string(text)
		if not a is Dictionary or a.is_empty():return {}
		for k in a:
			if k=="schema" or not c.has(k) or text.count('"'+str(k)+'"')!=1:return {}
			c[k]=a[k]
	if not c.get("enabled") is bool or not c.get("allow_loaded_return") is bool or not Role._exact_int(c.get("station_radius"),1,20):return {}
	c.station_radius=int(c.station_radius);return c
func no(s:String)->Dictionary:return {"ok":false,"message":s}
func fail(s:String)->bool:phase="failed";why=s;return false
static func domain(s:Dictionary)->String:
	var d=str(s.get("known_travel_domain",""))
	return d if PHYSICAL.has(d) and s.get("map")==PHYSICAL[d] else ""
static func target(from:String)->String:return A if from==C else C if from==A else ""
func _no_original_route()->bool:
	# Conservative negative result: even a newly added, malformed mention of
	# the collection domain requires reviewing the actual native route first.
	var exact=RegEx.new();if exact.compile("(^|[^0-9])10481([^0-9]|$)")!=OK:return false
	for rel in ["ini/MapRelationInfo.ini","ini/Chgmap.ini"]:
		var p=reader.locate(rel)
		if p=="" or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>8388608:return false
		if exact.search(FileAccess.get_file_as_bytes(p).get_string_from_ascii())!=null:return false
	# If a future source actually exposes the missing service/route, review it
	# rather than silently prioritizing this local replacement.
	var nav=reader.locate("ini/MapDestination.ini")
	if nav=="" or FileAccess.get_size(nav)>8388608:return false
	if exact.search(FileAccess.get_file_as_bytes(nav).get_string_from_ascii())!=null:return false
	var npc=processor.parser._text(processor.parser._load("NpcID.dat"))
	return not npc.contains("采集大师") and not npc.is_empty()
func begin(source:String,supplement:String="",preflight_only:bool=false)->bool:
	root=source;extra=supplement;policy=config();phase="checking";why="";missing=[];terrains={};proof={};todo=[C,A];checking="";candidate_index=0;candidates=[]
	if policy.is_empty() or (not preflight_only and not policy.enabled):return fail("本机生产行旅默认关闭；在开发配置中明确开启。")
	reader=Reader.new();reader.open(root,extra)
	var primary=Reader.new();primary.open(root)
	raw=Raw.new();processor=City.new();native=Gate.new();flags=Maps.new()
	if not raw.prepare(root,true) or raw.domain!=A or raw.zone!=PHYSICAL[A] or not _city_name():return fail("原采集区名称、原物料或原城市标识未闭合。")
	if not processor.prepare(root) or processor.facts.size()!=2 or processor.physical!=PHYSICAL[C] or not native.read_tables(root) or not _no_original_route():return fail("原城市加工师或原转场表未核／发现新原路线线索。请核真原门，不猜采集大师。")
	flags.scan(root)
	if not flags.fresh():return fail("原地图与NPC旗标缺失。")
	for d in PHYSICAL:
		var aliases=native.by_file.get(PHYSICAL[d],[]).duplicate();aliases.sort()
		if native.maps.get(d)!=PHYSICAL[d] or aliases!=ALIASES[d] or flags.maps.get(d)!=PHYSICAL[d]:return fail("真实地图域/同皮实例对应变化；不猜图域。")
		var p=primary.locate("map/map/"+PHYSICAL[d]+".dmap")
		if p=="" or PHYSICAL[d] not in primary.ids():missing.append(PHYSICAL[d]+".DMap")
	if not missing.is_empty():return fail("缺主根实际原图 "+ "、".join(missing)+"；不使用其它地景。")
	if not _start_next():return false
	return true
func _city_name()->bool:
	var p=reader.locate("ini/map.dat")
	if p=="" or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>8388608:return false
	var text=raw._source_text("ini/map.dat")
	var city=[];var pet=[]
	for line in text.split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<2:continue
		if a[0]==C:city.append(a[1])
		if a[0]=="520":pet.append(a[1])
	return city==["仙隐城"] and pet==["拔刀鸡蛋宠乐园"]
func _start_next()->bool:
	if todo.is_empty():phase="ready";why="两实际地表、逻辑域、站位、连通及工作点均已核；这是单机路线，不是原作门。";return true
	checking=todo.pop_front();var t=Terrain.new();terrains[checking]=t;t.begin(reader,PHYSICAL[checking]);phase="checking"
	if t.phase=="failed":return fail(checking+" "+t.why)
	why=checking+" 逐块解码原地表";return true
func _avoid(d:String,t)->Array:
	var a=[t.start]
	for id in ALIASES[d]:
		for f in flags.flags.get(id,[]):a.append(f.cell)
		for list in [native.proof.route_cells,native.proof.steps]:
			for k in list:
				if k.get_slice(":",0)!=id:continue
				var xy=k.get_slice(":",1).split(",");a.append(Vector2i(int(xy[0]),int(xy[1])))
	for f in t.raw.get("props",[]):a.append(f.get("at",Vector2i(-1,-1)))
	if d==C:
		for f in processor.facts.values():a.append(Vector2i(f.cell[0],f.cell[1]))
	return a
static func work_points(g:Dictionary,origin:Vector2i)->Array:
	# Same deterministic local worksite policy as RawCollectionHost, when
	# arriving on true collection domain (no ordinary encounter portal).
	if not NativeValid(g,origin):return []
	var q=[origin];var seen={origin:0};var results=[];var j=0
	while j<q.size() and results.size()<8:
		var p:Vector2i=q[j];j+=1
		var candidate=seen[p]>=4
		for old in results:
			if p.distance_to(old)<2:candidate=false;break
		if candidate:results.append(p)
		if seen[p]>=15:continue
		for step in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var at=p+step
			if not seen.has(at) and Travel.on_mask(g,at):seen[at]=seen[p]+1;q.append(at)
	return results
static func NativeValid(g:Dictionary,p:Vector2i)->bool:return Gate.valid_landing(g,p)
func _make_candidates(d:String,t)->void:
	var anchor=Vector2i(252,272) if d==C else t.start
	var avoid=_avoid(d,t);candidates=[];candidate_index=0
	for ring in range(1,int(policy.station_radius)+1):
		for dy in range(-ring,ring+1):
			for dx in range(-ring,ring+1):
				if maxi(absi(dx),absi(dy))!=ring:continue
				var pt=anchor+Vector2i(dx,dy)
				if NativeValid(t.raw,pt) and not avoid.any(func(q):return Travel.nearby(pt,q,1)):candidates.append(pt)
func step(budget:int=8,time_us:int=4000):
	if phase=="checking":
		var t=terrains[checking];t.step(budget,time_us);why="%s 原地表 %d/%d解码"%[checking,t.decoded,t.files.size()]
		if t.phase=="failed":fail(checking+" "+t.why);return
		if t.phase=="ready":
			_make_candidates(checking,t);phase="finding";why="核验原连通站位；不把地表图块当成站位证据。"
		return
	if phase!="finding":return
	if candidate_index>=candidates.size():fail(checking+" 无兼顾实际可见地面、工作点及返程的安全站位。");return
	var t=terrains[checking];var pt:Vector2i=candidates[candidate_index];candidate_index+=1
	var goals=[t.start];var sites=[]
	if checking==C:
		for f in processor.facts.values():goals.append(Vector2i(f.cell[0],f.cell[1]))
	else:
		sites=work_points(t.raw,pt)
		if sites.size()!=8:return
		for p in sites:goals.append(p)
	var nav=Travel.new();var cache={};var pixels={}
	for goal in goals:
		if not NativeValid(t.raw,goal):return
		var path=Travel.path(t.raw,pt,goal);var reverse=Travel.path(t.raw,goal,pt)
		if path.is_empty() or reverse.is_empty() or not nav._leg_visible(t.raw,reader,path,cache,pixels) or not nav._leg_visible(t.raw,reader,reverse,cache,pixels):return
	var file=reader.locate("map/map/"+PHYSICAL[checking]+".dmap")
	var digest=FileAccess.get_sha256(file)
	if digest=="" or not t.unchanged():fail("实际地表在核验过程中变更。");return
	proof[checking]={"physical":PHYSICAL[checking],"station":pt,"digest":digest,"pixels":pixels,"work_sites":sites,"tile_references":t.total}
	_start_next()
func fresh()->bool:
	if phase!="ready" or proof.size()!=2 or policy!=config() or not flags.fresh() or not processor.fresh(true) or not raw.fresh():return false
	var n=Gate.new()
	if not n.read_tables(root) or n.tables!=native.tables:return false
	var current=Reader.new();current.open(root,extra)
	for d in proof:
		var q=proof[d];var t=terrains[d];var p=current.locate("map/map/"+q.physical+".dmap")
		if p=="" or FileAccess.get_sha256(p)!=q.digest or not t.unchanged():return false
		for file in q.pixels:
			var rel=""
			for base in [current.root,current.extra]:
				if base!="" and str(file).begins_with(base+"/"):rel=str(file).trim_prefix(base+"/");break
			if rel=="" or current.locate(rel)!=file or FileAccess.get_sha256(file)!=q.pixels[file]:return false
	return true
func cargo(p:Dictionary,from:String)->Dictionary:
	if policy.is_empty() or not policy.enabled or from not in [C,A] or raw==null or Rest.owner(p)=="" or not raw.settings.get("enabled",false) or not raw.fresh():return no("本机生产行旅/原生产资料或正式人物无效。")
	var s=Move.status(p);var l=raw.ledger(p)
	if not s.ok or l.is_empty() or (p.has(Raw.Production.KEY) and (not raw.production_ready or not raw.production.fresh())):return no("实际原车/原货记录未核，不能转场。")
	if from==C and s.cargo!=0:return no("去采集区只准空货。先在原城柜台加工；其他本机快捷转图仍受载货限制。")
	var uid=Drop.cart_uid(p,s.vehicle) if s.vehicle!="" else ""
	if s.cargo>0 and (from!=A or not policy.allow_loaded_return or not s.loaded or not Raw.Production.digest(uid)):return no("载货返城仅在明确开启本机专用路线、实际真UID车辆时允许。旧无UID或随身裸货不冒造。")
	return {"ok":true,"vehicle":s.vehicle,"uid":uid,"units":s.cargo,"ledger":l}
func world_ok(w,from:String,at_station:bool=true)->bool:
	if phase!="ready" or not proof.has(from) or not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or City.visitor(w):return false
	var s=w.state();var q=proof[from]
	if domain(s)!=from or s.get("source")!=root or s.get("supplement_root")!=extra or not s.get("external",false) or s.get("tour",false) or s.get("engaged",false) or s.get("jumping",false) or s.get("sword_flying",false) or s.get("steps_left",1)!=0 or w._travel_key!="" or w._mini or w._merchant_open() or not w._travel_persist.is_valid():return false
	if s.get("tile_references")!=q.tile_references or s.get("tile_present")!=q.tile_references or w._loaded_dmap!=q.digest or not w.is_reachable_cell(q.station):return false
	if PHYSICAL[target(from)] not in w._available or not w._travel_allowed(PHYSICAL[target(from)]):return false
	var pt=[int(q.station.x),int(q.station.y)]
	return not at_station or (s.cell==pt and s.poi_cell==pt and s.poi_domain==from and s.poi_npc_id=="" and w._feet.distance_to(w._xy(q.station))<0.5)
func walk(w,p:Dictionary)->Dictionary:
	var from=domain(w.state())
	var hold=cargo(p,from)
	if not hold.ok:return hold
	if not world_ok(w,from,false) or not fresh():return no("真实源域、地面或目标开放条件变更；请重核。")
	var pt:Vector2i=proof[from].station
	if w._cell!=pt and not w.move_to_cell(pt,false,false):return no("无法走到已核的本机站位。")
	w._apply_poi(from,pt,"◇ 本机生产行旅（非原NPC/门）","")
	return {"ok":true,"message":"走到实际本机站后，再打开生产行旅核对。","station":[pt.x,pt.y]}
func quote(w,p:Dictionary,slot:String)->Dictionary:
	var from=domain(w.state());var hold=cargo(p,from)
	if not hold.ok:return hold
	var aux=w.auxiliary_move_reason("production_travel")
	# The only exception is our specifically authorized, independently checked
	# loaded return. Do not ignore any different auxiliary restriction.
	if aux!="" and (hold.units<=0 or aux!=Move.reason(p)):return no(aux)
	if slot=="" or not world_ok(w,from,true) or not fresh():return no("需站在确切本机站位，原逻辑域、原地面和进度均有效。")
	return {"ok":true,"owner":Rest.owner(p),"slot":slot,"from":from,"to":target(from),"hold":hold,"before":p.duplicate(true),"cfg":policy.duplicate(true),"source":root,"extra":extra,"origin_sha":proof[from].digest,"destination_sha":proof[target(from)].digest}
func transfer(w,p:Dictionary,slot:String,t:Dictionary)->Dictionary:
	if not t.get("ok",false) or t.get("slot")!=slot or t.get("owner")!=Rest.owner(p) or not Compare.same_data(t.get("before"),p):return no("角色、原车/货或确认票已变；未换图。")
	var q=quote(w,p,slot)
	if not q.ok:return q
	if not Compare.same_data(q,t):return no("原路线、源或配置改变；未换图。")
	var to=q.to;var m=proof[to];var pt:Vector2i=m.station;var record={"map":m.physical,"cell":[pt.x,pt.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":to}
	if not w._install_map(m.physical,pt,to,terrains[to].raw,w._travel_persist.bind(record),reader,m.digest,false):return no("真实转场写入或地形复核失败，留原地。原货不动。")
	return {"ok":true,"message":"已到原逻辑域 "+to+" 的本机生产站。保留原车/原货、无额外物品或任务奖。"}
func summary()->Dictionary:
	var out={}
	for d in proof:
		var q=proof[d];var sites=[]
		for p in q.work_sites:sites.append([p.x,p.y])
		out[d]={"physical":q.physical,"station":[q.station.x,q.station.y],"tile_references":q.tile_references,"local_work_sites":sites}
	return {"phase":phase,"reason":why,"missing_original_maps":missing.duplicate(),"stations":out,"known_aliases":ALIASES,"documented_original_route":false,"is_local_only":true}
