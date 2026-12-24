extends "res://game/martial_ranks.gd"
## Four genuinely separate immortal arrays. Current and guide agree on
## percentages, costs and three gates; Lingxiao alone has conflicting gates.
## No original server duration/position solver: inherit explicit local policy.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Util=preload("res://game/school_training.gd")
const BASE="res://rules/immortal_arrays.json"
const OVER="user://immortal_arrays.local.json"
const IDS=["100022","100023","100024","100025"]
const MODES=["strict","actual_5670","historical_guide"]
const PCT=[10,11,12,13,14,15,16,18,20,21,22,23]
const DRAWBACK=[2,3,4,5,6,7,8,9,10,11,12,13]
const LING_DRAWBACK=[2,3,4,5,6,7,8,9,10,10,10,10]
const BACK_REDUCE=[10,11,12,13,14,15,16,18,20,20,20,20]
const EM=[58,116,232,406,639,929,1277,1742,1742,1742,1742,0]
const XP=[967,1935,3870,6773,10645,15483,21290,29031,29031,29031,29031,0]
const LOW_EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const LOW_XP=[483,967,1935,3386,5322,7741,10645,14515,14515,14515,14515,0]
const FACT={
	"100022":{"name":"金仙剑阵","need":3,"pos":"02","stars":0,"office":false,"mp":68,"gp":100,"status":"所有单位伤害增加，受到的伤害也增加","groups":["lineup2-leaflatent","LeafConcealed_persist","LeafConcealed_disappear"],"word":"消耗68点法力和100点神力，召唤神剑金仙灵气布下剑阵，使己方伤害提高%d%%，但是所受的伤害增加%d%%。无克制关系！"},
	"100023":{"name":"灵霄剑阵","need":6,"pos":"01","stars":12,"office":true,"mp":105,"gp":100,"status":"全体速度增加，被攻击受到的伤害增加","groups":["wolftooth_appear","wolftooth_Cyc","wolftooth_disappear"],"word":"消耗105点法力，100点神力，引来九霄星宿灵气发动剑阵，提高己方敏捷%d%%，但所受伤害增加百分之%d%%，需要12星以上的护阵将军方可发动的阵型。无克制关系！"},
	"100024":{"name":"焚天剑阵","need":3,"pos":"12","stars":15,"office":true,"mp":119,"gp":100,"status":"所有单位伤害增加，速度降低","groups":["MulticolorLevin_appear","MulticolorLevin_persist","MulticolorLevin_disappear"],"word":"消耗119点法力，100点神力，召唤火神祝融之力发动剑阵，提高己方所有人伤害%d%%，但敏捷降低%d%%。需要15星以上的护阵将军方可发动的阵型。无克制关系！"},
	"100025":{"name":"狂涛仙阵","need":6,"pos":"22","stars":18,"office":true,"mp":172,"gp":300,"status":"前排速度增加","groups":["wushu_appear","wushu_Cyc","wushu_disappear"],"word":"消耗172点法力，300点神力，以北海浩瀚灵力发动的仙阵，使前排队员敏捷增加%d%%，后排所受伤害减少%d%%，需要18星以上的护阵将军方可发动的阵型。无克制关系！"}
}
var gap={}
var frozen={}
var extra_paths=[]
var extra_hashes=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=6 or p.get("schema")!="kx.immortal-arrays/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var h=FileAccess.open(OVER,FileAccess.READ)
		if h==null or h.get_length()>4096:return {}
		var v=JSON.parse_string(h.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k=="schema" or not p.has(k):return {}
			p[k]=v[k]
	if not p.get("enabled") is bool or not p.enabled or p.get("lingxiao_mode") not in MODES or not Util.uint(p.get("turns"),12) or int(p.turns)<1 or p.get("row_mode") not in ["local_diagonal","off"] or p.get("rounding") not in ["nearest","truncate"]:return {}
	var gp=GP.settings()
	if gp.is_empty() or not gp.enabled:return {}
	gp.merge(p,true);return gp
static func mode_for(id:String,policy:Dictionary)->String:
	return str(policy.get("lingxiao_mode","strict")) if id=="100023" else "source_agree"
static func gate_for(id:String,mode:String)->int:
	return 19 if id=="100023" and mode=="historical_guide" else 10+int(FACT[id].need)
static func magnitude(id:String,n:int)->int:
	return int((LING_DRAWBACK if id=="100023" else BACK_REDUCE if id=="100025" else DRAWBACK)[n-1])
static func groups_for(id:String,n:int)->Array:
	var stage=mini(5,ceili(n/2.))
	return FACT[id].groups.map(func(k):return str(k)+str(stage))
static func scope(id:String,n:int,seat:String,resolved:String="")->Dictionary:
	var p=int(PCT[n-1]);var m=magnitude(id,n)
	match id:
		"100022":return {"out_pct":p,"in_pct":m,"speed_pct":0,"row_role":"all"}
		"100023":return {"out_pct":0,"in_pct":m,"speed_pct":p,"row_role":"all"}
		"100024":return {"out_pct":p,"in_pct":0,"speed_pct":-m,"row_role":"all"}
		"100025":
			var front=(resolved=="front") if resolved in ["front","rear"] else seat in ["hero1","pet1"]
			return {"out_pct":0,"in_pct":0 if front else -m,"speed_pct":p if front else 0,"row_role":"front" if front else "rear"}
	return {}
static func row_valid(id:String,row:Dictionary)->bool:
	if id not in IDS or not Util.uint(row.get("rank"),12) or int(row.rank)<1:return false
	var n=int(row.rank);var q=FACT[id];var mode=str(row.get("source_mode",""))
	if (id=="100023" and mode not in MODES.slice(1)) or (id!="100023" and mode!="source_agree"):return false
	return row.get("gp_cost")==q.gp and row.get("cost")==q.mp and row.get("required_god_rank")==gate_for(id,mode) and row.get("source_needgod")==q.need and row.get("learned_immortal")==true and row.get("percent")==PCT[n-1] and row.get("speed_magnitude")==magnitude(id,n) and row.get("stars_required")==q.stars and row.get("office_required")==q.office and row.get("battle_array_groups")==groups_for(id,n) and row.get("source_status_group")=="noconfirm074" and row.get("source_event_group")=="NULL" and row.get("source_status_turns")==0 and row.get("counter_ids")==[] and Util.uint(row.get("turns"),12) and int(row.turns)>=1 and row.get("row_mode") in ["local_diagonal","off"] and row.get("rounding") in ["nearest","truncate"]
func unchanged(m)->bool:
	if frozen.is_empty() or frozen!=settings() or extra_paths.size()!=2 or extra_hashes.size()!=2:return false
	for i in range(2):
		var p=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"] if i==0 else ["ini","BattleArray.ini"])
		if p!=extra_paths[i] or m.stamp(p)!=extra_hashes[i]:return false
	return true
func parse_all(m)->Array:
	levels={};limit={};gap={};price={};frozen=settings();extra_paths=[];extra_hashes=[]
	if m.sid!=1 or frozen.is_empty():return []
	for bits in [["ini","sdb_tsv","SkillStatus.tsv"],["ini","BattleArray.ini"]]:
		var path=m.db._safe_file(bits)
		if path=="":return []
		extra_paths.append(path);extra_hashes.append(m.stamp(path))
	var raw=Table.new().table(m.files[2],IDS,false,{"100022":[92],"100025":[92]})
	var stats=Table.new().table(extra_paths[0],IDS,true,{"100022":[92],"100025":[92]})
	var keys=[]
	for id in IDS:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var details=m.sections(m.text(m.files[0]),IDS)
	var stages=m.sections(m.text(extra_paths[1]),keys)
	var out=[]
	for id in IDS:
		var q=FACT[id];var base=raw.get(id+"01",{});var status_base=stats.get(id+"01",{});var detail=details.get(id,{})
		levels[id]={};limit[id]=0;gap[id]="原仙阵阶、状态或独立原阵表未核。";price[id]=frozen.upgrade.duplicate()
		if base.is_empty() or status_base.is_empty() or detail.get("Name")!=q.name:continue
		var facts={"uSort":"1042","uSchoolMagic":"0","uTarget":"8","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"2","dwCostMp":str(q.mp),"dwCostHp":"0","dwCostGp":str(q.gp),"bHasIntone":"1","uIntoneAction":"902","strIntoneEffect":"NULL","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"0","uAtkDelay":"0","strAtkSound":"NULL","bHasFly":"0","bHasHit":"1","uHitAction":"320","uHitCount":"1","uHitInterval":"0","strHitEffect":"NULL","strHitSound":"NULL","bHasBack":"0","uNextDelay":"1000","strCameraTrack_0":"Camera2","strCameraTrack_3":"EnterBattle"}
		var sf={"strStatusName":q.name,"strStatusDesc":q.status,"strStatusEffect":"noconfirm074","strEventEffect":"NULL","strNameEffect":"NULL","strAddEffect":"NULL","dwCard":"0","eIsGoodStatus":"1","dwTurnAmount":"0","bShow":"1"}
		if not facts.keys().all(func(k):return base.raw.get(k)==facts[k]) or not sf.keys().all(func(k):return status_base.raw.get(k)==sf[k]) or not base.route.groups.is_empty() or not base.route.sounds.is_empty():continue
		# Specials are independent non-SkillTree rows, 0 GP, never rank XII.
		if id in ["100022","100025"]:
			var extra=raw.get(id+"92",{})
			if extra.is_empty() or extra.raw.get("dwCostGp")!="0" or extra.raw.get("uLevel")!="92":continue
		var checked=0;var mode=mode_for(id,frozen)
		for n in range(1,13):
			var i=n-1;var key=id+"%02d"%n;var rec=raw.get(key,{});var sr=stats.get(key,{});var nd=tree.get(key,{});var st=stages.get(key,{})
			var pct=int(PCT[i]);var mag=magnitude(id,n);var desc=q.word%[pct,mag]
			# Exactly the two observed alternate spellings/punctuation; all
			# numbers and remaining words still compared byte-for-byte.
			if id=="100024" and n in [10,11]:desc=desc.replace("提高己方","提高已方").replace("%。需要","%，需要")
			if rec.is_empty() or sr.is_empty() or detail.get("Explain"+str(n))!=desc:gap[id]="第%d阶原说明不符。"%n;break
			var em=(EM if q.need==3 else LOW_EM)[i];var xp=(XP if q.need==3 else LOW_XP)[i]
			var want={"Level":"130","ClanType":"1","NeedGod":str(q.need),"ClanProffer":"180" if n==1 else "0","Page":"1","Pos":q.pos,"Money":"500" if n==1 else "0","EMoney":str(em),"NeedExp":str(xp),"Precondition0":id+"%02d"%i if n>1 else "0"}
			for j in range(1,6):want["Precondition"+str(j)]="0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
			if not want.keys().all(func(k):return nd.get(k)==want[k]):gap[id]="第%d阶原树字段不符。"%n;break
			if not base.raw.keys().all(func(k):return rec.raw.get(k)==(str(n) if k=="uLevel" else base.raw[k])) or rec.route!=base.route:gap[id]="第%d阶原法术配方不符。"%n;break
			if not status_base.raw.keys().all(func(k):return sr.raw.get(k)==(key if k=="dwSkillID" else status_base.raw[k])):gap[id]="第%d阶原状态配方不符。"%n;break
			var groups=groups_for(id,n)
			if st.size()!=3 or [st.get("Effect1"),st.get("Effect2"),st.get("Effect3")]!=groups:gap[id]="第%d阶独立原阵槽不符。"%n;break
			checked+=1
			if mode=="strict":continue
			var gate=gate_for(id,mode)
			var words=desc+" 真实仙阶%d、原贡献180（一级）；原状态持续0非可据服务器时长，本机每位%d次行动，阵互相覆盖；直接伤害仅一次乘算，独立原三槽只验名，不猜原出场/持续/退场时点。"%[gate,int(frozen.turns)]
			if q.office:words+=" 实际同UID护阵雪猿星门槛%d，星值为本机评分，不声称官服实测。"%q.stars
			else:words+=" 原说明没有附加护阵星条件；不杜撰前置。"
			if id=="100023":words+=" 原5670 NeedGod6与官网地仙9冲突；当前明确"+mode+"。"
			if id=="100025":words+=" 原说明与官网共同证明后排减伤；状态短句只列前排。前排=人1/主将，后排=人2/副将，本机行位可关。"
			var row={"id":id,"name":q.name,"rank":n,"level":130,"prerequisite":"","page":1,"pos":int(q.pos),"target_kind":"allies","targets":10,"hits":1,"cost":q.mp,"gp_cost":q.gp,"learned_immortal":true,"source_needgod":q.need,"source_original_god_rank":10+int(q.need),"required_god_rank":gate,"source_mode":mode,"source_contribution":180 if n==1 else 0,"source_costs":[500 if n==1 else 0,em,xp],"branch_fee":int(frozen.first_fee),"route_proof":rec.route,"presentation_rank":n,"source_visual_beats":1,"percent":pct,"speed_magnitude":mag,"office_required":q.office,"stars_required":q.stars,"turns":int(frozen.turns),"first_turn":"off","row_mode":frozen.row_mode,"rounding":frozen.rounding,"source_status_group":"noconfirm074","source_event_group":"NULL","source_status_turns":0,"battle_array_groups":groups,"counter_ids":[],"description":words}
			if not row_valid(id,row):break
			if n==1:out.append(row)
			else:levels[id][n]=row
			limit[id]=n
		if mode=="strict" and checked==12:gap[id]="原5670灵霄NeedGod6与官网地仙9冲突，strict锁全12阶；可选明确actual_5670或historical_guide。"
		elif limit[id]==12:gap[id]=""
	return out
static func eligible(p:Dictionary,root_path:String,row:Dictionary)->Dictionary:
	var policy=settings();var a=GP.authority(p,root_path)
	var id=str(row.get("id",""))
	if policy.is_empty() or not row_valid(id,row) or row.source_mode!=mode_for(id,policy) or a.is_empty() or int(a.owner.school)!=1 or int(a.rank)<int(row.required_god_rank) or int(p.level)<int(row.level):return {}
	return a
func learning_gate(p:Dictionary,root_path:String,row:Dictionary)->Dictionary:
	var a=eligible(p,root_path,row)
	if frozen!=settings() or a.is_empty():return {"ok":false,"message":"须真实飞升的蜀山本人、所选版本实际仙阶及人物130，不能借其他角色。"}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true,"authority":a}
	var cfg=Credit.config();var ledger=Credit.ledger(p)
	if cfg.is_empty() or not cfg.enabled or ledger.is_empty() or Credit.balance(ledger)<n:return {"ok":false,"message":"真实师门贡献不足180，不赠。"}
	return {"ok":true,"authority":a,"ledger":ledger,"credit_cfg":cfg,"n":n}
