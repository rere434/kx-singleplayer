extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Offline first-slot character creation. Does not read or write any save path.
const Codec=preload("res://runtime/content_db.gd")
const NativeStarter=preload("res://units/native_starter_models.gd")
const LocalAsset=preload("res://runtime/local_path.gd")
const NATIVE={"402700":"537","402600":"536","301800":"534","402500":"535","201600":"533","312000":"251"}
const CAP=preload("res://game/capture_system.gd")
const TYPE_BY_SCHOOL=["","402700","402600","301800","402500","201600","312000"]
const AVATARS=["player_0001","player_0003"]
const VERSION=1
const OPENING_MODES=["adventure","experience"]
var opening_default:="experience"
var policy:Dictionary={};var policy_error=""
var root_path="";var schools:Dictionary={};var faces:Dictionary={};var c=Codec.new()
var diagnostics:Dictionary={}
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
## Cheap candidate gate; actual full six original motion checks happen only
## when the selected native avatar is configured, not for every school button.
static func native_body_candidate(root:String,look:String)->Dictionary:
	var plan=NativeStarter.source_plan(root,look)
	if not plan.ok:return {"exists":false,"plan_ok":false,"missing":plan.missing,"message":plan.message}
	var missing=[]
	for k in ["body","texture"]:
		if LocalAsset.file(root,plan.files[k])=="":missing.append(plan.files[k])
	return {"exists":missing.is_empty(),"plan_ok":true,"body":plan.files.body,"texture":plan.files.texture,"missing":missing}
static func _read(db,rel:String,cap:int)->PackedByteArray:
	var path:String=db._safe_file(Array(rel.split("/")));var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null or f.get_length()>cap:return PackedByteArray()
	return f.get_buffer(f.get_length())
func _text(rel:String,cap:int)->String:
	var path:String=c._safe_file(Array(rel.split("/")))
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	var rec={"status":"missing_or_ambiguous","bytes":0,"limit":cap,"encoding":"unknown","resolved_source":""}
	if path!="":
		var prefix=root_path.replace("\\","/").trim_suffix("/")+"/";var normalized=path.replace("\\","/")
		var relative=normalized.trim_prefix(prefix)
		rec.resolved_source="ini_明文" if relative.to_lower().begins_with("ini_明文/") else ("ini" if rel.begins_with("ini/") else "root")
	diagnostics.files[rel]=rec
	if f==null:return ""
	rec.bytes=f.get_length()
	if rec.bytes>cap:rec.status="over_limit";return ""
	if rec.bytes==0:rec.status="empty";return ""
	var v=f.get_buffer(rec.bytes)
	if v.size()!=rec.bytes:rec.status="short_read";return ""
	var hash_=HashingContext.new();hash_.start(HashingContext.HASH_SHA256);hash_.update(v);rec.sha256=hash_.finish().hex_encode()
	if v.find(0)>=0:
		rec.status="binary_or_utf16";var zeros=0
		for byte in v:
			if byte==0:zeros+=1
		rec.zero_bytes=zeros
		if rel in ["ini/RoleCreateSel.dat","ini/RoleCreateEudemonSel.dat"]:rec.hint="原解包可能是等长密文；若已有 ini_明文 同名解密表，程序优先读取，不写入 ini/。"
		return ""
	var utf=c._utf8_probe(v)
	rec.encoding="UTF-8" if utf else "GBK/GB18030 probe"
	rec.status="readable"
	return c._decode(v,utf)
