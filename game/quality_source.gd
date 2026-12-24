extends RefCounted
## Read only an explicitly supported accessory family. Never reinterpret an online price as silver.
const Db = preload("res://runtime/content_db.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const Gear = preload("res://game/accessory_catalog.gd")
const STONE = "8003013"
const LEVEL_STONE="8003003"
const FILES = [["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","EquipImprove.dat"],["ini","EquipConvert.ini"]]
const LIMITS = [128,2097152,33554432,2097152,2097152]
var source := ""
var snapshots: Array = []
var items: Dictionary = {} # the five retained rows of each approved family
var edges: Dictionary = {}
var converted={} # Wearable, expressly paired target only; never a seller nor a grade-up edge.
var shop_alternates={} # Exactly two verified rank-three spirit-shop items. Not exchange edges.
var conversion_bases={} # Source-only grade-zero training vectors.
var advanced_items={}
var advanced_edges={}
var advanced_levels={}
var level_stone={}
var gem: Dictionary = {}
var armor_grade=preload("res://game/armor_grade_source.gd").new()
var weapon_grade=preload("res://game/weapon_grade_source.gd").new()
var error := ""

static func uint_text(s:String,limit:int)->bool:
	return not s.is_empty() and s.length()<=10 and s.is_valid_int() and str(int(s))==s and int(s)>=0 and int(s)<=limit

func current(deep:bool=false)->bool:
	if snapshots.size()!=FILES.size(): return false
	var db=Db.new(); db.root_path=source
	for i in snapshots.size():
		var r=snapshots[i];var p=db._safe_file(FILES[i])
		var f=FileAccess.open(p,FileAccess.READ) if not p.is_empty() else null
		if f==null or p!=r.path or f.get_length()!=r.size or FileAccess.get_modified_time(p)!=r.mtime or (deep and FileAccess.get_sha256(p)!=r.sha):return false
	return true

func fail(why:String)->bool:
	gem.clear();items.clear();edges.clear();advanced_items={};converted={};shop_alternates={};conversion_bases={};advanced_edges={};advanced_levels={};level_stone={};snapshots.clear();armor_grade=preload("res://game/armor_grade_source.gd").new();weapon_grade=preload("res://game/weapon_grade_source.gd").new();error=why;return false

func load_local(path:String,base:Dictionary,include_armor:=true,include_weapon:=true)->bool:
	source=path; gem={}; items={}; edges={}; advanced_items={};converted={};shop_alternates={};conversion_bases={};advanced_edges={};advanced_levels={};level_stone={};snapshots=[]; error="";armor_grade=preload("res://game/armor_grade_source.gd").new();weapon_grade=preload("res://game/weapon_grade_source.gd").new()
	if path.is_empty() or not path.is_absolute_path():return fail("缺少已展开的原始资料。")
	var db=Db.new();db.root_path=path
	for ix in FILES.size():
		var p=db._safe_file(FILES[ix]);var f=FileAccess.open(p,FileAccess.READ) if not p.is_empty() else null
		if f==null or f.get_length()<1 or f.get_length()>LIMITS[ix]:return fail("缺原表："+"/".join(FILES[ix]))
		snapshots.append({"path":p,"size":f.get_length(),"mtime":FileAccess.get_modified_time(p),"sha":FileAccess.get_sha256(p)})
	if FileAccess.get_file_as_string(snapshots[0].path).strip_edges()!="5670":return fail("仅核过5670的改良资料。")
	var wanted={STONE:true,LEVEL_STONE:true}
	for id in Gear.IDS:
		if not base.has(id):return fail("普通饰品来源不完整。")
		for rank in 5:wanted[str(int(id)+rank)]=true
	wanted["161000"]=true
	var advanced_seeds={}
	for id in Gear.IDS:
		if str(int(id)+10) in Gear.IDS:continue
		for step in range(1,Scope.MAX_FORWARD_STEPS+1):
			var dest=str(int(id)+step*10)
			if dest.left(3)!=id.left(3):break
			advanced_seeds[dest]=id
			for rank in 5:wanted[str(int(dest)+rank)]=true
	# Grade 4 conversion list is independent corroboration, not an upgrade-edge table.
	var section:="";var count_req:=0;var count_exchange:=0;var qual=[]
	var pairbag={};var pair_to={}
	for x in FileAccess.get_file_as_bytes(snapshots[4].path).get_string_from_ascii().split("\n",false):
		var s=x.strip_edges()
		if s.begins_with("["):
			section=s
			if s=="[Require]":count_req+=1
			if s=="[EquipConvert]":count_exchange+=1
		elif section=="[Require]" and s.begins_with("Quality="):qual.append(s)
		elif section=="[EquipConvert]":
			var a=s.replace("\t"," ").split(" ",false)
			if a.size()==2 and uint_text(a[0],999999) and uint_text(a[1],999999) and a[0]!=a[1] and a[0].ends_with("4") and a[1].ends_with("4") and a[0].right(3)==a[1].right(3):
				pairbag[a[0]]=int(pairbag.get(a[0],0))+1;pair_to[a[0]]=a[1]
	if count_req!=1 or count_exchange!=1 or qual!=["Quality=4"]:return fail("缺唯一的四品条件。")
	# Candidates are read directly from this client. A slot ID alone never
	# introduces an item; the native playable source family must pass below.
	var eligible={}
	for src in pair_to:
		# Alternate no-shelf 141/151 ownership needs its own reviewed
		# terms. Extend only grade-four reciprocal endpoints along the actual
		# already admitted primary family; never register a lower alternate grade.
		if src.left(3) not in ["140","150"] or int(src.right(3))>Scope.MAX_PRIMARY_ACCESSORY_SUFFIX:continue
		var dst=str(pair_to[src]);var white=src.left(5)+"0"
		var alt="141" if src.left(3)=="140" else "151"
		if dst.left(3)!=alt or pairbag.get(src)!=1 or pairbag.get(dst)!=1 or pair_to.get(dst)!=src or (white not in Gear.IDS and not advanced_seeds.has(white)):continue
		eligible[src]=dst
		for grade in 5:wanted[str(int(dst.left(5)+"0")+grade)]=true
	var registry={};var signatures={}
	for x in FileAccess.get_file_as_bytes(snapshots[3].path).get_string_from_ascii().split("\n",false):
		var a=x.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()==0 or not wanted.has(a[0]):continue
		var ok=a.size()==18
		for n in a:
			if not uint_text(n,2100000000):ok=false;break
		registry[a[0]]=ok and not registry.has(a[0]);signatures[a[0]]=a if registry[a[0]] else PackedStringArray()
	var f=FileAccess.open(snapshots[2].path,FileAccess.READ)
	if f==null:return fail("无法读取物品表。")
	var raw=f.get_buffer(f.get_length())
	var decoded=raw.get_string_from_utf8()
	if raw.has(0) or (decoded.to_utf8_buffer()!=raw and not (raw.slice(0,3)==PackedByteArray([239,187,191]) and decoded.to_utf8_buffer()==raw.slice(3))):return fail("物品表编码无效。")
	var ls=decoded.split("\n",false)
	if ls.is_empty():return fail("物品表没有列头。")
	var cols=ls[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t");var idx={}
	for i in cols.size():
		if idx.has(cols[i]):return fail("物品字段重名。")
		idx[cols[i]]=i
	for k in ["uID","szName","usRequiredLevel","uAmountLimit","uPrice","uEmoneyPrice","strTypeDesc","strDesc","unAttrPercentAdd_0","unAttrPercentAdd_1","unAttrPercentAdd_2","unAttrValueAdd_0","unAttrValueAdd_1","unAttrValueAdd_2"]:
		if not idx.has(k):return fail("缺物品字段："+k)
	var rows={}
	for i in range(1,ls.size()):
		var line=ls[i].trim_suffix("\r");var id=line.get_slice("\t",idx.uID)
		if not wanted.has(id):continue
		var ar=line.split("\t",true);var row={}
		if ar.size()==cols.size() and not rows.has(id):
			for j in cols.size():row[cols[j]]=ar[j]
		rows[id]=row
	var g=rows.get(STONE,{})
	if g.get("szName")!="白碧石" or g.get("strTypeDesc")!="宝石" or not str(g.get("strDesc","")).contains("100%使装备品质提升") or g.get("uAmountLimit")!="1":return fail("未获唯一且明确的白碧石用途。")
	gem={"id":STONE,"name":g.szName}
	var level_material=rows.get(LEVEL_STONE,{})
	if level_material.get("szName")=="强化斑斓石" and level_material.get("strTypeDesc")=="宝石" and str(level_material.get("strDesc","")).contains("100%使装备等级提升") and level_material.get("uAmountLimit")=="1" and level_material.get("uPrice")=="0":
		var valid_material=true
		for key in ["uIDAction","ucUseRule","unMonopoly","ucRequiredProfession","ucRequiredSex","usRequiredLevel","ucGem1","ucGem2"]:
			if level_material.get(key)!="0":valid_material=false;break
		if valid_material:level_stone={"id":LEVEL_STONE,"name":level_material.szName}
	for id in Gear.IDS:
		var seed=rows.get(id,{});var max_id=str(int(id)+4)
		if seed.is_empty() or int(pairbag.get(max_id,0))!=1:continue
		var stat=1 if id.left(3)=="110" else (2 if id.left(3) in ["121","140"] else 0)
		var pc="unAttrPercentAdd_"+str(stat);var va="unAttrValueAdd_"+str(stat)
		var allowed=["uID","uPrice","uEmoneyPrice","uAmountLimit",pc,va]
		var accepted={};var prev_pct=-1;var prev_fix=-1;var ok=true
		for rank in 5:
			var n=str(int(id)+rank);var r=rows.get(n,{})
			if r.is_empty() or registry.get(n)!=true:ok=false;break
			for k in base[id]:
				if k=="slot":continue
				if not seed.has(k) or str(base[id][k])!=seed[k]:ok=false;break
			for k in cols:
				if k in allowed:continue
				if r[k]!=seed[k]:ok=false;break
			if not ok:break
			for k in allowed:
				if not uint_text(r[k],100000000):ok=false;break
			var pct=int(r[pc]);var flat=int(r[va])
			if not ok or pct>250 or flat>10000 or pct<prev_pct or flat<prev_fix or (pct==prev_pct and flat==prev_fix):ok=false;break
			accepted[n]=r.duplicate();accepted[n].erase("strDesc");accepted[n].erase("strTypeDesc")
			accepted[n].slot=Gear.TYPESLOT[id.left(3)];accepted[n].quality_rank=rank
			prev_pct=pct;prev_fix=flat
		if ok and accepted.size()==5:
			items.merge(accepted)
			for rank in 4:edges[str(int(id)+rank)]=str(int(id)+rank+1)
	# Separate high accessory proof: only actual contiguous rows reached from an
	# already verified ordinary class. No additional cash/merchant/unknown type.
	var highs=advanced_seeds.keys();highs.sort()
	for id in highs:
		var seed=rows.get(id,{});var prior_id=str(int(id)-10)
		var prior=items.get(prior_id,advanced_items.get(prior_id,{}));var prev_raw=rows.get(prior_id,{})
		if seed.is_empty() or prior.is_empty() or prev_raw.is_empty() or not registry.get(id,false):continue
		var level=seed.get("usRequiredLevel","")
		if not uint_text(level,Scope.MAX_LEVEL) or int(level)<70 or int(level)<=int(prior.usRequiredLevel) or str(seed.get("szName","")).is_empty():continue
		# This is independent evidence of the original category. Only the actual
		# reciprocal pair is checked, never exposes counterpart types absent from the shop.
		var max_id=str(int(id)+4);var counterpart={"110":"111","111":"110","120":"121","121":"120","140":"141","150":"151"}[id.left(3)]+max_id.right(3)
		if pairbag.get(max_id,0)!=1 or pairbag.get(counterpart,0)!=1 or pair_to.get(max_id)!=counterpart or pair_to.get(counterpart)!=max_id:continue
		var stat=1 if id.left(3)=="110" else (2 if id.left(3) in ["121","140"] else 0)
		var pc="unAttrPercentAdd_"+str(stat);var va="unAttrValueAdd_"+str(stat)
		var varied=["uID","uPrice","uEmoneyPrice","uAmountLimit",pc,va]
		var ok=true
		for k in cols:
			if k not in ["uID","szName","strTypeDesc","strDesc","usRequiredLevel","uPrice","uAmountLimit",pc,va] and seed[k]!=prev_raw[k]:ok=false;break
		if not ok:continue
		var accepted={};var prev=[-1,-1,-1,-1];var mark=signatures[id]
		for rank in 5:
			var key=str(int(id)+rank);var r=rows.get(key,{});var reg=signatures.get(key,PackedStringArray());var old_key=str(int(key)-10);var old=items.get(old_key,advanced_items.get(old_key,{}))
			if r.is_empty() or old.is_empty() or reg.size()!=18 or reg[9]!=["1000","500","200","50","0"][rank]:ok=false;break
			for c in range(1,18):
				if c!=9 and reg[c]!=mark[c]:ok=false;break
			for k in cols:
				if k not in varied and r[k]!=seed[k]:ok=false;break
			for k in varied:
				if not uint_text(r[k],100000000):ok=false;break
			if not ok:break
			var pct=int(r[pc]);var flat=int(r[va]);var price=int(r.uPrice);var wear=int(r.uAmountLimit)
			if pct>250 or flat>10000 or pct<prev[0] or flat<prev[1] or price<=prev[2] or price>1000000 or wear<10 or wear>100000 or wear%10!=0 or wear<prev[3] or (pct==prev[0] and flat==prev[1]) or int(old.quality_rank)!=rank or int(old.usRequiredLevel)>=int(level) or old.slot!=Gear.TYPESLOT[id.left(3)] or pct<int(old.get(pc,0)) or flat<int(old.get(va,0)) or not Scope.increasing_price(int(old.uPrice),price,int(level)) or wear<int(old.uAmountLimit) or (pct==int(old.get(pc,0)) and flat==int(old.get(va,0))):ok=false;break
			var result=r.duplicate();result.erase("strDesc");result.erase("strTypeDesc");result.slot=old.slot;result.quality_rank=rank;result.advanced=true;accepted[key]=result;prev=[pct,flat,price,wear]
		if ok and accepted.size()==5:
			advanced_items.merge(accepted)
			for rank in 4:advanced_edges[str(int(id)+rank)]=str(int(id)+rank+1)
			for rank in 5:advanced_levels[str(int(id)+rank-10)]=str(int(id)+rank)
	for src in eligible:
		if not items.has(src) and not advanced_items.has(src):continue
		if src.left(3)=="150":read_ear_exchange(db,rows,signatures,pairbag,pair_to,src,eligible[src])
		else:read_ring_exchange(db,rows,signatures,pairbag,pair_to,src,eligible[src])
	if edges.is_empty() or not current(true):return fail("没有同名、同部位、同需求且五行逐级可验证的饰品；未改动装备。")
	if include_armor:armor_grade.load_local(path)
	if include_weapon:weapon_grade.load_local(path)
	return true

func accessory_has(id:String)->bool:return items.has(id) or advanced_items.has(id) or converted.has(id) or shop_alternates.has(id)
func accessory_row(id:String)->Dictionary:return items.get(id,advanced_items.get(id,converted.get(id,shop_alternates.get(id,{}))))
func all_accessories()->Dictionary:
	var out=items.duplicate();out.merge(advanced_items);out.merge(converted);out.merge(shop_alternates);return out
func armor_id(id:String)->bool:return armor_grade.has(id)
func weapon_id(id:String)->bool:return weapon_grade.has(id)
func supports(id:String)->bool:return accessory_has(id) or armor_id(id) or weapon_id(id)
func target(id:String)->String:
	if shop_alternates.has(id):return str(shop_alternates[id].premium_quality_target)
	return str(edges.get(id,advanced_edges.get(id,armor_grade.next_grade(id) if armor_grade.has(id) else weapon_grade.next_grade(id))))
func entry(id:String)->Dictionary:return accessory_row(id) if accessory_has(id) else (armor_grade.row(id) if armor_grade.has(id) else weapon_grade.row(id))
func entry_current(id:String,deep:=false)->bool:return current(deep) and (accessory_has(id) or (armor_id(id) and armor_grade.current(deep)) or (weapon_id(id) and weapon_grade.current(deep)))
func statline(id:String)->String:
	if accessory_has(id):return Gear.statline(accessory_row(id))
	if weapon_id(id):
		var w=weapon_grade.row(id);return "攻击 +%d%% / +%d"%[w.pct,w.flat]
	if armor_id(id):
		var row=armor_grade.row(id)
		return "%s +%d%% / +%d"%["防御" if row.stat=="def" else "敏捷",row.pct,row.fixed]
	return ""
func label(id:String)->String:
	if id==STONE:return "白碧石"
	var r=entry(id)
	return (str(r.get("szName",r.get("name","")))+"〔品质"+str(r.quality_rank)+"〕") if not r.is_empty() else id

# A paired alternate line can exist without a merchant entry. Require independent
# physical item/type/stat/quality proofs and reciprocal original conversion rows.
func read_ear_exchange(db,rows:Dictionary,reg:Dictionary,counts:Dictionary,pairs:Dictionary,src:="150024",dst:="151024"):
	read_alternate(db,rows,reg,counts,pairs,src,dst,{"150":"生命型耳环类","151":"法力型耳环类"},[0,0,1,1],"ear")
func read_ring_exchange(db,rows:Dictionary,reg:Dictionary,counts:Dictionary,pairs:Dictionary,src:="140034",dst:="141034"):
	# 141 retains the literal old mana category name; in 5670 its raw columns
	# agree with the independently named agile belt rather than with any MP row.
	var witness=rows.get("161000",{})
	if witness.is_empty():return
	for key in witness:
		if not (key.begins_with("unAttrPercentAdd_") or key.begins_with("unAttrValueAdd_")):continue
		if key in ["unAttrPercentAdd_4","unAttrValueAdd_7"]:
			if not uint_text(str(witness[key]),10000) or int(witness[key])<1:return
		elif witness[key]!="0":return
	read_alternate(db,rows,reg,counts,pairs,src,dst,{"140":"攻击型戒指类","141":"法力型戒指类","161":"敏捷型腰带类"},[2,2,4,7],"ring")
func read_alternate(db,rows:Dictionary,reg:Dictionary,counts:Dictionary,pairs:Dictionary,src:String,dst:String,types:Dictionary,ix:Array,slot:String):
	var white=dst.left(5)+"0";var pc="unAttrPercentAdd_"+str(ix[2]);var fx="unAttrValueAdd_"+str(ix[3]);var oldpc="unAttrPercentAdd_"+str(ix[0]);var oldfx="unAttrValueAdd_"+str(ix[1])
	if (not items.has(src) and not advanced_items.has(src)) or src.right(3)!=dst.right(3) or counts.get(src)!=1 or counts.get(dst)!=1 or pairs.get(src)!=dst or pairs.get(dst)!=src:return
	var cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if not cp is String:return
	db._cp=cp;var names={}
	for line in db._decode(FileAccess.get_file_as_bytes(snapshots[1].path),false).split("\n"):
		var a=line.strip_edges().split(",",true)
		if a.size()!=2 or not types.has(a[0]):continue
		if names.has(a[0]):return
		names[a[0]]=a[1]
	if names!=types:return
	var top=rows.get(dst,{});var old=rows.get(src,{});var base=rows.get(white,{})
	if top.is_empty() or old.is_empty() or base.is_empty() or top.get("szName","")=="" or top.get("szName")==old.get("szName"):return
	var vary=["uID","uPrice","uEmoneyPrice","uAmountLimit",pc,fx]
	for k in top:
		if k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit",oldpc,oldfx,pc,fx,"ucZhenFaEffect_0","ucZhenFaEffect_1"]:continue
		if top[k]!=old.get(k):return
	for k in top:
		if not (k.begins_with("unAttrPercentAdd_") or k.begins_with("unAttrValueAdd_")):continue
		if k not in [pc,fx] and top[k]!="0":return
	var previous=[-1,-1];var previous_price=0;var previous_wear=0
	var high=int(src.right(3))>74
	for i in 5:
		var id=str(int(white)+i);var r=rows.get(id,{});var sig=reg.get(id,PackedStringArray())
		if sig.size()!=18 or reg[white].size()!=18 or sig[9]!=["1000","500","200","50","0"][i] or r.size()!=base.size():return
		for c in range(1,18):
			if c!=9 and sig[c]!=reg[white][c]:return
		for k in base:
			if k not in vary and r.get(k)!=base[k]:return
		for k in vary:
			if not uint_text(str(r.get(k,"")),100000000):return
		var pair=[int(r[pc]),int(r[fx])]
		if pair[0]<=0 or pair[0]>250 or pair[1]<=0 or pair[1]>10000 or pair[0]<previous[0] or pair[1]<previous[1] or pair==previous:return
		# For the newly admitted high lines require all five corresponding
		# primary rows, not just similarly named grade-four endpoints. Their
		# complete raw fields agree except the native type/stat/name/durability
		# and formation categories already independently attested above.
		if high:
			var primary_id=str(int(src)-4+i);var primary=advanced_items.get(primary_id,{});var canonical=rows.get(primary_id,{})
			if primary.is_empty() or canonical.size()!=r.size() or int(primary.get("quality_rank",-1))!=i or primary.get("slot")!=slot or primary.get("usRequiredLevel")!=r.get("usRequiredLevel"):return
			for k in r:
				if k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit",oldpc,oldfx,pc,fx,"ucZhenFaEffect_0","ucZhenFaEffect_1"]:continue
				if r[k]!=canonical.get(k):return
			if int(r.uPrice)<=previous_price or int(r.uPrice)>1000000 or int(r.uAmountLimit)<maxi(10,previous_wear) or int(r.uAmountLimit)>100000 or int(r.uAmountLimit)%10!=0 or r.uEmoneyPrice!="0":return
			previous_price=int(r.uPrice);previous_wear=int(r.uAmountLimit)
		previous=pair
	var include=[white,dst]
	var third=str(int(white)+3)
	if third in ["141033","151023"] and rows[third].get("uEmoneyPrice")=="98" and ((slot=="ring" and rows[third].get("szName")=="金龙戒指") or (slot=="ear" and rows[third].get("szName")=="天霜耳坠")):include.append(third)
	for id in include:
		var result=rows[id].duplicate();result.erase("strDesc");result.erase("strTypeDesc");result.slot=slot;result.quality_rank=int(id.right(1))
		if slot=="ring":result.paired_secondary="spd"
		if id==dst:
			result.paired_original=src;converted[id]=result
		elif id==third:
			result.premium_quality_target=dst;shop_alternates[id]=result
		else:conversion_bases[id]=result
