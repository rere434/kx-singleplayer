extends "res://game/original_vital_ranks.gd"
## Source spell and practice animations exist. A normal SkillTree row and a
## learning book do not exist in the supported sample; pricing is explicitly local.
const ID="300078"
const REVIEW=preload("res://game/school_family_review.gd")
const REC=preload("res://game/school_recovery.gd")
const POSITIVE=[20,22,24,26,28,30,33,36,40]
const SETTINGS="res://rules/shura_ghost_revival.json"
const OVERLAY="user://shura_ghost_revival.local.json"
var evidence={}
static func settings()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
	if not c is Dictionary or c.size()!=7 or c.get("schema")!="kx.shura-ghost-revival/1":return {}
	if FileAccess.file_exists(OVERLAY):
		var f=FileAccess.open(OVERLAY,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not c.has(k) or k=="schema":return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not c.get("enabled"):return {}
	for pair in [["level",200],["level_step",20],["first_fee",50000],["officer_extra_pct",60]]:
		if not Util.uint(c.get(pair[0]),pair[1]):return {}
	if c.level<1 or c.level+8*c.level_step>200 or not c.get("upgrade") is Array or c.upgrade.size()!=2 or not c.upgrade.all(func(n):return Util.uint(n,50000)):return {}
	return c
func unchanged(m)->bool:
	if frozen.is_empty() or frozen!=settings() or stamps.is_empty():return false
	for v in stamps:
		if m.stamp(v[0])!=v[1]:return false
	return true
func parse_course(m)->Dictionary:
	levels={};limit={};gap={};price={};stamps=[];evidence={};frozen=settings()
	if frozen.is_empty() or m.sid!=3:return {}
	var keys=[]
	for i in 9:keys.append(ID+"%02d"%(i+1))
	var trees=m.text(m.files[1])
	for k in keys:
		if ("["+k+"]") in trees:return {} # A future actual course tree must be reviewed first.
	var version=m.db._safe_file(["version.dat"])
	if version=="" or FileAccess.get_file_as_string(version).strip_edges()!="5670":return {}
	var drill=m.db._safe_file(["ini","SkillTrainingInfo.ini"]);var icon=m.db._safe_file(["ani","Magic.Ani"]);var officer=m.db._safe_file(["ini","EudemonOfficialTypeInfo.ini"])
	if drill=="" or icon=="":return {}
	var practice=m.sections(m.text(drill),[ID]).get(ID,{})
	if practice!={"AttackAct":"400","AttackEff":"exeskill_xl_ap","TargetAct":"0","TargetEff":"exeskill_xl_dis","TargetDelay":"300","NextTurn":"6000"}:return {}
	var icons=m.sections(m.text(icon),[ID]).get(ID,{})
	if icons.get("FrameAmount")!="3" or icons.get("Frame0")!="data/magic/300078.dds" or icons.get("Frame1")!="data/magic/300078grey.dds" or icons.get("Frame2")!="data/magic/300078max.dds":return {}
	var desc=m.sections(m.text(m.files[0]),[ID]).get(ID,{})
	var raw=checked_file(m,m.files[2],"magic",[ID])
	if desc.get("Name")!="回魂术" or desc.has("Explain10") or raw.size()!=9:return {}
	var info=m.sections(m.text(officer),["113"]).get("113",{}) if officer!="" else {}
	var boost=info.get("Name")=="收魂将军" and "增加回魂术复活效果" in str(info.get("EffectDetail",""))
	for i in 8:
		var line=str(info.get("Line"+str(i+7),""));var star=1 if i==0 else i*10
		if not ("%d★"%star) in line or ("增加回魂术复活效果" in line)!=(i>=2):boost=false
	evidence=REVIEW.read(m,"ghost")
	if evidence.is_empty():return {}
	levels[ID]={};limit[ID]=0;gap[ID]="本技能只有9阶；同名300052不是本术。";price[ID]=frozen.upgrade.duplicate()
	for i in 9:
		var g=i+1;var mp=280+15*i;var pct=int(POSITIVE[i]);var r=raw.get(ID+"%02d"%g,{})
		var msg="消耗%d点法力，使一个野鬼系幻兽或婴儿复活，并恢复%d%%生命。恢复生命效果受到门派武官影响。"%[mp,pct]
		if desc.get("Explain"+str(g))!=msg:break
		var wm={"dwCostMp":str(mp),"dwCostGp":"0","dwCostHp":"0","uTarget":"2","uArea":"0","strUsrOrPet":"U","nUsingType":"2","uBatTypeLimit":"1","bHasHit":"1","uHitCount":"1"}
		if not wm.keys().all(func(k):return r.get(k)==wm[k]):break
		var anim=r.get("route",{});var attack="magic_200032"+("_"+str(1+floori(i/2.0)) if i>=2 else "")
		if anim.get("sounds")!={"attack":"sound/tskill-magic.wav"} or anim.get("actions",{}).get("uAtkAction")!="612" or anim.get("groups")!=[{"field":"strAtkEffect","phase":"attack","anchor":"caster","name":attack},{"field":"strHitEffect","phase":"hit","anchor":"target","name":"magic_200032"}]:break
		var row={"id":ID,"name":"回魂术","rank":g,"level":int(frozen.level+i*frozen.level_step),"cost":mp,"page":0,"pos":-1,"prerequisite":"","hits":1,"targets":1,"percent":pct,"gp_cost":0,"source_costs":[],"target_kind":"dead_ally","source_audio":anim.sounds,"source_fx":anim.groups,"route_proof":anim,"native_drill":practice.duplicate(),"reviewed_ghosts":REVIEW.current(m,evidence),"officer_gate":boost,"officer_extra_pct":int(frozen.officer_extra_pct) if boost else 0,"source_tree":false,"branch_fee":int(frozen.first_fee),"description":"仅复活一个已确认为野鬼的在场阵亡幻兽，恢复%d%%当前生命上限；不回蓝。原文另含婴儿，本机暂未识别婴儿实体。"%pct}
		levels[ID][g]=row;limit[ID]=g
	if limit[ID]!=9:levels={};limit={};return {}
	for path in [version,drill,icon,officer,evidence.file]:
		if path!="":stamps.append([path,m.stamp(path)])
	return levels[ID][1]
static func identify(u:Dictionary,active:Dictionary,sk:Dictionary):
	if sk.is_empty() or active.is_empty() or active.get("deployed")!=true or active.get("id")!=u.get("source_pet_id") or active.get("type_id")!=u.get("source_type") or active.get("avatar")!=u.get("source_appearance") or str(u.get("assist_uid",""))=="" or not REVIEW.matching(u,sk.get("reviewed_ghosts",{})):return
	u.shura_revival_individual=[u.source_pet_id,u.assist_uid,u.source_type,u.source_appearance]
static func eligible(v:Dictionary,sk:Dictionary)->bool:
	return v.get("id") in ["pet1","pet2"] and REC.dead_eligible(v) and str(v.get("assist_uid",""))!="" and v.get("shura_revival_individual")==[v.get("source_pet_id"),v.get("assist_uid"),v.get("source_type"),v.get("source_appearance")] and REVIEW.matching(v,sk.get("reviewed_ghosts",{}))
static func officer(u:Dictionary,sk:Dictionary)->Dictionary:
	if not sk.get("officer_gate",false) or u.get("id")!="hero1":return {}
	for p in u.get("local_pet_office",{}).get("parts",[]):
		if p.get("role")=="113" and str(p.get("uid",""))!="" and str(p.get("key",""))!="" and p.get("type")=="301800" and p.get("stars",0)>=20:return p
	return {}
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,sk:Dictionary):
	if not eligible(v,sk):return
	var off=officer(u,sk);var extra=int(sk.get("officer_extra_pct",0)) if not off.is_empty() else 0
	var n=clampi(roundi(int(v.max_hp)*.01*(int(sk.percent)+extra)),1,int(v.max_hp))
	var before=int(v.hp);v.hp=n;sim._ev(e,"revive",u.id,v.id,ID,n)
	e[-1].merge({"rank":int(sk.rank),"source_body":u.source_appearance,"target_body":v.source_appearance,"uid":v.assist_uid,"source_pet_id":v.source_pet_id,"base_percent":int(sk.percent),"local_officer_percent":extra,"officer_uid":str(off.get("uid","")),"target_max_hp":int(v.max_hp),"target_type":v.source_type,"before_hp":before,"after_hp":int(v.hp)})
