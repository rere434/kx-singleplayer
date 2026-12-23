extends RefCounted
## Verified original five-grade weapon families. Numeric candidate != owned weapon or valid model.
const Sword=preload("res://game/sword_source.gd")
const State=preload("res://game/addition_state.gd")
const FILES=["version.dat","ini/shop.dat","ini/sdb_tsv/ItemType.tsv","ini/EquipmentName.ini","ini/WeaponSkillName.ini","ini/EquipImprove.dat","ini/WeaponSkillLevelExp.dat"]
const LIMITS=[128,2097152,33554432,2097152,2097152,2097152,2097152]
var root=""
var files=[]
var rows={}
var edges={}
var advanced_rows={}
var advanced_edges={}
var advanced_levels={}
var error=""
func fail(s:String)->bool:
	error=s;files=[];rows={};edges={};advanced_rows={};advanced_edges={};advanced_levels={};return false
func current(deep:=false)->bool:
	if files.size()!=FILES.size():return false
	var db=Sword.source_db(root)
	for old in files:
		var p=db._safe_file(Array(str(old[4]).split("/")));var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=old[0] or f==null or FileAccess.get_modified_time(p)!=old[1] or f.get_length()!=old[2] or (deep and FileAccess.get_sha256(p)!=old[3]):return false
	return true
