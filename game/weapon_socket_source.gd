extends RefCounted
## Shop1 is only the potential ordinary catalog. Actual socket operations require
## an independently verified active right-hand weapon with its role, skill, source
## and existing visual/stat-only policy. No assumed left-hand equipment.
const Sword=preload("res://game/sword_source.gd")
const SchoolSrc=preload("res://game/school_weapon_source.gd")
const Iron=preload("res://game/iron_weapon.gd")
const School=preload("res://game/school_weapon.gd")
const Role=preload("res://game/role_creation.gd")
const State=preload("res://game/addition_state.gd")
var root=""
var files=[]
var rows={}
var grade_source=preload("res://game/weapon_grade_source.gd").new()
var grade_rows={}
var advanced_rows={}
var service
var key=[]
var error=""
func fail(msg:String)->bool:files=[];rows={};grade_rows={};advanced_rows={};service=null;key=[];error=msg;return false
func load_local(path:String,include_grades:=true,proof=null)->bool:
	root=path;files=[];rows={};grade_rows={};advanced_rows={};grade_source=preload("res://game/weapon_grade_source.gd").new();service=null;key=[];error=""
	if not path.is_absolute_path():return fail("未选本机原武器目录。")
	var cat=Sword.catalog(path)
	if not cat.get("ok",false):return fail(str(cat.get("message","缺原武器商。")))
	files=cat.files.duplicate(true);var db=Sword.source_db(path)
	for rel in ["version.dat","ini/EquipmentName.ini","ini/WeaponSkillName.ini"]:
		var s=Sword.stamp(db,rel,2097152)
		if s.is_empty():return fail("缺武器原表："+rel)
		files.append(s)
	if FileAccess.get_file_as_string(files[2][0]).strip_edges()!="5670":return fail("未核该原武器版本。")
	var equipment=db._decode(FileAccess.get_file_as_bytes(files[3][0]),false).replace("\r","").split("\n",false)
	var skills=db._decode(FileAccess.get_file_as_bytes(files[4][0]),false).replace("\r","").split("\n",false)
	var bytes=FileAccess.get_file_as_bytes(files[1][0]);var text=bytes.get_string_from_utf8()
	if bytes.has(0) or (text.to_utf8_buffer()!=bytes and text.to_utf8_buffer()!=bytes.slice(3)):return fail("武器原表有损。")
	var lines=text.split("\n",false);if lines.is_empty():return fail("空物品表。")
	var h={};var columns=lines[0].trim_prefix("\uFEFF").trim_suffix("\r").split("\t")
	for k in columns:
		if h.has(k):return fail("武器物品字段重复。")
		h[k]=h.size()
	var needed=["uID","szName","strTypeDesc","ucRequiredProfession","usRequiredLevel","uReqWeaponSkillLev","uAmountLimit","uPrice","ucGem1","ucGem2","unAttrPercentAdd_2","unAttrValueAdd_2"]
	for k in needed:
		if not h.has(k):return fail("缺武器受限字段："+k)
	var found={}
	for i in range(1,lines.size()):
		var ln=lines[i].trim_suffix("\r");var id=ln.get_slice("\t",h.uID)
		if id not in cat.all_goods:continue
		var values=ln.split("\t")
		if found.has(id) or values.size()!=columns.size():return fail("原武器行重复或残缺。")
		found[id]=true
		var class_=id.left(3);var cls=[1,"剑","剑"] if Sword.sword(id) else SchoolSrc.CLASSES.get(class_,[])
		if cls.is_empty() or (not Sword.sword(id) and not SchoolSrc.weapon(id)) or equipment.count(class_+","+cls[1])!=1 or skills.count(class_+","+cls[1])!=1:continue
		var r={}
		for k in needed:r[k]=values[h[k]]
		if r.strTypeDesc!=cls[2] or r.ucRequiredProfession!=str(cls[0]) or r.szName=="" or r.ucGem1!="0" or r.ucGem2!="0" or State.wear_cap(r)<1:continue
		if not Sword.uint(r.usRequiredLevel,1,999) or not Sword.uint(r.uReqWeaponSkillLev,1,7) or not Sword.uint(r.uPrice,1,1000000) or not Sword.uint(r.unAttrPercentAdd_2,0,100) or not Sword.uint(r.unAttrValueAdd_2,0,9999):continue
		rows[id]={"id":id,"name":r.szName,"school":int(cls[0]),"class":class_,"class_name":cls[1],"level":int(r.usRequiredLevel),"required_skill":int(r.uReqWeaponSkillLev),"price":int(r.uPrice),"uAmountLimit":r.uAmountLimit,"pct":int(r.unAttrPercentAdd_2),"fixed":int(r.unAttrValueAdd_2),"weapon":true}
	if rows.is_empty() or not current(true):return fail("没有可核原零孔普通武器。")
	if include_grades:
		if proof!=null and proof.root==root and proof.current():grade_source=proof
		else:grade_source.load_local(root,rows)
		for id in grade_source.rows:
			var g=grade_source.rows[id];var base=str(int(id)-int(g.quality_rank))
			if g.quality_rank>0 and rows.has(base) and grade_source.rows.has(base):
				var a=rows[base];var seed=grade_source.rows[base]
				if a.school==seed.school and a.class==seed.class and a.name==seed.name and a.pct==seed.pct and a.fixed==seed.fixed and a.level==seed.level and a.required_skill==seed.required_skill and a.price==seed.price and a.uAmountLimit==seed.uAmountLimit:grade_rows[id]=g.duplicate(true)
		for id in grade_source.advanced_rows:
			var anchor=id.left(3)+"060";var orig=grade_source.rows.get(anchor,{});var base=rows.get(anchor,{})
			if not orig.is_empty() and not base.is_empty() and base.school==orig.school and base.class==orig.class and base.name==orig.name and base.pct==orig.pct and base.fixed==orig.fixed and base.level==orig.level and base.required_skill==orig.required_skill and base.price==orig.price and base.uAmountLimit==orig.uAmountLimit:advanced_rows[id]=grade_source.advanced_rows[id].duplicate(true)
	return true
