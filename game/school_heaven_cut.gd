extends "res://game/martial_ranks.gd"
## Original 100027 ordinary twelve ranks; raw 81/92 use different free
## recipes and media and are never admitted. Raw NeedGod10 is actual 21.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const NoStatus=preload("res://game/school_immortal_strikes.gd")
const Support=preload("res://game/school_support.gd")
const Util=preload("res://game/school_training.gd")
const Core=preload("res://game/pet_core.gd")
const Trio=preload("res://game/trio_branch_lessons.gd")
const ID="100027"
const BASE="res://rules/heaven_cut.json"
const OVER="user://heaven_cut.local.json"
const PCT=[30,35,40,45,50,55,60,65,70,70,70,70]
const CAP=[40000,40000,40000,40000,40000,40000,40000,45000,50000,55000,60000,70000]
const EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const XP=[483,967,1935,3386,5322,7741,10645,14515,14515,14515,14515,0]
var gap={}
var frozen={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not v is Dictionary or v.size()!=5 or v.get("schema")!="kx.heaven-cut/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not v.has(k):return {}
			v[k]=q[k]
	if not v.get("enabled") is bool or not v.enabled or v.get("damage_mode") not in ["literal_current_hp","direct_pipeline"] or v.get("rounding") not in ["truncate","nearest"] or not v.get("respect_native_evade") is bool:return {}
	var gp=GP.settings()
	if gp.is_empty() or not gp.enabled:return {}
	gp.merge(v,true);return gp
static func row_valid(r:Dictionary)->bool:
	if r.get("id")!=ID or not Util.uint(r.get("rank"),12) or int(r.rank)<1:return false
	var i=int(r.rank)-1
	return r.get("cost")==121 and r.get("gp_cost")==500 and r.get("learned_immortal")==true and r.get("source_mode")=="source_agree" and r.get("source_needgod")==10 and r.get("required_god_rank")==21 and r.get("target_kind")=="enemy" and r.get("targets")==1 and r.get("hits")==1 and r.get("source_visual_beats")==1 and r.get("hp_cut_pct")==PCT[i] and r.get("hp_cut_cap")==CAP[i] and r.get("damage_mode") in ["literal_current_hp","direct_pipeline"] and r.get("rounding") in ["truncate","nearest"] and r.get("respect_native_evade") is bool
func unchanged(m)->bool:
	return not frozen.is_empty() and settings()==frozen and status_path!="" and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
func parse_root(m)->Dictionary:
	levels={ID:{}};limit={ID:0};gap={ID:"原破仙斩阶、真实天仙资格源或状态表未核。"};price={};frozen=settings()
	if m.sid!=1 or frozen.is_empty():return {}
	price[ID]=frozen.upgrade.duplicate()
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	if not NoStatus.no_status(status_path,ID):return {}
	var raw=Table.new().table(m.files[2],[ID],false,{ID:[81,92]})
	var base=raw.get(ID+"01",{});var x81=raw.get(ID+"81",{});var x92=raw.get(ID+"92",{})
	if raw.size()!=14 or base.is_empty() or x81.is_empty() or x92.is_empty():return {}
	var facts={"uSort":"1002","uSchoolMagic":"0","uTarget":"1","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"1","dwCostMp":"121","dwCostHp":"0","dwCostGp":"500","bHasIntone":"1","uIntoneAction":"902","strIntoneEffect":"NULL","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"0","uAtkDelay":"0","strAtkSound":"NULL","bHasFly":"0","bHasHit":"1","uHitAction":"320","uHitCount":"1","uHitInterval":"0","strHitEffect":"NULL","strHitSound":"NULL","bHasBack":"0","uNextDelay":"1000","strNameEffect":"NULL","strCameraTrack_0":"Camera2","strCameraTrack_3":"EnterBattle"}
	if not facts.keys().all(func(k):return base.raw.get(k)==facts[k]) or not base.route.groups.is_empty() or not base.route.sounds.is_empty():return {}
	if x81.raw.get("dwCostGp")!="0" or x81.raw.get("dwCostMp")!="18" or x81.raw.get("uTarget")!="4" or x81.raw.get("uAtkAction")!="641" or x92.raw.get("dwCostGp")!="0" or x92.raw.get("strGroundEffect")!="skill297" or x92.raw.get("strHitEffect")!="skill176":return {}
	var detail=m.sections(m.text(m.files[0]),[ID]).get(ID,{})
	if detail.get("Name")!="破仙斩":return {}
	var keys=[]
	for n in range(1,13):keys.append(ID+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var first={}
	for n in range(1,13):
		var i=n-1;var key=keys[i];var rec=raw.get(key,{});var nd=tree.get(key,{})
		var desc="消耗121点法力，500点神力，凝蜀山最凌厉绝技为一式，以无匹凌厉剑气对敌方单体进行攻击，强力削减目标当前生命的%d%%，技能伤害上限%d。"%[PCT[i],CAP[i]]
		if rec.is_empty() or detail.get("Explain"+str(n))!=desc:gap[ID]="第%d阶原说明不符。"%n;break
		var want={"Level":"130","ClanType":"1","NeedGod":"10","ClanProffer":"180" if n==1 else "0","Page":"1","Pos":"20","Money":"500" if n==1 else "0","EMoney":str(EM[i]),"NeedExp":str(XP[i])}
		for j in range(6):want["Precondition"+str(j)]=keys[i-1] if n>1 and j==0 else "0"
		for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
		if not want.keys().all(func(k):return nd.get(k)==want[k]):gap[ID]="第%d阶真正天仙原树不符。"%n;break
		if not base.raw.keys().all(func(k):return rec.raw.get(k)==(str(n) if k=="uLevel" else base.raw[k])) or rec.route!=base.route:gap[ID]="第%d阶原普通配方不符。"%n;break
		var row={"id":ID,"name":"破仙斩","rank":n,"level":130,"prerequisite":"","page":1,"pos":20,"target_kind":"enemy","targets":1,"hits":1,"cost":121,"gp_cost":500,"learned_immortal":true,"source_mode":"source_agree","source_needgod":10,"source_original_god_rank":21,"required_god_rank":21,"source_contribution":180 if n==1 else 0,"source_costs":[500 if n==1 else 0,EM[i],XP[i]],"branch_fee":int(frozen.first_fee),"route_proof":rec.route,"presentation_rank":n,"source_visual_beats":1,"percent":PCT[i],"hp_cut_pct":PCT[i],"hp_cut_cap":CAP[i],"damage_mode":frozen.damage_mode,"rounding":frozen.rounding,"respect_native_evade":frozen.respect_native_evade,"description":desc+" 真实原天仙一阶21（不存在20）。当前HP本金/原上限固定，原闪避、免伤及取整细节不足；本机明确"+str(frozen.damage_mode)+"/"+str(frozen.rounding)+"，原生闪避="+str(frozen.respect_native_evade)+"。普通12阶原902/无图音，不能借81/92。"}
		if not row_valid(row):break
		if n==1:first=row
		else:levels[ID][n]=row
		limit[ID]=n
	if limit[ID]==12:gap[ID]=""
	return first
static func eligible(p:Dictionary,root_path:String,row:Dictionary)->Dictionary:
	var c=settings();var a=GP.authority(p,root_path)
	if c.is_empty() or not row_valid(row) or row.damage_mode!=c.damage_mode or row.rounding!=c.rounding or row.respect_native_evade!=c.respect_native_evade or a.is_empty() or int(a.owner.school)!=1 or int(a.rank)<21 or int(p.level)<130:return {}
	return a
func learning_gate(p:Dictionary,root_path:String,row:Dictionary)->Dictionary:
	var a=eligible(p,root_path,row)
	if frozen!=settings() or a.is_empty():return {"ok":false,"message":"须实际取得蜀山本人原天仙一阶21；不能借地仙19或数字20。"}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true,"authority":a}
	var c=Credit.config();var l=Credit.ledger(p)
	if c.is_empty() or not c.enabled or l.is_empty() or Credit.balance(l)<n:return {"ok":false,"message":"须真实师门贡献180。"}
	return {"ok":true,"authority":a,"ledger":l,"credit_cfg":c,"n":n}
static func request(hp:int,row:Dictionary)->int:
	if hp<1 or not row_valid(row):return 0
	var n=float(hp*int(row.hp_cut_pct))/100.0
	return clampi(roundi(n) if row.rounding=="nearest" else floori(n),0,mini(hp,int(row.hp_cut_cap)))
static func obstacle(u:Dictionary,row:Dictionary)->String:
	if not row_valid(row) or u.get("id")!="hero1" or u.get("side")!="ally" or int(u.get("hp",0))<1 or u.get("source_type")=="yuan" or str(u.get("source_appearance","")).is_empty():return "须真实蜀山本人及原破仙斩阶段。"
	return ""
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,sk:Dictionary)->void:
	var old=int(v.hp);var wanted=request(old,sk);var proof=Support.actor_proof(u,int(sk.rank))
	proof.merge({"source_mode":"source_agree","source_needgod":10,"required_god_rank":21,"learned_immortal":true,"source_visual_beats":1,"target_body":str(v.source_appearance),"target_id":str(v.id),"target_seat":str(v.id),"heaven_cut_targets":[v.id],"target_count":1,"current_hp_basis":old,"hp_cut_pct":int(sk.hp_cut_pct),"hp_cut_cap":int(sk.hp_cut_cap),"requested_hp_cut":wanted,"rounding":sk.rounding,"damage_mode":sk.damage_mode,"respect_native_evade":sk.respect_native_evade,"phase":"current_hp_cut","hp_before":old},true)
	e[-1].merge(proof,true);e[-1].merge({"source_route":sk.route_proof.duplicate(true),"mp_cost":121,"mp_before":int(u.mp)+121,"mp_after":int(u.mp)},true)
	if wanted<=0:
		sim._ev(e,"cut_zero",u.id,v.id,ID,0);e[-1].merge(proof,true);e[-1].hp_after=old;return
	var first=e.size()
	if sk.damage_mode=="direct_pipeline":
		sim._apply(e,u,v,ID,wanted,1)
	else:
		if not sk.respect_native_evade or not Core.evades(sim,e,u,v,ID):
			var hit=mini(int(v.hp),wanted);v.hp-=hit
			sim._ev(e,"damage",u.id,v.id,ID,hit)
			Trio.on_damage(e,u,v,sim,hit)
			if v.hp==0:sim._defeat(e,u.id,v,ID)
	for ev in e.slice(first):
		var direct=ev.get("target")==v.id and ev.get("actor")==u.id
		if direct and (ev.get("kind") in ["damage","defeat","cut_zero"] and ev.get("skill")==ID or ev.get("kind")=="evade" and ev.get("incoming_skill")==ID):
			if ev.kind=="damage" and ev.amount==0:ev.kind="cut_zero"
			ev.merge(proof.duplicate(true),true)
			ev.hp_after=old if ev.kind=="evade" else 0 if ev.kind=="defeat" else maxi(0,old-int(ev.amount))
		elif ev.get("kind") in ["damage","defeat"] and ev.get("skill")==ID and ev.get("actor")==u.id and sim.units.has(ev.get("target","")):
			# Real local guardian diversion is not another original target or
			# contact; receipt points to the actual recipient body.
			var target=sim.units[ev.target];var tag=proof.duplicate(true)
			tag.phase="cut_diversion";tag.cut_primary_target=v.id;tag.target_body=str(target.source_appearance);tag.target_id=target.id;tag.target_seat=target.id
			tag.erase("hp_before");ev.merge(tag,true)
