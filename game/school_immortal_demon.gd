extends "res://game/martial_ranks.gd"
## 600004 source conflict is explicit: current NeedGod8 vs historical
## first earthly immortal; current Status always four turns vs Explain and
## historical 2–5. Card10047 has a conflicting dodge description, not a body.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Support=preload("res://game/school_support.gd")
const Util=preload("res://game/school_training.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const ID="600004"
const BASE="res://rules/immortal_demon.json"
const OVER="user://immortal_demon.local.json"
const MODES=["strict","actual_5670","current_explain","historical_guide"]
const LEVELS=[130,140,150,160,165,170,175,180,185,190,195,200]
const TURNS=[2,2,2,3,3,3,4,4,4,5,5,5]
const EM=[58,116,232,406,639,929,1277,1742,1742,1742,1742,0]
const XP=[774,1548,3096,5419,8516,12387,17032,23225,23225,23225,23225,0]
var gap={}
var frozen={}
var status_path=""
var card_path=""
var stamps=[]
static func settings()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.size()!=5 or c.get("schema")!="kx.immortal-demon/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not c.has(k):return {}
			c[k]=q[k]
	if c.get("enabled")!=true or not c.enabled is bool or c.get("source_mode") not in MODES or not c.get("refresh") is bool or c.get("rounding") not in ["nearest","truncate"]:return {}
	var gp=GP.settings()
	if gp.is_empty() or not gp.enabled:return {}
	gp.merge(c,true);return gp
static func duration(mode:String,n:int)->int:
	return 4 if mode=="actual_5670" else int(TURNS[n-1])
static func stats_for(n:int)->Dictionary:
	return {"atk_pct":n*2+3,"spd_pct":n+4}
func unchanged(m)->bool:
	return not frozen.is_empty() and frozen==settings() and status_path!="" and card_path!="" and status_path==m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]) and card_path==m.db._safe_file(["ini","Card.ini"]) and stamps==[m.stamp(status_path),m.stamp(card_path)]
