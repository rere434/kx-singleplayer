extends RefCounted
## Local opt-in movement and discovery. No original encounter-rate or roster claims.
const CFG="res://rules/local_patrol.json"
const PATCH="user://local_patrol.json"
const AREAS={"bamboo":"202","5topure05-01":"10089"}
# Local-only visual placement mask measured on the supplied 450×188 bamboo minimap.
# It supplements, never replaces, native DMAP connectivity. No inferred original spawn coordinates.
const BAMBOO_VIEW=[Vector2(153,106),Vector2(176,98),Vector2(202,91),Vector2(229,91),Vector2(252,95),Vector2(280,96),Vector2(300,101),Vector2(289,115),Vector2(268,119),Vector2(249,129),Vector2(235,138),Vector2(208,143),Vector2(184,134),Vector2(164,122),Vector2(153,114)]
const BAMBOO_FILES={
	"map/map/bamboo.dmap":"db49e6011cb10df140618acd60047a68dc87560a031f1a84e6c62f420753568b",
	"map/puzzle/bamboo-bg.pul":"200ed43a84a7fbe33a51f3c890a87c8a800a4544008ab453a497f93014ee8787",
	"map/puzzle/bamboo.pul":"fba84ce9f1a08f2ca69a5bb82df6830acc510d8478e3c15a25f4c04b1a5e45c8",
	"ani/bamboo.ani":"b2bee873ca774e16d8bfa004c0e9138b59733b2d84b92312cc6e9fd6100565f9",
	"data/minimap/bamboo.jpg":"f1fceba4de916d407b644e2421b8e4729a403d47a77f0bda98ead57b6de664be"
}
const FIELD=preload("res://game/field_taming.gd")
var rows={}
var error=""
static func integral(x)->bool:return (x is int or x is float) and is_finite(float(x)) and floor(float(x))==float(x)
func _fail(t:String)->bool:error=t;rows={};return false
func configure(base,patch=null)->bool:
	rows.clear();error=""
	if not base is Dictionary or base.size()!=2 or base.get("schema")!="kx.local-patrol/1" or not base.get("maps") is Dictionary or base.maps.size()!=AREAS.size():return _fail("巡猎基线配置错误。")
	for id in AREAS:
		var row=base.maps.get(id)
		if not row is Dictionary or row.size()!=2 or row.get("domain")!=AREAS[id] or not integral(row.get("walk_steps")) or row.walk_steps<6 or row.walk_steps>60:return _fail("巡猎地图、图域或步数错误。")
		rows[id]={"domain":row.domain,"walk_steps":int(row.walk_steps)}
	if patch==null:return true
	if not patch is Dictionary or patch.size()!=1 or not patch.get("maps") is Dictionary:return _fail("巡猎覆盖只接受 maps。")
	for id in patch.maps:
		var row=patch.maps[id]
		if not rows.has(id) or not row is Dictionary or row.size()!=1 or not integral(row.get("walk_steps")) or row.walk_steps<6 or row.walk_steps>60:return _fail("巡猎覆盖仅可调两图的6—60个不同脚格。")
		rows[id].walk_steps=int(row.walk_steps)
	return true
func read_local()->bool:
	var p=null
	if FileAccess.file_exists(PATCH):
		var dir=DirAccess.open("user://");if not dir or dir.is_link(PATCH.get_file()):return _fail("不读取重定向的巡猎配置。")
		var f=FileAccess.open(PATCH,FileAccess.READ)
		if not f or f.get_length()<1 or f.get_length()>8192:return _fail("巡猎覆盖不可读或过大。")
		p=JSON.parse_string(f.get_as_text())
		if not p is Dictionary:return _fail("巡猎覆盖不是有效对象。")
	return configure(JSON.parse_string(FileAccess.get_file_as_string(CFG)),p)
