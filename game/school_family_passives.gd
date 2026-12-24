extends "res://game/trio_branch_lessons.gd"
const Review=preload("res://game/school_family_review.gd")
const Aid=preload("res://game/school_assistance.gd")
const SEA="200041"
const GHOST="300053"
const FAMILY_IDS=[SEA,GHOST]
const COURSES={2:[SEA],3:[GHOST]}
const KEY="school_family_passive"
const FACT={
	SEA:{"name":"海纳百川","level":15,"mp":0,"page":2,"pos":36,"pre":"200022","t":"passive","targets":0,"percent":2,"uTarget":"1","using":"2","hits":"1","interval":"0","tokens":["被动技能","海洋系幻兽或婴儿受到的伤害减少2%"],"description":"被动：已核实际在场海洋系己方幻兽受伤减少2%。原状态称防御加成，单机可选择提高防御值2%；未知族或未出战没有收益。"},
	GHOST:{"name":"阴风惨惨","level":15,"mp":0,"page":1,"pos":36,"pre":"300526","t":"passive","targets":0,"percent":2,"uTarget":"1","using":"1","hits":"1","interval":"0","tokens":["被动技能","野鬼系幻兽或婴儿","伤害增加2%"],"description":"被动：已核实际在场野鬼系己方幻兽造成直接伤害增加2%。实际拥有宠出征身份才有加成，不从储备、他人或未知种族借用；不把已派生持续伤害再乘一层。"}
}
const CONFIG="res://rules/school_family_policy.json"
const LOCAL="user://school_family.local.json"
var review_record={}
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=4 or p.get("schema")!="kx.school-family/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k=="fees" and o.fees is Dictionary:
				for id in o.fees:
					if id not in FAMILY_IDS:return {}
					p.fees[id]=o.fees[id]
			elif k in ["enabled","sea_mode"]:p[k]=o[k]
			else:return {}
	if not p.get("enabled") is bool or p.get("sea_mode") not in ["damage_reduction","defense_pct"] or p.fees.size()!=2:return {}
	for id in FAMILY_IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_family(m)->Array:
	error="";review_record={};status_files=[];status_stamps=[]
	var choices=COURSES.get(m.sid,[]);if choices.is_empty():return []
	var id=choices[0];var d=FACT[id];var p=settings()
	if p.is_empty() or not p.enabled:fail("种族被动关闭或本机规则无效。");return []
	if not m.rows.has(d.pre):fail("种族被动前置原术未证。");return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺原种族被动状态。");return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var want={"dwSkillID":id+"01","strStatusName":d.name,"dwTurnAmount":"0","eIsGoodStatus":"1","strStatusEffect":"noconfirm074","strEventEffect":"NULL"}
	want.strStatusDesc="被动技，海洋系的幻兽出征后，幻兽获得防御加成" if id==SEA else "被动技，野鬼系的幻兽出征后，幻兽获得伤害加成"
	for k in want:
		if cols.count(k)!=1:fail("原种族被动状态字段不符。");return []
	var count_=0
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("原被动状态记录超限。");return []
		var a=line.split("\t")
		if a.size()<=cols.find("dwSkillID") or a[cols.find("dwSkillID")]!=want.dwSkillID:continue
		count_+=1
		if a.size()!=cols.size():fail("原被动状态记录不齐。");return []
		for k in want:
			if a[cols.find(k)]!=want[k]:fail("原被动状态不符："+k);return []
	if count_!=1:fail("原种族被动状态不唯一。");return []
	var r=load_entry(m,id,d,p)
	if r.is_empty():return []
	r.erase("route_proof");r.passive=true;r.mode=p.sea_mode if id==SEA else "direct_damage_bonus"
	review_record=Review.read(m,"ocean" if id==SEA else "ghost");r.reviewed=Review.current(m,review_record)
	r.description+=" 当前实际原表复核%d种有效候选，原记录不符时不给额外效果。"%r.reviewed.size()
	status_files.append(path);status_stamps.append(m.stamp(path));return [r]
func current_row(m,row:Dictionary)->Dictionary:
	if row.is_empty() or not unchanged(m):return {}
	var r=row.duplicate(true);r.reviewed=Review.current(m,review_record)
	return r
static func apply_start(u:Dictionary,active:Dictionary,r:Dictionary):
	if r.is_empty() or u.has(KEY) or active.get("deployed")!=true or u.get("side")!="ally" or active.get("id")!=u.get("source_pet_id") or str(active.get("id",""))=="" or active.get("type_id")!=u.get("source_type") or u.get("auto_template")=="unknown_pet" or not Review.matching(u,r.reviewed):return
	# Require the actual roster individual and its own verified original look.
	# Native/legacy missing-look variants are deliberately not guessed here.
	if active.get("avatar")!=u.get("source_appearance"):return
	var tier=int(r.get("rank",1));if tier not in range(1,13) or int(r.percent)!=tier+1:return
	u[KEY]={"skill":r.id,"rank":tier,"mode":str(r.mode),"percent":int(r.percent),"key":active.id,"appearance":u.source_appearance,"uid":Aid.record_uid(active)}
	if r.mode=="defense_pct":u.def=roundi(float(u.def)*(1.+.01*int(r.percent)))
static func active_effect(u:Dictionary,mode:String)->Dictionary:
	var x=u.get(KEY,{})
	if x is Dictionary and int(x.get("rank",1)) in range(1,13) and int(x.get("percent",0))==int(x.get("rank",1))+1 and x.get("mode")==mode and x.get("key")==u.get("source_pet_id") and x.get("appearance")==u.get("source_appearance") and x.get("uid")==str(u.get("assist_uid","")) and u.get("side")=="ally" and u.hp>0:return x
	return {}
static func incoming(u:Dictionary,n:int)->int:
	var a=active_effect(u,"damage_reduction")
	return maxi(1,roundi(n*(1.-.01*int(a.percent)))) if n>0 and not a.is_empty() else n
static func outgoing(u:Dictionary,n:int)->int:
	var a=active_effect(u,"direct_damage_bonus")
	return roundi(n*(1.+.01*int(a.percent))) if n>0 and not a.is_empty() else n