func row(id:String)->Dictionary:return rows.get(id,grade_rows.get(id,advanced_rows.get(id,{})))
func weapon_id(id:String)->bool:return rows.has(id) or grade_rows.has(id) or advanced_rows.has(id)
func item_current(id:String,deep:=false)->bool:
	return current(deep) and (rows.has(id) or ((grade_rows.has(id) or advanced_rows.has(id)) and grade_source.current(deep)))
func current(deep:=false)->bool:
	if files.size()!=5:return false
	var db=Sword.source_db(root)
	for old in files:
		var p=db._safe_file(Array(str(old[4]).split("/")));var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=old[0] or f==null or FileAccess.get_modified_time(p)!=old[1] or f.get_length()!=old[2] or (deep and FileAccess.get_sha256(p)!=old[3]):return false
	return true
func actual_service(p:Dictionary):
	var r=Role.get_role(p)
	if r.is_empty():return null
	var identity=[r.school_id,r.avatar]
	if service!=null and identity==key:return service
	service=null;key=[]
	var svc
	if School.eligible(p):
		svc=School.new()
		if not svc.load_catalog(root,p,grade_source):return null
	elif Iron.eligible(p):
		svc=Iron.new()
		if not svc.load_catalog(root,Iron.candidate_look(p),grade_source,p):return null
	else:return null
	service=svc;key=identity;return svc
func equipped(p:Dictionary,id:String,deep:=false)->bool:
	var r=Role.get_role(p)
	if not item_current(id,deep) or r.is_empty() or int(r.school_id)!=row(id).school or Iron.hand(p)!=id:return false
	var svc=actual_service(p)
	if svc==null or not svc.equipped_state(p,deep).ok:return false
	var fact=svc.facts_for(id)
	return not fact.is_empty() and Iron.mode(p,fact)==id and State.wear_cap(fact)==State.wear_cap(row(id))
func upgrade_issue(p:Dictionary,src:String,dest:String)->String:return transition_issue(p,src,dest,false)
func quality_issue(p:Dictionary,src:String,dest:String)->String:return transition_issue(p,src,dest,true)
func transition_issue(p:Dictionary,src:String,dest:String,mend:bool,lower:=false)->String:
	if not equipped(p,src,true) or not item_current(dest,true):return "仅本人当前实际已核主手武器可升级。"
	var a=row(src);var b=row(dest)
	if a.class!=b.class or a.school!=b.school:return "原兵种不一致。"
	if mend:
		if grade_source.next_grade(src)!=dest or int(b.required_skill)!=int(a.required_skill) or b.level!=a.level:return "原同级、同熟练品质边不一致。"
	elif lower:
		if a.get("advanced",false) and grade_source.advanced_levels.get(dest)!=src:return "原高段反向熟练边不符。"
		if int(a.required_skill)!=int(b.required_skill)+1 or int(a.get("quality_rank",0))!=int(b.get("quality_rank",0)) or int(b.level)>=int(a.level):return "原同品反向熟练阶未核。"
	else:
		if b.get("advanced",false) and grade_source.advanced_levels.get(src)!=dest:return "原高阶段相邻武器证据不符。"
		if int(b.required_skill)!=int(a.required_skill)+1 or int(b.get("quality_rank",0))!=int(a.get("quality_rank",0)) or int(b.level)<=int(a.level):return "原熟练阶或同品等级不一致。"
	var svc=actual_service(p);var to=svc.facts_for(dest)
	if to.is_empty() or State.wear_cap(to)!=State.wear_cap(b) or int(to.pct)!=int(b.pct) or int(to.flat)!=int(b.fixed):return "目标武器尚缺已核原身份/动作或不允许仅属性，不消费旧件。"
	if not Role._exact_int(p.get("level"),b.level,9999):return "尚未达到目标武器人物等级。"
	if School.eligible(p):
		if School.skill(p,b.class,svc.policy)<int(b.required_skill) or not svc.facts.current(true,to.get("files",[])):return "目标熟练或原数据未核。"
	else:
		if preload("res://game/sword_training.gd").rank(p,to.local_rules)<int(b.required_skill) or not svc.proven_member(dest,true):return "目标剑术熟练或原外形未核。"
	var receipts=p.get(School.RECEIPTS if School.eligible(p) else Iron.RECEIPTS,{})
	if not receipts is Dictionary or receipts.has(dest) or not State.number(p.inventory.get(dest,0),0,0):return "目标已经有独立实物或旧凭据；不合并两个武器身份。"
	if not State.number(p.inventory.get(src),1,1):return "武器须唯一已购实物。"
	return ""
