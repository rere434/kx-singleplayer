extends RefCounted
## Local read-only guide: keep logical instance ID, marker IDs and navigation points independent.
const Reader=preload("res://world/source_reader.gd")
const TextCodec=preload("res://runtime/content_db.gd")
const CAP=8*1024*1024
var travel=preload("res://world/transfer_proof.gd").new()
var maps:Dictionary={}
var by_file:Dictionary={}
var points:Dictionary={}
var counts:Dictionary={}
var warnings:Array=[]
var _source=Reader.new()
var _codec=TextCodec.new()

func _bytes(file:String)->PackedByteArray:
	var path=_source.locate("ini/"+file)
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>CAP:warnings.append(file+" 缺失或超限");return PackedByteArray()
	var raw:PackedByteArray=f.get_buffer(f.get_length())
	if raw.find(0)>=0:warnings.append(file+" 非明文；跳过");return PackedByteArray()
	return raw

func _text(file:String)->String:
	var raw=_bytes(file)
	if _codec._utf8_probe(raw):return raw.get_string_from_utf8().trim_prefix("\uFEFF")
	return _codec._decode(raw,false)

func _sections(text:String,accepted:Array)->Array:
	var out=[]
	var row={}
	for raw in text.split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("[") and line.ends_with("]"):
			if not row.is_empty():out.append(row)
			row={"section":line.substr(1,line.length()-2)}
		elif not row.is_empty():
			var ix=line.find("=")
			if ix<1:continue
			var key=line.left(ix).strip_edges().to_lower()
			if key in accepted or (key.begins_with("mapid") and key.substr(5).is_valid_int()) or (key.begins_with("routeindex") and key.substr(10).is_valid_int()):
				row[key]=line.substr(ix+1).strip_edges()
	if not row.is_empty():out.append(row)
	return out

func _position(text:String)->Array:
	var parts=text.split(",")
	if parts.size()!=2 or not parts[0].strip_edges().is_valid_int() or not parts[1].strip_edges().is_valid_int():return []
	var x=int(parts[0].strip_edges());var y=int(parts[1].strip_edges())
	if x<0 or y<0 or x>8191 or y>8191:return []
	return [x,y]

func _put(map_id:String, row:Dictionary)->void:
	if not map_id.is_valid_int() or not maps.has(map_id) or row.cell.size()!=2:return
	if not points.has(map_id):points[map_id]=[]
	points[map_id].append(row)

func load_local(path:String)->void:
	maps.clear();by_file.clear();points.clear();counts.clear();warnings.clear();travel.read_sources("","")
	if path.is_empty():warnings.append("没有本机目录");return
	_source.open(path)
	_codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var lines=_text("map.dat").split("\n",false)
	var titles={}
	for raw in lines:
		var col=raw.strip_edges().replace("\t"," ").split(" ",false)
		if col.size()>1 and col[0].is_valid_int():titles[col[0]]=col[1]
	var duplicates={}
	for r in _sections(_text("GameMap.dat"),["file"]):
		var id=str(r.section);var rel=str(r.get("file","")).to_lower().replace("\\","/")
		if not id.is_valid_int() or not rel.begins_with("map/map/") or not rel.ends_with(".dmap") or rel.count("/")!=2 or rel.contains("..") or rel.contains(":"):continue
		if maps.has(id) and maps[id].file!=rel:duplicates[id]=true;continue
		maps[id]={"id":id,"name":str(titles.get(id,"")),"file":rel,"physical":rel.get_file().get_basename()}
	for id in duplicates:maps.erase(id)
	if not duplicates.is_empty():warnings.append("重复冲突的地图 ID 未使用："+str(duplicates.size()))
	for id in maps:
		var f=maps[id].physical
		if not by_file.has(f):by_file[f]=[]
		by_file[f].append(id)
	var names:Dictionary={}
	for r in _sections(_text("NpcID.dat"),["nickname"]):
		if r.has("nickname"):names[r.section]=r.nickname
	var flags=_sections(_text("MapFlagNPC.ini"),["mapid","pos","ani","tips"])
	for r in flags:
		if not str(r.section).is_valid_int():continue
		var name=str(names.get(r.section,""))
		if name=="":name=str(r.get("tips",""))
		_put(str(r.get("mapid","")),{"kind":"原NPC图标","source":"MapFlagNPC.ini","record":r.section,"cell":_position(str(r.get("pos",""))),"label":name,"note":str(r.get("tips","")),"ani":str(r.get("ani","")),"npc_id":r.section})
	var dest=_sections(_text("MapDestination.ini"),["mapid","pos","type","mark","npcid"])
	for r in dest:
		_put(str(r.get("mapid","")),{"kind":"原导航点","source":"MapDestination.ini","record":r.section,"cell":_position(str(r.get("pos",""))),"label":r.section,"note":str(r.get("mark","")),"npc_id":str(r.get("npcid",""))})
	var route_source=_text("MapRelationInfo.ini")
	travel.read_sources(route_source,_text("Chgmap.ini"))
	var routes=_sections(route_source,["cellx","celly","routeamount"])
	var destinations={}
	var conflicts={}
	for r in routes:
		var sc=str(r.section).split("-")
		if sc.size()!=2 or not sc[0].is_valid_int() or not sc[1].is_valid_int():continue
		var pos=_position(str(r.get("cellx",""))+","+str(r.get("celly","")))
		if destinations.has(r.section) and destinations[r.section]!=pos:conflicts[r.section]=true
		destinations[r.section]=pos
	for key in conflicts:destinations.erase(key)
	for r in routes:
		if not destinations.has(r.section):continue
		var sc=str(r.section).split("-")
		var links=[]
		for i in clampi(int(r.get("routeamount",0)),0,64):
			var t_id=str(r.get("mapid"+str(i),""));var t_ix=str(r.get("routeindex"+str(i),""))
			if t_id.is_valid_int() and t_ix.is_valid_int():
				links.append({"map_id":t_id,"route_index":t_ix,"cell":destinations.get(t_id+"-"+t_ix,[]),"map_name":maps.get(t_id,{}).get("name","")})
		_put(sc[0],{"kind":"原路线锚点","source":"MapRelationInfo.ini","record":r.section,"cell":destinations[r.section],"label":"路线 "+str(sc[1]),"note":"仅查看或标注不会转场；只有证据完整的双向切图点才可到格另行确认。","links":links})
	counts={"map_file_ids":maps.size(),"flag_sections":flags.size(),"destination_sections":dest.size(),"route_sections":routes.size()}

	# Quest bindings are slower to read. Only decode the relevant small text lines.
	# Discard unmatched/malformed tuples; never assign a quest by display-name similarity.
	var flags_by_location={}
	for map_id in points:
		for poi in points[map_id]:
			if poi.kind=="原NPC图标":
				var k="%s/%s/%d/%d"%[map_id,poi.npc_id,poi.cell[0],poi.cell[1]]
				if not flags_by_location.has(k):flags_by_location[k]=[]
				flags_by_location[k].append(poi)
	var total=0
	for qfile in ["Questinfo.dat","QuestInfo2.dat"]:total+=_bind_quests(qfile,flags_by_location)
	counts["quest_links"]=total

