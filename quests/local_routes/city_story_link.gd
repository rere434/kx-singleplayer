extends RefCounted
## Reviewed local task connector: 3601/3602, cave 10089 -> west pond
## 2080 -> Xianyin city domain 1000. The original multi-destination
## route and reverse anchor are NOT reciprocating original R gates.
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Native=preload("res://world/native_gate.gd")
const Maps=preload("res://world/map_labels.gd")
const Travel=preload("res://game/local_travel.gd")
const Link=preload("res://quests/local_routes/desert_story_link.gd")
const QuestSource=preload("res://quests/hunt3557/source.gd")
const CITY="centercity03"
const CITY_DOMAIN="1000"
const IDS=["3601","3602"]
var root=""
var extra=""
var ready=false
var why=""
var reader
var native
var flags
var source_tasks
var outer # existing cave <-> west pond
var inner # additional exact west pond <-> Xianyin local station pair
func fail(s:String)->bool:ready=false;why=s;return false
func task_proof()->bool:
	source_tasks=QuestSource.new();source_tasks.root=root;source_tasks.contract={"id":"3601","legacy":false};source_tasks._files.open(root)
	source_tasks._codec.root_path=root;source_tasks._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var rules=JSON.parse_string(FileAccess.get_file_as_string("res://rules/local_npc_dispatch.json"))
	if not rules is Dictionary or not rules.get("plans") is Array:return false
	var expected={"3601":["[花管家 4177 10089 32 29]","[服装店老板 3 1000 334 279]","3600"],
		"3602":["[服装店老板 3 1000 334 279]","[花花 4175 10089 41 28]","3601"]}
	for id in IDS:
		var matches=rules.plans.filter(func(r):return r.get("id")==id)
		if matches.size()!=1:return false
		var p=matches[0];var q=source_tasks._section("ini/Questinfo.dat","quest_id:"+id,8*1024*1024);var e=expected[id]
		if q.is_empty() or not source_tasks.unique_in_other(id) or q.get("beginnpcid")!=e[0] or q.get("finishnpcid")!=e[1] or q.get("prequest")!=e[2] or q.get("intention0")!=p.get("objective") or not q.get("content") is String or q.content.sha256_text()!=p.get("content_sha"):return false
	var npc=source_tasks._section("ini/NpcID.dat","3",8*1024*1024)
	if npc.get("nickname")!="林天衣":return false
	for f in [[CITY_DOMAIN,"3","可购买服装",Vector2i(334,279)],[Link.C,"4177","花管家",Vector2i(32,29)],[Link.C,"4175","花花",Vector2i(41,28)]]:
		var hits=flags.flags.get(f[0],[]).filter(func(x):return x.id==f[1] and x.name==f[2] and x.cell==f[3])
		if hits.size()!=1:return false
	# Mark tracked source tables as usable for the existing exact fresh checker.
	source_tasks.data={"local_city_route":true};return source_tasks.is_current()
func terrain(id:String,reuse:Dictionary):
	var t=reuse.get(id)
	if t!=null and t.id==id and t.reader.root==reader.root and t.reader.extra==reader.extra and t.phase=="ready" and t.unchanged():return t
	t=Terrain.new();t.begin(reader,id)
	while t.phase=="checking":t.step(256,100000)
	return t
func avoid(dom:String,t)->Array:
	var a=[]
	for f in flags.flags.get(dom,[]):a.append(f.cell)
	for f in t.raw.get("props",[]):a.append(f.get("at",Vector2i(-1,-1)))
	for table in [native.proof.route_cells,native.proof.steps]:
		for k in table:
			if k.get_slice(":",0)!=dom:continue
			var xy=k.get_slice(":",1).split(",");a.append(Vector2i(int(xy[0]),int(xy[1])))
	return a
