extends RefCounted
## Original feature existence is proven by the client task, not server encounter frequency.
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const Db=preload("res://runtime/content_db.gd")
const Patrol=preload("res://game/local_patrol.gd")
const Fields=preload("res://game/field_encounters.gd")
const Maps=preload("res://world/map_labels.gd")
const Travel=preload("res://game/local_travel.gd")
const CFG="res://rules/local_autopatrol.json"
const LOCAL="user://local_autopatrol.local.json"
var settings={}
var row={}
var labels
var reserved=[]
var stamps={}
var reader=Reader.new()
var why=""
var map=""
var domain=""
var pixels={}
var seen_images={}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.local-autopatrol/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	if not b.get("enabled") is bool:return {}
	for q in [["walk_steps",6,50],["max_battles",1,100],["max_distinct_items",1,400],["max_item_count",1,999]]:
		if not Role._exact_int(b.get(q[0]),q[1],q[2]):return {}
		b[q[0]]=int(b[q[0]])
	var delay=b.get("win_display_seconds")
	if not (delay is int or delay is float) or not is_finite(float(delay)) or delay<1 or delay>8:return {}
	b.win_display_seconds=float(delay);return b
func no(s:String)->bool:why=s;return false
func _hash(path:String)->String:return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""
func prepare(app,w)->bool:
	settings=config();row={};stamps={};reserved=[];pixels={};seen_images={};map=w._current_id;domain=str(Patrol.AREAS.get(map,""))
	if settings.is_empty() or not settings.enabled:return no("本机自动巡逻开关/参数无效。")
	if not Patrol.valid_domain(map,w._arrival_domain) or not w.has_local_encounter() or not w.has_viewable_source_terrain() or not app.journey.can_enter(map):return no("只在已核普通遭遇地图及原实际域启用。")
	reader.open(app.source,app.supplement)
	var file=reader.locate("ini/Questinfo.dat");var raw=reader._bytes("ini/Questinfo.dat",8*1024*1024)
	if raw.is_empty() or raw.find(0)>=0:return no("缺原跑位规则依据。")
	var ascii=raw.get_string_from_ascii();var low=ascii.to_lower();var needle="[quest_id:3760]"
	var at=low.find(needle)
	if at<0 or (at>0 and low.unicode_at(at-1)!=10) or low.find(needle,at+needle.length())>=0:return no("原小试身手编号无法唯一核对。")
	var end=low.find("\n[",at+needle.length())
	var section=raw.slice(at,raw.size() if end<0 else end)
	var codec=Db.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var task=codec._decode(section,codec._utf8_probe(section))
	if not task.contains("野外片区时会自动遇怪") or not task.contains("自动战斗") or not task.contains("开启跑位进行自动巡逻战斗"):return no("本机原任务未证自动遇怪/跑位功能。")
	stamps[file]=_hash(file)
	var art=Patrol.visual_proof(w)
	if not art.ok:return no("竹林视觉区域源不匹配，不自动走水面。")
	stamps.merge(art.stamps)
	var terrain_file=reader.locate("map/map/"+map+".dmap")
	if terrain_file=="" or _hash(terrain_file)!=w._loaded_dmap:return no("当前地图真实源已变化。")
	stamps[terrain_file]=w._loaded_dmap
	labels=Maps.new();labels.scan(app.source)
	if not labels.fresh() or labels.domains(w)!=[domain]:return no("当前原逻辑图域不明。")
	for p in labels.list(w,domain):reserved.append(p.cell)
	var catalog=app.field_catalog
	if catalog==null or catalog.root_path!=app.source:
		catalog=Fields.new()
		var a=catalog.load_local(app.source)
		if not a.ok:return no(str(a.message))
		app.field_catalog=catalog
	row=catalog.inspect(map,false)
	if not row.ok:return no(str(row.message))
	stamps[Fields.PATCH]=_hash(Fields.PATCH)
	for n in ["ini/EudemonType.ini","ini/monstertype.ini"]:
		var location=reader.locate(n)
		if location=="" or _hash(location)=="":return no("缺真实物种或怪物源。")
		stamps[location]=_hash(location)
	why="原跑位功能已核；本机%s格后沿用该图真实普通遭遇，不新造刷怪。"%settings.walk_steps
	return true
func fresh(app,w)->bool:
	if row.is_empty() or settings!=config() or not labels.fresh() or app.field_catalog==null or app.field_catalog.root_path!=app.source or w._current_id!=map or labels.domains(w)!=[domain]:return false
	for path in stamps:
		if _hash(path)!=stamps[path]:return false
	for path in pixels:
		if _hash(path)!=pixels[path]:return false
	var r=app.field_catalog.inspect(map,false)
	return r.ok and r.types==row.types and r.looks==row.looks and r.percent==row.percent and r.baseline==row.baseline
func bag_ok(p:Dictionary)->bool:
	var inv=p.get("inventory")
	if not inv is Dictionary:return false
	var distinct=0
	for id in inv:
		if not id is String or not Role._exact_int(inv[id],0,999999) or inv[id]>=settings.max_item_count:return false
		if inv[id]>0:distinct+=1
	return distinct<settings.max_distinct_items
func safe_step(w,a:Vector2i,b:Vector2i)->bool:
	if not w._can_step(a,b) or not Patrol.clear_site(w,b,reserved):return false
	var t=Travel.new();var proof={}
	# Cache actual decoded tile + digest locally for this session; stamp every visited segment at battle entry.
	if not t._leg_visible(w._m,reader,[a,b],seen_images,pixels):return false
	return true
func next_cell(w,visited:Dictionary)->Vector2i:
	var start:Vector2i=w._cell
	var queue:Array[Vector2i]=[start];var previous={start:start};var i=0
	var target=Vector2i(-1,-1)
	while i<queue.size() and i<180:
		var c=queue[i];i+=1
		if c!=start and not visited.has(c):target=c;break
		for d in w.DIRS:
			var at=c+d
			if previous.has(at) or not safe_step(w,c,at):continue
			previous[at]=c;queue.append(at)
	if target.x<0:return target
	while previous[target]!=start:target=previous[target]
	return target
