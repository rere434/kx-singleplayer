extends RefCounted
## Proof for terminal, original accessory grade 4. NOT an inference from the final digit alone.
const DB=preload("res://runtime/content_db.gd")
const PATHS=[["version.dat"],["ini","StrRes.ini"],["ini","EquipImprove.dat"],["ini","EquipConvert.ini"]]
const LIMITS=[128,2097152,4194304,4194304]
const LABELS=["凡品","良品","上品","精品","仙品"]
const GROUPS=[10076,160000,200578]
var root=""
var files=[]
var stamps={}
static func label_attestation(raw_text:String)->Array:
	var labels={};var found={};var fixed=[]
	for first in GROUPS:
		for i in LABELS.size():labels[str(first+i)]=LABELS[i];fixed.append(str(first+i)+"="+LABELS[i])
	for line in raw_text.replace("\r","").split("\n"):
		var key=line.get_slice("=",0)
		if not labels.has(key):continue
		if found.has(key) or line!=key+"="+labels[key]:return []
		found[key]=true
	if found.size()!=labels.size():return []
	return fixed
func valid_path(deep:=false)->bool:
	if files.size()!=PATHS.size():return false
	var db=DB.new();db.root_path=root
	for i in files.size():
		var old=files[i];var path=db._safe_file(PATHS[i])
		if path!=old.path or FileAccess.get_size(path)!=old.size or FileAccess.get_modified_time(path)!=old.time or (deep and FileAccess.get_sha256(path)!=old.sha):return false
	return true
func load_local(base:String)->bool:
	root=base;files.clear();stamps.clear()
	var db=DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var text=[]
	for i in PATHS.size():
		var path=db._safe_file(PATHS[i])
		if path=="" or FileAccess.get_size(path)<1 or FileAccess.get_size(path)>LIMITS[i]:return false
		var raw=FileAccess.get_file_as_bytes(path);if raw.is_empty() or raw.has(0):return false
		var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw)
		files.append({"path":path,"size":raw.size(),"time":FileAccess.get_modified_time(path),"sha":ctx.finish().hex_encode()})
		text.append(db._decode(raw,false).replace("\r",""))
	if text[0].strip_edges()!="5670":return false
	var fixed=label_attestation(text[1])
	if fixed.is_empty():return false
	var where="";var pairs={};var top=false;var sections={}
	for raw in text[3].split("\n",false):
		var line=raw.strip_edges()
		if line.begins_with("["):
			where=line
			if where in ["[EquipConvert]","[Require]"]:
				if sections.has(where):return false
				sections[where]=true
			continue
		if where=="[Require]" and line.get_slice("=",0)=="Quality":
			if top or line!="Quality=4":return false
			top=true
		if where=="[EquipConvert]":
			var t=line.replace("\t"," ").split(" ",false)
			if t.size()!=2 or pairs.has(t[0]) or not t[0].is_valid_int() or t[0].length()!=6 or t[0].right(1)!="4" or t[1].length()!=6 or t[1].right(3)!=t[0].right(3) or t[0]==t[1]:return false
			pairs[t[0]]=t[1]
	if not top or pairs.is_empty():return false
	var need={};var rows={}
	for id in pairs:
		if pairs.get(pairs[id])!=id:return false
		for i in 5:need[str(int(id)-4+i)]=true
	for line in text[2].split("\n",false):
		var row=line.strip_edges().replace("\t"," ").split(" ",false)
		if row.is_empty() or not need.has(row[0]):continue
		if rows.has(row[0]) or row.size()!=18 or not row[9].is_valid_int():return false
		rows[row[0]]=row
	for id in pairs:
		var proof=fixed.duplicate();proof.append(id+"="+str(pairs[id]));proof.append("Quality=4");var family=true
		for i in 5:
			var k=str(int(id)-4+i);var row=rows.get(k,[])
			if row.is_empty() or (int(row[9])>0)!=(i<4):family=false;break
			proof.append(" ".join(row))
		if family:stamps[id]="\n".join(proof).sha256_text()
	return not stamps.is_empty() and valid_path(true)
func stamp(base:String,id:String,deep:=false)->String:
	if root!=base:
		if not load_local(base):return ""
	elif not valid_path(deep):return ""
	return stamps.get(id,"")