static func valid_domain(physical:String,logical:String)->bool:return AREAS.has(physical) and logical in ["",AREAS[physical]]
static func visual_proof(w)->Dictionary:
	if w._current_id!="bamboo":return {"ok":true,"stamps":{}}
	if w._loaded_dmap!=BAMBOO_FILES["map/map/bamboo.dmap"] or w._m.cols!=44 or w._m.rows!=44 or Vector2(w._m.picture)!=Vector2(1536,640):return {"ok":false}
	var signatures={}
	for rel in BAMBOO_FILES:
		var p=w._s.locate(rel)
		if p=="" or FileAccess.get_sha256(p)!=BAMBOO_FILES[rel]:return {"ok":false}
		signatures[p]=BAMBOO_FILES[rel]
	return {"ok":true,"stamps":signatures}
static func visual_site(w,cell:Vector2i)->bool:
	if w._current_id!="bamboo":return true
	if w._loaded_dmap!=BAMBOO_FILES["map/map/bamboo.dmap"] or w._m.cols!=44 or w._m.rows!=44 or Vector2(w._m.picture)!=Vector2(1536,640):return false
	var image_point=w._xy(cell)*Vector2(450,188)/Vector2(w._m.picture)
	return Geometry2D.is_point_in_polygon(image_point,PackedVector2Array(BAMBOO_VIEW))
static func clear_site(w,cell:Vector2i,extra:Array)->bool:
	if not w.is_reachable_cell(cell) or not visual_site(w,cell):return false
	var occupied=[w._quest,w._poi_cell]
	var station=w.get_node_or_null("ExplorationHUD/LocalTravel")
	if station!=null and station.station.x>=0:occupied.append(station.station)
	if w.has_local_encounter():occupied.append(w._entry)
	if w._current_id=="bamboo":occupied.append(FIELD.Cell);occupied.append(FIELD.Animal)
	for point in extra:occupied.append(point)
	for point in occupied:
		if point is Vector2i and point.x>=0 and abs(cell.x-point.x)<=2 and abs(cell.y-point.y)<=2:return false
	for item in w._m.get("props",[]):
		if item.get("at",Vector2i(-1,-1))==cell:return false
	return true
static func pick(w,origin:Vector2i,sequence:int,extra:Array)->Vector2i:
	# Search actual nearby traversable cells, excluding existing scene/quest/flag targets.
	var q:Array[Vector2i]=[origin];var distance={origin:0};var choices:Array[Vector2i]=[];var i=0
	while i<q.size():
		var c=q[i];i+=1
		var d=int(distance[c])
		if d>=3 and clear_site(w,c,extra):choices.append(c)
		if d>=6:continue
		for step in w.DIRS:
			var n=c+step
			if not distance.has(n) and w._can_step(c,n):distance[n]=d+1;q.append(n)
	if choices.is_empty():return Vector2i(-1,-1)
	choices.sort_custom(func(a,b):return a.y*w._m.cols+a.x<b.y*w._m.cols+b.x)
	var index=posmod(origin.x*193+origin.y*97+sequence*313,choices.size())
	for j in choices.size():
		var cell=choices[(index+j)%choices.size()]
		if actor_site(w,cell,origin,extra).x>=0:return cell
	return Vector2i(-1,-1)

static func actor_site(w,site:Vector2i,origin:Vector2i,extra:Array)->Vector2i:
	# The interaction foot and visible monster are different native cells.
	var candidates=[];var seen={site:true}
	for first in w.DIRS:
		var near=site+first
		if not w._can_step(site,near):continue
		for delta in w.DIRS:
			var at=near+delta
			if seen.has(at) or at==origin or maxi(abs(at.x-site.x),abs(at.y-site.y))!=2:continue
			if not w._can_step(near,at) or not clear_site(w,at,extra):continue
			seen[at]=true;candidates.append(at)
	if candidates.is_empty():return Vector2i(-1,-1)
	candidates.sort_custom(func(a,b):
		var x=w._xy(a).distance_squared_to(w._xy(site));var y=w._xy(b).distance_squared_to(w._xy(site))
		if is_equal_approx(x,y):return a.distance_squared_to(origin)>b.distance_squared_to(origin)
		return x>y)
	return candidates[0]
