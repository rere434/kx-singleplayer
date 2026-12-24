extends RefCounted
## M10: the beginner quest archive is a local document, not an executable task script.
const Format=preload("res://quests/local_routes/catalog.gd")
const START="3752"
const Depot=preload("res://quests/newplayer/warehouse.gd")
const IDS=["3752","3753","3754","3755","3756","3757","3758","3759","3760","3761","3762","3763","3764","3765","5531","3806","3807"]
const ALLY=["3761","3762","3763","3764","3765","5531"]
var source=Format.new()
var root=""
var records:Dictionary={}
var maps:Dictionary={}
var aliases:Dictionary={}
var report:Dictionary={}
var scan_time=0
func _wanted(file:String)->Dictionary:
	var path=source.reader.locate("ini/"+file);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<=0 or f.get_length()>source.LIMIT:return {}
	var raw=f.get_buffer(f.get_length());f.close()
	if raw.find(0)>=0:return {}
	source.signatures["ini/"+file]=FileAccess.get_sha256(path)
	var utf=source.codec._utf8_probe(raw);var pos=0;var id="";var out={}
	while pos<raw.size():
		var e=raw.find(10,pos);if e<0:e=raw.size()
		var first=pos;pos=e+1
		if first==0 and e>=3 and raw.slice(0,3)==PackedByteArray([239,187,191]):first+=3
		if first>=e:continue
		if raw[first]==91:
			id=""
			if e-first>55:continue
			var head=raw.slice(first,e).get_string_from_ascii().strip_edges().to_lower()
			if not head.begins_with("[quest_id:") or not head.ends_with("]"):continue
			var candidate=head.trim_prefix("[quest_id:").trim_suffix("]")
			if candidate not in IDS:continue
			if out.has(candidate):out[candidate]._bad="任务编号重复";continue
			id=candidate;out[id]={"_book":file};continue
		if id=="":continue
		if e-first>12000:out[id]._bad="字段过长";continue
		var line=source.codec._decode(raw.slice(first,e),utf).strip_edges();if line=="" or line.begins_with(";") or line.begins_with("//"):continue
		var eq=line.find("=");if eq<1:out[id]._bad="不支持的记录";continue
		var k=line.left(eq).strip_edges().to_lower()
		if out[id].has(k):out[id]._bad="字段重复";continue
		if k not in Format.KEYS and not k in ["profession","intention1"]:out[id]._bad="未知附加条件";continue
		out[id][k]=line.substr(eq+1).strip_edges()
	return out
func _map(domain:String)->Dictionary:
	if maps.has(domain):return maps[domain]
	var id=source._map_id({"map":domain})
	var r={"domain":domain,"id":id,"file":"map/map/"+id+".dmap" if id!="" else "","dmap":false,"declared":"","hint":"","tiles":0,"found":0,"complete":false,"mini":false,"issue":"","_g":{}}
	maps[domain]=r
	if id=="":r.issue="GameMap缺少唯一的原图映射";return r
	r.mini=source.reader.locate("data/minimap/"+id+".jpg")!=""
	var path=source.reader.locate(r.file)
	if path=="":
		r.issue="缺 "+r.file
		# Without the DMAP this is only a same-stem directory lead, never proof of its actual layer reference.
		var hint="map/puzzle/"+id+".pul";var provided=source.reader._pul(hint)
		if not provided.is_empty():
			r.hint=hint;r.tiles=int(provided.total);r.found=int(provided.present)
		return r
	r.dmap=true
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<284 or f.get_length()>256*1024*1024:r.issue="原图大小不受支持";return r
	var h=f.get_buffer(276);f.close()
	if h.decode_u32(0)!=1005:r.issue="未支持的DMAP版本";return r
	var required=source.reader._str_at(h,8,260);r.declared=required
	var width=h.decode_u32(268);var height=h.decode_u32(272)
	if width==0 or height==0 or width>8192 or height>8192 or width*height>4000000:r.issue="格网尺寸越界";return r
	var tail_pos=276+(6*width+4)*height
	var file2=FileAccess.open(path,FileAccess.READ)
	if tail_pos>file2.get_length() or tail_pos<276:r.issue="原图格网大小无效";return r
	file2.seek(tail_pos)
	var tail=file2.get_buffer(file2.get_length()-tail_pos);file2.close()
	var edge=0
	while edge<tail.size():
		var dot=tail.find(46,edge)
		if dot<0:break
		edge=dot+1
		if dot+5>tail.size() or tail.slice(dot,dot+5)!=PackedByteArray([46,112,117,108,0]):continue
		var head=dot-1
		while head>=0 and dot-head<=250 and tail[head]>=32 and tail[head]<=126:head-=1
		var ref=source.reader._str_at(tail,head+1,dot+5-head-1)
		if not ref.begins_with("map/puzzle/") or ref==required:continue
		if source.reader._pul(ref).is_empty():r.issue="原图引用的附加图块表缺失或有误："+ref;return r
	var g=source.reader.read_map(id)
	if g.has("error"):r.issue=str(g.error);return r
	for l in g.layers:r.tiles+=int(l.total);r.found+=int(l.present)
	if r.tiles<1 or r.tiles!=r.found:r.issue="原图层引用不齐：%d/%d"%[r.found,r.tiles];return r
	var verified={}
	for layer in g.layers:
		for key in layer.files:
			var file=str(layer.files[key])
			if verified.has(file):continue
			if not _graphic(file):r.issue="有图块文件但图像头损坏或格式不能显示："+file.get_file();return r
			verified[file]=true
	r.complete=true;r["_g"]=g
	return r
