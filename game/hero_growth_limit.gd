extends RefCounted
## Independent player growth limit, not a GodLevelType next-Yuan requirement.
## Source levexp.dat covers 1–250; 250 is a supported local ceiling, not proof
## of a running official server's cap. The 2011 official 202 cap is optional.
const BASE="res://rules/hero_growth_limit.json"
const OVER="user://hero_growth_limit.local.json"
const MAX_LEVEL=250
const MODES=["source_table","historical_2011","custom"]
static func integer(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func settings()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.size()!=3 or c.get("schema")!="kx.hero-growth-limit/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["mode","custom_cap"]:return {}
			c[k]=q[k]
	if c.get("mode") not in MODES or not integer(c.get("custom_cap"),1,MAX_LEVEL):return {}
	c.custom_cap=int(c.custom_cap)
	return c
static func limit()->int:
	var c=settings()
	if c.is_empty():return -1
	match c.mode:
		"source_table":return MAX_LEVEL
		"historical_2011":return 202
		_:return c.custom_cap
static func effective(level:int,feature_cap:int=MAX_LEVEL)->int:
	var cap=limit()
	if cap<1 or feature_cap<1 or level<1:return -1
	# Never downgrade or erase existing higher-level saves when choosing a
	# smaller explicit policy. Already above it means no further growth.
	return maxi(level,mini(cap,feature_cap))
static func caption()->String:
	var c=settings()
	if c.is_empty():return "人物成长规则无效"
	var name_="本机原表支持" if c.mode=="source_table" else "2011官网" if c.mode=="historical_2011" else "本机自定义"
	return "%s上限%d"%[name_,limit()]
