extends RefCounted
## Local plain-text classification only. No embedded command is called, expanded or compiled.
const Reader=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const Registry=preload("res://quests/hunt3557/registry.gd")
var reserved:Array=[]
const SOURCES=["Questinfo.dat","QuestInfo2.dat"]
const KEYS=["type","name","canaccept","lv_min","lv_max","rank","auto","first","prequest","map","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"]
const LIMIT=8*1024*1024
var rows:Dictionary={}
var by_status:Dictionary={}
var metrics:Dictionary={}
var root:=""
var warnings:Array=[]
var reader=Reader.new()
var codec=Codec.new()
var geometry={}
var geom_bytes:=0
var maps={}
var flags={}
var physical:Dictionary={}
var signatures:Dictionary={}
func num(s:String,lo:int,hi:int)->bool:
	return s.length()>0 and s.length()<=9 and s.is_valid_int() and str(int(s))==s and int(s)>=lo and int(s)<=hi
func endpoint(t:String)->Dictionary:
	if not t.begins_with("[") or not t.ends_with("]") or t.length()>120:return {}
	var a=t.substr(1,t.length()-2).split(" ",false)
	if a.size()!=5 or a[0].is_empty() or a[0].contains("[") or a[0].contains("]") or a[0].contains("�"):return {}
	if not num(a[1],1,99999999) or not num(a[2],1,99999999) or not num(a[3],0,8191) or not num(a[4],0,8191):return {}
	return {"name":a[0],"id":a[1],"map":a[2],"cell":[int(a[3]),int(a[4])]}
func _sections(file:String,is_quest:bool)->Dictionary:
	var result={};var label="";var fpath=reader.locate("ini/"+file)
	var f=FileAccess.open(fpath,FileAccess.READ) if fpath!="" else null
	if not f or f.get_length()<=0 or f.get_length()>LIMIT:warnings.append(file+" 缺失或超限");return {}
	var raw=f.get_buffer(f.get_length());f.close()
	signatures["ini/"+file]=FileAccess.get_sha256(fpath)
	if raw.find(0)>=0:warnings.append(file+" 不属明文，不读取");return {}
	var utf:bool=codec._utf8_probe(raw);var pos:=0
	while pos<raw.size():
		var e=raw.find(10,pos);if e<0:e=raw.size()
		var st=pos;pos=e+1
		if st==0 and e>=3 and raw.slice(0,3)==PackedByteArray([239,187,191]):st+=3
		if st>=e:continue
		if e-st>16384:
			if label!="":result[label]["_bad"]="字段过长"
			continue
		if raw[st]==91:
			label=""
			if e-st>64:continue
			var hdr=raw.slice(st,e).get_string_from_ascii().strip_edges().to_lower()
			var prefix="[quest_id:" if is_quest else "["
			if not hdr.begins_with(prefix) or not hdr.ends_with("]"):continue
			var id=hdr.trim_prefix(prefix).trim_suffix("]")
			if not num(id,1,999999999):continue
			if result.has(id):result[id]["_bad"]="同表编号重复";continue
			if result.size()>=20000:warnings.append(file+" 记录数超限，整表停用");return {}
			label=id;result[id]={};continue
		if label=="":continue
		if raw[st] in [13,59] or (e-st>1 and raw[st]==47 and raw[st+1]==47):continue
		var eq=raw.find(61,st)
		if eq<=st or eq>=e or eq-st>36:
			if is_quest and not raw.slice(st,e).get_string_from_ascii().strip_edges().is_empty():result[label]["_bad"]="任务行不是受支持的普通字段"
			continue
		var key=raw.slice(st,eq).get_string_from_ascii().strip_edges().to_lower()
		if is_quest and key not in KEYS:
			result[label]["_bad"]="有未支持字段 "+key.left(24);continue
		if not is_quest and key not in ["file","pos","mapid","tips"]:continue
		if result[label].has(key):result[label]["_bad"]="同名字段重复";continue
		result[label][key]=codec._decode(raw.slice(eq+1,e),utf).strip_edges()
	return result
func read_local(path:String)->void:
	root=path;reserved=Registry.OTHER_OWNED+Registry.load_rows().map(func(r):return r.id);signatures.clear();rows.clear();metrics.clear();maps.clear();flags.clear();geometry.clear();physical.clear();warnings.clear();by_status.clear();geom_bytes=0
	reader.open(root);codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	for p in reader.ids():physical[p]=true
	maps=_sections("GameMap.dat",false);flags=_sections("MapFlagNPC.ini",false)
	var all={}
	for file in SOURCES:
		var entries=_sections(file,true);metrics[file]=entries.size()
		for id in entries:
			if all.has(id):all[id]["_bad"]="两份原表有相同编号";continue
			all[id]=entries[id];all[id]["_book"]=file
	for id in all:
		var d:Dictionary=all[id];var r=classify(str(id),d)
		rows[id]=r;var g=r.status
		if not by_status.has(g):by_status[g]=[]
		by_status[g].append(id)
	for g in by_status:by_status[g].sort_custom(func(a,b):return int(a)<int(b))
	metrics["distinct"]=rows.size()
	for g in by_status:metrics[g]=by_status[g].size()
	geometry.clear()
