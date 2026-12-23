extends RefCounted
const BASE="res://rules/cave_patrol.json"
const LOCAL="user://cave_patrol.local.json"
static func load_rules(overlay:String=LOCAL)->Dictionary:
	var rules=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not rules is Dictionary or rules.get("schema")!="kx.cave-patrol/1":return {}
	if not overlay.is_empty() and FileAccess.file_exists(overlay):
		var f=FileAccess.open(overlay,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var value=JSON.parse_string(f.get_as_text())
		if not value is Dictionary:return {}
		for k in value:
			if k not in ["entry_policy","hero_xp_divisor","enemy_stats"]:return {}
			if k=="enemy_stats":
				if not value[k] is Dictionary:return {}
				rules[k].merge(value[k],true)
			else:rules[k]=value[k]
	if rules.entry_policy not in ["local_demo","strict"] or not _whole(rules.hero_xp_divisor,1,100000):return {}
	if not rules.enemy_stats is Dictionary or rules.enemy_stats.size()!=5:return {}
	for k in ["hp","mp","atk","def","spd"]:
		if not _whole(rules.enemy_stats.get(k),1,100000):return {}
	return rules
static func _whole(v,a:int,b:int)->bool:return (v is float or v is int) and is_finite(float(v)) and v==floor(v) and v>=a and v<=b
