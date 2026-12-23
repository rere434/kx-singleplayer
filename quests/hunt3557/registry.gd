extends RefCounted
## Small, bundled identity registry. No user policy overlay can add/alter original identity.
## Only same schema collection contracts are supported (same map/NPC, exactly five).
const PATH="res://rules/hunt_contracts.json"
const PATROLS=[
	{"id":"3606","title":"洞窟巡查① 荧光猫","label":"① 击退荧光猫","type":"425200","look":"468"},
	{"id":"3607","title":"洞窟巡查② 保镖鸡","label":"② 击退保镖鸡","type":"400200","look":"405"}]
const OTHER_OWNED=["3548","3549","3550","3603","3606","3607"]
static func digits(v)->bool:
	return v is String and v.length() in range(1,10) and v.is_valid_int() and int(v)>0 and str(int(v))==v
static func word(v)->bool:
	if not v is String or v.is_empty() or v.length()>48:return false
	for ch in v:
		if not ch in "abcdefghijklmnopqrstuvwxyz_0123456789":return false
	return true
static func text_field(v)->bool:return v is String and not v.is_empty() and v.length()<100 and not v.contains("[") and not v.contains("]") and not v.contains("\n") and not v.contains("�")
static func integer(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func load_rows(path:String=PATH)->Array:
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>65536:return []
	var parsed=JSON.parse_string(f.get_as_text());if not parsed is Dictionary or parsed.get("schema")!="kx.hunt-identity-registry/1" or not parsed.get("collections") is Array:return []
	if parsed.collections.size()>24:return []
	var ids={};var items={};var stashes={};var policies={};var rows=[]
	for r in parsed.collections:
		if not r is Dictionary:return []
		for k in r:
			if k not in ["id","title","item","item_name","short","enemy","type","species","look","face_rel","template","face_amount","stash","policy","qty","stats","legacy","lv_min","lv_max","book"]:return []
		for k in ["id","item","type","look"]:
			if not digits(r.get(k)):return []
		if r.id in OTHER_OWNED or ids.has(r.id) or items.has(r.item) or r.get("book","Questinfo.dat") not in ["Questinfo.dat","QuestInfo2.dat"]:return []
		for k in ["title","item_name","short","enemy","species"]:
			if not text_field(r.get(k)):return []
		for k in ["stash","policy","qty","stats"]:
			if not word(r.get(k)):return []
		if r.stash in ["accepted","completed","last_xp","source_stamp","v"] or stashes.has(r.stash) or policies.has(r.policy) or r.qty!=r.stash+"_per_victory" or r.stats not in ["fish_stats","enemy_stats"]:return []
		if not r.get("legacy") is bool or r.legacy!=(r.id in ["3557","3556"]):return []
		var face=RegEx.new();face.compile("^data/eudemonface/[0-9]{5}\\.dds$")
		if not r.get("face_rel") is String or face.search(r.face_rel)==null:return []
		if not r.legacy and (not digits(r.get("template")) or not integer(r.get("face_amount"),1,99) or not integer(r.get("lv_min"),1,9999) or not integer(r.get("lv_max"),int(r.lv_min),9999)):return []
		# Compatibility fields of the two shipped old saves cannot be reassigned.
		if r.id=="3557" and (r.stash!="scales" or r.policy!="fish_hunt" or r.stats!="fish_stats"):return []
		if r.id=="3556" and (r.stash!="crystals" or r.policy!="crystal_hunt" or r.stats!="enemy_stats"):return []
		if r.id=="3560" and (r.stash!="combs" or r.policy!="comb_hunt"):return []
		var policy_path="res://rules/"+str(r.policy)+".json"
		if not FileAccess.file_exists(policy_path):return []
		ids[r.id]=true;items[r.item]=true;stashes[r.stash]=true;policies[r.policy]=true;rows.append(r.duplicate(true))
	return rows
static func find(id:String)->Dictionary:
	for r in load_rows():
		if r.id==id:return r
	return {}
static func all_hunts(collections:Array)->Array:return collections+PATROLS
static func is_portrait(source_id:String,type:String)->bool:
	for r in all_hunts(load_rows()):
		if source_id=="face_"+str(r.look) and type==r.type:return true
	return false
