extends RefCounted
## A temporary single-player commercial visit; never a source gate or native quest arrival.
const Reader=preload("res://world/source_reader.gd")
const Audit=preload("res://world/map_terrain_check.gd")
const Gate=preload("res://world/native_gate.gd")
const Travel=preload("res://game/local_travel.gd")
const Cargo=preload("res://game/cargo_movement.gd")
const Sell=preload("res://game/cooking_market_sale.gd")
var service=Sell.new()
var origin:Dictionary={}
var seller:Dictionary={}
var town:Dictionary={}
var start_map=Audit.new()
var destination=Audit.new()
var seals:Dictionary={}
var arrival_path:Array=[]
var phase="new"
var message=""
var landing=Vector2i(-1,-1)
var source=""
var supplement=""
func stop(why:String)->bool:
	phase="failed";message=why;return false
func origin_ok(w,p:Dictionary)->bool:
	if not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree():return false
	var s=w.state()
	return s.external and not s.tour and not s.engaged and not s.jumping and not s.sword_flying and s.steps_left==0 and s.source==source and s.supplement_root==supplement and w.save_state()==origin and not w.has_method("market_visitor_domain") and w.auxiliary_move_reason("market_visit")=="" and Cargo.reason(p)==""
func open(w,p:Dictionary,source_root:String,original_seller:String)->bool:
	source=source_root
	if not is_instance_valid(w):return stop("须从正常游戏地图出发。")
	supplement=w.state().supplement_root;origin=w.save_state().duplicate(true)
	var cfg=Sell.config()
	if not cfg.get("enabled",false) or not cfg.get("allow_procurement_trip",false):return stop("本机采购行程未开启。")
	if not origin_ok(w,p):return stop("须在已导入的正常地面站稳，不能从飞行、战斗、载货或游览状态出发。")
	if not service.guide.open(source) or not service.guide.sellers.has(original_seller):return stop("原商店、菜谱或来源不能核对。")
	seller=service.guide.sellers[original_seller].duplicate(true);town=service.guide.towns[seller.domain].duplicate(true)
	var rr=Reader.new();rr.open(source,supplement)
	for id in [town.physical,origin.map]:
		var path=rr.locate("map/map/"+str(id)+".dmap")
		if path!="":seals[path]=FileAccess.get_sha256(path)
	destination.begin(rr,town.physical)
	if destination.phase=="failed":return stop(town.name+"："+destination.why)
	rr=Reader.new();rr.open(source,supplement);start_map.begin(rr,origin.map)
	if start_map.phase=="failed":return stop("出发图不能完整核验："+start_map.why)
	phase="checking";message="逐层核验出发图、目的地图、原图块及真实可走格…";return true
func step()->void:
	if phase!="checking":return
	for a in [start_map,destination]:
		if a.phase=="checking":a.step(5,3200);return
		if a.phase!="ready":stop(a.why);return
	var here=Travel.point(origin.cell);var counter=Travel.point(seller.cell);var vis=Travel.new()
	if not vis._leg_visible(start_map.raw,start_map.reader,[here],{},{}):stop("原出发脚格虽有通行标记，但未核实可见地表。");return
	if not Gate.valid_landing(start_map.raw,here) or not Gate.valid_landing(destination.raw,counter):stop("出发脚格或原商人坐标不在可步行地面，未启程。");return
	# No game evidence for a native gate: choose a nearby real traversable square, never the counter itself.
	for radius in [3,2,1]:
		for delta in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP]:
			var c=counter+delta*radius
			if not Gate.valid_landing(destination.raw,c):continue
			var trail=Travel.path(destination.raw,c,counter)
			if trail.is_empty():continue
			if trail[0]!=c:trail.push_front(c)
			if vis._leg_visible(destination.raw,destination.reader,trail,{},{}):landing=c;arrival_path=trail;break
		if landing.x>=0:break
	if landing.x<0:stop("原商人没有可核对的完整可见地表和相连落脚点。");return
	for a in [start_map,destination]:
		for path in a.stamps:
			if not seals.has(path):seals[path]=FileAccess.get_sha256(path)
			if str(seals[path]).length()!=64:stop("地表源文件不可读。");return
	phase="prepared";message="%s · %s (%s,%s)　到达后要亲自走到柜台按 F。行程免费，不算原任务到达，不发奖励。"%[town.name,seller.title,seller.cell[0],seller.cell[1]]
func terrain_current(deep:=false)->bool:
	if phase not in ["prepared","away"] or seals.is_empty() or not start_map.unchanged() or not destination.unchanged():return false
	if deep:
		for path in seals:
			if FileAccess.get_sha256(path)!=seals[path]:return false
	return true
func ready_at(w,p:Dictionary)->bool:
	if not origin_ok(w,p) or not terrain_current(true) or not service.guide.current(true):return false
	var path=start_map.reader.locate("map/map/"+str(origin.map)+".dmap")
	return path!="" and seals.get(path,"")==w._loaded_dmap
