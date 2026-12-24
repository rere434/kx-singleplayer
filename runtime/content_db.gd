extends RefCounted
## Read-only, bounded-time index of external plain tables. No full table in the repository.
const TABLES={
	"item":["ItemType.tsv","uID","szName"],
	"skill":["MagicType.tsv","idType","uLevel"],
	"status":["SkillStatus.tsv","dwSkillID","strStatusName"]}
const PAGE_SIZE=28
const LIMIT=134217728
var counts={}
var warnings:Array=[]
var headers={}
var paths={}
var ids={"item":[],"skill":[],"status":[],"equip":[],"text":[]}
var names={"item":{},"skill":{},"status":{}}
var offsets={"item":{},"skill":{},"status":{}}
var labels={"item":{},"skill":{},"status":{}}
var equip_types={}
var explain_offsets={}
var explain_names={}
var stage=""
var complete=false
var root_path=""
var _jobs=["equipment","explain","item","skill","status","icons_item","icons_skill","icons_status","finish"]
var _job=0
var _f:FileAccess
var _ini=PackedByteArray()
var _pos=0
var _section=""
var _seen_name=false
var _utf=true
var _cp=""
var _cols={}
var _search_kind=""
var _q=""
var _cursor=0
var matches:Array=[]
var searching=false
var lookup_us=0
var scan_us=0
var rows_total=0
var elapsed_frames=0
var signature:Dictionary={}
var longest_slice_us=0
var _link_cursor=0
var _text_keys=[]
var _text_ready=false
func start(base:String)->void:
	root_path=base
	_cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if _cp.length()!=23940:warnings.append("GBK 映射缺失；旧版 INI 中文不可用")
	for k in TABLES:
		paths[k]=_safe_file(["ini","sdb_tsv",TABLES[k][0]])
		counts[k]={"rows":0,"duplicates":0,"invalid":0}
	paths.explain=_safe_file(["ini","MagicExplain.ini"])
	paths.equipment=_safe_file(["ini","EquipmentName.ini"])
	for kind in ICON_FILES:paths["icons_"+kind]=_safe_file(["ani",ICON_FILES[kind]])
	signature=_fingerprint()
	_next()
func _fingerprint()->Dictionary:
	var fp={}
	for key in paths:
		var p=str(paths[key]);var f=FileAccess.open(p,FileAccess.READ) if not p.is_empty() else null
		fp[key]=[FileAccess.get_modified_time(p),f.get_length()] if f!=null else []
	return fp
func reusable_for(base:String)->bool:
	return complete and root_path==base and warnings.is_empty() and _fingerprint()==signature
## The supplied remote-development archive folded ini_明文 into ini; the
## user's actual extraction keeps the decrypted sibling. Resolve only the
## requested relative file, not a second root or copied resource tree.
func _safe_file(parts:Array)->String:
	if parts.size()>=2 and str(parts[0]).to_lower()=="ini":
		var overlay=parts.duplicate();overlay[0]="ini_明文"
		var r=_resolve_file(overlay)
		if r.status=="ok":return r.path
		if r.status!="missing":return "" # Do not silently choose another source if unsafe.
	var original=_resolve_file(parts)
	return str(original.path) if original.status=="ok" else ""
func _resolve_file(parts:Array)->Dictionary:
	if root_path.is_empty() or parts.is_empty():return {"status":"missing","path":""}
	var path=root_path
	for i in parts.size():
		var key=str(parts[i]).to_lower()
		if key.is_empty() or key in [".",".."] or key.contains("/") or key.contains("\\") or key.contains(":"):return {"status":"unsafe","path":""}
		var dir=DirAccess.open(path)
		if dir==null:return {"status":"unreadable","path":""}
		var options=dir.get_files() if i==parts.size()-1 else dir.get_directories()
		var candidate=""
		for n in options:
			if n.to_lower()!=key:continue
			if candidate!="" or dir.is_link(n):return {"status":"unsafe","path":""}
			candidate=n
		if candidate=="":
			# A same-name non-directory/file is not a missing overlay entry.
			var wrong=dir.get_directories() if i==parts.size()-1 else dir.get_files()
			for n in wrong:
				if n.to_lower()==key:return {"status":"unsafe","path":""}
			return {"status":"missing","path":""}
		path=path.path_join(candidate)
	return {"status":"ok","path":path}
