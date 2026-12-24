extends RefCounted
## Independent original grade proof for forty ordinary clothing/boot/belt families.
## EquipImprove rows supply a repeated structural signature, not known rates or fees.
## No weapon-grade visuals/identity are admitted by this catalog.
const Db=preload("res://runtime/content_db.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const Armor=preload("res://game/local_armor.gd")
const Robe=preload("res://game/local_robe.gd")
const State=preload("res://game/addition_state.gd")
const RELS=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","shop.dat"],["ini","EquipImprove.dat"],["ini","EquipConvert.ini"]]
const LIMITS=[128,2097152,33554432,2097152,2097152,2097152]
var root=""
var files=[]
var items={}
var edges={}
var advanced_items={}
var advanced_edges={}
var advanced_levels={}
var stone={}
const STONE="8003003"
var error=""
var review_settings={}
var reviewed_exceptions={}
func fail(msg:String)->bool:
	error=msg;files=[];items={};edges={};advanced_items={};advanced_edges={};advanced_levels={};stone={};reviewed_exceptions={};return false
func current(deep:=false)->bool:
	if files.size()!=RELS.size() or (deep and review_settings!=Scope.review_settings()):return false
	var db=Db.new();db.root_path=root
	for i in RELS.size():
		var p=db._safe_file(RELS[i]);var s=files[i];var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=s.path or f==null or FileAccess.get_modified_time(p)!=s.mtime or f.get_length()!=s.size or (deep and FileAccess.get_sha256(p)!=s.sha):return false
	return true
func load_local(path:String)->bool:
	root=path;files=[];items={};edges={};advanced_items={};advanced_edges={};advanced_levels={};stone={};error="";review_settings=Scope.review_settings();reviewed_exceptions={}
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
	var wanted={STONE:true}
	for id in seeds.keys():
		var r=seeds[id]
		if not id.ends_with("0") or r.reason!="" or State.wear_cap(r)<1 or r.get("ucGem1")!="0" or r.get("ucGem2")!="0":seeds.erase(id);continue
		for rank in 5:wanted[str(int(id)+rank)]=true
	# Starting only from an actual ordinary merchant family, discover successive
	# original same-class stages. No high endpoint is added to a merchant shelf.
	var advanced_seeds={}
	for id in seeds:
		if seeds.has(str(int(id)+10)):continue
		if seeds[id].usRequiredLevel>=70:continue
		for step in range(1,Scope.MAX_FORWARD_STEPS+1):
			var high=str(int(id)+step*10)
			if high.left(3)!=id.left(3):break
			advanced_seeds[high]=id
			for rank in 5:wanted[str(int(high)+rank)]=true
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
	var registry={};var reviewed_last_robe_duplicate=false
	for raw in FileAccess.get_file_as_bytes(files[4].path).get_string_from_ascii().split("\n",false):
		var x=raw.strip_edges().replace("\t"," ").split(" ",false)
		if x.is_empty() or not wanted.has(x[0]):continue
		# 5670 contains exactly two byte/token-identical original rows for
		# 136154. Accept only that reviewed duplicate, once; all conflicts
		# and any further repeats still reject the affected five-grade family.
		if review_settings.exact_136154_duplicate and x[0]=="136154" and registry.has(x[0]) and not reviewed_last_robe_duplicate and registry[x[0]]==x and x.size()==18:
			reviewed_last_robe_duplicate=true;continue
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
	# Original strengthened stone has an explicit 100% level-up description;
	# its online price is NOT a silver price. Only resolve it from this versioned source.
	var raw_stone=rows.get(STONE,PackedStringArray())
	if not raw_stone.is_empty() and raw_stone[h.szName]=="强化斑斓石" and h.has("strTypeDesc") and h.has("strDesc") and h.has("uIDAction") and h.has("ucUseRule") and h.has("unMonopoly") and raw_stone[h.strTypeDesc]=="宝石" and raw_stone[h.strDesc].contains("100%使装备等级提升") and raw_stone[h.uAmountLimit]=="1" and raw_stone[h.uIDAction]=="0" and raw_stone[h.ucUseRule]=="0" and raw_stone[h.unMonopoly]=="0" and raw_stone[h.uPrice]=="0":
		stone={"id":STONE,"name":raw_stone[h.szName]}
	var ordered=seeds.keys();var high_ids=advanced_seeds.keys();high_ids.sort();ordered.append_array(high_ids)
	for id in ordered:
		var high=advanced_seeds.has(id)
		var base=seeds.get(id,{});var seed=rows.get(id,PackedStringArray());var mark=registry.get(id,PackedStringArray())
		if seed.is_empty() or mark.is_empty():continue
		if high:
			var prev_id=str(int(id)-10);var old=items.get(prev_id,advanced_items.get(prev_id,{}))
			var old_raw=rows.get(prev_id,PackedStringArray())
			if old.is_empty() or old_raw.is_empty():continue
			var level=seed[h.usRequiredLevel]
			if not Armor.number(level,Scope.MAX_LEVEL) or int(level)<70 or int(level)<=int(old.usRequiredLevel) or seed[h.szName].is_empty():continue
			# Between levels only descriptive text, level, price, wear, and the existing
			# stat columns may change. In particular, do not reinterpret new restrictions.
			var high_pc="unAttrPercentAdd_3" if old.stat=="def" else "unAttrPercentAdd_4"
			var high_flat="unAttrValueAdd_3" if old.stat=="def" else "unAttrValueAdd_7"
			var different=false
			for k in cols:
				if k not in ["uID","szName","strTypeDesc","strDesc","usRequiredLevel","uPrice","uAmountLimit",high_pc,high_flat] and seed[h[k]]!=old_raw[h[k]]:different=true;break
			if different:continue
			base=old.duplicate(true);base.id=id;base.name=seed[h.szName];base.usRequiredLevel=int(level);base.uPrice=int(seed[h.uPrice]);base.uAmountLimit=seed[h.uAmountLimit];base.pct=int(seed[h[high_pc]]);base.fixed=int(seed[h[high_flat]]);base.advanced=true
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
		var family={};var prev=[-1,-1,-1,-1];var valid=true;var reviewed_description_count=0
		for rank in 5:
			var key=str(int(id)+rank);var x=rows.get(key,PackedStringArray());var reg=registry.get(key,PackedStringArray())
			if x.is_empty() or reg.is_empty() or reg[9]!=["1000","500","200","50","0"][rank]:valid=false;break
			for c in range(1,18):
				if c!=9 and reg[c]!=mark[c]:valid=false;break
			for k in cols:
				if k not in varying and x[h[k]]!=seed[h[k]]:
					# Only this exact original robe family and the one literal
					# title substitution in its four non-white descriptions.
					if review_settings.exact_131130_description and id=="131130" and rank>0 and k=="strDesc" and seed[h[k]].count("玄元天尊")==1 and x[h[k]]==seed[h[k]].replace("玄元天尊","玄元真君"):
						reviewed_description_count+=1;continue
					valid=false;break
			for k in varying:
				if not Armor.number(x[h[k]],100000000):valid=false;break
			if not valid:break
			var r=base.duplicate(true);r.id=key;r.quality_rank=rank;r.pct=int(x[h[pc]]);r.fixed=int(x[h[flat]]);r.uPrice=int(x[h.uPrice]);r.uAmountLimit=x[h.uAmountLimit]
			var cap=State.wear_cap(r)
			if cap<1 or cap<prev[3] or r.pct<prev[0] or r.fixed<prev[1] or r.pct>250 or r.fixed>10000 or r.uPrice<=prev[2] or (r.pct==prev[0] and r.fixed==prev[1]):valid=false;break
			family[key]=r;prev=[r.pct,r.fixed,r.uPrice,cap]
		if valid and family.size()==5:
			# If the reviewed four-variant title is used, it must appear
			# in precisely the four original non-white rows.
			if reviewed_description_count!=0 and reviewed_description_count!=4:continue
			if high:
				# Require five coherent same-quality level edges, not just a coincident ID.
				for rank in 5:
					var key=str(int(id)+rank);var old_key=str(int(id)+rank-10);var old=items.get(old_key,advanced_items.get(old_key,{}));var r=family[key]
					if old.is_empty() or old.stat!=r.stat or old.slot!=r.slot or int(old.quality_rank)!=rank or int(r.usRequiredLevel)<=int(old.usRequiredLevel) or not Scope.increasing_price(int(old.uPrice),int(r.uPrice),int(r.usRequiredLevel)) or r.pct<old.pct or r.fixed<old.fixed or (r.pct==old.pct and r.fixed==old.fixed) or State.wear_cap(r)<State.wear_cap(old):valid=false;break
				if not valid:continue
				advanced_items.merge(family)
				if id=="131130" and reviewed_description_count==4:
					reviewed_exceptions[id]={"kind":"exact_description_substitution","white":"玄元天尊","nonwhite":"玄元真君","count":4}
				if id=="136150" and reviewed_last_robe_duplicate:
					reviewed_exceptions["136154"]={"kind":"identical_18_field_duplicate","count":2}
				for rank in 4:advanced_edges[str(int(id)+rank)]=str(int(id)+rank+1)
				for rank in 5:advanced_levels[str(int(id)+rank-10)]=str(int(id)+rank)
			else:
				items.merge(family)
				for rank in 4:edges[str(int(id)+rank)]=str(int(id)+rank+1)
	if edges.is_empty() or not current(true):return fail("未核原防具同族五品质，保留现有白品目录。")
	return true

func all_items()->Dictionary:
	var out=items.duplicate();out.merge(advanced_items);return out
func has(id:String)->bool:return items.has(id) or advanced_items.has(id)
func row(id:String)->Dictionary:return items.get(id,advanced_items.get(id,{}))
func next_grade(id:String)->String:return str(edges.get(id,advanced_edges.get(id,"")))
