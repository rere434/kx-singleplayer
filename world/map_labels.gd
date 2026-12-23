extends RefCounted
## Uses only two whitelisted ordinary tables. No inferred map ID or guessed NPC name/position.
const N=preload("res://quests/local_routes/catalog.gd")
var index=N.new()
var source=""
var maps={}
var flags={}
var ids_by_file={}
func scan(path:String)->void:
	source=path;maps.clear();flags.clear();ids_by_file.clear()
	if path=="" or not path.is_absolute_path():return
	index=N.new();index.root=path;index.reader.open(path)
	index.codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));index.maps=index._sections("GameMap.dat",false)
	for id in index.maps:
		var rid=index._map_id({"map":id})
		if rid.is_empty():continue
		maps[id]=rid
		if not ids_by_file.has(rid):ids_by_file[rid]=[]
		ids_by_file[rid].append(id)
	var rows=index._sections("MapFlagNPC.ini",false)
	for id in rows:
		var row:Dictionary=rows[id];var logical=str(row.get("mapid",""));var text=str(row.get("tips",""))
		if row.has("_bad") or not maps.has(logical) or text.is_empty() or text.length()>128 or text.contains("�") or text.contains("\n"):continue
		var coords=str(row.get("pos","")).split(",",true)
		if coords.size()!=2 or not index.num(coords[0].strip_edges(),0,8191) or not index.num(coords[1].strip_edges(),0,8191):continue
		if not flags.has(logical):flags[logical]=[]
		flags[logical].append({"domain":logical,"id":id,"name":text,"cell":Vector2i(int(coords[0]),int(coords[1]))})
func domains(w)->Array:
	if not w.state().external or w.state().source!=source or not w.has_viewable_source_terrain():return []
	var a:Array=ids_by_file.get(w.state().map,[]).duplicate();a.sort_custom(func(x,y):return int(x)<int(y))
	var arrived=str(w.state().known_travel_domain)
	return a if arrived=="" else ([arrived] if arrived in a else [])
func list(w,id:String)->Array:
	if id=="" or not id in domains(w):return []
	var a=[]
	for r in flags.get(id,[]):
		if w.is_reachable_cell(r.cell):a.append(r)
	a.sort_custom(func(x,y):return int(x.id)<int(y.id));return a
func current(w,row:Dictionary)->bool:
	if row.is_empty() or not str(row.get("domain","")) in domains(w) or not w.is_reachable_cell(row.cell):return false
	return row in flags.get(row.domain,[])

func fresh()->bool:
	if index.signatures.size()!=2:return false
	for file in index.signatures:
		var path=index.reader.locate(file)
		if path=="" or FileAccess.get_sha256(path)!=index.signatures[file]:return false
	return true