func _result(r:Dictionary,g:String,why:String)->Dictionary:
	r.status=g;r.reason=why;return r
func _map_id(d:Dictionary)->String:
	var m:Dictionary=maps.get(d.map,{})
	if m.has("_bad"):return ""
	var rel=str(m.get("file","")).replace("\\","/").to_lower()
	if not rel.begins_with("map/map/") or rel.count("/")!=2 or not rel.ends_with(".dmap") or not reader._safe(rel):return ""
	return rel.get_file().get_basename()
func _matching(n:Dictionary)->bool:
	var f:Dictionary=flags.get(n.id,{})
	return not f.has("_bad") and f.get("mapid") == n.map and f.get("tips")==n.name and str(f.get("pos","")).replace(" ","")=="%d,%d"%[n.cell[0],n.cell[1]]
func _geom(id:String)->Dictionary:
	if geometry.has(id):return geometry[id]
	var p=reader.locate("map/map/"+id+".dmap");var f=FileAccess.open(p,FileAccess.READ) if not p.is_empty() else null
	if not f or f.get_length()<284 or f.get_length()>256*1024*1024:return {}
	var h=f.get_buffer(276)
	if h.decode_u32(0)!=1005:return {}
	var floor_ref=reader._str_at(h,8,260);var tiles=reader._pul(floor_ref)
	if tiles.is_empty() or int(tiles.get("present",0))<1:return {}
	signatures["map/map/"+id+".dmap"]=FileAccess.get_sha256(p)
	var w=h.decode_u32(268);var ht=h.decode_u32(272)
	if w<=0 or ht<=0 or w>8192 or ht>8192 or w*ht>4000000 or f.get_length()<276+(6*w+4)*ht+8:return {}
	var cells=PackedByteArray();cells.resize(w*ht)
	var spawn=-1;var best=9223372036854775807;var mid=Vector2i(w/2,ht/2)
	for y in ht:
		var line=f.get_buffer(6*w+4)
		if line.size()!=6*w+4:return {}
		for x in w:
			if line.decode_u16(x*6)!=0 or line.decode_u16(x*6+2)==10:continue
			cells[y*w+x]=1
			var dist=Vector2i(x,y).distance_squared_to(mid)
			if dist<best:best=dist;spawn=y*w+x
	if geom_bytes+cells.size()>16000000:geometry.clear();geom_bytes=0
	geom_bytes+=cells.size();geometry[id]={"w":w,"h":ht,"cells":cells,"spawn":spawn}
	return geometry[id]
func _walkable(g:Dictionary,a:Array)->bool:return not g.is_empty() and a[0]>=0 and a[1]>=0 and a[0]<g.w and a[1]<g.h and g.cells[a[1]*g.w+a[0]]==1
func _linked(id:String,a:Array,b:Array)->bool:
	var g=_geom(id)
	if not _walkable(g,a) or not _walkable(g,b):return false
	# Lazy connected-component labels; world forbids diagonal corner cutting, so four-neighbour connectivity is equivalent.
	var key="labels"
	if not g.has(key):
		var labels=PackedInt32Array();labels.resize(g.w*g.h);g[key]=labels;g["last"]=0
	var labels:PackedInt32Array=g[key];var start:int=a[1]*g.w+a[0];var goal:int=b[1]*g.w+b[0]
	if g.spawn<0:return false
	if labels[start]>0:return labels[start]==labels[goal] and labels[start]==labels[g.spawn]
	var index:int=g.last+1;g.last=index;var queue=PackedInt32Array([start]);var i:=0;labels[start]=index
	while i<queue.size():
		var pos=queue[i];i+=1
		var x:int=pos%g.w;var y:int=pos/g.w
		for v in [pos-1 if x>0 else -1,pos+1 if x+1<g.w else -1,pos-g.w if y>0 else -1,pos+g.w if y+1<g.h else -1]:
			if v>=0 and g.cells[v]==1 and labels[v]==0:labels[v]=index;queue.append(v)
	g[key]=labels
	return labels[start]==labels[goal] and labels[start]==labels[g.spawn]
