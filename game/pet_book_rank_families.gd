extends RefCounted
const Helper=preload("res://game/native_pet_traits.gd")
const R=preload("res://game/role_creation.gd")
const S=preload("res://game/pet_book_source.gd")
const BASE="res://rules/pet_book_rank_families.json"
const LOCAL="user://pet_book_rank_families.local.json"
const VALUES={"2000019":[5,7,9,12,15,18,21,25,30],"2000079":[5,7,9,12,15,18,22,28,35],"2000071":[10,12,15,18,21,24,27,30,35],"2000072":[10,12,15,18,21,24,27,30,35]}
const KEYS={"2000019":"agility","2000079":"mana","2000071":"attack","2000072":"defense"}
static var cache_owner
static var cached={}
static func settings()->Dictionary:
	var j=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not j is Dictionary or j.size()!=10 or j.get("schema")!="kx.pet-rank-families/1":return {}
	j.erase("schema")
	var dir=DirAccess.open("user://");if dir==null or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		var o=JSON.parse_string(f.get_as_text());if not o is Dictionary:return {}
		for k in o:
			if not j.has(k):return {}
			j[k]=o[k]
	if not j.enabled is bool:return {}
	for key in KEYS.values():
		for suffix in ["_base","_increment"]:
			if not R._exact_int(j.get(key+suffix),1,1000):return {}
	return j
static func sources(s)->Dictionary:
	if s==null or not s.current():return {}
	if is_same(cache_owner,s):return cached
	var targets=[];var states=[];var need={}
	for sku in KEYS:
		if not s.facts.has(sku):continue
		var first=str(s.facts[sku].skill)
		for i in range(1,10):
			var id="6%d%s"%[i,first.substr(2)];targets.append(id);states.append(id+"01");need[id]=true
	var ma=s.subset(3,"idType",targets,["uLevel","idBookItem","uSort","strUsrOrPet","dwCostMp","nUsingType","uBatTypeLimit","usUpSucRate"])
	var st=s.subset(5,"dwSkillID",states,["strStatusName","strStatusDesc"])
	var h=Helper.new();h.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var exp=h.sections(FileAccess.get_file_as_bytes(s.marks[4].path),need);var out={}
	for sku in KEYS:
		var one=s.facts.get(sku,{});if one.is_empty():continue
		var first=str(one.skill);var pct1=int(VALUES[sku][0]);var fam={}
		for i in range(1,10):
			var id="6%d%s"%[i,first.substr(2)];var pct=int(VALUES[sku][i-1]);var row=ma.get(id,{});var note=exp.get(id,{});var stat=st.get(id+"01",{})
			var expect_txt=str(S.REF[sku][5]).replace(str(pct1)+"%",str(pct)+"%")
			var expect_status=str(S.REF[sku][6]).replace(str(pct1)+"%",str(pct)+"%")
			if row.get("idBookItem")!=(sku if i==1 else "0") or row.get("uLevel")!="1" or row.get("uSort")!="1001" or row.get("dwCostMp")!="0" or row.get("nUsingType")!="2" or row.get("uBatTypeLimit")!="1" or row.get("strUsrOrPet")!="E":break
			if note.get("Name")!=str(i)+"级"+one.title or note.get("Explain1")!=expect_txt or stat.get("strStatusName")!=one.title or stat.get("strStatusDesc")!=expect_status or not str(row.get("usUpSucRate","")).is_valid_int():break
			fam[i]={"id":id,"value":pct,"raw_rate":int(row.usUpSucRate),"signature":(id+"|"+note.Explain1+"|"+stat.strStatusDesc+"|"+row.usUpSucRate).sha256_text()}
		if fam.size()>=2:out[sku]=fam # An absent unrelated family must not poison the health ledger.
	cache_owner=s;cached=out;return cached
