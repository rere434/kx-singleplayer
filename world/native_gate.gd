extends RefCounted
## Two-sided original records only. Full terrain is preflighted on a separate reader.
const Reader=preload("res://world/source_reader.gd")
const Catalog=preload("res://quests/local_routes/catalog.gd")
const Proof=preload("res://world/transfer_proof.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
var tables={}
var reader=Reader.new()
var maps={}
var by_file={}
var proof=Proof.new()
func fail(s:String)->Dictionary:return {"ok":false,"reason":s}
func _table(path:String)->String:
	var file=reader.locate("ini/"+path);var f=FileAccess.open(file,FileAccess.READ) if file!="" else null
	if not f or f.get_length()==0 or f.get_length()>8*1024*1024:return ""
	var raw=f.get_buffer(f.get_length());f.close()
	if raw.find(0)>=0:return ""
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(raw);tables[path]=h.finish().hex_encode()
	if raw.size()>=3 and raw[0]==239 and raw[1]==187 and raw[2]==191:raw=raw.slice(3)
	return raw.get_string_from_ascii()
func read_tables(root:String)->bool:
	tables.clear();maps.clear();by_file.clear();reader=Reader.new();reader.open(root)
	var c=Catalog.new();c.root=root;c.reader.open(root)
	c.codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	c.maps=c._sections("GameMap.dat",false)
	if not c.signatures.has("ini/GameMap.dat"):return false
	tables["GameMap.dat"]=c.signatures["ini/GameMap.dat"]
	for id in c.maps:
		var physical=c._map_id({"map":id})
		if physical!="" and reader.valid_stem(physical):
			maps[id]=physical
			if not by_file.has(physical):by_file[physical]=[]
			by_file[physical].append(id)
	var routes=_table("MapRelationInfo.ini");var steps=_table("Chgmap.ini")
	proof.read_sources(routes,steps);return tables.size()==3
static func allows_domain(arrival:String,domain:String,possible:Array)->bool:
	return (arrival==domain if arrival!="" else possible==[domain]) and domain in possible
static func valid_landing(raw:Dictionary,cell:Vector2i)->bool:
	if raw.has("error") or raw.is_empty():return false
	var cols:int=raw.cols;var rows:int=raw.rows
	if cell.x<0 or cell.y<0 or cell.x>=cols or cell.y>=rows or raw.grid[cell.y*cols+cell.x]==0:return false
	for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var n=cell+step
		if n.x>=0 and n.y>=0 and n.x<cols and n.y<rows and raw.grid[n.y*cols+n.x]!=0:return true
	return false
func terrain(root:String,extra:String,id:String,cell:Vector2i)->Dictionary:
	var local=Reader.new();local.open(root,extra)
	# The DMAP must exist under the primary root; supplement only resolves actual tiles.
	var primary=Reader.new();primary.open(root)
	var path=primary.locate("map/map/"+id+".dmap")
	if path=="":return fail("缺目标实体 map/map/"+id+".dmap")
	var audit=Terrain.new();audit.begin(local,id)
	while audit.phase=="checking":audit.step(1024,100000)
	if audit.phase!="ready" or not audit.unchanged():return fail("目标原图未通过逐图解码："+str(audit.why))
	if not valid_landing(audit.raw,cell):return fail("目标原格阻挡、越界或孤立，不能安全步入。")
	var digest=FileAccess.get_sha256(path)
	if digest=="":return fail("无法读取目标原 DMAP。")
	return {"ok":true,"target_digest":digest,"raw":audit.raw,"reader":local}
func verify(w,logical:String,key:String)->Dictionary:
	if not read_tables(w._root):return fail("缺三个可读的转场原表；不使用猜测外键。")
	if key.get_slice("-",0)!=logical or maps.get(logical,"")!=w._current_id:return fail("来源图域与实际地图不符。")
	if not allows_domain(w._arrival_domain,logical,by_file.get(w._current_id,[])):return fail("当前原图域未确定或曾从另一实例进入。")
	var q=proof.proof(key)
	if not q.ok:return q
	var source_file=reader.locate("map/map/"+w._current_id+".dmap")
	if not w._m.get("external",false):return fail("来源不是实际原地图。")
	if source_file=="" or w._loaded_dmap=="" or FileAccess.get_sha256(source_file)!=w._loaded_dmap:return fail("当前场景的 DMAP 已更新；请先重新进入源地图。")
	if not maps.has(q.dest_domain):return fail("原目的图域没有唯一物理 DMAP。")
	var target:String=maps[q.dest_domain]
	if not w.is_reachable_cell(q.source_cell):return fail("当前连通区无法走到原出口格。")
	if not w._available.has(target):return fail("缺目标实体 map/map/"+target+".dmap")
	if not w._travel_allowed(target):return fail("人物当前进度不允许进入目标。")
	# A visible tile or a cached textured scene is not proof of the rest of the origin.
	# Reopen independent physical source data both at walking request and final R.
	var from_floor=terrain(w._root,w._extra,w._current_id,q.source_cell)
	if not from_floor.ok:return fail("来源原地表或出口格复检未过："+str(from_floor.reason))
	if from_floor.target_digest!=w._loaded_dmap:return fail("来源原地图已变更，未转场。")
	from_floor.clear()
	var b=terrain(w._root,w._extra,target,q.dest_cell)
	if not b.ok:return b
	# No mutation of the active world yet. Evidence contains no external commands.
	q.target=target;q.source_digest=w._loaded_dmap;q.tables=tables.duplicate(true);q.target_digest=b.target_digest
	return {"ok":true,"q":q,"raw":b.raw,"reader":b.reader}