func _next():
	_f=null;_ini=PackedByteArray();_pos=0;_section="";_seen_name=false
	while _job<_jobs.size():
		stage=_jobs[_job];_job+=1
		if stage=="finish":return
		var p:String=paths[stage]
		_f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if _f==null or _f.get_length()>LIMIT:
			warnings.append("缺失或超限："+stage);_f=null;continue
		if stage in ["explain","equipment"] or stage.begins_with("icons_"):
			# Only these small text INIs are temporarily buffered; do not buffer large TSVs.
			if _f.get_length()>16777216:
				warnings.append("INI 超过16 MiB，跳过："+stage);_f=null;continue
			_ini=_f.get_buffer(_f.get_length())
			_utf=_utf8_probe(_ini) if not stage.begins_with("icons_") else false
			if stage=="explain":counts.ini_utf8=_utf
			return
		var h=_f.get_line().trim_prefix("\uFEFF").split("\t",true)
		headers[stage]=h;_cols={}
		for n in h.size():_cols[h[n]]=n
		if not (_cols.has(TABLES[stage][1]) and _cols.has(TABLES[stage][2])):
			warnings.append("表头不兼容："+TABLES[stage][0]);_f=null;continue
		return
	stage="done";complete=true
func _utf8_probe(bytes:PackedByteArray)->bool:
	if bytes.size()>2 and bytes[0]==239 and bytes[1]==187 and bytes[2]==191:return true
	var end=mini(8192,bytes.size())
	while end<bytes.size() and end>0 and bytes[end-1]!=10:end-=1
	if end==0:end=mini(8192,bytes.size())
	var i=0
	while i<end:
		var x=bytes[i];i+=1
		if x<128:continue
		var count=1 if x>=194 and x<=223 else 2 if x>=224 and x<=239 else 3 if x>=240 and x<=244 else -1
		if count<0 or i+count>end:return false
		for j in count:
			if (bytes[i+j]&192)!=128:return false
		i+=count
	return true
func _decode(b:PackedByteArray,is_utf:bool)->String:
	if is_utf:return b.get_string_from_utf8().trim_prefix("\uFEFF")
	var out=PackedStringArray();var i=0
	while i<b.size():
		var a=b[i];i+=1
		if a<128:out.append(String.chr(a));continue
		if i<b.size() and a>=129 and a<=254:
			var lo=b[i]
			if lo>=64 and lo<=254 and lo!=127 and _cp.length()==23940:
				i+=1;out.append(_cp[(a-129)*190+lo-64-(1 if lo>=128 else 0)]);continue
		out.append("�")
	return "".join(out)
func _ini_row():
	if _pos>=_ini.size():
		if stage=="explain" and _section!="":explain_offsets[_section][1]=_pos
		_next();return
	var end=_ini.find(10,_pos)
	if end<0:end=_ini.size()
	var start=_pos
	_pos=end+1
	var b=_ini.slice(start,end)
	if start==0 and b.size()>2 and b[0]==239 and b[1]==187 and b[2]==191:b=b.slice(3)
	if stage=="equipment":
		var t=_decode(b,_utf).strip_edges().split(",",true,1)
		if t.size()==2 and t[0].is_valid_int():equip_types[str(int(t[0]))]=t[1]
		return
	if b.is_empty():return
	if b[0]==91:
		if _section!="":explain_offsets[_section][1]=start
		var close=b.find(93)
		var id=b.slice(1,close).get_string_from_ascii() if close>1 else ""
		_section=""
		if id.is_valid_int() and not explain_offsets.has(id):
			_section=id;explain_offsets[id]=[start,end];_seen_name=false
		return
	if _section!="" and not _seen_name and b.size()>5 and b[0]==78 and b[1]==97 and b[2]==109 and b[3]==101 and b[4]==61:
		explain_names[_section]=_decode(b.slice(5),_utf).strip_edges();_seen_name=true
