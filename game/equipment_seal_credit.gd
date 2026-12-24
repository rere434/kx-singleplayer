extends RefCounted
const Role=preload("res://game/role_creation.gd")
const KEY="singleplayer_seal_credit_v1"
const BASE="res://rules/equipment_seal_policy.json"
const OVER="user://equipment_seal.local.json"
static func config()->Dictionary:
	var x=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not x is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if not x.has(k):return {}
			x[k]=patch[k]
	if not x.get("enabled") is bool or not Role._exact_int(x.get("gold_per_local_silver"),1,100000) or not Role._exact_int(x.get("local_contribution_per_ordinary_win"),0,100) or not Role._exact_int(x.get("local_contribution_cap"),10,10000000):return {}
	return x
static func ownership(p:Dictionary)->String:
	var r=Role.get_role(p)
	return "" if r.is_empty() else JSON.stringify([r.name,int(r.school_id),int(r.leader)]).sha256_text()
static func legacy_ownership(p:Dictionary)->String:
	# Old code hashed the unnormalized numerical JSON representation. A
	# valid same-role cold-save ledger may contain the float-format digest.
	var r=Role.get_role(p)
	return "" if r.is_empty() else JSON.stringify([r.name,float(r.school_id),float(r.leader)]).sha256_text()
static func ledger(p:Dictionary)->Dictionary:
	var owner=ownership(p)
	if owner=="":return {}
	var x=p.get(KEY,{"schema":1,"owner":owner,"earned":0,"spent":0,"last_claimed_count":0})
	if not x is Dictionary or x.size()!=5 or x.get("schema")!=1 or x.get("owner") not in [owner,legacy_ownership(p)] or not Role._exact_int(x.get("earned"),0,1000000000) or not Role._exact_int(x.get("spent"),0,int(x.earned)) or not p.get("claimed") is Array or not Role._exact_int(x.get("last_claimed_count"),0,p.claimed.size()):return {}
	var out=x.duplicate(true);out.owner=owner
	return out
static func balance(x:Dictionary)->int:return int(x.get("earned",0))-int(x.get("spent",0))
static func settle(p:Dictionary,ordinary:bool,res:Dictionary)->String:
	# Called exactly once, AFTER the existing normal victory ticket is claimed.
	if not ordinary or res.get("result")!="win" or not res.get("battle_id") in p.get("claimed",[]):return ""
	var cfg=config();var x=ledger(p)
	if cfg.is_empty() or not cfg.enabled or x.is_empty() or p.claimed.is_empty() or p.claimed.back()!=res.battle_id or p.claimed.size()<=int(x.last_claimed_count):return ""
	var n=mini(int(cfg.local_contribution_per_ordinary_win),mini(1000000000-int(x.earned),maxi(0,int(cfg.local_contribution_cap)-balance(x))))
	x.last_claimed_count=p.claimed.size();x.earned=int(x.earned)+n;p[KEY]=x
	return " · 本机师门贡献 +%d"%n if n>0 else ""