func parse_all(m)->Array:
	levels={ID:{}};limit={ID:0};gap={ID:"天魔原课树、状态或独立卡证缺失。"};price={};frozen=settings()
	if m.sid!=6 or frozen.is_empty():return []
	price[ID]=frozen.upgrade.duplicate()
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);card_path=m.db._safe_file(["ini","Card.ini"]);stamps=[m.stamp(status_path),m.stamp(card_path)]
	var card=m.sections(m.text(card_path),["10047"]).get("10047",{})
	if card!={"Name":"闪躲增加","Type":"-1","ShowEffect01":"card_appear","ShowEffect02":"card_fly","ShowEffect03":"CardShow03","Ani":"45","Text":"闪躲属性增加，持续三个回合"}:
		gap[ID]="原状态卡10047冲突证据未核，不赋闪躲或变身。";return []
	var raw=Table.new().table(m.files[2],[ID],false,{ID:[89]});var status=Table.new().table(status_path,[ID],true,{ID:[89]})
	if raw.size()!=13 or status.size()!=13:return []
	var base=raw.get(ID+"01",{});var extra=raw.get(ID+"89",{});var stat= status.get(ID+"01",{})
	if base.is_empty() or extra.is_empty() or stat.is_empty():return []
	var facts={"uSort":"1002","uSchoolMagic":"0","uTarget":"10","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"2","dwCostMp":"200","dwCostHp":"0","dwCostGp":"500","bHasIntone":"0","uIntoneAction":"901","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"401","uAtkDelay":"0","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"320","uHitCount":"1","uHitInterval":"0","strAtkEffect":"twilightdance_atk","strIntoneEffect":"NULL","strAtkSound":"sound/Skill-tmft.wav","strHitEffect":"NULL","bHasBack":"0","uBackAction":"0","uNextDelay":"1000","strNameEffect":"demonword","strCameraTrack_0":"Camera11","strCameraTrack_1":"Camera14","strCameraTrack_3":"EnterBattle"}
	if not facts.keys().all(func(k):return base.raw.get(k)==facts[k]) or base.route.groups.size()!=1 or base.route.sounds.size()!=1:return []
	if not base.raw.keys().all(func(k):return extra.raw.get(k)==("89" if k=="uLevel" else base.raw[k])):return []
	var sr=status.get(ID+"89",{}).get("raw",{});var ninth=status.get(ID+"09",{}).get("raw",{})
	if sr.is_empty() or ninth.is_empty() or not ninth.keys().all(func(k):return sr.get(k)==(ID+"89" if k=="dwSkillID" else ninth[k])):return []
	var detail=m.sections(m.text(m.files[0]),[ID]).get(ID,{})
	if detail.get("Name")!="天魔附体" or not m.rows.has("600007"):return []
	var keys=[]
	for n in range(1,13):keys.append(ID+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var out=[];var checked=0
	var mode=str(frozen.source_mode);var strict=mode=="strict"
	for n in range(1,13):
		var i=n-1;var key=keys[i];var row=raw.get(key,{});var st=status.get(key,{}).get("raw",{});var ds=stats_for(n);var nd=tree.get(key,{})
		var desc="消耗200点法力，500点神力，解放心神，引动天魔之力，从而在%d回合内，攻击力增加%d%%，敏捷增加%d%%。"%[TURNS[i],ds.atk_pct,ds.spd_pct]
		if row.is_empty() or st.is_empty() or detail.get("Explain"+str(n))!=desc:gap[ID]="第%d阶原说明不符。"%n;break
		var want={"Level":str(LEVELS[i]),"ClanType":"6","NeedGod":"8","ClanProffer":"180" if n==1 else "0","Page":"1","Pos":"20","Precondition0":"60000701","Precondition1":keys[i-1] if n>1 else "0","Money":"500" if n==1 else "0","EMoney":str(EM[i]),"NeedExp":str(XP[i])}
		for j in range(2,6):want["Precondition"+str(j)]="0"
		for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
		if not want.keys().all(func(k):return nd.get(k)==want[k]):gap[ID]="第%d阶原树、人物等级或前置不符。"%n;break
		if not base.raw.keys().all(func(k):return row.raw.get(k)==(str(n) if k=="uLevel" else base.raw[k])):gap[ID]="第%d阶原配方不符。"%n;break
		var sf={"dwSkillID":key,"strStatusName":"天魔附体","strStatusDesc":"增加%d%%攻击和%d%%敏捷。"%[ds.atk_pct,ds.spd_pct],"strNameEffect":"NULL","strAddEffect":"NULL","strStatusEffect":"demon_continue2","strEventEffect":"NULL","dwScreen":"0","dwCard":"10047","eIsGoodStatus":"1","bShow":"1","dwTurnAmount":"4"}
		if st.size()!=sf.size() or not sf.keys().all(func(k):return st.get(k)==sf[k]):gap[ID]="第%d阶原4回合状态及残留卡不符。"%n;break
		checked+=1
		if strict:continue
		var gate=11 if mode=="historical_guide" else 18
		var active={"id":ID,"name":"天魔附体","rank":n,"level":LEVELS[i],"prerequisite":"600007","page":1,"pos":20,"target_kind":"self","targets":1,"hits":1,"cost":200,"gp_cost":500,"learned_immortal":true,"source_needgod":8,"source_original_god_rank":18,"required_god_rank":gate,"source_mode":mode,"source_contribution":180 if n==1 else 0,"source_costs":[500 if n==1 else 0,EM[i],XP[i]],"branch_fee":int(frozen.first_fee),"route_proof":row.route,"presentation_rank":n,"source_visual_beats":1,"percent":ds.atk_pct,"compound_stats":ds,"turns":duration(mode,n),"scope":"attack_agility_pct","status_group":"demon_continue2","tick_group":"NULL","refresh":frozen.refresh,"rounding":frozen.rounding,"description":"天魔附体%d阶：本人攻击+%d%%、敏捷+%d%%、%d回合，200MP/500GP；人物%d级，前置百影之刃I，当前仙阶%d。%s；原卡10047仅残留冲突，不给闪躲、不替换身体。"%[n,ds.atk_pct,ds.spd_pct,duration(mode,n),LEVELS[i],gate,"5670原状态4回合" if mode=="actual_5670" else "当前原说明分阶、原NeedGod8" if mode=="current_explain" else "历史官网地仙1阶与说明时长，保留当前真实费用"]}
		if n==1:out.append(active)
		else:levels[ID][n]=active
		limit[ID]=n
	if strict and checked==12:gap[ID]="原实机NeedGod8/状态固定4回合与官网地仙1阶、原说明2–5回合冲突；strict锁全部。明确actual_5670/current_explain/historical_guide才开放。"
	elif limit[ID]==12:gap[ID]=""
	return out
static func eligible(p:Dictionary,root_path:String,row:Dictionary)->Dictionary:
	var c=settings();var a=GP.authority(p,root_path)
	if c.is_empty() or c.source_mode=="strict" or row.is_empty() or a.is_empty() or int(a.owner.school)!=6 or row.get("source_mode")!=c.source_mode or int(a.rank)<int(row.required_god_rank) or int(p.level)<int(row.level):return {}
	return a
func learning_gate(p:Dictionary,root_path:String,row:Dictionary)->Dictionary:
	var a=eligible(p,root_path,row)
	if frozen!=settings() or a.is_empty():return {"ok":false,"message":"须真实罗刹本人、百影I、对应人物等级及当前明确仙阶；严格冲突不授。"}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true,"authority":a}
	var cfg=Credit.config();var ledger=Credit.ledger(p)
	if cfg.is_empty() or not cfg.enabled or ledger.is_empty() or Credit.balance(ledger)<n:return {"ok":false,"message":"须真实师门贡献180，不赠。"}
	return {"ok":true,"authority":a,"ledger":ledger,"credit_cfg":cfg,"n":n}
static func state(u:Dictionary)->Dictionary:
	var r=Support.state(u,ID)
	if r.is_empty() or r.get("skill")!=ID or r.get("active_skill")!=ID or r.get("source_mode") not in MODES.slice(1) or not Util.uint(r.get("rank"),12) or int(r.rank)<1 or r.get("source_id")!="hero1" or r.get("source_body")!=r.get("source_appearance") or str(r.get("source_body","")).is_empty() or r.get("target_body")!=u.get("source_appearance") or r.get("target_seat")!=u.get("id") or r.get("source_body")!=u.get("source_appearance") or r.get("target_id")!=u.get("id") or r.get("target_pet_uid")!=str(u.get("assist_uid","")) or r.get("target_pet_key")!=str(u.get("source_pet_id","")) or r.get("scope")!="attack_agility_pct" or r.get("status_group")!="demon_continue2" or r.get("tick_group")!="NULL" or r.get("learned_immortal")!=true or r.get("source_visual_beats")!=1 or r.get("rounding") not in ["nearest","truncate"] or not Util.uint(r.get("turns"),duration(r.source_mode,int(r.rank))) or int(r.turns)<1:return {}
	var ds=stats_for(int(r.rank));var actual=r.get("compound_stats",{})
	if not actual is Dictionary or actual.size()!=2 or not ds.keys().all(func(k):return actual.get(k)==ds[k]) or r.get("percent")!=ds.atk_pct:return {}
	return r
static func can_apply(u:Dictionary)->bool:
	return u.get("id")=="hero1" and u.get("side")=="ally" and str(u.get("source_appearance",""))!="" and u.get("source_type")!="yuan" and int(u.get("hp",0))>0 and Dual.can_apply(u) and Accuracy.can_apply(u,ID) and (not Support.state(u,ID).is_empty() and not state(u).is_empty() or Support.state(u,ID).is_empty())
static func change(u:Dictionary,next:Dictionary)->bool:
	# Both plans must validate on a detached candidate. Only their shared
	# status and derived stat fields are committed to the same actual body.
	var candidate=u.duplicate(true)
	if not Dual.recompose(candidate,next).get("ok",false) or not Accuracy.recompose(candidate,next).get("ok",false):return false
	for k in ["atk","def","spd",Dual.UNIT,Accuracy.UNIT,Accuracy.DIRTY,Support.SKEY]:
		if candidate.has(k):u[k]=candidate[k]
		else:u.erase(k)
	return true
static func make_proof(u:Dictionary,sk:Dictionary)->Dictionary:
	var proof=Support.actor_proof(u,int(sk.rank))
	proof.merge({"skill":ID,"active_skill":ID,"source_mode":sk.source_mode,"scope":sk.scope,"compound_stats":sk.compound_stats.duplicate(),"percent":int(sk.percent),"turns":int(sk.turns),"target_body":str(u.source_appearance),"target_id":str(u.id),"target_seat":str(u.id),"target_pet_uid":str(u.get("assist_uid","")),"target_pet_key":str(u.get("source_pet_id","")),"learned_immortal":true,"source_visual_beats":1,"status_group":"demon_continue2","tick_group":"NULL","rounding":sk.rounding},true)
	return proof
static func obstacle(u:Dictionary,sk:Dictionary)->String:
	if not can_apply(u) or sk.get("source_mode") not in MODES.slice(1) or not Util.uint(sk.get("rank"),12) or not Util.uint(sk.get("turns"),5) or int(sk.rank)<1 or sk.turns!=duration(sk.source_mode,int(sk.rank)) or sk.get("scope")!="attack_agility_pct" or sk.get("status_group")!="demon_continue2" or sk.get("tick_group")!="NULL" or sk.get("rounding") not in ["nearest","truncate"] or not sk.get("refresh") is bool:return "当前本人状态或原天魔配置不符。"
	var ds=stats_for(int(sk.rank));var actual=sk.get("compound_stats",{})
	if not actual is Dictionary or actual.size()!=2 or not ds.keys().all(func(k):return actual.get(k)==ds[k]) or sk.get("percent")!=ds.atk_pct:return "当前原攻敏配方不符。"
	var next=Accuracy.states(u).duplicate(true)
	if state(u).is_empty() or sk.refresh:next[ID]=make_proof(u,sk)
	var attack_plan=Dual.plan(u,next)
	if attack_plan.is_empty() or int(attack_plan.atk.after)>1000000000 or Accuracy.speed_plan(u,next).is_empty():return "实际攻敏状态无法同时核验；不消耗。"
	return ""
static func cast(sim,e:Array,u:Dictionary,sk:Dictionary)->bool:
	var proof=make_proof(u,sk)
	e[-1].merge(proof,true);e[-1].merge({"immortal_demon_targets":[u.id],"target_count":1,"mp_cost":200,"mp_before":int(u.mp)+200,"mp_after":int(u.mp),"source_route":sk.route_proof.duplicate(true),"source_status_group":"demon_continue2","source_event_group":"NULL"},true)
	var old=state(u);var fresh=old.is_empty() or sk.refresh
	var next=Accuracy.states(u).duplicate(true)
	var before_atk=int(u.atk);var before_spd=int(u.spd)
	if fresh:
		next[ID]=proof.duplicate(true)
		if not change(u,next):return false
	var r=state(u)
	if r.is_empty():return false
	sim._ev(e,"buff",u.id,u.id,ID,int(r.turns))
	e[-1].merge(r.duplicate(true),true)
	e[-1].merge({"stat":"attack_agility_pct","attempt_rank":int(sk.rank),"refreshed":fresh,"source_status_group":"demon_continue2","source_event_group":"NULL","before_atk":before_atk,"after_atk":int(u.atk),"before_spd":before_spd,"after_spd":int(u.spd)},true)
	return fresh
static func clear(u:Dictionary)->void:
	var all=Accuracy.states(u)
	if not all.has(ID):return
	var next=all.duplicate(true)
	if next.erase(ID):change(u,next)
static func age(u:Dictionary,fresh:bool=false)->void:
	if fresh or not Accuracy.states(u).has(ID):return
	var r=state(u)
	if r.is_empty() or int(r.turns)<=1:clear(u);return
	# Ordinary duration decrement changes no derived stat. Only expiry or a
	# real refresh recomposes both bases, avoiding work on every other seat.
	r.turns=int(r.turns)-1
