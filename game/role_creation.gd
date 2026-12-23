extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Offline first-slot character creation. Does not read or write any save path.
const Codec=preload("res://runtime/content_db.gd")
const NATIVE={"402700":"537","402600":"536","301800":"534","402500":"535","201600":"533","312000":"251"}
const CAP=preload("res://game/capture_system.gd")
const TYPE_BY_SCHOOL=["","402700","402600","301800","402500","201600","312000"]
const AVATARS=["player_0001","player_0003"]
const VERSION=1
const OPENING_MODES=["adventure","experience"]
var opening_default:="experience"
var policy:Dictionary={};var policy_error=""
var root_path="";var schools:Dictionary={};var faces:Dictionary={};var c=Codec.new()
static func _fail(s:String)->Dictionary:return {"ok":false,"message":s}
static func text_ok(s:String)->bool:
	if s.length()<1 or s.length()>12 or s!=s.strip_edges():return false
	for i in s.length():
		var n=s.unicode_at(i)
		if not ((n>=0x4e00 and n<=0x9fff) or (n>=0x3400 and n<=0x4dbf) or (n>=65 and n<=90) or (n>=97 and n<=122) or (n>=48 and n<=57) or n==95 or n==45 or n==183):return false
	return true
static func _exact_int(n,lo:int,hi:int)->bool:
	return (n is int or n is float) and is_finite(float(n)) and n>=lo and n<=hi and floor(float(n))==float(n)
static func get_role(profile:Dictionary)->Dictionary:
	var r=profile.get("created_role")
	if not r is Dictionary or not _exact_int(r.get("version"),VERSION,VERSION) or not _exact_int(r.get("leader"),0,1) or not _exact_int(r.get("school_id"),1,6):return {}
	if not r.get("name") is String or not text_ok(r.name) or r.get("avatar")!=AVATARS[int(r.leader)] or r.get("starter_type")!=TYPE_BY_SCHOOL[int(r.school_id)]:return {}
	if r.has("opening_mode") and (not r.opening_mode is String or r.opening_mode not in OPENING_MODES):return {}
	return r
static func opening_mode(p:Dictionary)->String:
	# No migration: previous named and unnamed slots retain their old teaching behavior.
	if not p.has("created_role"):return "experience"
	var role=get_role(p)
	return str(role.get("opening_mode","experience")) if not role.is_empty() else "invalid"
static func demo_pet_rewards(p:Dictionary)->bool:return opening_mode(p)=="experience"
static func opening_caption(mode:String)->String:
	return "冒险开局" if mode=="adventure" else ("体验养宠" if mode=="experience" else "未知开局")
static func unit_pet(p:Dictionary)->Dictionary:
	var id=p.get("type_id","");var look=str(NATIVE.get(id,""))
	if look.is_empty() or p.get("origin","")!="local_native_starter" or p.get("avatar","")!="monster_"+look:return {}
	return {"id":id,"look":look,"avatar":"monster_"+look}
static func _read(db,rel:String,cap:int)->PackedByteArray:
	var path:String=db._safe_file(Array(rel.split("/")));var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()>cap:return PackedByteArray()
	return f.get_buffer(f.get_length())
func _text(rel:String,cap:int)->String:
	var v=_read(c,rel,cap);if v.is_empty() or v.find(0)>=0:return ""
	return c._decode(v,c._utf8_probe(v))
static func png_face(root:String,look:String)->Texture2D:
	if not look in NATIVE.values():return null
	var db=Codec.new();db.root_path=root;var bytes=_read(db,"ani/EudemonFace.ani",8*1024*1024);var active=false;var rel=""
	for ln in bytes.get_string_from_ascii().split("\n",false):
		var s=ln.strip_edges().to_lower()
		if s.begins_with("["):active=s=="[face"+look+"]";continue
		if active and s.begins_with("frame0="):
			if rel!="":return null
			rel=s.trim_prefix("frame0=").replace("\\","/")
	if rel.get_base_dir()!="data/eudemonface" or not rel.get_basename().get_file().is_valid_int() or rel.get_extension()!="dds":return null
	var b=_read(db,rel,1024*1024)
	if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)>512 or b.decode_u32(16)>512:return null
	var img=Image.new()
	if img.load_dds_from_buffer(b)!=OK or (img.is_compressed() and img.decompress()!=OK) or not img.get_used_rect().has_area():return null
	return ImageTexture.create_from_image(img)
