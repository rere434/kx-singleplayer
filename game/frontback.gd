extends RefCounted
## Active battle positions, not an exchange of pets, actor identifiers, bodies or HP.
const ID="switch_pos"
const ROLE="physical_slot"
const MODEL="paired_rows"
const BASE="res://rules/frontback.json"
const LOCAL="user://frontback.local.json"
const Paths=preload("res://runtime/local_path.gd")
const Own=preload("res://game/school_assistance.gd")
const Pair=["hero1","pet1"]
static func key(text:String)->String:
	var sections=0;var count_=0;var value="";var reading=false
	for line in text.split("\n",false):
		var v=line.strip_edges().to_upper()
		if v.begins_with("["):
			reading=v=="[SWITCH_POS]"
			if reading:sections+=1
		elif reading and v.begins_with("KEY="):
			count_+=1;value=v.trim_prefix("KEY=").replace(" ","")
	return value if sections==1 and count_==1 else ""
static func parse(base,over)->Dictionary:
	if not base is Dictionary or base.get("schema")!="kx.frontback/1" or base.size()!=4 or not over is Dictionary:return {}
	var r:Dictionary=base.duplicate();r.erase("schema")
	for k in over:
		if not k in r:return {}
		r[k]=over[k]
	if not r.get("enabled") is bool or r.get("cost") not in ["consume_turn","free_once_per_round"] or r.get("rows") not in ["paired_after_command","legacy_diagonal"]:return {}
	return r
static func settings(root:String)->Dictionary:
	var fp=Paths.file(root,"ini/HotKeySetting.ini") if not root.is_empty() else ""
	var f=FileAccess.open(fp,FileAccess.READ) if not fp.is_empty() else null
	if f==null or f.get_length()>65536 or key(f.get_buffer(f.get_length()).get_string_from_ascii()).is_empty():return {}
	var over={}
	if FileAccess.file_exists(LOCAL):
		var o=FileAccess.open(LOCAL,FileAccess.READ)
		if o==null or o.get_length()>8192:return {}
		over=JSON.parse_string(o.get_as_text())
	return parse(JSON.parse_string(FileAccess.get_file_as_string(BASE)),over)
static func enable(s,p:Dictionary,root:String)->void:
	s.frontback_opts=settings(root);s.frontback_owned={}
	if s.frontback_opts.is_empty():s.frontback_note="未能验证原换位指令或本机规则字段；不使用默认值冒充成功。";return
	if not s.frontback_opts.enabled:s.frontback_note="本机参数已关闭本场换位。";return
	var role=preload("res://game/role_creation.gd").get_role(p)
	if role.get("opening_mode")!="adventure" or not p.get("pets") is Dictionary:return
	for k in p.pets:
		var member=p.pets[k]
		if not k is String or k.is_empty() or not member is Dictionary or member.get("id",k)!=k:continue
		var uid=Own.record_uid(member)
		if uid!="" and member.get("type_id") is String:s.frontback_owned[k]={"uid":uid,"type":member.type_id}
static func can(s)->bool:
	if s.result!="" or s.actor!="hero1" or s.yuan_active!="hero" or not s.frontback_opts.get("enabled",false) or s.frontback_at==s.round_no:return false
	var a=s.units.get("hero1",{});var b=s.units.get("pet1",{})
	if a.get("side")!="ally" or b.get("side")!="ally" or int(a.get("hp",0))<=0 or int(b.get("hp",0))<=0 or str(b.get("source_appearance","")).is_empty() or b.get("auto_template")=="unknown_pet":return false
	var rec=s.frontback_owned.get(b.get("source_pet_id",""),{});var actual=str(b.get("birth_source_uid",b.get("assist_uid","")))
	return not rec.is_empty() and b.get("source_type")==rec.type and (not actual.is_empty() and actual==rec.uid) and pair_valid(a,b)
static func slot(u:Dictionary)->String:return str(u.get(ROLE,u.get("id","")))
static func pair_valid(a:Dictionary,b:Dictionary)->bool:
	return a.get("id")=="hero1" and b.get("id")=="pet1" and slot(a) in Pair and slot(b) in Pair and slot(a)!=slot(b)
static func row(u:Dictionary)->String:
	var place=slot(u)
	if u.get(MODEL,false) and u.get("id") in Pair:return "front" if place=="pet1" else "rear"
	return "front" if str(u.get("id","")) in ["hero1","pet1"] else "rear"
static func install(s)->Dictionary:
	if not can(s):return {"ok":false,"message":"本场没有可换位的在场本人和主将，或本回合已经换位。","events":[]}
	var a=s.units.hero1;var b=s.units.pet1;var old=slot(a);var other=slot(b)
	a[ROLE]=other;b[ROLE]=old
	var paired=s.frontback_opts.rows=="paired_after_command"
	a[MODEL]=paired;b[MODEL]=paired;s.frontback_at=s.round_no
	var e=[{"kind":ID,"actor":"hero1","target":"pet1","skill":ID,"amount":0,"source_pet_id":b.source_pet_id,"pet_uid":s.frontback_owned[b.source_pet_id].uid,"owner_slot":other,"pet_slot":old,"row_model":s.frontback_opts.rows}]
	var msg="%s 与主将 %s 互换前后位置。"%[a.name,b.name]
	if s.frontback_opts.cost=="consume_turn":
		return s.finish_ground_action(e,a,msg)
	s.last_message=msg
	return {"ok":true,"events":e,"result":s.result,"message":msg}
static func inherit_position(old:Dictionary,next:Dictionary)->void:
	# The formation seat stays on the battlefield; a retired owner/body carries no active slot in reserve.
	for k in [ROLE,MODEL]:
		next.erase(k)
		if old.has(k):next[k]=old[k];old.erase(k)