func classify(id:String,d:Dictionary)->Dictionary:
	var r={"id":id,"book":str(d.get("_book","")),"name":str(d.get("name","无任务名称")).left(120),"status":"other","reason":"","start":{},"end":{},"body":str(d.get("content","")).left(3000),"goal":str(d.get("intentiondesp","")).left(500),"prize":str(d.get("prize","")).left(500),"pre":str(d.get("prequest","未列")).left(60),"min":str(d.get("lv_min","未列")),"max":str(d.get("lv_max","未列"))}
	if id in reserved:return _result(r,"owned","已有独立任务接手，本页不再记录。")
	if d.has("_bad"):return _result(r,"other",str(d._bad))
	var a=endpoint(str(d.get("beginnpcid","")));var b=endpoint(str(d.get("finishnpcid","")))
	if a.is_empty() or b.is_empty():return _result(r,"other","不是唯一且完整的起止NPC。")
	r.start=a;r.end=b
	if a.map!=b.map:return _result(r,"other","跨逻辑图路线不在本解释器中。")
	if not num(r.min,1,9999) or not num(r.max,1,9999) or int(r.min)>int(r.max) or not num(r.pre,0,999999999):return _result(r,"other","原等级或前置格式不能核验。")
	if d.get("intentamount")!="1" or d.get("type")!="31" or d.get("canaccept")!="0" or d.get("auto") not in ["2","16"] or d.get("first")!="1" or d.get("sex")!="0" or d.get("rank")!="1" or d.get("map")!="0":return _result(r,"other","任务分类、附加条件或目标数量不在已核验格式。")
	if a==b:
		# Discover a possible future collection, but NEVER attach an unknown drop
		# identity, invent rates/reward or turn it into a playable script.
		var rx=RegEx.new();rx.compile("^收集\\[map ([^\\[\\] ]+) ([0-9]+) ([0-9]+) ([0-9]+)\\]\\[chk_item 1 ([0-9]+) 5\\]$")
		var m=rx.search(str(d.get("intention0","")))
		if m==null or m.get_string(2)!=a.map or not num(m.get_string(3),0,8191) or not num(m.get_string(4),0,8191) or not num(m.get_string(5),1,999999999):return _result(r,"other","不是两个独立NPC站点或支持的收集候选形状。")
		var physical_id=_map_id(a);r.physical=physical_id
		var tile=[int(m.get_string(3)),int(m.get_string(4))]
		if physical_id=="" or not physical.has(physical_id) or not _matching(a) or not _linked(physical_id,a.cell,tile):return _result(r,"other","收集形状相符，但原地图、旗标或目标连通性未证。")
		return _result(r,"candidate","原收集目标与NPC/实图格吻合；物品、实际敌人/模板/外观和正式规则尚待证据核验。本页只读，未开放领取。")
	if a.id==b.id or a.cell==b.cell:return _result(r,"other","不是两个独立NPC站点。")
	var expected="与[npc %s %s %s %d %d]对话[chk_quest 4979 0 1 1]"%[b.name,b.id,b.map,b.cell[0],b.cell[1]]
	if d.get("intention0")!=expected:return _result(r,"other","不是单一交谈目标，或条件含未支持标志、物品、战斗或额外操作。")
	var mapfile=_map_id(a);r.physical=mapfile
	if mapfile=="":return _result(r,"missing","GameMap 缺少唯一物理图映射（"+a.map+"）。")
	if not physical.has(mapfile):return _result(r,"missing","本机缺 map/map/"+mapfile+".dmap（原图域 "+a.map+"）。")
	if not _matching(a) or not _matching(b):return _result(r,"missing","NPC图标的 ID、姓名、逻辑图或坐标无法交叉证实。")
	if not _linked(mapfile,a.cell,b.cell):return _result(r,"missing","DMAP 版本/格数据不支持，或两端被阻挡、不相通。")
	# Binds saved progress to changes even in displayed original wording and restrictions. No server flag is set.
	r.stamp=JSON.stringify([d,mapfile,flags[a.id],flags[b.id],signatures.get("map/map/"+mapfile+".dmap","")],"",true).sha256_text()
	return _result(r,"practice","原 NPC、两个可通行格和对话目标吻合。4979 是未解释的服务器标志，本机只重走路线。")


func is_current(r:Dictionary)->bool:
	if r.get("status")!="practice":return false
	var fs=Reader.new();fs.open(root)
	for rel in ["ini/Questinfo.dat","ini/QuestInfo2.dat","ini/MapFlagNPC.ini","ini/GameMap.dat","map/map/"+str(r.physical)+".dmap"]:
		var p=fs.locate(rel)
		if not signatures.has(rel):
			# Optional second source was genuinely absent. If added, first recheck cross-book ID uniqueness.
			if rel=="ini/QuestInfo2.dat" and p.is_empty():continue
			return false
		var f=FileAccess.open(p,FileAccess.READ) if not p.is_empty() else null
		if not f or f.get_length()<=0 or f.get_length()>(256*1024*1024 if rel.ends_with(".dmap") else LIMIT):return false
		f.close()
		if FileAccess.get_sha256(p)!=signatures[rel]:return false
	return true
