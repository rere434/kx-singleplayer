extends RefCounted
## New independent option wrapping the already reviewed cave/desert station
## planner. Origin/target remain exact original logical domains 10089 / 2080.
## This never treats their non-reciprocal route indices as an original R gate.
const Common=preload("res://quests/local_routes/desert_story_link.gd")
const Gate=preload("res://world/native_gate.gd")
const Reader=preload("res://world/source_reader.gd")
const Travel=preload("res://game/local_travel.gd")
const Cat=preload("res://quests/bulk_native/catalog.gd")
const Contract=preload("res://quests/bulk_native/contract.gd")
const Move=preload("res://game/cargo_movement.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Disk=preload("res://app/persistence.gd")
const CFG="res://rules/dragon_gate_story_link.json"
const LOCAL="user://dragon_gate_story_link.local.json"
const U="10089"
const C="2080"
const PHYSICAL={U:"5topure05-01",C:"newdesert"}
const DIRECTION={U:"10089-0",C:"2080-5"}
const EXPECTED={U:{"cellx":"34","celly":"11","routeamount":"1","mapid0":C,"routeindex0":"0"},C:{"cellx":"184","celly":"126","routeamount":"1","mapid0":U,"routeindex0":"5"}}
var root=""
var extra=""
var policy={}
var ready=false
var why=""
var missing=[]
var proof={}
var plan
var catalog
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not d is Dictionary or d.size()!=2 or d.get("schema")!="kx.local-dragon-gate-link/1":return {}
	var ud=DirAccess.open("user://")
	if ud==null or ud.is_link(LOCAL.get_file()) or ud.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()<2 or f.get_length()>4096:return {}
		var raw=f.get_as_text();var a=JSON.parse_string(raw)
		if not a is Dictionary:return {}
		for k in a:
			if k!="enabled" or raw.count('"enabled"')!=1:return {}
			d[k]=a[k]
	return d if d.get("enabled") is bool else {}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func fail(s:String)->bool:ready=false;why=s;return false
static func domain(s:Dictionary)->String:return Common.domain(s)
static func target(from:String)->String:return C if from==U else U if from==C else ""
static func exact_directions(n)->bool:
	if n==null:return false
	for d in PHYSICAL:
		if n.maps.get(d)!=PHYSICAL[d] or n.proof.routes.get(DIRECTION[d],{})!=EXPECTED[d] or n.proof.proof(DIRECTION[d]).ok:return false
		var aliases=n.by_file.get(PHYSICAL[d],[]).duplicate();aliases.sort()
		if aliases!=([U] if d==U else ["11321",C]):return false
		var hits=0
		for key in n.proof.routes:
			if key.get_slice("-",0)!=d:continue
			var r=n.proof.routes[key]
			for i in range(int(r.routeamount)):
				if r.get("mapid%d"%i)==target(d):hits+=1
		if hits!=1:return false
	return true
func prepare(source:String,supplement:String="",preflight_only:bool=false)->bool:
	root=source;extra=supplement;policy=config();ready=false;missing=[];proof={};plan=null
	if policy.is_empty() or (not preflight_only and not policy.enabled):return fail("龙门关独立本机行旅默认关闭。")
	var n=Gate.new()
	if not n.read_tables(root) or not exact_directions(n):return fail("10089/2080原方向或物理域证据变化；如有原真门应优先核原R。")
	catalog=Cat.new()
	if not catalog.prepare(root,extra):return fail("原任务、原NPC及版本源未核。")
	var roots={"6556":["4183",[94,148],"4183",[94,148]],"6578":["4080",[128,138],"4088",[129,48]]}
	for id in roots:
		var r=catalog.rows.get(id,{});var e=roots[id]
		if r.is_empty() or r.previous!="0" or r.start.get("domain")!=C or r.end.get("domain")!=C or r.start.get("id")!=e[0] or r.start.get("cell")!=e[1] or r.end.get("id")!=e[2] or r.end.get("cell")!=e[3]:return fail("原两支龙门关根确切任务端点未核。")
	var primary=Reader.new();primary.open(root)
	for d in PHYSICAL:
		var id=PHYSICAL[d]
		if primary.locate("map/map/"+id+".dmap")=="" or id not in primary.ids():missing.append("map/map/"+id+".dmap")
	if not missing.is_empty():return fail("缺原主根实体 "+ "、".join(missing)+"；不以其它地图替代。")
	plan=Common.new()
	# Existing two-direction station planner snapshots both exact original
	# tables and real complete terrain. The old common radius/config stays
	# effective; our separate explicit switch never overrides it.
	var goals=[Vector2i(94,148),Vector2i(109,137),Vector2i(128,138),Vector2i(129,48)]
	if not plan.prepare(root,extra,PHYSICAL,{U:[],C:goals}):return fail(plan.why)
	for d in PHYSICAL:
		var m=plan.maps[d];var q=plan.proof[d];var way=Travel.new();var cache={}
		for pt in [m.terrain.start]+m.goals:
			var path=Travel.path(m.terrain.raw,pt,q.station)
			if path.is_empty() or not way._leg_visible(m.terrain.raw,plan.reader,path,cache,q.pixels):return fail("原返回本机站的实际可见地表未核。")
	proof=plan.proof;ready=true;why="古洞/龙门关原完整地表、双方向和两原根脚格已核。此为本机行旅，不是原R门。";return true
func fresh()->bool:
	return ready and policy==config() and catalog.current() and plan!=null and plan.fresh() and exact_directions(plan.native)
func actor_ok(p:Dictionary,w)->bool:
	# Route itself has no evidenced original level gate. Each task checks
	# its own exact original 62–82 / 66–86 range, not a global imposed cap.
	var cargo=Move.status(p)
	return Contract.owner_valid(p) and cargo.ok and cargo.cargo==0 and w.auxiliary_move_reason("local_story")==""
func world_ok(w,from:String,at:bool)->bool:
	if not ready or not policy.enabled or not proof.has(from) or not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return false
	var s=w.state();var q=proof[from];var m=plan.maps[from]
	if domain(s)!=from or s.get("source")!=root or str(s.get("supplement_root","")).replace("\\","/").trim_suffix("/")!=extra.replace("\\","/").trim_suffix("/") or not s.get("external",false) or s.get("tour",true) or s.get("engaged",true) or s.get("jumping",true) or s.get("sword_flying",true) or s.get("steps_left",1)!=0 or w._travel_key!="" or w._mini or w._merchant_open() or not w._travel_persist.is_valid():return false
	if s.get("tile_references")!=m.terrain.total or s.get("tile_present")!=m.terrain.total or w._loaded_dmap!=q.digest or not w.is_reachable_cell(q.station) or PHYSICAL[target(from)] not in w._available or not w._travel_allowed(PHYSICAL[target(from)]):return false
	var pt=[q.station.x,q.station.y]
	return not at or (Compare.same_data(s.cell,pt) and Compare.same_data(s.poi_cell,pt) and s.poi_domain==from and s.poi_npc_id=="" and w._feet.distance_to(w._xy(q.station))<.5)
func walk(w,p:Dictionary)->Dictionary:
	var from=domain(w.state())
	if not actor_ok(p,w) or not world_ok(w,from,false) or not fresh():return no("需真实本人、双图和原域、站定空货；未移动。")
	var pt:Vector2i=proof[from].station
	if w._cell!=pt and not w.move_to_cell(pt,false,false):return no("原站格不能步行到达。")
	w._apply_poi(from,pt,"◇ 本机龙门关行旅（非原R门）","")
	return {"ok":true,"message":"走到原方向旁本机站，再打开龙门关行旅确认。"}
func quote(w,p:Dictionary,slot:String)->Dictionary:
	var from=domain(w.state())
	if not actor_ok(p,w) or not world_ok(w,from,true) or not fresh() or slot=="" or Disk.slot_path_problem(slot)!="" or not FileAccess.file_exists(slot):return no("真实本人、原站、双源地表或档位限制未满足。")
	var f=Disk.read_json(slot)
	if not f.ok:return no("实际人物档不能读取。")
	return {"ok":true,"before":p.duplicate(true),"world":w.get_instance_id(),"from":from,"to":target(from),"slot":slot,"sha":f.sha256,"source":root,"extra":extra,"policy":policy.duplicate(),"origin_sha":proof[from].digest,"destination_sha":proof[target(from)].digest}
func transfer(w,p:Dictionary,slot:String,ticket:Dictionary)->Dictionary:
	var q=quote(w,p,slot)
	if not q.ok:return q
	if not Compare.same_data(q,ticket):return no("原人物、实际档或确认/原源改变，未转场。")
	if not plan.transfer(w,q.to):return no("原双图或写档未通过，保持原站；不发奖。")
	return {"ok":true,"message":"已到原逻辑域 "+q.to+" 本机行旅站；无额外任务或奖项。"}
func summary()->Dictionary:
	var stations={}
	for d in proof:
		var q=proof[d];stations[d]={"physical":PHYSICAL[d],"station":[q.station.x,q.station.y],"floor_refs":plan.maps[d].terrain.total}
	return {"ready":ready,"message":why,"missing_primary_dmaps":missing,"stations":stations,"native_gate_verified":false,"local_only":true,"policy_enabled":policy.get("enabled",false)}
