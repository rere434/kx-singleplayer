extends RefCounted
const State=preload("res://game/addition_state.gd")
const BASE="res://rules/equipment_convert_policy.json"
const OVER="user://equipment_convert.local.json"
static func read()->Dictionary:
	var a=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not a is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if not a.has(k):return {}
			a[k]=patch[k]
	if not a.get("enabled") is bool or not State.number(a.get("stone_silver"),1,1000000) or not State.number(a.get("convert_silver"),0,1000000) or not State.number(a.get("maximum_rank_after"),9,12) or not a.get("reset_partial") is bool or not a.get("retarget_refine") is bool or not a.get("allow_native_ring_variant") is bool:return {}
	return a