func load_local(path:String,base:Dictionary={})->bool:
	root=path;files=[];rows={};edges={};advanced_rows={};advanced_edges={};advanced_levels={};error=""
	if not path.is_absolute_path():return fail("未选原武器品质目录。")
	if base.is_empty():
		var raw=load("res://game/weapon_socket_source.gd").new()
		if not raw.load_local(path,false):return fail(raw.error)
		base=raw.rows
	var db=Sword.source_db(root)
	for i in FILES.size():
		var s=Sword.stamp(db,FILES[i],LIMITS[i]);if s.is_empty():return fail("缺武器品质原表："+FILES[i])
		files.append(s)
	if FileAccess.get_file_as_string(files[0][0]).strip_edges()!="5670":return fail("未核本版武器品质。")
	var wanted={};var advanced_seeds={}
	for id in base:
		if not id is String or not Sword.uint(id,100000,999999) or not id.ends_with("0") or base[id].get("reason","")!="":continue
		for rank in 5:wanted[str(int(id)+rank)]=true
		if base.has(str(int(id)+10)):continue
		for step in range(1,8):
			var next=str(int(id)+step*10)
			if next.left(3)!=id.left(3):break
			advanced_seeds[next]=id
			for rank in 5:wanted[str(int(next)+rank)]=true
	var exp={}
	for l in FileAccess.get_file_as_bytes(files[6][0]).get_string_from_ascii().split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=4 or a[0]!="0" or not Sword.uint(a[1],8,13):continue
		exp[a[1]]=not exp.has(a[1]) and Sword.uint(a[2],1,2147483647) and Sword.uint(a[3],1,1000000)
	var registry={}
	for l in FileAccess.get_file_as_bytes(files[5][0]).get_string_from_ascii().split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not wanted.has(a[0]):continue
		var valid=a.size()==18 and not registry.has(a[0])
		for v in a:
			if not Sword.uint(v,0,2100000000):valid=false;break
		registry[a[0]]=a if valid else PackedStringArray()
	var bytes=FileAccess.get_file_as_bytes(files[2][0]);var text=bytes.get_string_from_utf8()
	if bytes.has(0) or (text.to_utf8_buffer()!=bytes and not (bytes.slice(0,3)==PackedByteArray([239,187,191]) and text.to_utf8_buffer()==bytes.slice(3))):return fail("武器原表编码有损。")
	var ls=text.split("\n",false);if ls.is_empty():return fail("空物品表。")
	var cols=ls[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t");var h={}
	for k in cols:
		if h.has(k):return fail("原表重复字段。")
		h[k]=h.size()
	for k in ["uID","szName","ucRequiredProfession","usRequiredLevel","uReqWeaponSkillLev","ucRequiredSex","uPrice","uEmoneyPrice","uAmountLimit","ucGem1","ucGem2","unAttrPercentAdd_2","unAttrValueAdd_2"]:
		if not h.has(k):return fail("缺武器原品质字段："+k)
	var found={}
	for i in range(1,ls.size()):
		var line=ls[i].trim_suffix("\r");var id=line.get_slice("\t",h.uID)
		if not wanted.has(id):continue
		var a=line.split("\t")
		found[id]=a if not found.has(id) and a.size()==cols.size() else PackedStringArray()
	var ordered=base.keys();var highs=advanced_seeds.keys();highs.sort();ordered.append_array(highs)
	for id in ordered:
		var high=advanced_seeds.has(id)
		var seed=found.get(id,PackedStringArray());var reg=registry.get(id,PackedStringArray());var b=base.get(id,{})
		if seed.is_empty() or reg.is_empty():continue
		if high:
			var prev_id=str(int(id)-10);var old=rows.get(prev_id,advanced_rows.get(prev_id,{}));var prev_raw=found.get(prev_id,PackedStringArray())
			if old.is_empty() or prev_raw.is_empty():continue
			if not Sword.uint(seed[h.usRequiredLevel],70,130) or int(seed[h.usRequiredLevel])<=int(old.level) or not exp.get(seed[h.uReqWeaponSkillLev],false) or int(seed[h.uReqWeaponSkillLev])!=int(old.required_skill)+1 or seed[h.szName].is_empty():continue
			var invalid=false
			for k in cols:
				if k not in Sword.ALLOWED_CHANGED and seed[h[k]]!=prev_raw[h[k]]:invalid=true;break
			if invalid:continue
			b=old.duplicate(true);b.id=id;b.item_id=id;b.name=seed[h.szName];b.level=int(seed[h.usRequiredLevel]);b.required_skill=int(seed[h.uReqWeaponSkillLev]);b.price=int(seed[h.uPrice]);b.pct=int(seed[h.unAttrPercentAdd_2]);b.flat=int(seed[h.unAttrValueAdd_2]);b.fixed=b.flat;b.uAmountLimit=seed[h.uAmountLimit];b.advanced=true
		var school=int(b.get("school",1 if id.begins_with("420") else -1));var cls=str(b.get("class",id.left(3)));var kind=str(b.get("class_name","剑" if cls=="420" else ""))
		var flat=int(b.get("fixed",b.get("flat",-1)))
		if school not in [1,2,3,4,5,6] or cls!=id.left(3) or kind=="" or seed[h.szName]!=b.name or seed[h.ucRequiredProfession]!=str(school) or seed[h.usRequiredLevel]!=str(b.level) or seed[h.uReqWeaponSkillLev]!=str(b.required_skill) or seed[h.uPrice]!=str(b.price) or seed[h.uAmountLimit]!=b.get("uAmountLimit","") or seed[h.ucGem1]!="0" or seed[h.ucGem2]!="0" or seed[h.unAttrPercentAdd_2]!=str(b.pct) or seed[h.unAttrValueAdd_2]!=str(flat):continue
		var allowed=["uID","uPrice","uEmoneyPrice","uAmountLimit","unAttrPercentAdd_2","unAttrValueAdd_2"]
		var prev=[-1,-1,-1,-1];var family={};var valid=true
		for rank in 5:
			var key=str(int(id)+rank);var a=found.get(key,PackedStringArray());var r=registry.get(key,PackedStringArray())
			if a.is_empty() or r.is_empty() or r[9]!=["1000","500","200","50","0"][rank]:valid=false;break
			for c in range(1,18):
				if c!=9 and r[c]!=reg[c]:valid=false;break
			for k in cols:
				if k not in allowed and a[h[k]]!=seed[h[k]]:valid=false;break
			for k in allowed:
				if not Sword.uint(a[h[k]],0,100000000):valid=false;break
			if not valid:break
			var row={"id":key,"item_id":key,"name":b.name,"level":int(b.level),"usRequiredLevel":int(b.level),"required_skill":int(b.required_skill),"class":cls,"class_name":kind,"school":school,"pct":int(a[h.unAttrPercentAdd_2]),"fixed":int(a[h.unAttrValueAdd_2]),"flat":int(a[h.unAttrValueAdd_2]),"price":int(a[h.uPrice]),"uAmountLimit":a[h.uAmountLimit],"ucGem1":"0","ucGem2":"0","quality_rank":rank,"weapon":true}
			var cap=State.wear_cap(row)
			if cap<1 or cap<prev[3] or row.pct<prev[0] or row.fixed<prev[1] or row.pct>250 or row.fixed>10000 or row.price<=prev[2] or (row.pct==prev[0] and row.fixed==prev[1]):valid=false;break
			family[key]=row;prev=[row.pct,row.fixed,row.price,cap]
		if valid and family.size()==5:
			if high:
				for rank in 5:
					var key=str(int(id)+rank);var prev_key=str(int(key)-10);var old=rows.get(prev_key,advanced_rows.get(prev_key,{}));var r=family[key]
					if old.is_empty() or old.class!=r.class or old.school!=r.school or old.quality_rank!=rank or int(r.level)<=int(old.level) or r.required_skill!=int(old.required_skill)+1 or r.price<=old.price or r.pct<old.pct or r.fixed<old.fixed or (r.pct==old.pct and r.fixed==old.fixed) or State.wear_cap(r)<State.wear_cap(old):valid=false;break
					r.advanced=true
				if not valid:continue
				advanced_rows.merge(family)
				for rank in 4:advanced_edges[str(int(id)+rank)]=str(int(id)+rank+1)
				for rank in 5:advanced_levels[str(int(id)+rank-10)]=str(int(id)+rank)
			else:
				rows.merge(family)
				for rank in 4:edges[str(int(id)+rank)]=str(int(id)+rank+1)
	if edges.is_empty() or not current(true):return fail("缺同兵种、同等级、同熟练的原五品行。")
	return true

func all_rows()->Dictionary:
	var out=rows.duplicate();out.merge(advanced_rows);return out
func has(id:String)->bool:return rows.has(id) or advanced_rows.has(id)
func row(id:String)->Dictionary:return rows.get(id,advanced_rows.get(id,{}))
func next_grade(id:String)->String:return str(edges.get(id,advanced_edges.get(id,"")))