# Validate bounded image metadata on each distinct nonblank tile before enabling. This is not full-client image parity.
func _graphic(file:String)->bool:
	var f=FileAccess.open(file,FileAccess.READ)
	if not f:return false
	var n=f.get_length()
	if n<18 or n>32*1024*1024:return false
	var b=f.get_buffer(mini(160,n));var ext=file.get_extension().to_lower();f.close()
	match ext:
		"dds":
			return n>128 and b.decode_u32(0)==0x20534444 and b.decode_u32(4)==124 and b.decode_u32(12)>0 and b.decode_u32(12)<=8192 and b.decode_u32(16)>0 and b.decode_u32(16)<=8192 and b.decode_u32(12)*b.decode_u32(16)<=16777216
		"png":
			if n<45 or b.slice(0,8)!=PackedByteArray([137,80,78,71,13,10,26,10]) or b.slice(12,16).get_string_from_ascii()!="IHDR":return false
			var w=(b[16]<<24)+(b[17]<<16)+(b[18]<<8)+b[19];var h=(b[20]<<24)+(b[21]<<16)+(b[22]<<8)+b[23]
			return w>0 and h>0 and w<=8192 and h<=8192 and w*h<=16777216
		"jpg","jpeg":return b[0]==255 and b[1]==216 and b[2]==255
		"tga":return b[2] in [1,2,3,9,10,11] and b.decode_u16(12)>0 and b.decode_u16(14)>0 and b.decode_u16(12)*b.decode_u16(14)<=16777216
	return false
func _names()->Dictionary:
	# NpcID.NickName is a separate display name, not a replacement for the task target's own name.
	var path=source.reader.locate("ini/NpcID.dat");var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>source.LIMIT:return {}
	var raw=f.get_buffer(f.get_length());f.close()
	if raw.find(0)>=0:return {}
	var utf=source.codec._utf8_probe(raw);var text=source.codec._decode(raw,utf)
	var names={};var used={};var id=""
	for line_ in text.split("\n",false):
		var line=line_.strip_edges().trim_prefix("\uFEFF")
		if line.begins_with("[") and line.ends_with("]"):
			id=line.substr(1,line.length()-2)
			if used.has(id):names.erase(id);id=""
			elif id.is_valid_int():used[id]=true
			else:id=""
		elif id!="" and line.to_lower().begins_with("nickname="):
			if names.has(id):names.erase(id);id=""
			else:names[id]=line.substr(9).strip_edges().left(80)
	return names
func _point(n:Dictionary)->Dictionary:
	if n.is_empty():return {"ok":false,"detail":"未给出单一NPC地址","figure":""}
	var flag:Dictionary=source.flags.get(n.id,{})
	var posok=not flag.has("_bad") and flag.get("mapid")==n.map and str(flag.get("pos","")).replace(" ","")=="%d,%d"%[n.cell[0],n.cell[1]]
	var map=_map(n.map);var gridok=false
	if map.complete:
		var g:Dictionary=map._g;var xy=n.cell
		gridok=xy[0]>=0 and xy[1]>=0 and xy[0]<g.cols and xy[1]<g.rows and g.grid[xy[1]*g.cols+xy[0]]==1
	var alias=str(aliases.get(n.id,""));var title=n.name+("／"+alias if alias!="" and alias!=n.name else "")
	return {"ok":posok and gridok,"npc_name":alias,"detail":"%s %s（%d,%d）· 图域 %s；%s"%[title,n.id,n.cell[0],n.cell[1],n.map,"图标地址吻合" if posok else "未取得一致的图标地址"],"addr":posok,"cellok":gridok,"figure":str(flag.get("tips",""))}
