extends RefCounted
## Independent original grade proof for forty ordinary clothing/boot/belt families.
## EquipImprove rows supply a repeated structural signature, not known rates or fees.
## No weapon-grade visuals/identity are admitted by this catalog.
const Db=preload("res://runtime/content_db.gd")
const Armor=preload("res://game/local_armor.gd")
const Robe=preload("res://game/local_robe.gd")
const State=preload("res://game/addition_state.gd")
const RELS=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","shop.dat"],["ini","EquipImprove.dat"],["ini","EquipConvert.ini"]]
const LIMITS=[128,2097152,33554432,2097152,2097152,2097152]
var root=""
var files=[]
var items={}
var edges={}
var error=""
func fail(msg:String)->bool:
	error=msg;files=[];items={};edges={};return false
func current(deep:=false)->bool:
	if files.size()!=RELS.size():return false
	var db=Db.new();db.root_path=root
	for i in RELS.size():
		var p=db._safe_file(RELS[i]);var s=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=s.path or f==null or FileAccess.get_modified_time(p)!=s.mtime or f.get_length()!=s.size or (deep and FileAccess.get_sha256(p)!=s.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];items={};edges={};error=""
	if not path.is_absolute_path():return fail("缺已展开原防具资料。")
	var db=Db.new();db.root_path=path
	for i in RELS.size():
		var p=db._safe_file(RELS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if f==null or f.get_length()<1 or f.get_length()>LIMITS[i]:return fail("缺原品质表："+"/".join(RELS[i]))
		files.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(files[0].path).strip_edges()!="5670":return fail("未核此版本的防具品质资料。")
	var seeds={};var a=Armor.new();var robe=Robe.new()
	if a.load_local(path):seeds.merge(a.rows)
	if robe.load_local(path):seeds.merge(robe.rows)
	var wanted={}
	for id in seeds.keys():
		var r=seeds[id]
		if not id.ends_with("0") or r.reason!="" or State.wear_cap(r)<1 or r.get("ucGem1")!="0" or r.get("ucGem2")!="0":seeds.erase(id);continue
		for rank in 5:wanted[str(int(id)+rank)]=true
	var pairs={};var duplicate_pairs={};var sect="";var requirements=[];var sections={}
	for raw in FileAccess.get_file_as_bytes(files[5].path).get_string_from_ascii().split("\n",false):
		var l=raw.strip_edges()
		if l.begins_with("["):
			sect=l;sections[sect]=int(sections.get(sect,0))+1
		elif sect=="[Require]" and l.begins_with("Quality="):requirements.append(l)
		elif sect=="[EquipConvert]":
			var x=l.replace("\t"," ").split(" ",false)
			if x.size()==2 and Armor.number(x[0],999999) and Armor.number(x[1],999999):
				if pairs.has(x[0]):duplicate_pairs[x[0]]=true
				pairs[x[0]]=x[1]
	var convert_ok=sections.get("[Require]")==1 and sections.get("[EquipConvert]")==1 and requirements==["Quality=4"]
	var registry={}
	for raw in FileAccess.get_file_as_bytes(files[4].path).get_string_from_ascii().split("\n",false):
		var x=raw.strip_edges().replace("\t"," ").split(" ",false)
		if x.is_empty() or not wanted.has(x[0]):continue
		var valid=x.size()==18 and not registry.has(x[0])
		for v in x:
			if not Armor.number(v,2100000000):valid=false;break
		registry[x[0]]=x if valid else PackedStringArray()
	var bytes=FileAccess.get_file_as_bytes(files[2].path);var text=bytes.get_string_from_utf8()
	if bytes.has(0) or (text.to_utf8_buffer()!=bytes and not (bytes.slice(0,3)==PackedByteArray([239,187,191]) and text.to_utf8_buffer()==bytes.slice(3))):return fail("原物品表编码有损。")
	var lines=text.split("\n",false);if lines.is_empty():return fail("空原物品表。")
	var cols=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t");var h={}
	for k in cols:
		if h.has(k):return fail("原表列重复。")
		h[k]=h.size()
	for k in ["uID","szName","usRequiredLevel","uPrice","uAmountLimit","uEmoneyPrice","ucGem1","ucGem2","ucRequiredProfession","ucRequiredSex","unAttrPercentAdd_3","unAttrPercentAdd_4","unAttrValueAdd_3","unAttrValueAdd_7"]:
		if not h.has(k):return fail("缺原品质字段："+k)
	var rows={}
	for i in range(1,lines.size()):
		var l=lines[i].trim_suffix("\r");var id=l.get_slice("\t",h.uID)
		if not wanted.has(id):continue
		var x=l.split("\t")
		rows[id]=x if not rows.has(id) and x.size()==cols.size() else PackedStringArray()
	for id in seeds:
		var base=seeds[id];var seed=rows.get(id,PackedStringArray());var mark=registry.get(id,PackedStringArray())
		if seed.is_empty() or mark.is_empty():continue
		# Convert only covers interchangeable boots/belts. It is not a recipe;
		# robes use the actual 5 original rows and independent identical register signature.
		if base.slot in ["boots","belt"]:
			var upper=str(int(id)+4);var cls={"180":"181","181":"180","160":"161","161":"160"}[id.left(3)]
			var counterpart=cls+upper.right(3)
			if not convert_ok or duplicate_pairs.has(upper) or duplicate_pairs.has(counterpart) or pairs.get(upper)!=counterpart or pairs.get(counterpart)!=upper:continue
		var pc="unAttrPercentAdd_3" if base.stat=="def" else "unAttrPercentAdd_4";var flat="unAttrValueAdd_3" if base.stat=="def" else "unAttrValueAdd_7"
		if seed[h.szName]!=base.name or seed[h.usRequiredLevel]!=str(base.usRequiredLevel) or seed[h.uPrice]!=str(base.uPrice) or seed[h.uAmountLimit]!=base.uAmountLimit or seed[h[pc]]!=str(base.pct) or seed[h[flat]]!=str(base.fixed):continue
		if base.slot=="robe" and (seed[h.ucRequiredProfession]!=str(base.school) or seed[h.ucRequiredSex]!=str(base.sex)):continue
		var varying=["uID","uPrice","uEmoneyPrice","uAmountLimit",pc,flat]
		var family={};var prev=[-1,-1,-1,-1];var valid=true
		for rank in 5:
			var key=str(int(id)+rank);var x=rows.get(key,PackedStringArray());var reg=registry.get(key,PackedStringArray())
			if x.is_empty() or reg.is_empty() or reg[9]!=["1000","500","200","50","0"][rank]:valid=false;break
			for c in range(1,18):
				if c!=9 and reg[c]!=mark[c]:valid=false;break
			for k in cols:
				if k not in varying and x[h[k]]!=seed[h[k]]:valid=false;break
			for k in varying:
				if not Armor.number(x[h[k]],100000000):valid=false;break
			if not valid:break
			var r=base.duplicate(true);r.id=key;r.quality_rank=rank;r.pct=int(x[h[pc]]);r.fixed=int(x[h[flat]]);r.uPrice=int(x[h.uPrice]);r.uAmountLimit=x[h.uAmountLimit]
			var cap=State.wear_cap(r)
			if cap<1 or cap<prev[3] or r.pct<prev[0] or r.fixed<prev[1] or r.pct>250 or r.fixed>10000 or r.uPrice<=prev[2] or (r.pct==prev[0] and r.fixed==prev[1]):valid=false;break
			family[key]=r;prev=[r.pct,r.fixed,r.uPrice,cap]
		if valid and family.size()==5:
			items.merge(family)
			for rank in 4:edges[str(int(id)+rank)]=str(int(id)+rank+1)
	if edges.is_empty() or not current(true):return fail("未核原防具同族五品质，保留现有白品目录。")
	return true
