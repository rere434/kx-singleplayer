extends RefCounted
## A specifically reviewed single-player path, NOT a native door. Both exact
## directed references exist in 5670 but the route-index and step cells do
## not mutually authenticate. Never assign shared 6120 from a physical name.
const Gate=preload("res://world/native_gate.gd")
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Flags=preload("res://world/map_labels.gd")
const Travel=preload("res://game/local_travel.gd")
const Station=preload("res://quests/local_routes/desert_story_link.gd")
const Cat=preload("res://quests/bulk_native/catalog.gd")
const Contract=preload("res://quests/bulk_native/contract.gd")
const Move=preload("res://game/cargo_movement.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Disk=preload("res://app/persistence.gd")
const CFG="res://rules/cemetery_story_link.json"
const LOCAL="user://cemetery_story_link.local.json"
const U="2110"
const C="2120"
const PHYSICAL={U:"upgrade01",C:"cemetery"}
const ALIASES={U:[U],C:[C,"6120"]}
const DIRECTIONS={U:"2110-2",C:"2120-0"}
const ANCHORS={U:Vector2i(64,66),C:Vector2i(32,109)}
const EXPECTED={U:{"cellx":"64","celly":"66","routeamount":"1","mapid0":C,"routeindex0":"2"},C:{"cellx":"32","celly":"109","routeamount":"1","mapid0":U,"routeindex0":"0"}}
var root=""
var extra=""
var policy={}
var ready=false
var why=""
var missing=[]
var reader
var native
var flags
var catalog
var maps={}
var proof={}
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not d is Dictionary or d.size()!=3 or d.get("schema")!="kx.local-cemetery-story-link/1":return {}
	var ud=DirAccess.open("user://")
	if ud==null or ud.is_link(LOCAL.get_file()) or ud.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()<2 or f.get_length()>4096:return {}
		var text=f.get_as_text();var v=JSON.parse_string(text)
		if not v is Dictionary:return {}
		for k in v:
			if k not in ["enabled","radius"] or text.count('"'+k+'"')!=1:return {}
			d[k]=v[k]
	if not d.get("enabled") is bool or not Cat.number(d.get("radius"),1,20):return {}
	d.radius=int(d.radius);return d
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func fail(s:String)->bool:ready=false;why=s;return false
static func domain(state:Dictionary)->String:
	var f=str(state.get("map",""));var d=str(state.get("known_travel_domain",""))
	if f==PHYSICAL[U] and d in ["",U]:return U
	if f==PHYSICAL[C] and d==C:return C
	return ""
static func target(from:String)->String:return C if from==U else U if from==C else ""
static func sources_match(n)->bool:
	if n==null:return false
	for d in PHYSICAL:
		var aliases=n.by_file.get(PHYSICAL[d],[]).duplicate();aliases.sort()
		if n.maps.get(d)!=PHYSICAL[d] or aliases!=ALIASES[d] or n.proof.routes.get(DIRECTIONS[d],{})!=EXPECTED[d] or n.proof.proof(DIRECTIONS[d]).ok:return false
		# Verify the exact paired original one-direction hints, without ever
		# interpreting the three opaque Chgmap fields as destinations.
		var links=0
		for key in n.proof.routes:
			if key.get_slice("-",0)!=d:continue
			var r=n.proof.routes[key]
			for i in range(int(r.routeamount)):
				if r.get("mapid%d"%i)==target(d):links+=1
		if links!=1:return false
	return true
func prepare(source:String,supplement:String="",preflight_only:bool=false)->bool:
	root=source;extra=supplement;policy=config();maps={};proof={};missing=[];ready=false
	if policy.is_empty() or (not preflight_only and not policy.enabled):return fail("本机墓地行旅默认关闭；明确启用后才可使用。")
	reader=Reader.new();reader.open(root,extra)
	var primary=Reader.new();primary.open(root)
	native=Gate.new();flags=Flags.new();catalog=Cat.new()
	if not native.read_tables(root) or not sources_match(native):return fail("原2110/2120方向、唯一/共享域、缺互签证据改变；请优先核真正原R门。")
	flags.scan(root)
	if not flags.fresh() or not catalog.prepare(root,extra):return fail("原NPC或原任务表未核。")
	var root_task=catalog.rows.get("6597",{})
	for d in PHYSICAL:
		if flags.maps.get(d)!=PHYSICAL[d]:return fail("原域身份改变。")
		if primary.locate("map/map/"+PHYSICAL[d]+".dmap")=="" or PHYSICAL[d] not in primary.ids():missing.append("map/map/"+PHYSICAL[d]+".dmap")
	if root_task.is_empty() or root_task.previous!="0" or root_task.kind!="handoff" or root_task.item!="2011330" or root_task.start.get("domain")!=C or root_task.start.get("id")!="4072" or root_task.start.get("cell")!=[73,111] or root_task.end.get("domain")!=C or root_task.end.get("id")!="4073" or root_task.end.get("cell")!=[32,106]:return fail("原墓地根#6597身份/脚格或源物改变。")
	if not missing.is_empty():return fail("缺主根原地表 "+ "、".join(missing)+"；不借其它图。")
	# Reuse the existing checked station search, but maintain this route's
	# own source policy/proof. Explicitly check reverse path as well.
	var helper=Station.new();helper.root=root;helper.extra=extra;helper.reader=reader;helper.native=native;helper.flags=flags;helper.policy=policy
	for d in PHYSICAL:
		var id=PHYSICAL[d];var t=Terrain.new();t.begin(reader,id)
		while t.phase=="checking":t.step(256,100000)
		if t.phase!="ready" or not t.unchanged():return fail(id+" 原地表未完整实解："+t.why)
		var avoid=[t.start]
		for alias in ALIASES[d]:
			for f in flags.flags.get(alias,[]):avoid.append(f.cell)
			for table in [native.proof.route_cells,native.proof.steps]:
				for k in table:
					if k.get_slice(":",0)!=alias:continue
					var xy=k.get_slice(":",1).split(",");avoid.append(Vector2i(int(xy[0]),int(xy[1])))
		for f in t.raw.get("props",[]):avoid.append(f.get("at",Vector2i(-1,-1)))
		var goals=[Vector2i(73,111),Vector2i(32,106)] if d==C else []
		for pt in goals:
			if not Gate.valid_landing(t.raw,pt):return fail("原根任务NPC脚格不能安全到达")
		var m={"id":id,"terrain":t,"anchor":ANCHORS[d],"avoid":avoid,"goals":goals}
		if not helper.station(d,m):return fail(id+" 未核到原方向旁安全本机站及实际连通的任务脚格。")
		var q=helper.proof[d];var nav=Travel.new();var cache={}
		for pt in [t.start]+goals:
			var path=Travel.path(t.raw,pt,q.station)
			if path.is_empty() or not nav._leg_visible(t.raw,reader,path,cache,q.pixels):return fail(id+" 返程实际可见路径未通过。")
		maps[d]=m;proof[d]=q
	ready=true;why="双原地表及方向、可见安全站、#6597双NPC脚格均已核；仅本机行旅，不是原R门。";return true
func fresh()->bool:
	if not ready or policy!=config() or not flags.fresh() or not catalog.current() or proof.size()!=2:return false
	var n=Gate.new()
	if not n.read_tables(root) or n.tables!=native.tables or not sources_match(n):return false
	var r=Reader.new();r.open(root,extra)
	for d in proof:
		var q=proof[d];var m=maps[d];var f=r.locate("map/map/"+m.id+".dmap")
		if f=="" or FileAccess.get_sha256(f)!=q.digest or not m.terrain.unchanged():return false
		for file in q.pixels:
			var rel=""
			for base in [r.root,r.extra]:
				if base!="" and str(file).begins_with(base+"/"):rel=str(file).trim_prefix(base+"/");break
			if rel=="" or r.locate(rel)!=file or FileAccess.get_sha256(file)!=q.pixels[file]:return false
	return true
func actor_ok(p:Dictionary,w)->bool:
	var cargo=Move.status(p)
	return Contract.owner_valid(p) and Cat.number(p.get("level"),120,300) and cargo.ok and cargo.cargo==0 and w.auxiliary_move_reason("local_story")==""
func world_ok(w,from:String,at:bool)->bool:
	if not ready or not policy.enabled or not proof.has(from) or not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return false
	var s=w.state();var q=proof[from];var m=maps[from]
	if domain(s)!=from or s.get("source")!=root or str(s.get("supplement_root","")).replace("\\","/").trim_suffix("/")!=extra.replace("\\","/").trim_suffix("/") or not s.get("external",false) or s.get("tour",true) or s.get("engaged",true) or s.get("jumping",true) or s.get("sword_flying",true) or s.get("steps_left",1)!=0 or w._travel_key!="" or w._mini or w._merchant_open() or not w._travel_persist.is_valid():return false
	if s.get("tile_references")!=m.terrain.total or s.get("tile_present")!=m.terrain.total or w._loaded_dmap!=q.digest or not w.is_reachable_cell(q.station) or PHYSICAL[target(from)] not in w._available or not w._travel_allowed(PHYSICAL[target(from)]):return false
	var pt=[int(q.station.x),int(q.station.y)]
	return not at or (Compare.same_data(s.cell,pt) and Compare.same_data(s.poi_cell,pt) and s.poi_domain==from and s.poi_npc_id=="" and w._feet.distance_to(w._xy(q.station))<0.5)
func walk(w,p:Dictionary)->Dictionary:
	var from=domain(w.state())
	if not actor_ok(p,w) or not world_ok(w,from,false) or not fresh():return no("须本人正式120级、原域及双原地图通过，空货、站定；未移动。")
	var pt:Vector2i=proof[from].station
	if w._cell!=pt and not w.move_to_cell(pt,false,false):return no("原站格无法步行到达。")
	w._apply_poi(from,pt,"◇ 本机墓地行旅（非原R门）","")
	return {"ok":true,"message":"走到原方向旁本机站后，再点击墓地行旅并确认。"}
func quote(w,p:Dictionary,slot:String)->Dictionary:
	var from=domain(w.state())
	if not actor_ok(p,w) or not world_ok(w,from,true) or not fresh() or slot=="" or Disk.slot_path_problem(slot)!="" or not FileAccess.file_exists(slot):return no("本人、原站、前后地表、当前档或空货限制未满足。")
	var f=Disk.read_json(slot)
	if not f.ok:return no("原人物档不能读取。")
	return {"ok":true,"before":p.duplicate(true),"world":w.get_instance_id(),"from":from,"to":target(from),"slot":slot,"sha":f.sha256,"source":root,"extra":extra,"policy":policy.duplicate(),"origin_sha":proof[from].digest,"destination_sha":proof[target(from)].digest}
func transfer(w,p:Dictionary,slot:String,ticket:Dictionary)->Dictionary:
	var q=quote(w,p,slot)
	if not q.ok:return q
	if not Compare.same_data(q,ticket):return no("原角色、确认票、源、配置或实际档改变，未转场。")
	var to=q.to;var m=maps[to];var pt:Vector2i=proof[to].station
	var record={"map":m.id,"cell":[pt.x,pt.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":to}
	if not w._install_map(m.id,pt,to,m.terrain.raw,w._travel_persist.bind(record),reader,proof[to].digest,false):return no("原图或同档CAS未通过，留在原站。")
	return {"ok":true,"message":"已到原逻辑域 "+to+" 的本机行旅站；不发任何任务奖，不是原R门。"}
func summary()->Dictionary:
	var stations={}
	for d in proof:
		var q=proof[d];stations[d]={"physical":maps[d].id,"station":[q.station.x,q.station.y],"floor_refs":maps[d].terrain.total}
	return {"ready":ready,"message":why,"missing_primary_dmaps":missing,"stations":stations,"native_gate_verified":false,"local_only":true,"policy_enabled":policy.get("enabled",false)}
