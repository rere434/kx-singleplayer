extends "res://game/martial_ranks.gd"
## Four independently attested ordinary battle arrays; exact rank, officer requirements,
## original mana and effect text. Duration, row correspondence and first-turn ordering
## are bounded local policy (original SkillStatus duration 0, no server timing).
const Util=preload("res://game/school_training.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const Support=preload("res://game/school_support.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const Immortal=preload("res://game/school_immortal_arrays.gd")
const BASE="res://rules/shushan_arrays.json"
const OVER="user://shushan_arrays.local.json"
const IDS=["100705","100706","100740","100741"]
const ALL_IDS=IDS+Immortal.IDS
const STATE="formation_state"
const FACT={
	"100705":{"name":"火云剑阵","pre":"100001","pos":14,"stars":15,"mp":[41,46,63,68,80,91,100,109,119,130,145,160],"lv":[73,83,93,103,113,123,133,143,153,163,173,180],"slow":[2,3,4,5,6,7,8,9,10,10,10,10],"word":"消耗%d点法力，布下燃烧斗志的剑阵，使已方所有人伤害提高%d%%，但敏捷降低%d%%。需要15星以上护阵将军方可发动阵型。克制的阵法：冲霄仙阵，被克制的阵法：怒涛仙阵。","status":"所有单位伤害增加，速度降低","sound":"sound\\skill-SS-hyjz.WAV","groups":["MulticolorLevin_appear","MulticolorLevin_persist","MulticolorLevin_disappear"],"counters":["100740"]},
	"100706":{"name":"红莲剑阵","pre":"100705","pos":13,"stars":20,"mp":[69,81,92,101,110,120,130,132,139,150,165,180],"lv":[104,114,124,134,144,154,164,169,174,176,178,180],"slow":[10,11,12,13,14,15,16,18,20,21,22,23],"word":"消耗%d点法力，发动红莲剑阵，使已方所有人伤害提高%d%%，并可以在第一回合强制先行攻击，但敏捷降低%d%%。需要20星以上护阵将军方可发动阵型。克制的阵法：冲霄仙阵，被克制的阵法：怒涛仙阵。","status":"所有单位伤害增加，速度降低，并对怪物第一回合先制攻击","sound":"sound\\skill-SS-hljz.wav","groups":["lineup2_lotusgrow","LotusGrow_persist","LotusGrow_destroy"],"counters":["100740"]},
	"100740":{"name":"冲霄仙阵","pre":"100001","pos":25,"stars":12,"mp":[28,32,45,50,67,73,85,96,105,115,130,150],"lv":[61,71,81,91,101,111,121,131,141,151,161,171],"word":"消耗%d点法力，发动气冲九霄的仙界阵法，使已方所有人提升%d%%的敏捷，但所受伤害增加%d%%。需要12星以上护阵将军方可发动阵型。克制的阵法：怒涛仙阵，被克制的阵法：红莲剑阵、火云剑阵。","status":"全体速度增加，被攻击受到的伤害增加","sound":"sound\\skill-SS-cxxz.wav","groups":["wolftooth_appear","wolftooth_Cyc","wolftooth_disappear"],"counters":["100741"]},
	"100741":{"name":"怒涛仙阵","pre":"100740","pos":23,"stars":18,"mp":[51,68,74,86,97,106,115,125,134,145,160,175],"lv":[92,102,112,122,132,142,152,162,172,175,177,180],"word":"消耗%d点法力，开启惊涛骇浪的仙阵，使前排队友敏捷增加%d%%，后排队友所受伤害减少%d%%。需要18星以上护阵将军方可发动阵型。克制的阵法：红莲剑阵、火云剑阵，被克制的阵法：冲霄仙阵。","status":"前排速度增加","sound":"sound\\skill-SS-ntxz.wav","groups":["wushu_appear","wushu_Cyc","wushu_disappear"],"counters":["100705","100706"]}
}
const EM=[58,116,232,406,639,929,1277,1742,1742,1742,1742,0]
const XP=[774,1548,3096,5419,8516,12387,17032,23225,23225,23225,23225,0]
const LOW_EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const LOW_XP=[387,774,1548,2709,4258,6193,8516,11612,11612,11612,11612,0]
var gap={}
var frozen={}
var extra_paths=[]
var extra_hashes=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=8 or p.get("schema")!="kx.shushan-arrays/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var h=FileAccess.open(OVER,FileAccess.READ)
		if not h or h.get_length()>4096:return {}
		var q=JSON.parse_string(h.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not p.has(k):return {}
			p[k]=q[k]
	if not p.get("enabled") is bool or not p.enabled or not Util.uint(p.get("turns"),12) or p.turns<1 or p.get("first_turn") not in ["remaining_monsters","off"] or p.get("row_mode") not in ["local_diagonal","off"] or p.get("rounding") not in ["nearest","truncate"] or not Util.uint(p.get("first_fee"),1000000) or not p.get("upgrade") is Array or p.upgrade.size()!=2 or not p.upgrade.all(func(v):return Util.uint(v,50000)):return {}
	return p
func unchanged(m)->bool:
	if frozen.is_empty() or settings()!=frozen or extra_paths.size()!=2 or extra_hashes.size()!=2:return false
	for i in 2:
		var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"] if i==0 else ["ini","BattleArray.ini"])
		if path!=extra_paths[i] or m.stamp(path)!=extra_hashes[i]:return false
	return true
func parse_all(m)->Array:
	frozen=settings();levels={};limit={};price={};gap={};extra_paths=[];extra_hashes=[]
	if m.sid!=1 or frozen.is_empty():return []
	for bits in [["ini","sdb_tsv","SkillStatus.tsv"],["ini","BattleArray.ini"]]:
		var p=m.db._safe_file(bits)
		if p=="":return []
		extra_paths.append(p);extra_hashes.append(m.stamp(p))
	var raw=Table.new().table(m.files[2],IDS,false);var stats=Table.new().table(extra_paths[0],IDS,true)
	var keys=[]
	for id in IDS:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var detail=m.sections(m.text(m.files[0]),IDS)
	var stages=m.sections(m.text(extra_paths[1]),keys)
	var out=[]
	for id in IDS:
		var q=FACT[id];var base=raw.get(id+"01",{});var status_base=stats.get(id+"01",{});var d=detail.get(id,{})
		levels[id]={};limit[id]=0;gap[id]="原剑阵阶、原状态、阵表或本机政策未核。";price[id]=frozen.upgrade.duplicate()
		if base.is_empty() or status_base.is_empty() or d.get("Name")!=q.name:continue
		var facts={"uSort":"1042","uTarget":"8","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"2","dwCostHp":"0","dwCostGp":"0","bHasIntone":"1","uIntoneAction":"901","strIntoneEffect":"lineupchange","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"0","uAtkDelay":"0","strAtkSound":q.sound,"bHasFly":"0","bHasHit":"1","uHitAction":"320","uHitCount":"1","uHitInterval":"0","strHitEffect":"NULL","strHitSound":"NULL","bHasBack":"0","uNextDelay":"1000"}
		var sf={"strStatusName":q.name,"strStatusDesc":q.status,"strStatusEffect":"noconfirm074","strEventEffect":"NULL","strNameEffect":"NULL","strAddEffect":"NULL","dwCard":"0","eIsGoodStatus":"1","dwTurnAmount":"0","bShow":"1"}
		if not facts.keys().all(func(k):return base.raw.get(k)==facts[k]) or not sf.keys().all(func(k):return status_base.raw.get(k)==sf[k]):continue
		for n in range(1,13):
			var i=n-1;var key=id+"%02d"%n;var rec=raw.get(key,{});var sr=stats.get(key,{});var nd=tree.get(key,{});var st=stages.get(key,{})
			var pct=n+1;var slow=int(q.get("slow",[pct,pct,pct,pct,pct,pct,pct,pct,pct,pct,pct,pct])[i]);var desc=q.word%[q.mp[i],pct,slow]
			if rec.is_empty() or sr.is_empty() or d.get("Explain"+str(n))!=desc:gap[id]="第%d阶原行或说明不符"%n;break
			var em=(EM if id in ["100705","100706"] else LOW_EM)[i];var xp=(XP if id in ["100705","100706"] else LOW_XP)[i]
			var want={"Level":str(q.lv[i]),"ClanType":"1","NeedGod":"0","ClanProffer":"0","Page":"1","Pos":str(q.pos),"Money":"500" if n==1 else "0","EMoney":str(em),"NeedExp":str(xp),"Precondition0":q.pre+"01","Precondition1":id+"%02d"%i if n>1 else "0"}
			for j in range(2,6):want["Precondition"+str(j)]="0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
			if not want.keys().all(func(k):return nd.get(k)==want[k]):gap[id]="第%d阶原树字段不符"%n;break
			if not base.raw.keys().all(func(k):return rec.raw.get(k)==(str(n) if k=="uLevel" else str(q.mp[i]) if k=="dwCostMp" else base.raw[k])):gap[id]="第%d阶原法术配方不符"%n;break
			if not status_base.raw.keys().all(func(k):return sr.raw.get(k)==(key if k=="dwSkillID" else status_base.raw[k])):gap[id]="第%d阶原状态配方不符"%n;break
			var stage=mini(5,ceili(n/2.));var groups=[]
			for j in range(1,4):groups.append(str(q.groups[j-1])+str(stage))
			if st.size()!=3 or [st.get("Effect1"),st.get("Effect2"),st.get("Effect3")]!=groups:gap[id]="第%d阶原阵法独立组不符"%n;break
			var row={"id":id,"name":q.name,"rank":n,"level":q.lv[i],"prerequisite":q.pre,"page":1,"pos":q.pos,"target_kind":"allies","targets":10,"hits":1,"cost":q.mp[i],"percent":pct,"speed_magnitude":slow,"stars_required":q.stars,"turns":int(frozen.turns),"first_turn":frozen.first_turn,"row_mode":frozen.row_mode,"rounding":frozen.rounding,"source_status_group":"noconfirm074","source_event_group":"NULL","source_status_turns":0,"battle_array_groups":groups,"counter_ids":q.counters.duplicate(),"source_costs":[500 if n==1 else 0,em,xp],"branch_fee":int(frozen.first_fee),"route_proof":rec.route,"presentation_rank":n,"description":desc+" 原阵持续未证，本机每位%d次行动，覆盖替换；直接伤害批次乘算一次；原周期伤害适用范围、原克制系数及破阵触发未核，不另算。"%int(frozen.turns)}
			if id=="100741":row.description+=" 本机前排=人物1/主将，后排=人物2/副将；可关前后排模型。"
			if id=="100706":row.description+=" 本机第一回合仅重排尚未行动且对面为已核野怪的席位，不重放已行动。"
			if n==1:out.append(row)
			else:levels[id][n]=row
			limit[id]=n
		if limit[id]==12:gap[id]=""
	return out
static func office(u:Dictionary)->Dictionary:
	if u.get("id")!="hero1" or u.get("side")!="ally" or u.get("source_type")=="yuan" or not u.get("local_pet_office",{}) is Dictionary:return {}
	var a=u.get("local_pet_office",{}).get("parts",[])
	if not a is Array:return {}
	var matching=a.filter(func(r):return r is Dictionary and r.get("role")=="111" and r.get("type")=="402700" and not str(r.get("uid","")).is_empty() and not str(r.get("key","")).is_empty() and Util.uint(r.get("stars"),1000) and r.has("formation_break_resist_bp"))
	return matching[0] if matching.size()==1 else {}
static func obstacle(u:Dictionary,sk:Dictionary)->String:
	var immortal=sk.id in Immortal.IDS
	if immortal:
		if not Immortal.row_valid(sk.id,sk) or u.get("id")!="hero1" or u.get("side")!="ally" or u.get("source_type")=="yuan" or str(u.get("source_appearance","")).is_empty():return "须实际蜀山本人原仙阵。"
		if sk.id=="100025" and sk.row_mode=="off":return "狂涛的原前后排机制需启用明确本机行位。"
		if not sk.office_required:return ""
	var a=office(u)
	if a.is_empty():return "须蜀山本人已任命真实雪猿护阵将军，不能由元婴或其他同伴借用。"
	if int(a.stars)<int(sk.stars_required):return "护阵将军实际%d★；需%d★。"%[int(a.stars),int(sk.stars_required)]
	if sk.id=="100741" and sk.row_mode=="off":return "怒涛原前后排机制需启用本机已标注行位解释。"
	return ""
static func active(u:Dictionary)->Dictionary:
	var a=u.get(STATE,{})
	if int(u.get("formation",0))<=0 or not a is Dictionary or a.get("skill") not in ALL_IDS or a.get("target_body")!=u.get("source_appearance") or a.get("target_seat")!=u.get("id"):return {}
	if a.skill in Immortal.IDS:
		var id=str(a.skill);var mode=str(a.get("source_mode",""));var q=Immortal.FACT[id]
		if not Util.uint(a.get("rank"),12) or int(a.rank)<1 or a.get("source_id")!="hero1" or str(a.get("source_body","")).is_empty() or a.get("source_body")!=a.get("source_appearance") or a.get("learned_immortal")!=true or a.get("turns")!=u.formation or (mode not in Immortal.MODES.slice(1) if id=="100023" else mode!="source_agree"):return {}
		if a.get("office_required")!=q.office or a.get("source_status_group")!="noconfirm074" or a.get("source_event_group")!="NULL" or (q.office and str(a.get("office_uid","")).is_empty()) or (not q.office and str(a.get("office_uid",""))!=""):return {}
		var scope=Immortal.scope(id,int(a.rank),str(u.id))
		if not scope.keys().all(func(k):return a.get(k)==scope[k]):return {}
	return a
static func direct(u:Dictionary,v:Dictionary,amount:int)->Dictionary:
	# Direct landing batch, before other existing defender reductions; no
	# HP cost, periodic tick, healing, revive or fan-out of visual contacts.
	if amount<=0 or u.get("side")==v.get("side"):return {}
	var a=active(u);var b=active(v);var out=int(a.get("out_pct",0));var incoming=int(b.get("in_pct",0))
	if out==0 and incoming==0:return {}
	return {"before":amount,"after":maxi(1,roundi(float(amount)*(1.+out*.01)*(1.+incoming*.01))),"attacker_array":str(a.get("skill","")),"attacker_rank":int(a.get("rank",0)),"out_pct":out,"defender_array":str(b.get("skill","")),"defender_rank":int(b.get("rank",0)),"in_pct":incoming}
static func clear(u:Dictionary)->void:
	if not u.has(STATE):return
	u.erase(STATE);u.erase("formation_speed_pct");u.erase("formation_speed_rounding");u.erase("formation_rate");u.formation=0
	Accuracy.recompose(u,Accuracy.states(u))
static func age(u:Dictionary,fresh_serial:int=0)->void:
	var a=active(u)
	if a.is_empty():
		if u.has(STATE):clear(u)
		else:u.formation=maxi(0,int(u.get("formation",0))-1)
		return
	if fresh_serial!=0 and int(a.serial)==fresh_serial:return
	u.formation=maxi(0,int(u.formation)-1)
	if u.formation<=0:clear(u)
	else:a.turns=int(u.formation)
static func first_order(sim,u:Dictionary,sk:Dictionary)->Array:
	if sk.id!="100706" or sk.first_turn!="remaining_monsters" or sim.round_no!=1:return []
	var remaining=sim.order.slice(sim.pos+1)
	var foes=sim.units.values().filter(func(v):return v.side!=u.side and v.hp>0)
	if foes.is_empty() or not foes.all(func(v):return v.get("original_monster_target",false)):return []
	var a=remaining.filter(func(k):return sim.units[k].side==u.side)
	var b=remaining.filter(func(k):return sim.units[k].side!=u.side)
	var changed=a+b
	if remaining==changed:return []
	sim.order=sim.order.slice(0,sim.pos+1)+changed
	return changed
static func cast(sim,e:Array,u:Dictionary,target:String,legal:Array,sk:Dictionary)->int:
	var immortal=sk.id in Immortal.IDS
	var off={} if immortal and not sk.office_required else office(u);var proof=Support.actor_proof(u,int(sk.rank))
	sim.formation_serial+=1;var serial=int(sim.formation_serial)
	var picks=legal.filter(func(k):return sim.units[k].hp>0 and sim.units[k].side==u.side)
	e[-1].merge(proof,true)
	e[-1].merge({"formation_source":"shushan_battle_array","source_route":sk.route_proof.duplicate(true),"target_body":str(sim.units[target].source_appearance),"formation_id":sk.id,"formation_serial":serial,"office_uid":str(off.get("uid","")),"office_type":str(off.get("type","")),"office_stars":int(off.get("stars",0)),"mp_cost":int(sk.cost),"mp_before":int(u.mp)+int(sk.cost),"mp_after":int(u.mp),"array_targets":picks.duplicate(),"target_count":picks.size(),"battle_array_groups":sk.battle_array_groups.duplicate()},true)
	if immortal:e[-1].merge({"source_mode":sk.source_mode,"source_needgod":sk.source_needgod,"required_god_rank":sk.required_god_rank,"source_original_god_rank":sk.source_original_god_rank,"learned_immortal":true,"office_required":sk.office_required,"stars_required":sk.stars_required,"source_status_group":"noconfirm074","source_event_group":"NULL"},true)
	var reordered=first_order(sim,u,sk);e[-1].first_turn_remaining=reordered
	for uid in picks:
		var v=sim.units[uid];var old=active(v);var previous=str(old.get("skill","100001" if v.formation>0 else ""));var out=0;var incoming=0;var speed=0;var row="all"
		match sk.id:
			"100705","100706":out=int(sk.percent);speed=-int(sk.speed_magnitude)
			"100740":speed=int(sk.percent);incoming=int(sk.percent)
			"100741":
				row=preload("res://game/frontback.gd").row(v)
				if row=="front":speed=int(sk.percent)
				else:incoming=-int(sk.percent)
		if immortal:
			var span=Immortal.scope(sk.id,int(sk.rank),uid,preload("res://game/frontback.gd").row(v))
			out=span.out_pct;incoming=span.in_pct;speed=span.speed_pct;row=span.row_role
		v.formation=int(sk.turns);v.erase("formation_rate");v.formation_speed_pct=speed;v.formation_speed_rounding=sk.rounding
		var r={"skill":sk.id,"serial":serial,"turns":int(sk.turns),"source_id":str(u.id),"source_body":str(u.source_appearance),"source_appearance":str(u.source_appearance),"rank":int(sk.rank),"target_body":str(v.source_appearance),"target_seat":uid,"out_pct":out,"in_pct":incoming,"speed_pct":speed,"row_role":row,"office_uid":str(off.get("uid",""))}
		if v.has("physical_slot"):
			r["target_physical_slot"]=str(v.physical_slot);r["row_model"]="paired_after_command" if v.get("paired_rows",false) else "legacy_diagonal"
		if immortal:r.merge({"source_mode":sk.source_mode,"learned_immortal":true,"source_status_group":"noconfirm074","source_event_group":"NULL","office_required":sk.office_required},true)
		v[STATE]=r
		var p=Accuracy.recompose(v,Accuracy.states(v))
		sim._ev(e,"buff",u.id,uid,sk.id,int(sk.turns))
		e[-1].merge(proof,true);e[-1].merge(r,true)
		e[-1].merge({"stat":"formation","formation_id":sk.id,"formation_serial":serial,"previous_id":previous,"office_uid":str(off.get("uid","")),"before_speed":p.get("plan",{}).get("before_spd",v.spd),"after_speed":v.spd,"source_status_group":str(sk.source_status_group),"source_event_group":"NULL"},true)
	return serial
