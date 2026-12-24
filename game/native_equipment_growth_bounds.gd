extends RefCounted
## 5670 original ordinary five-grade progression. These are observed table
## boundaries, not hero XP/cap or a claim about the original server training formula.
const MAX_LEVEL=200
const MAX_WEAPON_RANK=26
const MAX_WEAPON_SUFFIX=254
const MAX_PRIMARY_ACCESSORY_SUFFIX=154
const MAX_ORIGINAL_WEAPON_XP=1000000000000 # source 26th rank 117923981175 (> signed32)
const MAX_FORWARD_STEPS=19 # ordinary weapons: from sold rank7 to original rank26
static func increasing_price(old_price:int,new_price:int,new_level:int)->bool:
	return old_price>0 and (new_price>old_price or (new_level==MAX_LEVEL and new_price==old_price))
const REVIEW_BASE="res://rules/native_equipment_growth_review.json"
const REVIEW_LOCAL="user://native_equipment_growth_review.local.json"
static func review_settings()->Dictionary:
	var fallback={"exact_136154_duplicate":false,"exact_131130_description":false}
	var base_=JSON.parse_string(FileAccess.get_file_as_string(REVIEW_BASE))
	if not base_ is Dictionary or base_.size()!=2:return fallback
	for k in fallback:
		if not base_.get(k) is bool:return fallback
	if FileAccess.file_exists(REVIEW_LOCAL):
		var file_=FileAccess.open(REVIEW_LOCAL,FileAccess.READ)
		if file_==null or file_.get_length()>1024:return fallback
		var local_=JSON.parse_string(file_.get_as_text())
		if not local_ is Dictionary:return fallback
		for k in local_:
			if not fallback.has(k) or not local_[k] is bool:return fallback
			base_[k]=local_[k]
	return base_
# Keep actual raw XP in signed 64-bit Godot integers. Column 4 remains
# explicitly unnamed: the recovered data does not establish a server formula.
static func decimal(s:String,lo:int,hi:int)->bool:
	return s.is_valid_int() and str(int(s))==s and int(s)>=lo and int(s)<=hi
static func proficiency_rows(text:String)->Dictionary:
	var rows={};var seen={}
	for line in text.split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=4 or a[0]!="0" or not decimal(a[1],1,MAX_WEAPON_RANK):continue
		var k=a[1]
		if seen.has(k):rows.erase(k);continue
		seen[k]=true
		if not decimal(a[2],1,MAX_ORIGINAL_WEAPON_XP) or not decimal(a[3],1,1000000):continue
		rows[k]={"rank":int(k),"raw_xp":int(a[2]),"raw_fourth":int(a[3])}
	return rows
