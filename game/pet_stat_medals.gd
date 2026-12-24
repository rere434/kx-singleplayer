extends RefCounted
## A derived property of one proved individual, never inventory, player XP or a permanent write.
const Role=preload("res://game/role_creation.gd")
const Journal=preload("res://game/pet_journal.gd")
const KEYS=["hp","mp","atk","def","agi"]
const TITLE={"hp":"生命","mp":"法力","atk":"攻击","def":"防御","agi":"敏捷"}
const BATTLE={"hp":"max_hp","mp":"max_mp","atk":"atk","def":"def","agi":"spd"}
const UNIT="source_stat_medals"
const RULE="res://rules/pet_stat_medals.json"
const LOCAL="user://pet_stat_medals.local.json"
static func bad(s:String)->Dictionary:return {"ok":false,"message":s}
static func rules()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(RULE))
	if not b is Dictionary or b.get("schema")!="kx.pet-stat-medals/1" or not Role._exact_int(b.get("per_medal_percent"),1,1):return {}
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>1024:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","rounding"]:return {}
			b[k]=o[k]
	if not b.get("enabled") is bool or b.get("rounding") not in ["floor","nearest"]:return {}
	return b
static func acquire(p:Dictionary,seat:String,pet:Dictionary)->bool:
	var role=Role.get_role(p)
	if role.is_empty():return false
	if pet.get("origin")=="local_native_starter":return seat=="starter" and not Role.unit_pet(pet).is_empty() and role.starter_type==pet.get("type_id")
	return not Journal.proof(pet).is_empty()
static func inspect(p:Dictionary,seat:String,births,policy:Dictionary)->Dictionary:
	if policy.get("enabled")!=true or policy.get("rounding") not in ["floor","nearest"] or not Role._exact_int(policy.get("per_medal_percent"),1,1):return bad("勋章规则关闭或无效，未附加属性。")
	var ps=p.get("pets")
	if births==null or not ps is Dictionary or not ps.get(seat) is Dictionary:return bad("当前随身个体或本机物种依据未核。")
	var pet:Dictionary=ps[seat]
	if not acquire(p,seat,pet):return bad("没有可核实的本个体获得依据，不据展示模板发章。")
	var verified:Dictionary=births.inspect(pet)
	if not verified.ok:return bad(str(verified.get("message","个体数据未核。")))
	var uid:String=verified.uid
	for key in ps:
		if key==seat:continue
		var other=ps[key]
		if other is Dictionary and other.get("birth6") is Dictionary and other.birth6.get("uid")==uid:return bad("发现重复的个体编号，未给任一副本加成。")
	var facts={};var names=[]
	for key in KEYS:
		var lo=int(verified.bounds[key][0]);var hi=int(verified.bounds[key][1])
		var current=int(verified["values"][key]);var born=int(verified.born[key])
		var eligible=hi>lo and hi>0
		var earned=eligible and current==hi
		facts[key]={"born":born,"current":current,"cap":hi,"eligible":eligible,"initial":earned,"growth_known":false,"percent":1 if earned else 0}
		if earned:names.append(TITLE[key])
	return {"ok":true,"uid":uid,"seat":seat,"species":str(pet.get("type_id","")),"facts":facts,"names":names,"source":verified.authority,"rounding":policy.rounding}
static func apply_entry(u:Dictionary,p:Dictionary,seat:String,pet:Dictionary,births,policy:Dictionary)->void:
	if u.has(UNIT) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("source_pet_id")!=seat or u.get("source_type")!=pet.get("type_id"):return
	var r=inspect(p,seat,births,policy)
	if not r.ok or r.names.is_empty() or not pet.get("birth6") is Dictionary or pet.birth6.get("uid")!=r.uid:return
	var added={};var before={}
	for key in KEYS:
		if not r.facts[key].initial:continue
		var col=BATTLE[key];var base=u.get(col)
		if not Role._exact_int(base,0,1000000000):return
		before[col]=int(base)
		@warning_ignore("integer_division")
		added[col]=(int(base)+(50 if r.rounding=="nearest" else 0))/100
	for col in added:u[col]=int(u[col])+added[col]
	if added.has("max_hp"):u.hp=int(u.hp)+int(added.max_hp)
	if added.has("max_mp"):u.mp=int(u.mp)+int(added.max_mp)
	u[UNIT]={"uid":r.uid,"initial":r.names.duplicate(),"base":before,"added":added,"growth_known":false}