static func policy_from_json(base,override):
	var ranges={"level":[1,99],"loyalty":[0,100],"stars":[0,60],"hp":[1,50000],"atk":[1,5000],"def":[0,5000],"spd":[1,2000]}
	if not base is Dictionary or base.get("schema")!="kx.local-role-creation/1" or not base.get("starter") is Dictionary or not override is Dictionary:return _fail("建角规则格式无效，未应用。")
	for k in base:
		if not k in ["schema","starter","opening","note"]:return _fail("建角规则含未知字段。")
	for k in override:
		if k not in ["starter","opening"]:return _fail("建角覆盖文件只允许 starter / opening 字段。")
	var defaults=base.get("opening",{"default":"experience"})
	var new_opening=override.get("opening",{})
	if not defaults is Dictionary or defaults.size()!=1 or not new_opening is Dictionary:return _fail("开局方式规则格式错误。")
	var pref=defaults.duplicate(true);pref.merge(new_opening,true)
	if pref.size()!=1 or not pref.get("default") is String or pref.default not in OPENING_MODES:return _fail("opening.default 仅支持 adventure 或 experience。")
	var add=override.get("starter",{});if not add is Dictionary:return _fail("starter 必须为对象。")
	var v=base.starter.duplicate(true);v.merge(add,true)
	if v.size()!=ranges.size():return _fail("原生宠起始参数不齐或有未支持字段。")
	for k in ranges:
		var n=v.get(k);if not (n is int or n is float) or not is_finite(float(n)) or floor(float(n))!=float(n) or n<ranges[k][0] or n>ranges[k][1]:return _fail("原生宠参数错误："+k)
		v[k]=int(n)
	return {"ok":true,"values":v,"opening":str(pref.default)}
func _load_policy()->bool:
	var path="user://role_creation.local.json";var patch={}
	if FileAccess.file_exists(path):
		var f=FileAccess.open(path,FileAccess.READ);if f==null or f.get_length()>65536:policy_error="无法读取本机建角覆盖文件或文件过大。";return false
		patch=JSON.parse_string(f.get_as_text())
	var result=policy_from_json(JSON.parse_string(FileAccess.get_file_as_string("res://rules/role_creation_policy.json")),patch)
	if not result.ok:policy_error=result.message;return false
	policy=result.values;opening_default=result.opening;return true
## Only two verified male/female looks. Do not follow or expose any URLs from this file.
static func read_shapes(text:String)->Dictionary:
	var table={};var active=-1
	for line in text.split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("["):
			active=0 if s=="[0]" else (1 if s=="[1]" else -1);continue
		if active<0 or s.begins_with(";"):continue
		var vals=s.split("=",true);if vals.size()!=2 or not vals[0].is_valid_int() or not vals[1].is_valid_int():continue
		var k=int(vals[0]);if k<1 or k>6:continue
		if not table.has(k):table[k]={}
		table[k][active]=-1 if table[k].has(active) else int(vals[1])
	return table

