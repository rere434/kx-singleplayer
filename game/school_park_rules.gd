extends RefCounted
## Original daily facts and explicit local completion policy are separate.
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Practice=preload("res://game/online_practice.gd")
const CFG="res://rules/school_park.json"
const OVER="user://school_park.local.json"
const KEY="local_school_park_v1"
const NATIVE_LIMIT=10
const BLESSED_EXTRA=5
const PITY=6
# role, exact capture-domain name / file / target-tree dimensions,
# original two indistinguishable MonsterType foreign keys, original appearance.
const PARK={1:["蜀山","10142","pet-shu",120,"402700","雪猿","537","10002","24185"],2:["蓬莱","10140","pet-peng",132,"402600","仙人球","536","10001","24186"],3:["修罗","10141","pet-xiu",132,"301800","见习死神","534","10014","24187"],4:["禅宗","10144","pet-mi",116,"402500","罗汉熊","535","10000","24188"],5:["望月","10143","pet-wang",96,"201600","飞天","533","10021","24189"],6:["罗刹","10517","pet-rs",120,"312000","忍者猫","251","25984","25985"]}
const MAX_BATTLES=1200
const MAX_CATCHES=100000
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func n(x,lo:int,hi:int)->bool:return Role._exact_int(x,lo,hi)
static func hex(x)->bool:return x is String and x.length()==64 and x.is_valid_hex_number() and x==x.to_lower()
static func school(p:Dictionary)->int:return int(Role.get_role(p).get("school_id",0))
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.size()!=27 or c.get("schema")!="kx.local-school-park/1":return {}
	var ud=DirAccess.open("user://");if ud==null or ud.is_link(OVER.get_file()) or ud.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>8192:return {}
		var t=f.get_as_text();var patch=JSON.parse_string(t);if not patch is Dictionary or patch.is_empty():return {}
		for k in patch:
			if k=="schema" or not c.has(k) or t.count('"'+str(k)+'"')!=1:return {}
			c[k]=patch[k]
	return valid_policy(c)
static func valid_policy(c)->Dictionary:
	if not c is Dictionary or c.size()!=27 or c.get("schema")!="kx.local-school-park/1":return {}
	c=c.duplicate(true)
	for k in ["enabled","local_visit_enabled"]:
		if not c.get(k) is bool:return {}
	if c.get("quota_mode") not in ["success","attempt"] or c.get("encounter_mode") not in ["native_only","local_fillers"]:return {}
	for lim in [["hero_xp_divisor",1,100000],["silver_divisor",1,100000],["min_visit_level",1,300],["normal_limit",1,NATIVE_LIMIT],["blessed_extra",0,BLESSED_EXTRA],["walk_steps_min",1,200],["walk_steps_max",1,200],["native_bp",0,10000],["capture_base_bp",0,10000],["capture_injury_bp",0,10000],["local_pet_level",1,20],["local_loyalty",20,100],["local_hp",1,100000],["local_mp",1,500],["local_atk",1,100000],["local_def",1,100000],["local_spd",1,1000],["local_enemy_hp",1,100000],["local_enemy_mp",1,500],["local_enemy_atk",1,100000],["local_enemy_def",1,100000],["local_enemy_spd",1,1000]]:
		if not n(c.get(lim[0]),lim[1],lim[2]):return {}
		c[lim[0]]=int(c[lim[0]])
	if c.walk_steps_max<c.walk_steps_min:return {}
	return c
static func genuine_blessing(p:Dictionary,source:String,t:int)->Dictionary:
	# Only the real purchased/consumed original blessing, NOT daily double-XP
	# status, practice points, a saved bool or a similarly named online offer.
	if not p.has(Practice.KEY):return {"ok":true,"active":false,"uid":"","end":0}
	var model=Practice.new()
	if not model.prepare(source,true) or not model.fresh(true):return no("原神之祝福资料未核；不授权额外捕捉。")
	var v=model.inspect(p,t)
	if not v.ok:return v
	return {"ok":true,"active":bool(v.active),"uid":str(v.record.uid) if v.active else "","end":int(v.record.end) if v.active else 0}
static func park_domain(s:int)->String:return str(PARK.get(s,["",""])[1])
static func local_pet(s:int,c:Dictionary)->Dictionary:
	if not PARK.has(s) or c.is_empty():return {}
	var q=PARK[s]
	return {"name":q[5],"type_id":q[4],"avatar":"monster_"+q[6],"origin":"local_school_park","manifested_variant":"local_native_ordinary","level":c.local_pet_level,"loyalty":c.local_loyalty,"total_stars":0,"deployed":false,"xp":0,"contract_mp":c.local_mp,"attrs":{"hp":c.local_hp,"atk":c.local_atk,"def":c.local_def,"spd":c.local_spd}}
