extends RefCounted
const BASE="res://rules/fish_hunt.json"
const LOCAL="user://fish_hunt.local.json"
static func _int(x,lo:int,hi:int)->bool:
	return (x is int or x is float) and is_finite(float(x)) and x==floor(x) and x>=lo and x<=hi
static func load_policy(overlay:String=LOCAL)->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not b is Dictionary or b.get("schema")!="kx.local-fish-hunt/1":return {}
	if not overlay.is_empty() and FileAccess.file_exists(overlay):
		var f=FileAccess.open(overlay,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return {}
		for k in j.data:
			if not k in ["entry_policy","hero_xp_divisor","scales_per_victory","fish_stats"]:return {}
			if k=="fish_stats":
				if not j.data[k] is Dictionary:return {}
				var stats=b.fish_stats.duplicate(true);stats.merge(j.data[k],true);b[k]=stats
			else:b[k]=j.data[k]
	if b.get("entry_policy") not in ["local_entry","require_original_level","require_original_level_and_3546"]:return {}
	if not _int(b.get("hero_xp_divisor"),1,100000) or not _int(b.get("scales_per_victory"),1,5):return {}
	var stats=b.get("fish_stats");if not stats is Dictionary or stats.size()!=5:return {}
	for k in ["hp","mp","atk","def","spd"]:
		if not _int(stats.get(k),1,100000):return {}
	return b