func prepare(source:String,supplement:String,admitted:Dictionary,reuse:Dictionary={})->bool:
	root=source;extra=supplement;ready=false;why="";outer=null;inner=null
	var primary=Reader.new();primary.open(root)
	for id in [Link.CAVE,Link.DESERT,CITY]:
		if primary.locate("map/map/"+id+".dmap")=="" or id not in primary.ids():return fail("缺原主根实体 "+id+".dmap；不能以另一图替代。")
	var cfg=Link.config()
	if cfg.is_empty() or not cfg.enabled:return fail("本机剧情行旅关闭或规则异常。")
	if admitted.get(Link.C)!=Link.CAVE or admitted.get(Link.D)!=Link.DESERT or admitted.get(CITY_DOMAIN)!=CITY:return fail("三图各自正式入口未验证。")
	reader=Reader.new();reader.open(root,extra)
	native=Native.new()
	if not native.read_tables(root) or native.maps.get(Link.C)!=Link.CAVE or native.maps.get(Link.D)!=Link.DESERT or native.maps.get(CITY_DOMAIN)!=CITY:return fail("原三图域或路线表未核。")
	var city_domains=native.by_file.get(CITY,[]).duplicate();city_domains.sort()
	if city_domains!=[CITY_DOMAIN,"9000"]:return fail("原城市同实体域集合已变，不猜实际实例。")
	var exit=native.proof.routes.get("1000-0",{})
	var reverse=native.proof.routes.get("2080-1",{})
	if exit.get("routeamount")!="10" or exit.get("cellx")!="378" or exit.get("celly")!="212" or exit.get("mapid3")!=Link.D or exit.get("routeindex3")!="4" or reverse!={"cellx":"121","celly":"184","routeamount":"1","mapid0":CITY_DOMAIN,"routeindex0":"1"}:return fail("原城市多目的出口或西栖潭回城锚已改变。")
	var hits=0
	for i in range(10):
		if exit.get("mapid%d"%i)==Link.D:hits+=1
	if hits!=1:return fail("城市出口不能唯一定位原2080方向提示。")
	# The 1000-0 row lists ten destinations, and 2080-1 points to
	# absent 1000-1; this is explicitly not a native one-to-one door.
	if native.proof.proof("1000-0").ok or native.proof.proof("2080-1").ok:return fail("原门证据发生变化；先核新路线，不覆盖它。")
	flags=Maps.new();flags.scan(root)
	if not flags.fresh() or not task_proof():return fail("原服装店NPC3别名、旗标、原3601/3602任务端点或正文未核。")
	var all={}
	for id in [Link.CAVE,Link.DESERT,CITY]:
		var t=terrain(id,reuse)
		if t.phase!="ready" or not t.unchanged():return fail(id+" 原地表未逐块解码："+t.why)
		all[id]=t
	# Reuse existing audited station path/pixel/freshness machinery, but keep
	# this local two-hop city route and task-specific domain separate.
	inner=Link.new();inner.root=root;inner.extra=extra;inner.reader=reader;inner.native=native;inner.flags=flags;inner.policy=cfg
	for row in [[Link.D,Link.DESERT,Vector2i(121,184),[]],[CITY_DOMAIN,CITY,Vector2i(378,212),[Vector2i(334,279)]]]:
		var dom=row[0];var id=row[1];var t=all[id]
		for goal in row[3]:
			if not Native.valid_landing(t.raw,goal):return fail("原服装店目标脚格不安全。")
		var m={"id":id,"terrain":t,"anchor":row[2],"avoid":avoid(dom,t),"goals":row[3]}
		inner.maps[dom]=m
		if not inner.station(dom,m):return fail(id+" 未核到回城方向旁可步行/可见安全站位。")
	inner.ready=true
	outer=Link.new()
	# A real walkable visible connection between both distinct pond stations
	# is a prerequisite. Never shortcut missing middle terrain.
	var mid:Vector2i=inner.proof[Link.D].station
	var required={Link.C:[Vector2i(32,29),Vector2i(41,28)],Link.D:[mid]}
	if not outer.prepare(root,extra,admitted,required,all):return fail(outer.why)
	ready=true;why="原古洞10089 / 西栖潭2080 / 仙隐城1000三图及双段本机行旅已核；非原R门。";return true