func load_local(root:String)->Dictionary:
	schools={};faces={};root_path=root;c.root_path=root;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	policy={};policy_error=""
	if not _load_policy():return _fail(policy_error)
	if not root.is_absolute_path():return _fail("没有可用的本机目录。")
	var body_shapes=read_shapes(_text("ini/RoleCreateSel.dat",131072))
	var assignments={};var aliases={};var section=0;var note=""
	for line in _text("ini/RoleCreateEudemonSel.dat",131072).split("\n",false):
		var s=line.strip_edges()
		if s.begins_with(";"):
			if s.length()>1 and s.length()<14 and not s.contains("/") and not s.contains("["):note=s.substr(1).strip_edges()
			continue
		if s.begins_with("[@faction") and s.ends_with("]"):
			var n=s.trim_prefix("[@faction").trim_suffix("]");section=int(n) if n.is_valid_int() else 0;continue
		if section and s.begins_with("[") and s.ends_with("]"):
			var id=s.substr(1,s.length()-2)
			if assignments.has(section):return _fail("建角表有重复门派。")
			if NATIVE.has(id):assignments[section]=id;aliases[section]=note
			section=0;note=""
	var school_names={};var index=0
	for ln in _text("ini/UserManualPointConfigScenario.ini",131072).split("\n",false):
		var s=ln.strip_edges()
		if s.begins_with("[") and s.ends_with("]"):index=int(s.trim_prefix("[").trim_suffix("]"));continue
		if s.begins_with("Features=") and index>0:school_names[index]=s.trim_prefix("Features=").get_slice("，",0)
	var types={};var dup={}
	for l in _text("ini/EudemonType.ini",3*1024*1024).split("\n",false):
		var f=l.strip_edges().split("\t",true)
		if f.size()<=80 or not NATIVE.has(f[0]):continue
		if types.has(f[0]):dup[f[0]]=true
		types[f[0]]={"name":f[1],"look":f[79],"look2":f[80],"skill_hint":f[77]}
	for k in assignments:
		var id=assignments[k];var row=types.get(id,{})
		if k<1 or k>=TYPE_BY_SCHOOL.size() or TYPE_BY_SCHOOL[k]!=id or body_shapes.get(k,{}).get(0)!=3 or body_shapes.get(k,{}).get(1)!=1:continue
		if row.is_empty() or dup.has(id) or row.look!=NATIVE[id] or row.look!=row.look2 or not school_names.has(k):continue
		var face=png_face(root,row.look);if face==null:continue
		faces[id]=face;var folder=c._safe_file(["c3","monster",row.look,"1.c3"])
		schools[k]={"id":k,"name":school_names[k],"pet_name":row.name,"editor_name":aliases[k],"type_id":id,"look":row.look,"mesh_present":folder!="","skill_hint":row.skill_hint}
	return {"ok":not schools.is_empty(),"available":schools.size(),"message":"从本机建角与幻兽资料读取。"}
func candidate(growth,k:int,leader:int,name_:String,opening:String="experience")->Dictionary:
	if growth==null or not schools.has(k) or not leader in [0,1] or not text_ok(name_):return _fail("请选择有效门派/人物，并填写1至12个汉字、字母、数字、连接符或间隔号。")
	if opening not in OPENING_MODES:return _fail("未确认有效开局方式。")
	var s=schools[k];var p=growth.new_profile("guide",opening)
	if opening=="experience" and (p.get("pets",{}).size()!=3 or not p.pets.has("pet1") or not p.pets.has("pet2")):return _fail("无法建立兼容当前队伍的新存档。")
	if opening=="adventure" and (not p.pets.is_empty() or p.get("fusion_grass")!=0):return _fail("冒险开局不能混入教学赠宠或幻化草。")
	var field=CAP.new()
	if not field.error.is_empty():return _fail(field.error)
	if int(policy.level)-int(p.level)>int(field.cfg.guide.deploy_level_lead_max) or int(policy.loyalty)<int(field.cfg.guide.loyalty_min):return _fail("本机原生宠起始等级或忠诚不符合出征条件，请先调整建角规则。")
	var role={"version":VERSION,"name":name_,"avatar":AVATARS[leader],"leader":leader,"school_id":k,"school_name":s.name,"starter_type":s.type_id,"opening_mode":opening}
	p.created_role=role
	if growth.book!=null and growth.book.hero_training!=null and growth.book.hero_training.has_method("at_birth"):growth.book.hero_training.at_birth(p)
	if opening=="experience":
		p.pets.pet1.field_slot="pet2";p.pets.pet2.deployed=false;p.pets.pet2.erase("field_slot")
	p.pets.starter={"type_id":s.type_id,"name":s.pet_name,"avatar":"monster_"+s.look,"origin":"local_native_starter","level":int(policy.level),"xp":0,"loyalty":int(policy.loyalty),"total_stars":int(policy.stars),"deployed":true,"field_slot":"pet1","attrs":{"hp":int(policy.hp),"atk":int(policy.atk),"def":int(policy.def),"spd":int(policy.spd)}}
	growth.new_account_births(p,root_path)
	if opening=="adventure" and growth.book.values.get("initial_xp_curve","flat")=="interpreted_source":
		var enroll=XPProgress.enroll(p,growth.book.experience_source,int(growth.book.values.source_xp_numerator),int(growth.book.values.source_xp_denominator))
		if not enroll.ok:return _fail(enroll.message)
		p[XPProgress.KEY]=enroll.marker
	return {"ok":true,"profile":p,"world":{"map":"bamboo","leader":leader,"fresh_spawn":true}}