func _bind_quests(file:String,targets:Dictionary)->int:
	var source=_bytes(file)
	var utf=_codec._utf8_probe(source)
	var start=0
	var qid=""
	var name=""
	var bound=0
	while start<source.size():
		var end=source.find(10,start)
		if end<0:end=source.size()
		var at=start;start=end+1
		if at==0 and end>=3 and source[0]==239 and source[1]==187 and source[2]==191:at+=3
		if end<=at:continue
		# Two section starter variants; other sections never retain a preceding task ID.
		if source[at]==91:
			var sec=source.slice(at,mini(at+45,end)).get_string_from_ascii().strip_edges().to_lower()
			qid=sec.trim_prefix("[quest_id:").trim_suffix("]") if sec.begins_with("[quest_id:") and sec.ends_with("]") else ""
			name="";continue
		if not qid.is_valid_int() or end-at<6:continue
		var prefix=source.slice(at,mini(at+12,end)).get_string_from_ascii().to_lower()
		if prefix.begins_with("name="):
			name=_codec._decode(source.slice(at+5,mini(at+350,end)),utf).strip_edges()
			continue
		var tag="BeginNpcID" if prefix.begins_with("beginnpcid=") else "FinishNpcID" if prefix.begins_with("finishnpcid=") else ""
		if tag=="":continue
		var raw=_codec._decode(source.slice(at+tag.length()+1,mini(at+8192,end)),utf)
		for chunk in raw.split("[",false):
			var close=chunk.find("]")
			if close<0:continue
			var data=chunk.left(close).strip_edges().replace("\t"," ").split(" ",false)
			if data.size()!=5 or not data[1].is_valid_int() or not data[2].is_valid_int():continue
			if int(data[1])<=0 or int(data[2])<=0:continue
			var loc=_position(data[3]+","+data[4]);if loc.size()!=2:continue
			var key="%s/%s/%d/%d"%[data[2],data[1],loc[0],loc[1]]
			for p in targets.get(key,[]):
				var item={"quest_id":qid,"source":file,"field":tag,"quest":name,"npc_label":data[0]}
				if not p.has("quests"):p["quests"]=[]
				if item not in p.quests:p.quests.append(item);bound+=1
	return bound

func domains(physical:String)->Array:
	return by_file.get(physical,[]).duplicate()

func cards(world,logical_id:String)->Array:
	# String key, not physical file: two logical maps can share identical artwork.
	if not maps.has(logical_id) or not world.has_method("is_reachable_cell"):return []
	var current:Dictionary=world.state()
	if not current.get("external",false) or current.get("map","")!=maps[logical_id].physical:return []
	var out=[]
	for p in points.get(logical_id,[]):
		var r=p.duplicate(true)
		r["map_id"]=logical_id
		r["reachable"]=world.is_reachable_cell(Vector2i(r.cell[0],r.cell[1]))
		r["model_bound"]=false
		out.append(r)
	return out