func fresh()->bool:return ready and source_tasks!=null and source_tasks.is_current() and outer!=null and outer.fresh() and inner!=null and inner.fresh()
static func domain(w:Dictionary)->String:
	if w.get("map")==CITY and w.get("known_travel_domain","")==CITY_DOMAIN:return CITY_DOMAIN
	return Link.domain(w)
static func needs(w:Dictionary,target:String)->bool:return target in [CITY_DOMAIN,Link.C] and domain(w)!=target
func _next(from:String,target:String)->String:
	if target==CITY_DOMAIN:
		if from==Link.C:return Link.D
		if from==Link.D:return CITY_DOMAIN
	elif target==Link.C:
		if from==CITY_DOMAIN:return Link.D
		if from==Link.D:return Link.C
	return ""
func _normal(w:Dictionary)->bool:
	return w.get("source","")==root and str(w.get("supplement_root","")).replace("\\","/").trim_suffix("/")==extra.replace("\\","/").trim_suffix("/") and w.get("external",false) and not w.get("tour",true) and not w.get("engaged",false) and w.get("steps_left",-1)==0
func decision(w,target:String)->Dictionary:
	var state=w.state()
	if not needs(state,target):return {"mode":"normal","ok":true}
	var cargo=w.auxiliary_move_reason("local_story") if w.has_method("auxiliary_move_reason") else ""
	if cargo!="":return {"mode":"blocked","ok":false,"reason":cargo}
	if not ready:return {"mode":"blocked","ok":false,"reason":why}
	if not _normal(state):return {"mode":"blocked","ok":false,"reason":"请在正确原图站定后办理本机行旅。"}
	var from=domain(state)
	if from=="":
		return {"mode":"via_cave","ok":Link.CAVE in w._available and w._travel_allowed(Link.CAVE),"to":Link.CAVE}
	var to=_next(from,target)
	if to=="":return {"mode":"blocked","ok":false,"reason":"不支持此原域组合。"}
	if from==Link.C or to==Link.C:
		var d=outer.decision(w,to);d["leg"]="cave_pond";return d
	var dst=inner.maps[to].id
	if w._loaded_dmap!=inner.proof[from].digest or dst not in w._available or not w._travel_allowed(dst):return {"mode":"blocked","ok":false,"reason":"原图指纹或正常目标入口不符。"}
	var pt:Vector2i=inner.proof[from].station
	if not w.is_reachable_cell(pt):return {"mode":"blocked","ok":false,"reason":"真实连通区不能步行到回城行旅站。"}
	var here=state.cell==[pt.x,pt.y] and state.get("poi_cell",[])==[pt.x,pt.y] and state.get("poi_domain","")==from and state.get("poi_npc_id","")==""
	return {"mode":"cross" if here else "walk","ok":true,"from":from,"to":dst,"target":to,"station":[pt.x,pt.y],"leg":"pond_city"}
func route(w,target:String)->bool:
	var d=decision(w,target)
	if not d.ok or d.mode!="walk" or not fresh():return false
	if d.leg=="cave_pond":return outer.route(w,d.target)
	var pt=Vector2i(d.station[0],d.station[1])
	if not w.move_to_cell(pt):return false
	w._apply_poi(d.from,pt,"◇ 本机城区行旅（非原门）","");return true
func transfer(w,target:String)->bool:
	var d=decision(w,target)
	if not d.ok or d.mode!="cross" or not fresh() or not w._travel_persist.is_valid():return false
	if d.leg=="cave_pond":return outer.transfer(w,d.target)
	var m=inner.maps[d.target];var pos:Vector2i=inner.proof[d.target].station
	var record={"map":m.id,"cell":[pos.x,pos.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":d.target}
	return w._install_map(m.id,pos,d.target,m.terrain.raw,w._travel_persist.bind(record),reader,inner.proof[d.target].digest,false)