func _tsv_row():
	if _f.get_position()>=_f.get_length():_next();return
	var at=_f.get_position()
	var text=_f.get_line()
	if text.is_empty():return
	var r=text.split("\t",true)
	if r.size()!=headers[stage].size():counts[stage].invalid+=1;return
	var id=str(r[_cols[TABLES[stage][1]]])
	if not id.is_valid_int() or id.begins_with("-"):counts[stage].invalid+=1;return
	counts[stage].rows+=1;rows_total+=1
	if stage=="skill":
		var lv_s=str(r[_cols.uLevel])
		if not lv_s.is_valid_int():counts.skill.invalid+=1;return
		var lv=int(lv_s)
		if not offsets.skill.has(id):
			offsets.skill[id]={};ids.skill.append(id)
			names.skill[id]=str(explain_names.get(id,""))
			labels.skill[id]=(id+" "+str(names.skill[id])).to_lower()
		if offsets.skill[id].has(lv):counts.skill.duplicates+=1;return
		offsets.skill[id][lv]=at
	else:
		if offsets[stage].has(id):counts[stage].duplicates+=1;return
		offsets[stage][id]=at;ids[stage].append(id)
		var n=str(r[_cols[TABLES[stage][2]]]);names[stage][id]=n
		var tag=""
		if stage=="item":
			var typ=equipment_type(id)
			if typ!="":ids.equip.append(id)
			tag=typ+" "+(str(r[_cols.strTypeDesc]) if _cols.has("strTypeDesc") else "")
		labels[stage][id]=(id+" "+n+" "+tag).to_lower()
func _finish_row():
	if not _text_ready:_text_keys=explain_offsets.keys();_text_ready=true
	if _link_cursor>=_text_keys.size():stage="done";complete=true;_f=null;return
	var id=str(_text_keys[_link_cursor]);_link_cursor+=1
	if not offsets.skill.has(id):
		ids.text.append(id)
		names.skill[id]=explain_names.get(id,"")
		labels.skill[id]=(id+" "+str(names.skill[id])).to_lower()
func tick(budget_us:int=3200)->void:
	if complete:return
	var t=Time.get_ticks_usec()
	while Time.get_ticks_usec()-t<maxi(100,budget_us) and not complete:
		if stage=="finish":_finish_row()
		elif stage.begins_with("icons_"):_index_icon()
		elif stage in ["explain","equipment"]:_ini_row()
		else:_tsv_row()
	var spent=Time.get_ticks_usec()-t
	scan_us+=spent;elapsed_frames+=1;longest_slice_us=maxi(longest_slice_us,spent)
func equipment_type(id:String)->String:
	return str(equip_types.get(str(int(float(id)/1000.0)),"")) if id.is_valid_int() else ""
func base_kind(k:String)->String:return "item" if k=="equip" else ("skill" if k=="text" else k)
func search(k:String,query:String)->void:
	if not ids.has(k):return
	_q=query.strip_edges().to_lower();_search_kind=k;_cursor=0;matches=[];searching=true;lookup_us=0
	if _q=="":matches=ids[k];searching=false
func search_tick(budget_us:int=1700)->void:
	if not searching:return
	var t=Time.get_ticks_usec();var source:Array=ids[_search_kind];var labels_:Dictionary=labels[base_kind(_search_kind)]
	while _cursor<source.size() and Time.get_ticks_usec()-t<maxi(100,budget_us):
		var id=source[_cursor];_cursor+=1
		if str(labels_.get(id,"")).contains(_q):matches.append(id)
	if _cursor>=source.size():searching=false
	lookup_us+=Time.get_ticks_usec()-t
func page(index:int)->Array:
	var n=maxi(0,index)*PAGE_SIZE
	return matches.slice(n,mini(n+PAGE_SIZE,matches.size())) if n<matches.size() else []
func title(k:String,id:String)->String:
	var raw=str(names[base_kind(k)].get(id,""))
	return raw if not raw.is_empty() else "未提供名称"
func levels(id:String)->Array:
	var lv=offsets.skill.get(id,{}).keys();lv.sort();return lv
