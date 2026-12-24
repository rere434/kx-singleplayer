extends RefCounted
## 5670: 570 has complete ordinary attack vectors and explicit ItemType cap12,
## but no independent ItemAdditionLimit entry (the observed entries there are
## +14). This independent opt-out is a reviewed local ordinary-only path, not
## a reconstruction of a missing high-addition limit.
const BASE="res://rules/dagger_ordinary_addition_review.json"
const LOCAL="user://dagger_ordinary_addition_review.local.json"
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
static func enabled()->bool:
	var r=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not r is Dictionary or r.size()!=1 or not r.get("enabled") is bool:return false
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>1024:return false
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary or patch.size()>1 or (not patch.is_empty() and not patch.get("enabled") is bool):return false
		return patch.get("enabled",r.enabled)
	return r.enabled
static func base_id(id:String)->bool:
	return id.length()==6 and id.left(3)=="570" and id.is_valid_int() and str(int(id))==id and id.ends_with("0") and int(id.right(3))<=Scope.MAX_WEAPON_SUFFIX-4
static func all_grades(id:String,variants:Dictionary,found:Dictionary)->bool:
	if not base_id(id):return false
	# Existing weapon source already independently establishes the grade and
	# level edges. Validate all five concrete raw item records again for the
	# ordinary cap, native attack type, profession, zero original holes and
	# equality to that admitted source. A missing/conflicting grade blocks
	# ONLY this reviewed family; no synthetic replacement or partial grant.
	for rank in 5:
		var item=str(int(id)+rank);var info=found.get(item,{});var r=variants.get(item,{})
		if info.is_empty() or r.is_empty() or info.get("uID")!=item or info.get("szName")!=r.get("name") or info.get("strTypeDesc")!="匕首" or info.get("ucRequiredProfession")!="6" or r.get("class")!="570" or int(r.get("school",0))!=6 or int(r.get("quality_rank",0))!=rank or r.get("id")!=item or info.get("ucAddLevelLimit")!="12" or info.get("ucGem1")!="0" or info.get("ucGem2")!="0":return false
		if info.get("uAmountLimit")!=r.get("uAmountLimit") or info.get("usRequiredLevel")!=str(r.get("level")) or info.get("uReqWeaponSkillLev")!=str(r.get("required_skill")) or info.get("uPrice")!=str(r.get("price")) or info.get("unAttrPercentAdd_2")!=str(r.get("pct")) or info.get("unAttrValueAdd_2")!=str(r.get("fixed")):return false
	return true