func _first(r:Dictionary,raw:Dictionary)->String:
	var a:Dictionary=r.start;var b:Dictionary=r.end
	if not raw.get("_bad","").is_empty():return str(raw._bad)
	if raw.get("type")!="1" or raw.get("lv_min")!="1" or raw.get("lv_max")!="300" or raw.get("canaccept")!="1" or raw.get("rank")!="1" or raw.get("auto")!="8" or raw.get("first")!="1" or raw.get("map")!="0" or raw.get("sex")!="0" or raw.get("intentamount")!="1":return "与本机初入仙境已知记录格式不符"
	if raw.has("prequest") or raw.has("profession") or raw.has("intention1") or not a.is_empty() or raw.get("beginnpcid")!="[xxx 0 0 0 0]":return "起点或前置字段有变化；不构造起点"
	if b.is_empty() or b.id!="1744" or b.map!="1000" or b.name!="引路仙子":return "没有核到对应的接引人"
	var objective="与[npc %s %s %s %d %d]对话[chk_quest 3752 0 7 1]"%[b.name,b.id,b.map,b.cell[0],b.cell[1]]
	if raw.get("intention0")!=objective:return "接引目标或额外条件变动"
	if not r.end_check.get("addr",false) or r.end_check.figure!=b.name:return "原地图图标和接引人身份不吻合"
	var m:Dictionary=_map(b.map)
	if not m.complete:return m.issue
	if not r.end_check.cellok or not source._linked(m.id,b.cell,b.cell):return "接引人脚格不是出生区域可达格"
	return ""
func scan(path:String,only_first:bool=false)->Dictionary:
	var t=Time.get_ticks_msec();source=Format.new();root=path;source.root=path;source.reader.open(path)
	source.codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	records.clear();maps.clear();aliases=_names()
	source.maps=source._sections("GameMap.dat",false);source.flags=source._sections("MapFlagNPC.ini",false)
	var found={}
	for file in Format.SOURCES:
		var q=_wanted(file)
		for id in q:
			if found.has(id):found[id]._bad="两表重复编号";continue
			found[id]=q[id]
	for id in ([START] if only_first else IDS):
		if not found.has(id):continue
		var q:Dictionary=found[id];var a:Dictionary=source.endpoint(q.get("beginnpcid",""));var b:Dictionary=source.endpoint(q.get("finishnpcid",""))
		if str(q.get("beginnpcid",""))=="[xxx 0 0 0 0]":a={}
		var r={"id":id,"name":str(q.get("name","未命名")),"book":q._book,"start":a,"end":b,"pre":str(q.get("prequest","无原表前置")),"min":str(q.get("lv_min","?")),"max":str(q.get("lv_max","?")),"goal":str(q.get("intentiondesp","")),"body":str(q.get("content","")),"condition":str(q.get("intention0","")),"prize":str(q.get("prize","")),"read_only":true,"why":"","physical":"","stamp":"","extra":[]}
		r.start_check=_point(a);r.end_check=_point(b)
		if not b.is_empty():r.physical=_map(b.map).id
		if id==START:
			r.why=_first(r,q);r.read_only=not r.why.is_empty()
			if not r.read_only:r.stamp=JSON.stringify([q,source.flags[b.id],r.physical,source.signatures["map/map/"+r.physical+".dmap"]],"",true).sha256_text()
		elif id==Depot.ID:
			r.why=Depot.verify(self,r,q);r.read_only=not r.why.is_empty()
			if not r.read_only:r.stamp=JSON.stringify([q,source.flags[a.id],source.flags[b.id],r.physical,source.signatures["map/map/"+r.physical+".dmap"]],"",true).sha256_text()
		else:
			r.why=("先需原3752进度，且不能以见NPC代替真实的小仙鸡战斗。" if id=="3753" else ("还要验证装备和第二场鸡战。" if id=="3754" else ("原任务需实战秘色狐，未开放冒充交谈。" if id=="3760" else "后续原任务资料；不越过未实现的前置与服务端检查。")))
			if id=="3760" and str(q.get("intention0","")).contains("[map 秘色狐 2000 "):r.extra=["2000"];_map("2000")
		records[id]=r
	for k in maps:maps[k].erase("_g")
	source.geometry.clear()
	scan_time=Time.get_ticks_msec()-t
	report={"root":root,"steps":records,"maps":maps,"available":not records.get(START,{"read_only":true}).read_only,"ms":scan_time};return report
func fresh(r:Dictionary)->bool:
	if r.get("id") not in [START,Depot.ID] or r.get("read_only",true):return false
	# Fast source-signature check for authored row and exact terrain. Does not use filenames as a quest binding.
	if not source.is_current({"status":"practice","physical":r.physical}):return false
	# Re-check against a fresh filesystem directory cache. Missing art after navigation must not save a false receipt.
	var newer=get_script().new();newer.source.reader.open(root);newer.source.maps=source.maps
	var m=newer._map(r.end.map);return m.complete and m.id==r.physical
