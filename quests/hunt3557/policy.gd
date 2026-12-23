extends RefCounted
const BASE="res://rules/fish_hunt.json"
const LOCAL="user://fish_hunt.local.json"
static func _int(x,lo:int,hi:int)->bool:
	return (x is int or x is float) and is_finite(float(x)) and x==floor(x) and x>=lo and x<=hi
static func load_policy(overlay:String=LOCAL,contract_id:String="3557")->Dictionary:
	if contract_id not in ["3557","3556"]:return {}
	var b=JSON.parse_string(FileAccess.get_file_as_string(BASE if contract_id=="3557" else "res://rules/crystal_hunt.json"))
	if contract_id=="3556" and overlay==LOCAL:overlay="user://crystal_hunt.local.json"
	if not b is Dictionary or b.get("schema")!=("kx.local-fish-hunt/1" if contract_id=="3557" else "kx.local-crystal-hunt/1"):return {}
	var stats_key="fish_stats" if contract_id=="3557" else "enemy_stats"
	var qty_key="scales_per_victory" if contract_id=="3557" else "crystals_per_victory"
	if not overlay.is_empty() and FileAccess.file_exists(overlay):
		var f=FileAccess.open(overlay,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return {}
		for k in j.data:
			if not k in ["entry_policy","hero_xp_divisor",qty_key,stats_key]:return {}
			if k==stats_key:
				if not j.data[k] is Dictionary:return {}
				var stats=b[stats_key].duplicate(true);stats.merge(j.data[k],true);b[k]=stats
			else:b[k]=j.data[k]
	if contract_id=="3556":
		b["fish_stats"]=b.get("enemy_stats");b["scales_per_victory"]=b.get("crystals_per_victory")
	if b.get("entry_policy") not in ["local_entry","require_original_level","require_original_level_and_3546"]:return {}
	if not _int(b.get("hero_xp_divisor"),1,100000) or not _int(b.get("scales_per_victory"),1,5):return {}
	var stats=b.get("fish_stats");if not stats is Dictionary or stats.size()!=5:return {}
	for k in ["hp","mp","atk","def","spd"]:
		if not _int(stats.get(k),1,100000):return {}
	return b
