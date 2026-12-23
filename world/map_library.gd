extends RefCounted
## Index only local file names and two plain mapping tables; selected terrain is a different operation.
const Reader=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
var reader=Reader.new()
var rows:Dictionary={}
var logical_count:=0
var present_count:=0
var conflicts:=0
var warnings:Array[String]=[]
var probes:=0
var codec=Codec.new()
func _text(rel:String)->String:
	var p=reader.locate("ini/"+rel);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()>8*1024*1024:warnings.append("缺少或不能读取 "+rel);return ""
	var b=f.get_buffer(f.get_length());f.close()
	if b.find(0)>=0:warnings.append(rel+" 不是支持的明文表");return ""
	return codec._decode(b,codec._utf8_probe(b)).trim_prefix("\uFEFF")
func _domain(s:String)->bool:return s.is_valid_int() and s.length()<=10 and str(int(s))==s and int(s)>0
func _put(f:String)->Dictionary:
	if not rows.has(f):rows[f]={"id":f,"domains":[],"present":false,"file":"map/map/"+f+".dmap"}
	return rows[f]
func build(root:String,extra:String="")->void:
	rows.clear();warnings.clear();conflicts=0;probes=0;logical_count=0;present_count=0;reader.open(root,extra)
	for f in reader.ids(true):
		_put(f).present=true;present_count+=1
	codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var titles={};var bad_titles={}
	for raw in _text("map.dat").split("\n",false):
		var cs=raw.strip_edges().replace("\t"," ").split(" ",false)
		if cs.size()<2 or not _domain(cs[0]):continue
		var id=cs[0];var n=cs[1].left(100)
		if titles.has(id) and titles[id]!=n:bad_titles[id]=true
		else:titles[id]=n
	var domain="";var active={};var bad={}
	for raw in _text("GameMap.dat").split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("["):
			domain=""
			if line.ends_with("]"):
				var candidate=line.substr(1,line.length()-2);if _domain(candidate):domain=candidate
		elif domain!="" and line.contains("=") and line.get_slice("=",0).strip_edges().to_lower()=="file":
			var path=line.substr(line.find("=")+1).strip_edges().to_lower().replace("\\","/")
			if not path.begins_with("map/map/") or not path.ends_with(".dmap") or path.count("/")!=2 or not reader.valid_stem(path.get_file().get_basename()):bad[domain]=true;continue
			var f=path.get_file().get_basename();if active.has(domain) and active[domain]!=f:bad[domain]=true
			else:active[domain]=f
	for id in active:
		if bad.has(id):continue
		var row=_put(active[id]);row.domains.append({"id":id,"name":str(titles.get(id,"")) if not bad_titles.has(id) else ""});logical_count+=1
	conflicts=bad.size()+bad_titles.size()
func matches(query:String,only_present:bool)->Array:
	var out=[]
	var q=query.strip_edges().to_lower().left(120)
	for row in rows.values():
		if only_present and not row.present:continue
		var found=q=="" or str(row.id).contains(q)
		if not found:
			for d in row.domains:
				if str(d.id).contains(q) or str(d.name).to_lower().contains(q):found=true;break
		if found:out.append(str(row.id))
	out.sort_custom(func(a,b):return str(a)<str(b) if rows[a].present==rows[b].present else rows[a].present)
	return out
func begin_check(id:String):
	var a=preload("res://world/map_terrain_check.gd").new()
	probes+=1
	var selected_reader=Reader.new();selected_reader.open(reader.root,reader.extra)
	a.begin(selected_reader,id)
	return a