func detail(k:String,id:String,level:int=1)->Dictionary:
	var kind=base_kind(k)
	if not offsets.has(kind):return {}
	var where=offsets[kind].get(id)
	var row={}
	if where!=null:
		var pos=where.get(level) if kind=="skill" else where
		if pos!=null:
			var handle=FileAccess.open(paths[kind],FileAccess.READ)
			if handle!=null:
				handle.seek(pos);var vals=handle.get_line().split("\t",true)
				var h=headers[kind]
				if vals.size()==h.size() and vals[h.find(TABLES[kind][1])]==id and (kind!="skill" or int(vals[h.find("uLevel")])==level):
					for i in vals.size():row[h[i]]=vals[i]
	var note={}
	if kind=="skill" and explain_offsets.has(id):
		var h=FileAccess.open(paths.explain,FileAccess.READ)
		if h!=null:
			var span=explain_offsets[id];var n=mini(int(span[1])-int(span[0]),262144)
			h.seek(span[0]);var body=_decode(h.get_buffer(maxi(0,n)),counts.ini_utf8)
			if body.begins_with("["+id+"]"):
				for ln in body.split("\n"):
					var eq=ln.find("=")
					if eq>0:note[ln.left(eq).strip_edges()]=ln.substr(eq+1).strip_edges()
	return {"id":id,"name":title(k,id),"kind":kind,"row":row,"explain":note,"class":equipment_type(id) if kind=="item" else "","level":level}

# Time-sliced section→byte offset indexing, read only requested Frame0 when a card is shown.
const ICON_FILES={"item":"ItemMinIcon.Ani","skill":"Magic.Ani","status":"SkillStatus.ani"}
var _icon_offsets={"item":{},"skill":{},"status":{}}
func _index_icon()->void:
	if _pos>=_ini.size():_next();return
	var start=_ini.find(91,_pos)
	if start<0:_next();return
	_pos=start+1
	if start>0 and _ini[start-1]!=10:return
	var close=_ini.find(93,_pos)
	if close<_pos or close>_pos+23:return
	var type=stage.trim_prefix("icons_")
	var key=_ini.slice(_pos,close).get_string_from_ascii()
	_pos=close+1
	if type=="item":
		if not key.begins_with("Item"):return
		key=key.trim_prefix("Item")
	if key.is_valid_int() and not _icon_offsets[type].has(key):
		_icon_offsets[type][key]=close+1
func icon(k:String,id:String)->Dictionary:
	var type=base_kind(k)
	if not ICON_FILES.has(type) or not id.is_valid_int():return {"state":"无原图索引"}
	if not _icon_offsets[type].has(id):return {"state":"无该 ID 原图记录"}
	var f=FileAccess.open(paths["icons_"+type],FileAccess.READ)
	if f==null:return {"state":"原图索引已移动"}
	f.seek(_icon_offsets[type][id])
	var block=f.get_buffer(mini(4096,f.get_length()-f.get_position())).get_string_from_ascii()
	var end=block.find("\n[")
	if end>=0:block=block.left(end)
	var rel=""
	for line in block.split("\n"):
		if line.to_lower().begins_with("frame0="):
			rel=line.substr(7).strip_edges().replace("\\","/");break
	var part=rel.split("/")
	if part.size()!=3 or part[0].to_lower()!="data" or part[1].to_lower() not in ["itemminicon","magic","skillstatus"] or part[2].get_extension().to_lower()!="dds" or rel.contains("..") or rel.contains(":"):
		return {"state":"没有可读取的原图路径"}
	var physical=_safe_file([part[0],part[1],part[2]])
	if physical.is_empty():return {"state":"原图缺件","rel":rel}
	if FileAccess.get_size(physical)>2097152:return {"state":"原图超过缩略图上限","rel":rel}
	var file=FileAccess.get_file_as_bytes(physical)
	if file.size()<128 or file.slice(0,4).get_string_from_ascii()!="DDS " or file.decode_u32(12)>1024 or file.decode_u32(16)>1024:return {"state":"非支持的 DDS 缩略图","rel":rel}
	var image=Image.new()
	if image.load_dds_from_buffer(file)!=OK:return {"state":"原图无法读取","rel":rel}
	return {"state":"原表第 1 帧","rel":rel,"texture":ImageTexture.create_from_image(image),"width":image.get_width(),"height":image.get_height()}
