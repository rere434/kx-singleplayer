extends RefCounted
## Local deliberate paid practice, not recovered server proficiency XP.
const BASE="res://rules/sword_training_policy.json"
const LOCAL="user://sword_training.local.json"
const KEY="singleplayer_sword_training_v1"
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
static func integer(v,lo:int,hi:int)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func policy()->Dictionary:
	var out={}
	for path in [BASE,LOCAL]:
		if path==LOCAL and not FileAccess.file_exists(path):continue
		var f=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()<2 or f.get_length()>1024:return {}
		var s=f.get_as_text().strip_edges()
		if not s.begins_with("{") or not s.ends_with("}"):return {}
		var seen={}
		for pair in s.substr(1,s.length()-2).split(",",true):
			var bits=pair.split(":",true)
			if bits.size()!=2:return {}
			var key=bits[0].strip_edges();var value=bits[1].strip_edges()
			if key not in ['"silver_per_current_rank"','"new_ordinary_wins_per_rank"'] or seen.has(key) or not value.is_valid_int() or str(int(value))!=value or int(value)<1 or int(value)>999:return {}
			seen[key]=true;out[key.trim_prefix('"').trim_suffix('"')]=int(value)
		if path==BASE and out.size()!=2:return {}
	return out
static func rank(p:Dictionary,rules:Dictionary)->int:
	var initial=int(rules.get("initial_sword_skill",0))
	if not p.has(KEY):return initial
	var t=p[KEY];var wins=p.get("wins",0)
	if not t is Dictionary or t.size()!=2 or not integer(t.get("rank"),2,Scope.MAX_WEAPON_RANK) or not integer(t.get("wins_used"),int(t.rank)-1,1000000000) or not integer(wins,int(t.wins_used),1000000000):return -1
	# A local initial value of zero still suppresses learned rank until it is restored.
	return 0 if initial==0 else int(t.rank)