static func _face_probe(root:String,look:String)->Dictionary:
	var out={"status":"invalid_look","path":"","bytes":0,"texture":null}
	if not look in NATIVE.values():return out
	var db=Codec.new();db.root_path=root
	var bytes=_read(db,"ani/EudemonFace.ani",8*1024*1024)
	if bytes.is_empty():out.status="face_ani_missing_empty_or_over_limit";return out
	if bytes.find(0)>=0:out.status="face_ani_binary_or_utf16";return out
	var active=false;var rel=""
	for ln in bytes.get_string_from_ascii().split("\n",false):
		var s=ln.strip_edges().to_lower()
		if s.begins_with("["):
			active=s=="[face"+look+"]"
			continue
		if active and s.begins_with("frame0="):
			if rel!="":out.status="duplicate_frame0";return out
			rel=s.trim_prefix("frame0=").replace("\\","/")
	if rel=="":out.status="face_frame0_missing";return out
	if rel.get_base_dir()!="data/eudemonface" or not rel.get_basename().get_file().is_valid_int() or rel.get_extension()!="dds":out.status="face_path_unsupported";return out
	out.path=rel
	var path:String=db._safe_file(Array(rel.split("/")));var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if f==null:out.status="dds_missing_or_ambiguous";return out
	out.bytes=f.get_length()
	if out.bytes>1024*1024:out.status="dds_over_limit";return out
	var b=f.get_buffer(out.bytes)
	if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS ":out.status="dds_header_invalid";return out
	out.width=b.decode_u32(16);out.height=b.decode_u32(12)
	if out.height>512 or out.width>512:out.status="dds_dimensions_over_limit";return out
	var img=Image.new()
	if img.load_dds_from_buffer(b)!=OK or (img.is_compressed() and img.decompress()!=OK):out.status="dds_decode_failed";return out
	if not img.get_used_rect().has_area():out.status="dds_empty";return out
	out.status="ok";out.texture=ImageTexture.create_from_image(img)
	return out
static func png_face(root:String,look:String)->Texture2D:
	return _face_probe(root,look).texture
func report_text()->String:
	return JSON.stringify(diagnostics,"  ")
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
	schools={};faces={};diagnostics={"schema":"kx.creation-source-diagnosis/1","files":{},"schools":{},"policy":"unchecked","available":0};root_path=root;c.root_path=root;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	policy={};policy_error=""
	if not _load_policy():diagnostics.policy="invalid";diagnostics.policy_message=policy_error;return _fail(policy_error)
	diagnostics.policy="ok"
	if not root.is_absolute_path():diagnostics.root_status="not_absolute";return _fail("没有可用的本机目录。")
	diagnostics.root_status="directory_readable" if DirAccess.open(root)!=null else "directory_unreadable"
	var version=_text("version.dat",128).strip_edges()
	diagnostics.version=version if version.is_valid_int() else "unknown_or_non_numeric"
	_text("ani/EudemonFace.ani",8*1024*1024)
	var body_shapes=read_shapes(_text("ini/RoleCreateSel.dat",131072))
	var assignments={};var aliases={};var raw_assignment={};var section=0;var note=""
	for line in _text("ini/RoleCreateEudemonSel.dat",131072).split("\n",false):
		var s=line.strip_edges()
		if s.begins_with(";"):
			if s.length()>1 and s.length()<14 and not s.contains("/") and not s.contains("["):note=s.substr(1).strip_edges()
			continue
		if s.begins_with("[@faction") and s.ends_with("]"):
			var n=s.trim_prefix("[@faction").trim_suffix("]");section=int(n) if n.is_valid_int() else 0;continue
		if section and s.begins_with("[") and s.ends_with("]"):
			var id=s.substr(1,s.length()-2)
			if assignments.has(section):diagnostics.duplicate_faction=section;return _fail("建角表有重复门派。")
			raw_assignment[section]=id if id.is_valid_int() else "(non-numeric)"
			if NATIVE.has(id):assignments[section]=id;aliases[section]=note
			section=0;note=""
	var school_names={};var index=0
	for ln in _text("ini/UserManualPointConfigScenario.ini",131072).split("\n",false):
		var s=ln.strip_edges()
		if s.begins_with("[") and s.ends_with("]"):index=int(s.trim_prefix("[").trim_suffix("]"));continue
		if s.begins_with("Features=") and index>0:school_names[index]=s.trim_prefix("Features=").get_slice("，",0)
	var types={};var dup={};var type_columns={}
	for l in _text("ini/EudemonType.ini",3*1024*1024).split("\n",false):
		var f=l.strip_edges().split("\t",true)
		if f.size()==0 or not NATIVE.has(f[0]):continue
		type_columns[f[0]]=f.size()
		if f.size()<=80:continue
		if types.has(f[0]):dup[f[0]]=true
		types[f[0]]={"name":f[1],"look":f[79],"look2":f[80],"skill_hint":f[77]}
	for k in range(1,TYPE_BY_SCHOOL.size()):
		var id=TYPE_BY_SCHOOL[k];var row=types.get(id,{})
		var look=NATIVE[id];var shape=body_shapes.get(k,{})
		var face_result=_face_probe(root,look)
		var face:Texture2D=face_result.texture
		face_result.erase("texture")
		var issues:Array=[]
		if assignments.get(k,"")!=id:issues.append("native_faction_mapping_missing_or_mismatch")
		if shape.get(0)!=3 or shape.get(1)!=1:issues.append("body_shape_missing_or_mismatch")
		if not school_names.has(k):issues.append("school_features_missing")
		if row.is_empty():issues.append("eudemon_row_missing_or_too_few_columns")
		elif dup.has(id):issues.append("duplicate_eudemon_row")
		elif row.look!=look or row.look!=row.look2:issues.append("eudemon_appearance_mismatch")
		if face==null:issues.append(str(face_result.status))
		var record={"expected_type":id,"actual_type":raw_assignment.get(k,""),"expected_look":look,"actual_look79":str(row.get("look","")) if str(row.get("look","")).is_valid_int() else "(missing/non-numeric)","actual_look80":str(row.get("look2","")) if str(row.get("look2","")).is_valid_int() else "(missing/non-numeric)","columns":int(type_columns.get(id,0)),"body_0":shape.get(0,-1),"body_1":shape.get(1,-1),"features_present":school_names.has(k),"face":face_result,"issues":issues}
		diagnostics.schools[str(k)]=record
		if not issues.is_empty():continue
		faces[id]=face;var model_candidate=native_body_candidate(root,row.look)
		record.native_body_candidate=model_candidate
		schools[k]={"id":k,"name":school_names[k],"pet_name":row.name,"editor_name":aliases[k],"type_id":id,"look":row.look,"mesh_present":model_candidate.exists,"skill_hint":row.skill_hint}
	diagnostics.available=schools.size()
	return {"ok":not schools.is_empty(),"available":schools.size(),"message":"从本机建角与幻兽资料读取。"}
