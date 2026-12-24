extends "res://game/custom_field.gd"
## A voluntary ordinary encounter on a fully readable local map. No relation to original spawn tables.
const Sites=preload("res://game/wild_drill_sites.gd")
const LAW="res://rules/wild_drill.json"
const OVERRIDE="user://wild_drill.local.json"
var sites=Sites.new()
var policy:Dictionary={}
var site:Dictionary={}
var order:Array=[]
var bound_domain:String
var verified_tables:Dictionary={}
var verified_monsters:Dictionary={}
var examined:int
var serial:int
var enemy_count:=2
static func rules()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(LAW))
	if not d is Dictionary:return {}
	var ud=DirAccess.open("user://")
	if ud==null or ud.is_link(OVERRIDE.get_file()) or ud.dir_exists(OVERRIDE.get_file()):return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k not in ["enabled","allow_local_point","local_walk_steps","candidate_limit","allow_three_enemies"]:return {}
			d[k]=v[k]
	if d.get("schema")!="kx.local-wild-drill/1" or not d.get("enabled") is bool or not d.get("allow_local_point") is bool or not d.get("allow_three_enemies") is bool:return {}
	for k in ["local_walk_steps","candidate_limit"]:
		var v=d.get(k)
		if not (v is int or v is float) or float(int(v))!=float(v) or int(v)<(2 if k=="candidate_limit" else 1) or int(v)>(96 if k=="candidate_limit" else 16):return {}
		d[k]=int(v)
	return d
func _fallback(w,start_:Vector2i)->Vector2i:
	# Distinct cardinal walkable cells within a bounded radius; no crossing blocked diagonals or teleport.
	var dirs=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
	var q=[start_];var seen={start_:0};var best=start_;var at=0
	var rotate=posmod((map_id+str(start_)).hash(),4)
	while at<q.size():
		var c:Vector2i=q[at];at+=1
		if seen[c]>seen[best]:best=c
		if seen[c]>=policy.local_walk_steps:return c
		for i in 4:
			var p=c+dirs[(i+rotate)%4]
			if not seen.has(p) and w.is_reachable_cell(p):
				q.append(p);seen[p]=seen[c]+1
	return best if best!=start_ else Vector2i(-1,-1)
func begin_walk(src:String,extra:String,w,lv:int,ordinary_wins:int,count:int=2)->bool:
	map_id=w.state().map;root_path=src;extra_path=extra;bound_domain=w.state().get("known_travel_domain","")
	serial=ordinary_wins
	policy=rules()
	if policy.is_empty() or not policy.enabled:return stop("本图练功已关闭，或本机规则无效。")
	if count not in [2,3] or (count==3 and not policy.allow_three_enemies):return stop("本机规则没有开放此编队人数。")
	enemy_count=count
	var r=Reader.new();r.open(src,extra)
	if not r.valid_stem(map_id) or map_id not in r.ids() or not w.state().external or w.state().tour:return stop("仅在正式角色所在的实体原图练功。")
	probe=Audit.new();probe.begin(r,map_id)
	if probe.phase=="failed":return stop(probe.why)
	sites.scan(src)
	var coord=w.state().cell;var from=Vector2i(coord[0],coord[1])
	site=sites.here(map_id,bound_domain,w,from,lv)
	if site.is_empty():
		if not policy.allow_local_point:return stop("此处没有可证且可达的原练级点；已按本机设置禁用替代地点。")
		var pt=_fallback(w,from)
		if pt.x<0:return stop("附近没有另一格可达位置。")
		site={"name":"本机切磋点","cell":pt,"domain":""}
	phase="terrain";return true
func _order_candidates():
	var salt="%s/%s/%s/%d/"%[map_id,bound_domain,site.cell,serial]
	order=[]
	for look in pool.local_groups:
		var g=pool.local_groups[look]
		if not g.reasons.is_empty():continue
		var choices=[]
		for id in g.eligible:
			var t=pool.source_types[id]
			# Use an exact monster row of the same source species, not merely a shared body or similar name.
			if verified_monsters.has(id) and t.name in verified_monsters[id]:
				choices.append({"id":id,"key":(salt+str(id)).sha256_text()})
		if choices.is_empty():continue
		choices.sort_custom(func(a,b):return a.key<b.key)
		order.append({"look":look,"id":choices[0].id,"key":(salt+str(look)).sha256_text()})
	order.sort_custom(func(a,b):return a.key<b.key)
func _index_monsters():
	var p=pool._codec._safe_file(["ini","monstertype.ini"])
	var b=FileAccess.get_file_as_bytes(p);var txt=pool._codec._decode(b,pool._codec._utf8_probe(b));var seen={}
	for ln in txt.split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<3 or not a[0].is_valid_int() or str(int(a[0]))!=a[0] or int(a[0])<1:continue
		# Even an identical duplicate key is ambiguous; don't use it as origin evidence.
		seen[a[0]]=[] if seen.has(a[0]) else [a[2],a[1]]
	for a in seen.values():
		if a.is_empty():continue
		if not verified_monsters.has(a[0]):verified_monsters[a[0]]={}
		verified_monsters[a[0]][a[1]]=true
func step():
	if phase=="terrain":
		probe.step(5,4000)
		if probe.phase=="failed":stop(probe.why);return
		if probe.phase!="ready":return
		pool=Native.new()
		var r=pool.begin(root_path,false)
		if not r.ok:stop(r.message);return
		for k in ["monstertype.ini","EudemonType.ini"]:
			var p=pool._codec._safe_file(["ini",k]);verified_tables[k]=FileAccess.get_sha256(p)
		phase="index";return
	if phase=="index":
		pool.step(4)
		if pool.phase=="error":stop(pool.error);return
		if pool.phase!="ready":return
		_index_monsters();_order_candidates();phase="models";return
	if phase!="models":return
	if pool.phase=="verify":pool.step(4);return
	if examined>0 and ids.size()<enemy_count:
		var item=order[examined-1]
		if not item.id in ids and pool.rows.has(item.id):ids.append(item.id);looks.append(item.look)
	if ids.size()==enemy_count:phase="ready";return
	if examined>=mini(order.size(),policy.candidate_limit):stop("此地图队伍的核验名额内没有%d种具备完整贴图和七项动作、且实例同名同物种的不同原身体。没有开战。"%enemy_count);return
	var next=order[examined];examined+=1
	if not pool.enqueue(next.look):stop("该原模型无法重新核验。")
func current(src:String,extra:String,id:String)->bool:
	if phase!="ready" or ids.size()!=enemy_count or looks.size()!=enemy_count or src!=root_path or extra!=extra_path or id!=map_id:return stop("地点或编队已改变，请重新寻敌。")
	if rules()!=policy or not sites.unchanged(src):return stop("练功规则或原地图导航资料已经变化。")
	if not probe.unchanged():return stop("原地表已变化。")
	var r=Reader.new();r.open(src,extra)
	for k in verified_tables:
		var p=r.locate("ini/"+k)
		if p.is_empty() or FileAccess.get_sha256(p)!=verified_tables[k]:return stop("原物种或怪物表已变化。")
	for look in looks:
		if not pool.source_current(look):return stop("敌人的原模型、贴图或动作已变化。")
	return true

func make_battle(book,profile:Dictionary,sim,seed_:int,src:String,extra:String,id:String,entry_environment:Dictionary={})->Dictionary:
	var r=super.make_battle(book,profile,sim,seed_,src,extra,id,entry_environment)
	if r.ok:r.label=("本机三敌挑战" if enemy_count==3 else "本机练功")+" · "+str(site.name)+"　"+" / ".join(r.names)
	return r