func candidate(growth,k:int,leader:int,name_:String,opening:String="experience")->Dictionary:
	if growth==null or not schools.has(k) or not leader in [0,1] or not text_ok(name_):return _fail("请选择有效门派/人物，并填写1至12个汉字、字母、数字、连接符或间隔号。")
	if opening not in OPENING_MODES:return _fail("未确认有效开局方式。")
	var s=schools[k];var p=growth.new_profile("guide",opening)
	var cap=XPProgress.HeroLimit.limit()
	if cap<1 or int(p.level)>cap:return _fail("人物独立等级上限无效，或新人物初始等级超过该上限；请先核对本机规则。")
	if opening=="experience" and (p.get("pets",{}).size()!=3 or not p.pets.has("pet1") or not p.pets.has("pet2")):return _fail("无法建立兼容当前队伍的新存档。")
	if opening=="adventure" and (not p.pets.is_empty() or p.get("fusion_grass")!=0):return _fail("冒险开局不能混入教学赠宠或幻化草。")
	var field=CAP.new()
	if not field.error.is_empty():return _fail(field.error)
	if int(policy.level)-int(p.level)>int(field.cfg.guide.deploy_level_lead_max) or int(policy.loyalty)<int(field.cfg.guide.loyalty_min):return _fail("本机原生宠起始等级或忠诚不符合出征条件，请先调整建角规则。")
	var role={"version":VERSION,"name":name_,"avatar":AVATARS[leader],"leader":leader,"school_id":k,"school_name":s.name,"starter_type":s.type_id,"opening_mode":opening}
	p.created_role=role
	var cage_birth=preload("res://game/capture_cage_space.gd").mark_new(p,int(field.cfg.local.cage_capacity))
	if not cage_birth.ok:return _fail(cage_birth.message)
	var room_birth=preload("res://game/pet_roster_space.gd").mark_new(p,int(field.cfg.local.pet_capacity))
	if not room_birth.ok:return _fail(room_birth.message)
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
