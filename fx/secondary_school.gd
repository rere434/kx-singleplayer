extends RefCounted
## Visual cues only. Results come exclusively from the action's actual battle events.
const NAMES={"300005":"化兵咒","300012":"魔神咒","400028":"横扫千军","501001":"六合箭","300526":"凶兽离魂","400027":"猛虎破","501003":"万箭穿心","300054":"烈风蚀骨","400020":"天雷返","200020":"灵血心诀","200007":"天风护体","300067":"魔血化骨","200032":"召魂术","200024":"玉清心诀","200012":"祛邪术","100007":"驭兽术","600007":"百影之刃","400001":"虎煞袭","600003":"饮血之刃","300027":"凶兽封灵","300028":"凶兽啸天","200640":"星焰焚魔","500052":"暗影噬魂","300072":"群魔袭","300042":"血毒术","200083":"九天甘露术","200000":"易筋洗髓","200001":"六识神通","300000":"血煞咒","300001":"化魔咒","200009":"清风咒","200010":"神目如电","200011":"云体风身","300009":"迟缓咒","300010":"扰心咒","300011":"迷魂咒","300026":"游魂术","300075":"天魔术","300076":"锁石术","400306":"断念佛光","400304":"苍宇流星","300043":"嗜血大法","500006":"火雨流星","400032":"飓风狂袭"}
const STAR_SKILLS={"100007":"驭兽术","600007":"百影之刃","500052":"暗影噬魂","300072":"群魔袭","400032":"飓风狂袭"}
const PET_CONTRIBUTION=["100007","500052","300072","400032"]
const DOT_KINDS={"400001":"internal_injury","300072":"group_injury","300042":"blood_poison","300043":"area_poison","500006":"arrow_burn"}
const DOT_NAMES={"400001":"内伤","300072":"群魔","300042":"血毒","300043":"嗜血","500006":"火雨"}
const ADVANCED_DOT=["300043","500006"]
const GRADED_POISONS=["300042","300072"]
const GRADED_WOUNDS=["300043","500006","400001","300042","300072"]
const GRADED_CURSE="300067"
const Compound=preload("res://fx/immortal_compound_presentation.gd")
const AllyCompound=preload("res://fx/immortal_ally_compound_presentation.gd")
const GuardFormation=preload("res://fx/guard_formation_presentation.gd")
const ImmortalArray=preload("res://fx/immortal_array_presentation.gd")
const ImmortalSever=preload("res://fx/immortal_sever_presentation.gd")
const TigerRainbow=preload("res://fx/immortal_tiger_rainbow_presentation.gd")
const Demon=preload("res://fx/immortal_demon_presentation.gd")
const Formation=preload("res://game/local_battle_formation.gd")
static func selected_row(snap:Dictionary,target:String)->Array:
	var count_=snap.get("units",[]).filter(func(u):return u.get("side")=="enemy").size()
	var ids=Formation.disaster_ids(count_)
	var sizes=Formation.row_sizes(count_)
	if sizes.is_empty():
		for i in range(0,count_,2):sizes.append(mini(2,count_-i))
	var at=0
	for n in sizes:
		var row=ids.slice(at,at+int(n));at+=int(n)
		if target in row:return row
	return []

static func star_owner(snap:Dictionary,appearances:Dictionary,c:Dictionary)->bool:
	if not STAR_SKILLS.has(str(c.get("skill",""))) or c.get("actor")!="hero1" or c.get("main_pet_id")!="pet1":return false
	var key=str(c.get("main_pet_key",""));var uid=str(c.get("main_pet_uid",""));var look=str(c.get("main_pet_appearance",""));var stars=int(c.get("main_pet_stars",-1));var target_count=int(c.get("target_count",-1))
	if str(c.get("skill")) in ["500052","300072","400032"] and c.get("assist_actor")!="pet1":return false
	if str(c.get("skill"))=="300072" and target_count>3:return false
	if str(c.get("skill"))=="400032":
		var picked=c.get("row_targets",[])
		if not picked is Array or picked.size()!=target_count or target_count>(5 if stars>=60 else 4 if stars>=40 else 3 if stars>=20 else 2) or picked.is_empty() or picked[0]!=c.get("target") or c.get("source_body")!=appearances.get("hero1"):return false
		var actual_row=selected_row(snap,str(c.target))
		if not picked.all(func(dst):return dst in actual_row):return false
		var unique={};var live={}
		for u in snap.get("units",[]):
			if u.get("side")=="enemy" and int(u.get("hp",0))>0 and appearances.get(u.get("id"))==u.get("source_appearance"):live[u.id]=true
		for dst in picked:
			if not live.has(dst) or unique.has(dst):return false
			unique[dst]=true
	if key.is_empty() or look.is_empty() or stars<0 or target_count<1 or target_count>7 or appearances.get("pet1")!=look:return false
	for unit in snap.get("units",[]):
		if unit.get("id")=="pet1":return unit.get("side")=="ally" and int(unit.get("hp",0))>0 and str(unit.get("source_pet_id",""))==key and str(unit.get("assist_uid",""))==uid and str(unit.get("source_appearance",""))==look and int(unit.get("assist_stars",-1))==stars
	return false
const SUPPORT_KINDS={"200020":"heal","200007":"buff","300067":"debuff","300012":"debuff","200032":"revive","200024":"buff","200012":"cleanse","200083":"buff","200000":"buff","200001":"buff","300000":"debuff","300001":"debuff","200009":"buff","200010":"buff","200011":"buff","300009":"debuff","300010":"debuff","300011":"debuff"}
const SUPPORT_STATS={"200007":"incoming_reduction","300067":"incoming_damage","300012":"ghost_incoming_damage","200024":"heal_over_time","200083":"heal_over_time","200000":"max_hp","200001":"max_mp","300000":"max_hp","300001":"max_mp","200009":"spd_pct","200010":"accuracy_pct","200011":"dodge_pct","300009":"spd_pct","300010":"accuracy_pct","300011":"dodge_pct"}

# These original spells change the capacity of a resource, not damage or
# healing. Signed actual simulator deltas are never inferred from the art.
const CAP_STATUS={"200000":["20000001","magic600_2","NULL","2"],"200001":["20000101","magic601_2","NULL","2"],"300000":["30000001","magic500_2","NULL","2"],"300001":["30000101","magic501_2","NULL","2"]}
const CAP_SIGN={"200000":1,"200001":1,"300000":-1,"300001":-1}
static func _capacity_value_ok(id:String,r:Dictionary)->bool:
	return str(r.get("scope",""))==SUPPORT_STATS[id] and int(r.get("turns",0))>0 and int(r.get("percent",0))*CAP_SIGN[id]>0

static func capacity_result(id:String,e:Dictionary)->bool:
	if e.get("stat")!=SUPPORT_STATS[id] or int(e.get("amount",0))<=0 or int(e.get("percent",0))*CAP_SIGN[id]<=0:return false
	var lower=1
	for k in ["base_max","absolute_max","skill_delta","before_max","after_max","before_current","after_current"]:
		if not e.has(k) or not typeof(e[k]) in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(e[k])) or float(e[k])!=floor(float(e[k])):return false
	return int(e.base_max)>=lower and int(e.absolute_max)>=0 and int(e.before_max)>=lower and int(e.after_max)>=lower and int(e.before_current)>=0 and int(e.after_current)>=0 and int(e.before_current)<=int(e.before_max) and int(e.after_current)==mini(int(e.before_current),int(e.after_max)) and int(e.after_max)==int(e.base_max)+int(e.absolute_max)+int(e.skill_delta)

const ATTR_SIGN={"200009":1,"200010":1,"200011":1,"300009":-1,"300010":-1,"300011":-1}
const ATTR_NAMES={"spd_pct":"敏捷","accuracy_pct":"命中","dodge_pct":"闪躲"}

static func requires_exact_grade(id:String)->bool:return ImmortalSever.NAMES.has(id) or ImmortalArray.NAMES.has(id) or Demon.NAMES.has(id) or TigerRainbow.NAMES.has(id) or GuardFormation.NAMES.has(id) or Compound.NAMES.has(id) or AllyCompound.NAMES.has(id) or id in RECOVERY_GRADED or CAP_STATUS.has(id) or ATTR_SIGN.has(id) or id in ADVANCED_DOT or CONDITIONAL.has(id) or CONTROL_KINDS.has(id) or id in ["300005","300012","400020","400032","200640","400027","400001","500052","300054","300067","300042","300072"]
## A verified exact-grade spell never falls back to I if its current cache
## key is absent. This is the same branch used by the arena source receipts.
static func choose_route_grade(id:String,grade:int,exact:bool,lookup:Callable)->Dictionary:
	var route=lookup.call(id,grade)
	if route.is_empty() and not exact:grade=1;route=lookup.call(id,1)
	return {"rank":grade,"route":route}

static func _finite_num(v)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v))
static func _attr_state_ok(id:String,r:Dictionary)->bool:
	return r.get("scope")==SUPPORT_STATS[id] and int(r.get("turns",0))>0 and int(r.get("percent",0))*ATTR_SIGN[id]>0 and int(r.get("rank",1)) in range(1,13)

static func attribute_result(id:String,e:Dictionary)->bool:
	if e.get("stat")!=SUPPORT_STATS[id] or int(e.get("amount",0))<=0 or int(e.get("percent",0))*ATTR_SIGN[id]<=0:return false
	if e.stat=="spd_pct":
		return e.get("next_round_only",false)==true and ["speed_delta","layer_speed_delta","base_spd","absolute_spd","before_spd","after_spd"].all(func(k):return _finite_num(e.get(k))) and float(e.before_spd)>=1 and float(e.after_spd)>=1 and float(e.base_spd)>=1 and float(e.absolute_spd)>=0 and is_equal_approx(float(e.after_spd)-float(e.before_spd),float(e.speed_delta)) and is_equal_approx(float(e.after_spd),float(e.base_spd)+float(e.absolute_spd)+float(e.layer_speed_delta))
	return e.get("hit_scope") in ["physical","all_direct"] and _finite_num(e.get("chance_delta")) and float(e.chance_delta)*ATTR_SIGN[id]>=0. and absf(float(e.chance_delta))<=absf(float(e.percent))*5.
# Exactly one actual hit roll may be affected by the original inner core,
# current accuracy and current dodge. Its truthful label is not a spell.
static func attribute_evade(e:Dictionary)->bool:
	if e.get("kind")!="evade" or int(e.get("amount",-1))!=0 or e.get("target")==e.get("actor") or str(e.get("incoming_skill","")).is_empty():return false
	var ids=e.get("hit_statuses",[])
	if not ids is Array or ids.is_empty() or not ids.all(func(id):return id in ["200010","200011","300010","300011"]):return false
	var uniq={}
	for id in ids:uniq[id]=true
	if uniq.size()!=ids.size():return false
	return ["core_chance","dodge_delta","accuracy_delta","chance"].all(func(k):return _finite_num(e.get(k))) and float(e.chance)>0. and float(e.chance)<=100. and is_equal_approx(float(e.chance),clampf(float(e.core_chance)+float(e.dodge_delta)-float(e.accuracy_delta),0.,100.))
static func attribute_evade_label(e:Dictionary)->String:
	return "闪避 · 判定%s%%"%String.num(float(e.chance),2) if attribute_evade(e) else ""

static func support_result(id:String,e:Dictionary)->bool:
	if not SUPPORT_KINDS.has(id) or e.get("kind")!=SUPPORT_KINDS[id]:return false
	if CAP_STATUS.has(id):return capacity_result(id,e)
	if ATTR_SIGN.has(id):return attribute_result(id,e)
	if id=="300012":return ghost_curse_result(e)
	if id=="200020":return int(e.get("amount",-1))>=0 # a paid full-life heal is still a true receiver
	if id=="200032":return int(e.get("amount",0))>0
	if id=="200012":
		var removed=e.get("removed",null)
		return removed is Array and int(e.get("amount",-1))>=0 and int(e.amount)==removed.size() and removed.all(func(x):return x is String and not x.is_empty())
	return e.get("stat")==SUPPORT_STATS[id] and int(e.get("percent",0))>0 and int(e.get("amount",0))>0

static func support_label(e:Dictionary)->String:
	var id=str(e.get("skill",""))
	if not support_result(id,e):return ""
	if ATTR_SIGN.has(id):
		var sign_="+" if int(e.percent)>0 else "−"
		var turns="%s%d回合"%["余" if not bool(e.get("refreshed",true)) else "",int(e.amount)]
		if e.stat=="spd_pct":return "敏捷 %s%d%% · %d→%d · 下轮生效 · %s"%[sign_,absi(int(e.percent)),int(e.before_spd),int(e.after_spd),turns]
		var chance=float(e.chance_delta)
		return "%s %s%d · %s判定%s%s百分点 · %s"%[ATTR_NAMES[e.stat],sign_,absi(int(e.percent)),"物理" if e.hit_scope=="physical" else "直接","+" if chance>=0. else "−",String.num(absf(chance),2),turns]
	if CAP_STATUS.has(id):
		var stat="生命" if e.stat=="max_hp" else "法力"
		var text="%s上限 %s%d%% · %d→%d · %s%d回合"%[stat,"+" if int(e.percent)>0 else "−",absi(int(e.percent)),int(e.before_max),int(e.after_max),"余" if not bool(e.get("refreshed",true)) else "",int(e.amount)]
		if int(e.before_current)!=int(e.after_current):text+=" · 当前%d→%d"%[int(e.before_current),int(e.after_current)]
		return text
	if id=="300012":return "受野鬼直接攻击 +%d%% · %s%d回合"%[int(e.percent),"余" if not bool(e.get("refreshed",true)) else "",int(e.amount)]
	if id=="200020":return "生命已满" if int(e.amount)==0 else "+%d"%int(e.amount)
	if id=="200032":return "复起 +%d"%int(e.amount)
	if id=="200012":return "解除%d项不良状态"%int(e.amount) if int(e.amount)>0 else "无不良状态"
	if id in ["200024","200083"]:return "%s · %d%% · %s%d回合"%["玉清" if id=="200024" else "甘露",int(e.percent),"余" if not bool(e.get("refreshed",true)) else "",int(e.amount)]
	var stat="减伤" if id=="200007" else {"physical":"物理承伤","all_direct":"直接承伤"}.get(str(e.get("scope","")),"易伤")
	var sign="−" if id=="200007" else "+"
	return "%s %s%d%% · %s%d回合"%[stat,sign,int(e.percent),"余" if not bool(e.get("refreshed",true)) else "",int(e.amount)]

# Real family bonus belongs to the actual living roster individual.
# Original noconfirm074 status has zero turns; it is not a cast/particle.
static func family_label(u:Dictionary)->String:
	var p=u.get("school_family_passive",{})
	if not p is Dictionary or int(u.get("hp",0))<=0 or u.get("side")!="ally" or str(p.get("key","")).is_empty() or p.get("key")!=u.get("source_pet_id") or str(p.get("appearance","")).is_empty() or p.get("appearance")!=u.get("source_appearance") or int(p.get("percent",0))<=0:return ""
	var uid=str(p.get("uid",""));var known=str(u.get("assist_uid",""))
	if not uid.is_empty() and not known.is_empty() and uid!=known:return ""
	var skill=str(p.get("skill",""));var mode=str(p.get("mode",""))
	if int(p.get("rank",1)) not in range(1,13) or int(p.percent)!=int(p.get("rank",1))+1:return ""
	if skill=="200041" and mode in ["damage_reduction","defense_pct"]:return ("海护%d%%" if mode=="damage_reduction" else "海防%d%%")%int(p.percent)
	if skill=="300053" and mode=="direct_damage_bonus":return "鬼伤%d%%"%int(p.percent)
	return ""

static func support_status(unit:Dictionary)->Array:
	var out:Array=[];var values=unit.get("school_support_status",{})
	if int(unit.get("hp",0))<=0 or not values is Dictionary:return out
	for id in ["200007","300067","300012","200024","400001","300072","300042","200083","300043","500006"]:
		var status=values.get(id,{})
		if status is Dictionary and int(status.get("turns",0))>0 and int(status.get("percent",0))>0:out.append({"200007":"护%d","300067":"化%d","300012":"魔神%d","200024":"疗%d","400001":"伤%d","300072":"魔%d","300042":"毒%d","200083":"露%d","300043":"嗜%d","500006":"火%d"}[id]%int(status.turns))
	var array_label=ImmortalArray.state_label(unit)
	if not array_label.is_empty():out.append(array_label)
	var demon=Demon.state(unit)
	if not demon.is_empty():out.append("天魔%d"%int(demon.turns))
	var tiger=TigerRainbow.state(unit)
	if not tiger.is_empty():out.append("星煞%d"%int(tiger.turns))
	var spring=values.get("200115",{})
	if spring is Dictionary and spring.get("scope")=="both" and int(spring.get("percent",0))>0 and int(spring.get("turns",0))>0:out.append("命法↑%d"%int(spring.turns))
	for id in CAP_STATUS:
		var status=values.get(id,{})
		if status is Dictionary and _capacity_value_ok(id,status):out.append({"200000":"命↑%d","200001":"法↑%d","300000":"命↓%d","300001":"法↓%d"}[id]%int(status.turns))
	for id in ATTR_SIGN:
		var status=values.get(id,{})
		if status is Dictionary and _attr_state_ok(id,status):out.append({"200009":"敏↑%d","200010":"命中↑%d","200011":"闪↑%d","300009":"敏↓%d","300010":"命中↓%d","300011":"闪↓%d"}[id]%int(status.turns))
	return out

# SkillStatus, not MagicType's cast recipe, names the actual periodic event group.
const CONTROL={"300027":["30002701","magic_300027_sta","NULL","2"],"300028":["30002801","magic_300028_sta","NULL","2"],"300075":["30007501","magic_300028_sta","NULL","3"],"300076":["30007601","NULL","NULL","3"]}
const SLEEP_STATUS={"300026":["30002601","magic300526_statuslast","NULL","2"],"300526":["30052601","magic300526_statuslast","NULL","2"]}
const CONTROL_KINDS={"300027":"stone","300028":"confusion","300075":"confusion","300076":"stone","300026":"sleep","300526":"sleep"}
const NEW_CONTROL=["300026","300075","300076"]
const CONDITIONAL={"400306":"sleep","400304":"stone"}
const DOT_STATUS={"300072":["30007201","eud_skill_sy_2","NULL","3"],"300042":["30004201","buff_542","NULL","3"]}
const PERIODIC={"200024":["20002401","buff_624","magic_200024","2"],"200083":["20008301","buff_624","magic_200024","2"],"400001":["40000101","buff_542","beat_300","3"]}
# Each ordinary grade has its own native record. Even where its original
# references are identical, a missing/changed grade cannot borrow I's row.
const RECOVERY_GRADED=["200020","200024","200007","200032","200083"]
const GRADED_STATUS={"600004":["demon_continue2","NULL"],"400041":["NULL","NULL"],"200000":["magic600_2","NULL"],"200001":["magic601_2","NULL"],"300000":["magic500_2","NULL"],"300001":["magic501_2","NULL"],"200007":["buff_607","NULL"],"200024":["buff_624","magic_200024"],"200083":["buff_624","magic_200024"],"200009":["magic609_2","NULL"],"200010":["magic610_2","NULL"],"200011":["magic611_2","NULL"],"300009":["magic509_2","NULL"],"300010":["magic510_2","NULL"],"300011":["magic511_2","NULL"],"300043":["magic_300043_sta","NULL"],"300067":["buff507","NULL"],"300101":["buff507","NULL"],"300102":["buff507","NULL"],"300103":["buff507","NULL"],"200113":["NULL","NULL"],"200114":["NULL","NULL"],"300042":["buff_542","NULL"],"300072":["eud_skill_sy_2","NULL"],"300026":["magic300526_statuslast","NULL"],"300526":["magic300526_statuslast","NULL"],"300027":["magic_300027_sta","NULL"],"300028":["magic_300028_sta","NULL"],"300075":["magic_300028_sta","NULL"],"300076":["NULL","NULL"],"300005":["magic505_2","NULL"],"300012":["magic512_2","NULL"],"400020":["magic400020_statuslast","NULL"],"500006":["magic_406_ground","NULL"],"400001":["buff_542","beat_300"]}
const CONTROL_GRADE_TURNS=[2,2,2,3,3,3,4,4,4,4,4,4]
const SINGLE_CONTROL_TURNS=[3,3,3,4,4,4,5,5,5,5,5,5]
const GRADE_TURNS=[2,2,2,3,3,4,4,5,5,5,5,5]
const ARROW_TURNS=[2,2,2,2,2,2,3,3,3,3,3,3]
const Native=preload("res://fx/native_pet_presentation.gd")
static func state_rank(u:Dictionary,id:String)->int:
	if not GRADED_STATUS.has(id):return 1
	if id in ["300005","400020"]:
		var p=u.get("huabing_proof" if id=="300005" else "tianlei_charge",{})
		return Native.rank(p) if p is Dictionary and p.has("rank") else 1
	if CONTROL_KINDS.has(id):
		var st=control_record(u,id)
		return Native.rank(st) if not st.is_empty() else 1
	var states=u.get("school_support_status",{})
	var st=states.get(id,{}) if states is Dictionary else {}
	return Native.rank(st) if st is Dictionary else -1

static func _status_spec(id:String,grade:int)->Array:
	if GRADED_STATUS.has(id):
		if grade<1 or grade>12:return []
		var raw=GRADED_STATUS[id]
		var turns=0 if id=="400020" else 4 if id==Demon.ID else CONTROL_GRADE_TURNS[grade-1] if id in ["300526","300027","300028"] else SINGLE_CONTROL_TURNS[grade-1] if id in ["300075","300076"] else 3 if id in ["400001","300072","400041"] or Compound.NAMES.has(id) or AllyCompound.NAMES.has(id) else (2 if grade<=7 else 3) if id=="300067" else (3 if grade<=3 else 4 if grade<=6 else 5) if id=="300042" else (ARROW_TURNS if id=="500006" else GRADE_TURNS)[grade-1]
		return [id+"%02d"%grade,raw[0],raw[1],str(turns)]
	if grade!=1:return []
	for table in [CONTROL,SLEEP_STATUS,PERIODIC,DOT_STATUS,CAP_STATUS]:
		if table.has(id):return table[id]
	return []

static func hot_tick_ref(source:String)->Dictionary:return periodic_tick_ref(source,"200024")
static func periodic_tick_ref(source:String,id:String,grade:int=1)->Dictionary:
	var spec=_status_spec(id,grade)
	if spec.is_empty() or spec[2]=="NULL":return {}
	return _status_ref(source,spec,false)

static func control_status_ref(source:String,id:String,grade:int=1)->Dictionary:
	var spec=_status_spec(id,grade)
	return _status_ref(source,spec,true) if not spec.is_empty() and spec[1]!="NULL" else {}

static func verified_null_status(source:String,id:String)->bool:
	var spec=_status_spec(id,1)
	return not spec.is_empty() and spec[1]=="NULL" and not _match_status_rows(source,{"only":spec}).is_empty()

# One bounded read for all ordinary graded state recipes, independent of
# which skills are currently learnable. Never repeatedly scan on ticks.
static func graded_status_refs(source:String)->Dictionary:
	var specs={}
	for id in GRADED_STATUS:
		for grade in range(1,13):specs[id+":"+str(grade)]=_status_spec(id,grade)
	var verified=_match_status_rows(source,specs);var out={}
	for key in verified:
		var spec=verified[key]
		out[key]={}
		if spec[1]!="NULL":out[key].state={"name":spec[1],"field":"strStatusEffect","anchor":"ground" if str(key).begins_with("500006:") else "target"}
		else:out[key].null_state=true
		if spec[2]!="NULL":out[key].event={"name":spec[2],"field":"strEventEffect","anchor":"target"}
	return out

static func _status_ref(source:String,spec:Array,lasting:bool)->Dictionary:
	var verified=_match_status_rows(source,{"only":spec})
	if not verified.has("only"):return {}
	return {"name":spec[1] if lasting else spec[2],"field":"strStatusEffect" if lasting else "strEventEffect","anchor":"target"}

static func _match_status_rows(source:String,specs:Dictionary)->Dictionary:
	var db=preload("res://runtime/content_db.gd").new();db.root_path=source
	var path=db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if f==null or f.get_length()>8388608:return {}
	var head=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var cols={}
	for key in ["dwSkillID","strStatusEffect","strEventEffect","dwTurnAmount"]:
		if head.count(key)!=1:return {}
		cols[key]=head.find(key)
	var reverse={}
	for key in specs:reverse[specs[key][0]]=key
	var result={};var seen={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return {}
		var raw_id=line.get_slice("\t",cols.dwSkillID)
		if not reverse.has(raw_id):continue
		var key=reverse[raw_id]
		if seen.has(key):result.erase(key);continue
		seen[key]=true;var spec=specs[key];var row=line.split("\t",true)
		if row.size()!=head.size():continue
		if row[cols.strStatusEffect].to_lower()!=str(spec[1]).to_lower() or row[cols.strEventEffect].to_lower()!=str(spec[2]).to_lower() or row[cols.dwTurnAmount]!=spec[3]:continue
		result[key]=spec
	return result

# Exact direct group links only. The original nine-column flight records
# are not yet interpreted as movement/time; no custom trajectory is implied.
# Independent original array source phases. The table alone does not
# recover the original battlefield placement or life-cycle timing.
static func direct_array_refs(source:String)->Dictionary:
	var db=preload("res://runtime/content_db.gd").new();db.root_path=source
	var path=db._safe_file(["ini","BattleArray.ini"])
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if not f or f.get_length()>2097152:return {}
	var key_re=RegEx.new();key_re.compile("^[0-9]{8}$")
	var name_re=RegEx.new();name_re.compile("^[A-Za-z0-9_-]{1,96}$")
	var rows={};var seen={};var current=""
	while f.get_position()<f.get_length():
		var line=f.get_line().trim_prefix("\uFEFF").strip_edges()
		if line.length()>32768:return {}
		if line.is_empty() or line.begins_with(";") or line.begins_with("#"):continue
		if line.begins_with("[") and line.ends_with("]"):
			current="";var key=line.substr(1,line.length()-2)
			if not key_re.search(key) or int(key.right(2))<=0:continue
			if seen.has(key):rows.erase(key);continue
			seen[key]=true;rows[key]=[];current=key
		elif not current.is_empty():rows[current].append(line)
	var out={}
	for key in rows:
		var seq:Array=rows[key]
		if seq.size()!=3:continue
		var refs={}
		for line in seq:
			var a=line.split("=",true)
			if a.size()!=2 or a[0] not in ["Effect1","Effect2","Effect3"] or refs.has(a[0]) or not name_re.search(a[1]):refs.clear();break
			refs[a[0]]=a[1].to_lower()
		if refs.size()==3:out[str(key).left(6)+":"+str(int(str(key).right(2)))]=[refs.Effect1,refs.Effect2,refs.Effect3]
	return out

static func direct_flight_refs(source:String)->Dictionary:
	var db=preload("res://runtime/content_db.gd").new();db.root_path=source
	var path=db._safe_file(["ini","flyeffect.ini"])
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if not f or f.get_length()>2097152:return {}
	var sections={};var seen={};var current=""
	var key_rx=RegEx.new();key_rx.compile("^[1-9][0-9]{0,2}$")
	while f.get_position()<f.get_length():
		var line=f.get_line().trim_prefix("\uFEFF").strip_edges()
		if line.length()>32768:return {}
		if line.is_empty() or line.begins_with(";") or line.begins_with("#"):continue
		if line.begins_with("[") and line.ends_with("]"):
			current="";var key=line.substr(1,line.length()-2)
			if not key_rx.search(key):continue
			if seen.has(key):sections.erase(key);continue
			seen[key]=true;sections[key]=[];current=key
		elif not current.is_empty():sections[current].append(line)
	var out={};var names_=RegEx.new();names_.compile("^[A-Za-z0-9_-]{1,96}$")
	var number=RegEx.new();number.compile("^-?[0-9]{1,8}$")
	var count_rx=RegEx.new();count_rx.compile("^Amount=[1-9][0-9]{0,2}$")
	var words=RegEx.new();words.compile("\\S+")
	for key in sections:
		var row:Array=sections[key]
		if row.is_empty() or not count_rx.search(str(row[0])) or int(str(row[0]).trim_prefix("Amount="))!=row.size()-1 or row.size()>129:continue
		var names:Array=[];var valid=true
		for line in row.slice(1):
			var tokens=words.search_all(str(line)).map(func(m):return m.get_string())
			if tokens.size()!=9 or not names_.search(tokens[0]) or tokens[6]!="Abdication" or not [1,2,3,4,5,7,8].all(func(j):return number.search(tokens[j])!=null):valid=false;break
			var name_=str(tokens[0]).to_lower()
			if not name_ in names:names.append(name_)
		if valid and not names.is_empty():out[key]=names
	return out

static func control_type(id:String)->String:return str(CONTROL_KINDS.get(id,""))
static func control_label(id:String)->String:return str({"sleep":"睡眠","stone":"石化","confusion":"混乱"}.get(control_type(id),""))
static func control_active_id(e:Dictionary)->String:
	var id=str(e.get("skill",""));var active=str(e.get("active_skill",id))
	return active if not control_type(id).is_empty() and control_type(active)==control_type(id) else ""
static func strict_control_cast(c:Dictionary)->bool:
	return CONTROL_KINDS.has(str(c.get("skill",""))) and (Native.rank(c)>1 or c.has("source_body") or c.has("control_targets"))

static func control_record(u:Dictionary,id:String)->Dictionary:
	if SLEEP_STATUS.has(id):
		if u.get("shura_sleep_id","300526")!=id:return {}
		var p=u.get("shura_sleep_proof",{})
		return p if p is Dictionary else {}
	var states=u.get("school_control_status",{})
	var st=states.get(id,{}) if states is Dictionary else {}
	return st if st is Dictionary else {}

static func control_state_bound(u:Dictionary,id:String,r:Dictionary)->bool:
	if not r.has("rank"):return true # older I state without provenance remains legacy
	if Native.rank(r)<1 or Native.rank(r)>12 or r.get("active_skill")!=id or str(r.get("source_id","")).is_empty() or str(r.get("source_body","")).is_empty() or r.get("source_appearance")!=r.get("source_body") or str(r.get("target_body","")).is_empty() or r.get("target_body")!=u.get("source_appearance") or r.get("target_seat")!=u.get("id"):return false
	return r.get("status_group")==GRADED_STATUS[id][0] and r.get("tick_group")=="NULL"

static func control_result(e:Dictionary)->bool:
	var id=str(e.get("skill",""));var active=control_active_id(e)
	if not CONTROL_KINDS.has(id) or e.get("kind")!=CONTROL_KINDS[id] or int(e.get("amount",0))<=0 or (id in NEW_CONTROL and not e.has("active_skill")) or active.is_empty():return false
	if not e.has("attempt_rank"):return Native.rank(e)==1
	return e.has("rank") and Native.rank(e)>=1 and Native.rank(e)<=12 and str(e.get("source_id","")).is_empty()==false and str(e.get("source_body","")).is_empty()==false and e.get("source_appearance")==e.get("source_body") and not str(e.get("target_body","")).is_empty() and e.get("source_status_group")==GRADED_STATUS[active][0] and e.get("source_event_group")=="NULL"

static func control_cast_bound(c:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	var who=str(c.get("actor",""));var id=str(c.get("skill",""))
	if not c.has("rank") or Native.rank(c)<1 or Native.rank(c)>12 or not c.has("source_route") or not c.get("control_targets") is Array or c.get("source_id")!=who or str(c.get("source_body","")).is_empty() or c.get("source_body")!=c.get("source_appearance") or str(c.get("target_body","")).is_empty():return false
	var picks=c.control_targets;var cap=1 if id in NEW_CONTROL else [2,2,3,3,3,4,4,4,5,5,5,5][Native.rank(c)-1]
	if picks.is_empty() or picks.size()!=int(c.get("target_count",0)) or picks.size()>cap or picks[0]!=c.get("target") or picks.any(func(v):return not v is String or picks.count(v)!=1):return false
	if not looks.is_empty() and (looks.get(who)!=c.source_body or looks.get(c.target)!=c.target_body):return false
	for dst in picks:
		if not snap.is_empty() and not snap.get("units",[]).any(func(u):return u.get("id")==dst and u.get("side")=="enemy" and int(u.get("hp",0))>0 and (looks.is_empty() or looks.get(dst)==u.get("source_appearance"))):return false
	return true

static func control_bound_result(c:Dictionary,e:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	var id=str(c.get("skill",""));var active=control_active_id(e)
	if not control_result(e) or int(e.get("attempt_rank",0))!=Native.rank(c) or e.get("target") not in c.control_targets or e.get("actor")!=c.get("actor"):return false
	if not looks.is_empty() and looks.get(e.target)!=e.target_body:return false
	if e.get("refreshed",false):return active==id and Native.rank(e)==Native.rank(c) and e.get("source_id")==c.get("source_id") and e.get("source_body")==c.get("source_body")
	# A retained state can have a different same-kind ID, source and grade.
	# It remains visible as its previous state but does not start new hit FX.
	for u in snap.get("units",[]):
		if u.get("id")!=e.target:continue
		var r=control_record(u,active)
		if r.is_empty() or not r.has("rank") or not control_state_bound(u,active,r):return false
		return Native.rank(r)==Native.rank(e) and ["source_id","source_body","source_appearance","source_pet_key","source_pet_uid","target_body"].all(func(k):return r.get(k)==e.get(k))
	return false

static func control_states(u:Dictionary)->Dictionary:
	var out={};var states=u.get("school_control_status",{})
	if int(u.get("hp",0))<=0:return out
	if states is Dictionary:
		for id in CONTROL:
			var st=states.get(id,{})
			if st is Dictionary and int(st.get("turns",0))>0 and control_state_bound(u,id,st):out[id]=int(st.turns)
	var sleepy=int(u.get("shura_sleep",0));var actual_sleep=str(u.get("shura_sleep_id","300526"))
	if sleepy>0 and SLEEP_STATUS.has(actual_sleep) and control_state_bound(u,actual_sleep,control_record(u,actual_sleep)):out[actual_sleep]=sleepy
	return out

static func conditional_result(id:String,e:Dictionary)->bool:
	if not CONDITIONAL.has(id) or e.get("kind")!="damage" or int(e.get("amount",-1))<0 or e.get("condition")!=CONDITIONAL[id] or typeof(e.get("condition_met"))!=TYPE_BOOL:return false
	return _finite_num(e.get("bonus_pct")) and _finite_num(e.get("effective_damage_pct")) and float(e.bonus_pct)>=0. and float(e.effective_damage_pct)>0. and (bool(e.condition_met)==(float(e.bonus_pct)>0.))

# Real ranked receipts bind the actual participants before presentation. The
# conditional amount remains owned by game logic; no visual guessing of sleep/stone.
static func conditional_exact(c:Dictionary)->bool:
	return CONDITIONAL.has(str(c.get("skill",""))) and (Native.rank(c)>1 or c.has("source_body"))

static func conditional_cast_bound(c:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	var who=str(c.get("actor",""));var dst=str(c.get("target",""))
	if who.is_empty() or dst.is_empty() or not c.has("rank") or not c.has("source_route") or Native.rank(c)<1 or Native.rank(c)>12 or c.get("source_id")!=who or int(c.get("target_count",0))!=1:return false
	if str(c.get("source_body","")).is_empty() or c.get("source_appearance")!=c.get("source_body") or str(c.get("target_body","")).is_empty():return false
	if not looks.is_empty() and (looks.get(who)!=c.source_body or looks.get(dst)!=c.target_body):return false
	if not snap.is_empty() and not snap.get("units",[]).any(func(u):return u.get("id")==dst and u.get("side")=="enemy" and u.get("source_appearance")==c.target_body and int(u.get("hp",0))>0):return false
	return true

static func conditional_bound_result(c:Dictionary,e:Dictionary)->bool:
	if e.get("target")!=c.get("target") or e.get("actor")!=c.get("actor") or e.get("source_id")!=c.get("source_id") or e.get("source_body")!=c.get("source_body") or e.get("source_appearance")!=c.get("source_body") or e.get("target_body")!=c.get("target_body") or not e.has("rank") or Native.rank(e)!=Native.rank(c):return false
	if e.get("kind")=="defeat":return true
	if not conditional_result(str(c.get("skill","")),e) or not _finite_num(e.get("base_pct")) or float(e.base_pct)<=0.:return false
	for k in ["condition","condition_met","base_pct","bonus_pct","effective_damage_pct"]:
		if c.get(k)!=e.get(k):return false
	var base=float(e.base_pct);var bonus=float(e.bonus_pct);var actual=float(e.effective_damage_pct)
	# Both explicitly tunable mechanics are legal. The source receipt must
	# agree with the pre-hit cast; the audiovisual layer cannot choose a mode.
	return is_equal_approx(base+bonus,actual) or is_equal_approx(base*(1.+bonus*.01),actual)

static func conditional_label(e:Dictionary)->String:
	var id=str(e.get("skill",""))
	if not conditional_result(id,e):return ""
	var before="−%d"%int(e.amount)
	if bool(e.condition_met):before+=" · %s增伤%s%%"%["睡眠" if e.condition=="sleep" else "石化",str(int(e.bonus_pct)) if float(e.bonus_pct)==floor(float(e.bonus_pct)) else String.num(float(e.bonus_pct),2)]
	return before

# The same verified native persistent layer lifecycle can serve both
# independently recorded periodical support/injury and control.
static func strict_shura_cast(id:String,c:Dictionary)->bool:
	return (id==GRADED_CURSE or id in GRADED_POISONS) and (Native.rank(c)>1 or c.has("source_body") or c.has("curse_targets") or c.has("poison_targets"))

static func shura_state_bound(id:String,u:Dictionary,r:Dictionary)->bool:
	if not r.has("rank"):return true # historical rank-I fixture; high ranks never arrive without proof
	if Native.rank(r)<1 or Native.rank(r)>12 or str(r.get("source_id","")).is_empty() or str(r.get("source_body","")).is_empty() or r.get("source_appearance")!=r.get("source_body") or str(r.get("target_body","")).is_empty() or r.get("target_body")!=u.get("source_appearance") or r.get("target_seat")!=u.get("id"):return false
	return r.get("status_group")==GRADED_STATUS[id][0] and r.get("tick_group")=="NULL"

static func shura_curse_result(e:Dictionary)->bool:
	if e.get("skill")!=GRADED_CURSE or not support_result(GRADED_CURSE,e):return false
	if not e.has("rank"):return true # old I result only
	return Native.rank(e)>=1 and Native.rank(e)<=12 and e.get("source_id")==e.get("actor") and str(e.get("source_body",""))!="" and e.get("source_appearance")==e.get("source_body") and str(e.get("target_body",""))!="" and e.get("source_status_group")=="buff507" and e.get("source_event_group")=="NULL"

# This curse sits on a real enemy. Only the simulator's already-proven
# attacker classification affects later damage; presentation never adds a hit.
static func ghost_curse_result(e:Dictionary)->bool:
	return e.get("skill")=="300012" and e.get("kind")=="debuff" and e.get("stat")=="ghost_incoming_damage" and e.get("scope")=="reviewed_owned_ghost_direct" and e.has("rank") and Native.rank(e)>=1 and Native.rank(e)<=12 and int(e.get("percent",0))>0 and int(e.get("amount",0))>0 and str(e.get("source_id",""))!="" and str(e.get("source_body",""))!="" and e.get("source_appearance")==e.get("source_body") and str(e.get("target_body",""))!="" and e.get("source_status_group")=="magic512_2" and e.get("source_event_group")=="NULL"

static func ghost_cast_bound(c:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	if c.get("skill")!="300012" or not c.has("rank") or Native.rank(c)<1 or Native.rank(c)>12 or not c.has("source_route") or not c.get("ghost_curse_targets") is Array or c.get("source_id")!=c.get("actor") or str(c.get("source_body","")).is_empty() or c.get("source_appearance")!=c.get("source_body") or str(c.get("target_body","")).is_empty():return false
	var picks=c.ghost_curse_targets;var cap=[2,2,2,3,3,4,4,5,5,5,5,5][Native.rank(c)-1]
	if picks.is_empty() or picks.size()!=int(c.get("target_count",0)) or picks.size()>cap or picks[0]!=c.get("target") or picks.any(func(v):return not v is String or picks.count(v)!=1):return false
	if not looks.is_empty() and (looks.get(c.actor)!=c.source_body or looks.get(c.target)!=c.target_body):return false
	for dst in picks:
		if not snap.is_empty() and not snap.get("units",[]).any(func(u):return u.get("id")==dst and u.get("side")=="enemy" and int(u.get("hp",0))>0 and (looks.is_empty() or looks.get(dst)==u.get("source_appearance"))):return false
	return true

static func ghost_bound_result(c:Dictionary,e:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	if not ghost_curse_result(e) or int(e.get("attempt_rank",0))!=Native.rank(c) or e.get("target") not in c.ghost_curse_targets or e.get("actor")!=c.get("actor"):return false
	if not looks.is_empty() and e.target_body!=looks.get(e.target):return false
	if e.get("refreshed",false):return Native.rank(e)==Native.rank(c) and e.get("source_id")==c.get("source_id") and e.get("source_body")==c.get("source_body")
	for u in snap.get("units",[]):
		if u.get("id")!=e.target:continue
		var values=u.get("school_support_status",{})
		var r=values.get("300012",{}) if values is Dictionary else {}
		if not r is Dictionary or not r.has("rank") or int(r.get("turns",0))<=0 or r.get("scope")!="reviewed_owned_ghost_direct" or not shura_state_bound("300012",u,r):return false
		return Native.rank(r)==Native.rank(e) and ["source_id","source_body","source_appearance","source_pet_key","source_pet_uid","target_body"].all(func(k):return r.get(k)==e.get(k))
	return false

static func strict_disarm_cast(c:Dictionary)->bool:
	return c.get("skill")=="300005" and (Native.rank(c)>1 or c.has("source_body") or c.has("disarm_targets"))

static func disarm_cast_bound(c:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	if not c.has("rank") or Native.rank(c)<1 or Native.rank(c)>12 or not c.has("source_route") or not c.get("disarm_targets") is Array or c.get("source_id")!=c.get("actor") or str(c.get("source_body","")).is_empty() or c.get("source_appearance")!=c.get("source_body") or str(c.get("target_body","")).is_empty():return false
	var picks=c.disarm_targets;var cap=[2,2,2,3,3,4,4,5,5,5,5,5][Native.rank(c)-1]
	if picks.is_empty() or picks.size()!=int(c.get("target_count",0)) or picks.size()>cap or picks[0]!=c.get("target") or picks.any(func(v):return not v is String or picks.count(v)!=1):return false
	if not looks.is_empty() and (looks.get(c.actor)!=c.source_body or looks.get(c.target)!=c.target_body):return false
	for dst in picks:
		if not snap.is_empty() and not snap.get("units",[]).any(func(u):return u.get("id")==dst and u.get("side")=="enemy" and int(u.get("hp",0))>0 and (looks.is_empty() or looks.get(dst)==u.get("source_appearance"))):return false
	return true

static func disarm_result(e:Dictionary)->bool:
	if e.get("kind")!="debuff" or e.get("skill")!="300005" or e.get("stat")!="outgoing_damage" or int(e.get("amount",0))<=0 or int(e.get("percent",0))<=0:return false
	if not e.has("attempt_rank"):return Native.rank(e)==1
	return e.has("rank") and Native.rank(e)>=1 and Native.rank(e)<=12 and str(e.get("source_id",""))!="" and str(e.get("source_body",""))!="" and e.get("source_appearance")==e.get("source_body") and str(e.get("target_body",""))!="" and e.get("source_status_group")=="magic505_2" and e.get("source_event_group")=="NULL"

static func disarm_bound_result(c:Dictionary,e:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	if not disarm_result(e) or int(e.get("attempt_rank",0))!=Native.rank(c) or e.get("target") not in c.disarm_targets or e.get("actor")!=c.get("actor"):return false
	if not looks.is_empty() and e.target_body!=looks.get(e.target):return false
	if e.get("refreshed",false):return Native.rank(e)==Native.rank(c) and e.get("source_id")==c.get("source_id") and e.get("source_body")==c.get("source_body")
	for u in snap.get("units",[]):
		if u.get("id")!=e.target or int(u.get("huabing",0))<=0:continue
		var r=u.get("huabing_proof",{})
		if not r is Dictionary or not r.has("rank") or not shura_state_bound("300005",u,r):return false
		return Native.rank(r)==Native.rank(e) and ["source_id","source_body","source_appearance","source_pet_key","source_pet_uid","target_body"].all(func(k):return r.get(k)==e.get(k))
	return false

static func strict_charge_cast(c:Dictionary)->bool:
	return c.get("skill")=="400020" and (Native.rank(c)>1 or c.has("source_body"))

static func charge_state_bound(u:Dictionary)->bool:
	var r=u.get("tianlei_charge",{})
	return r is Dictionary and r.has("rank") and int(r.get("ready",0))>0 and r.get("source_id")==u.get("id") and r.get("source_body")==u.get("source_appearance") and shura_state_bound("400020",u,r)

static func charge_cast_bound(c:Dictionary,looks:Dictionary,snap:Dictionary)->bool:
	if not c.has("rank") or Native.rank(c)<1 or Native.rank(c)>12 or c.get("source_id")!=c.get("actor") or str(c.get("source_body","")).is_empty() or c.get("source_appearance")!=c.get("source_body") or str(c.get("target_body","")).is_empty():return false
	if not looks.is_empty() and (looks.get(c.actor)!=c.source_body or looks.get(c.target)!=c.target_body):return false
	if c.get("phase")=="charge":return c.has("source_route") and c.get("target")==c.get("actor") and c.get("target_body")==c.get("source_body")
	if c.get("phase")!="release" or c.get("target")==c.get("actor") or int(c.get("charge_rank",0))!=Native.rank(c):return false
	if not snap.get("units",[]).any(func(u):return u.get("id")==c.target and u.get("side")=="enemy" and int(u.get("hp",0))>0 and u.get("source_appearance")==c.target_body):return false
	return snap.get("units",[]).any(func(u):return u.get("id")==c.actor and charge_state_bound(u) and Native.rank(u.tianlei_charge)==Native.rank(c) and int(u.tianlei_charge.ready)==int(snap.get("round",u.tianlei_charge.ready)))

static func charge_result(e:Dictionary)->bool:
	return e.get("kind")=="charge" and e.get("phase")=="charge" and e.get("skill")=="400020" and e.get("target")==e.get("actor") and e.has("rank") and Native.rank(e)>=1 and Native.rank(e)<=12 and e.get("source_id")==e.get("actor") and str(e.get("source_body",""))!="" and e.get("source_appearance")==e.get("source_body") and e.get("target_body")==e.get("source_body") and int(e.get("amount",0))>0 and int(e.get("percent",0))>0 and e.get("source_status_group")=="magic400020_statuslast" and e.get("source_event_group")=="NULL"

static func lasting_states(u:Dictionary)->Dictionary:
	var out=control_states(u)
	out.merge(Compound.states(u))
	out.merge(AllyCompound.states(u))
	if int(u.get("hp",0))>0:
		var disarm=u.get("huabing_proof",{})
		if int(u.get("huabing",0))>0 and int(u.get("huabing_pct",0))>0 and disarm is Dictionary and disarm.has("rank") and shura_state_bound("300005",u,disarm):out["300005"]=int(u.huabing)
		if charge_state_bound(u):out["400020"]=1
	var values=u.get("school_support_status",{})
	if int(u.get("hp",0))<=0 or not values is Dictionary:return out
	var demon=Demon.state(u)
	if not demon.is_empty():out[Demon.ID]=int(demon.turns)
	var tiger=TigerRainbow.state(u)
	if not tiger.is_empty():out[TigerRainbow.TIGER]=int(tiger.turns)
	var ghost=values.get("300012",{})
	if ghost is Dictionary and ghost.has("rank") and int(ghost.get("turns",0))>0 and int(ghost.get("percent",0))>0 and ghost.get("scope")=="reviewed_owned_ghost_direct" and shura_state_bound("300012",u,ghost):out["300012"]=int(ghost.turns)
	for id in PERIODIC.keys()+DOT_STATUS.keys()+ADVANCED_DOT+["200007",GRADED_CURSE]:
		var r=values.get(id,{})
		if r is Dictionary and int(r.get("turns",0))>0 and int(r.get("percent",0))>0 and (id not in GRADED_WOUNDS or ((id=="400001" or id in GRADED_POISONS) and not r.has("rank")) or (r.has("rank") and Native.rank(r)>=1 and Native.rank(r)<=12 and r.get("status_group")==GRADED_STATUS[id][0] and r.get("tick_group")==GRADED_STATUS[id][1] and not str(r.get("source_body","")).is_empty())):
			if (id==GRADED_CURSE or id in GRADED_POISONS) and not shura_state_bound(id,u,r):continue
			out[id]=int(r.turns)
	for id in CAP_STATUS:
		var r=values.get(id,{})
		if not r is Dictionary or not _capacity_value_ok(id,r):continue
		if r.has("rank"):
			if Native.rank(r)<1 or Native.rank(r)>12 or str(r.get("source_body","")).is_empty() or str(r.get("target_body","")).is_empty() or r.get("target_body")!=u.get("source_appearance") or (r.has("target_seat") and r.target_seat!=u.get("id")):continue
		out[id]=int(r.turns)
	for id in ATTR_SIGN:
		var r=values.get(id,{})
		if r is Dictionary and _attr_state_ok(id,r):
			if Native.rank(r)>1 and (str(r.get("source_body","")).is_empty() or str(r.get("target_body","")).is_empty() or r.target_body!=u.get("source_appearance") or r.get("target_seat")!=u.get("id")):continue
			out[id]=int(r.turns)
	return out

static func lasting_result(e:Dictionary)->bool:
	var id=str(e.get("skill",""))
	if id==GRADED_CURSE:return shura_curse_result(e) and bool(e.get("refreshed",true))
	if id in GRADED_POISONS:return dot_status(e) and bool(e.get("refreshed",true))
	if id=="300012":return ghost_curse_result(e) and bool(e.get("refreshed",false))
	if id=="300005":return e.has("attempt_rank") and disarm_result(e) and bool(e.get("refreshed",false))
	if id=="400020":return charge_result(e)
	if CONTROL_KINDS.has(id) and e.has("attempt_rank"):return control_result(e) and bool(e.get("refreshed",false))
	return control_result(e) or dot_status(e) or ((str(e.get("skill","")) in ["200024","200083","200007"] or CAP_STATUS.has(str(e.get("skill",""))) or ATTR_SIGN.has(str(e.get("skill","")))) and support_result(str(e.skill),e))

# A real forced action is accompanied by the simulator's actual attack
# result, not another cast. The explicit marker may not borrow a second
# actor's subsequent attack to fabricate a hit.
static func confusion_forced(events:Array,i:int)->bool:
	var e=events[i]
	if e.get("kind")!="confusion_attack" or control_type(str(e.get("skill","")))!="confusion":return false
	for j in range(i+1,events.size()):
		var r=events[j]
		if r.get("kind") in ["cast","confusion_attack"]:return false
		if r.get("actor")==e.get("actor") and r.get("target")==e.get("target"):
			if r.get("skill")=="attack" and r.get("kind")=="damage" and r.get("phase")=="confusion" and int(r.get("amount",-1))>=0:return true
			if r.get("kind")=="evade" and r.get("incoming_skill")=="attack" and int(r.get("amount",-1))==0:return true
	return false

static func hot_tick(e:Dictionary)->bool:
	return e.get("kind")=="heal" and str(e.get("skill","")) in ["200024","200083"] and e.get("phase")=="tick" and int(e.get("amount",-1))>=0

# The new graded DOTs retain the applied actor/rank, not the current
# learnable grade or a replacement in that seat. NULL event is original:
# only a true HP receipt is drawn for the two NULL event groups. Original tiger periodic beat_300 is independent of its initial ranked beat_301; never recast.
static func advanced_dot_source(e:Dictionary)->bool:
	var id=str(e.get("skill",""));var grade=Native.rank(e)
	return id in GRADED_WOUNDS and e.has("rank") and grade>=1 and grade<=12 and e.get("source_id")==e.get("actor") and not str(e.get("source_body","")).is_empty() and e.get("source_appearance")==e.get("source_body") and not str(e.get("target_body","")).is_empty() and e.get("source_status_group")==GRADED_STATUS[id][0] and e.get("source_event_group")==GRADED_STATUS[id][1]
static func same_applied_dot(e:Dictionary,r:Dictionary,prior_event:bool=false)->bool:
	if r.is_empty() or not advanced_dot_source(e):return false
	for k in ["rank","source_id","source_body","source_appearance","source_pet_key","source_pet_uid"]:
		if e.get(k)!=r.get(k):return false
	return (str(e.get("skill","")) not in GRADED_POISONS or (r.get("target_body")==e.get("target_body") and (r.get("target") if prior_event else r.get("target_seat"))==e.get("target"))) and (r.get("source_status_group") if prior_event else r.get("status_group"))==e.source_status_group and (r.get("source_event_group") if prior_event else r.get("tick_group"))==e.source_event_group and int(r.get("amount" if prior_event else "turns",0))>0
static func advanced_tick_receipt(snapshot:Dictionary,looks:Dictionary,events:Array,i:int)->bool:
	var e=events[i];var dst=str(e.get("target",""));var id=str(e.get("skill",""))
	if not dot_tick(e) or not advanced_dot_source(e) or looks.get(dst)!=e.target_body:return false
	# The latest successful application in this same action takes priority.
	for j in range(i-1,-1,-1):
		var row=events[j]
		if row.get("target")==dst and (row.get("kind")=="defeat" or (row.get("kind")=="cleanse" and id in row.get("removed",[]))):return false
		if row.get("skill")==id and row.get("target")==dst and dot_status(row):return same_applied_dot(e,row,true)
	for u in snapshot.get("units",[]):
		if u.get("id")==dst and u.get("source_appearance")==e.target_body:
			return same_applied_dot(e,u.get("school_support_status",{}).get(id,{}))
	return false
static func dot_tick(e:Dictionary)->bool:
	return e.get("kind")=="damage" and DOT_KINDS.has(str(e.get("skill",""))) and e.get("phase")=="tick" and int(e.get("amount",-1))>=0 and (str(e.get("skill")) not in GRADED_WOUNDS or ((str(e.get("skill"))=="400001" or str(e.get("skill")) in GRADED_POISONS) and not e.has("rank")) or advanced_dot_source(e))
static func dot_status(e:Dictionary)->bool:
	var id=str(e.get("skill",""))
	return DOT_KINDS.has(id) and e.get("kind")=="debuff" and e.get("stat")==DOT_KINDS[id] and int(e.get("damage_per_turn",-1))>=0 and int(e.get("amount",0))>0 and (id not in GRADED_WOUNDS or ((id=="400001" or id in GRADED_POISONS) and not e.has("rank")) or advanced_dot_source(e))
static func injury_tick(e:Dictionary)->bool:return str(e.get("skill",""))=="400001" and dot_tick(e)
static func injury_status(e:Dictionary)->bool:return str(e.get("skill",""))=="400001" and dot_status(e)
static func drain_result(e:Dictionary)->bool:
	return e.get("kind")=="heal" and str(e.get("skill",""))=="600003" and e.get("phase")=="drain" and e.get("target")==e.get("actor") and int(e.get("amount",-1))>=0

static func plan(events:Array,idx:int,actions:Dictionary,chest:Callable,foot:Callable,appearances:Dictionary={},snapshot:Dictionary={})->Dictionary:
	if idx<0 or idx>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var cast:Dictionary=events[idx];var id=str(cast.get("skill",""));var who=str(cast.get("actor",""))
	if not NAMES.has(id) or cast.get("kind")!="cast" or who=="":return {}
	if requires_exact_grade(id) and (Native.rank(cast)<1 or Native.rank(cast)>12):return {}
	if id in NEW_CONTROL and (not cast.has("rank") or not cast.has("source_route")):return {}
	var strict_control=strict_control_cast(cast)
	if strict_control and not control_cast_bound(cast,appearances,snapshot):return {}
	var strict_disarm=strict_disarm_cast(cast)
	if strict_disarm and not disarm_cast_bound(cast,appearances,snapshot):return {}
	var strict_ghost=id=="300012"
	if strict_ghost and not ghost_cast_bound(cast,appearances,snapshot):return {}
	var strict_charge=strict_charge_cast(cast)
	if strict_charge and not charge_cast_bound(cast,appearances,snapshot):return {}
	if CONDITIONAL.has(id) and (not cast.has("rank") or not cast.has("source_route") or (conditional_exact(cast) and not conditional_cast_bound(cast,appearances,snapshot))):return {}
	var result_actor=who;var limit=2 if id=="200640" or CAP_STATUS.has(id) or (ATTR_SIGN.has(id) and Native.rank(cast)==1) else (1 if id in ["300042","500006","400027","400001"] or id in NEW_CONTROL or CONDITIONAL.has(id) else 100)
	if id in ["400032","200640","400027","400001"] and (not cast.has("rank") or not cast.has("source_route")):return {}
	if strict_control:limit=cast.control_targets.size()
	if strict_disarm:limit=cast.disarm_targets.size()
	if strict_ghost:limit=cast.ghost_curse_targets.size()
	if id=="300054":
		var cap=2 if Native.rank(cast)<=3 else 3
		if Native.rank(cast)>1:
			if not cast.get("wind_targets") is Array or not cast.has("source_route") or not cast.has("source_body") or not cast.has("target_count"):return {}
			var picks=cast.wind_targets
			if picks.size()!=int(cast.target_count) or picks.size()<1 or picks.size()>cap or picks[0]!=cast.get("target") or picks.any(func(x):return picks.count(x)!=1):return {}
			if not appearances.is_empty() and cast.source_body!=appearances.get(who):return {}
		limit=int(cast.get("target_count",cap))
		if limit<1 or limit>cap:return {}
	if id=="200640":
		var max_targets=2 if Native.rank(cast)<=3 else 3
		if cast.has("target_count") and (int(cast.target_count)<1 or int(cast.target_count)>max_targets):return {}
		if Native.rank(cast)>1 and not cast.has("target_count"):return {}
		limit=int(cast.get("target_count",max_targets))
	if ATTR_SIGN.has(id):
		var max_attr=[2,2,2,3,3,4,4,5,5,5,5,5][Native.rank(cast)-1]
		if Native.rank(cast)>1:
			if not cast.get("attribute_targets") is Array or not cast.has("target_count") or not cast.has("source_body"):return {}
			var picks=cast.attribute_targets
			if picks.size()!=int(cast.target_count) or picks.is_empty() or picks.size()>max_attr or picks[0]!=cast.get("target") or picks.any(func(x):return picks.count(x)!=1):return {}
			if not appearances.is_empty() and cast.source_body!=appearances.get(who):return {}
		limit=int(cast.get("target_count",max_attr))
		if limit<1 or limit>max_attr:return {}
	if CAP_STATUS.has(id):
		limit=[2,2,2,3,3,4,4,5,5,5,5,5][Native.rank(cast)-1]
		if cast.has("source_body") and not appearances.is_empty() and cast.source_body!=appearances.get(who):return {}
	if id=="300043":limit=[2,2,2,3,3,4,4,5,5,5,5,5][Native.rank(cast)-1]
	if id in ADVANCED_DOT and (not cast.has("rank") or not cast.has("source_route")):return {}
	if STAR_SKILLS.has(id):
		if cast.get("main_pet_id")!="pet1" or who!="hero1":return {}
		limit=clampi(int(cast.get("target_count",0)),0,3 if id=="300072" else 5 if id=="400032" else 7)
		if id in PET_CONTRIBUTION:result_actor="pet1"
	var strict_shura=strict_shura_cast(id,cast)
	var picks_shura:Array=[]
	if strict_shura:
		var max_picks=[2,2,2,3,3,4,4,5,5,5,5,5][Native.rank(cast)-1] if id==GRADED_CURSE else 1 if id=="300042" else (3 if int(cast.get("main_pet_stars",-1))>=20 else 2)
		var key="curse_targets" if id==GRADED_CURSE else "poison_targets"
		if not cast.get(key) is Array or not cast.has("rank") or not cast.has("source_route") or cast.get("source_id")!=who or str(cast.get("source_body","")).is_empty() or cast.get("source_appearance")!=cast.get("source_body"):return {}
		picks_shura=cast[key]
		if picks_shura.is_empty() or picks_shura.size()!=int(cast.get("target_count",0)) or picks_shura.size()>max_picks or picks_shura[0]!=cast.get("target") or picks_shura.any(func(v):return not v is String or picks_shura.count(v)!=1):return {}
		if not appearances.is_empty() and cast.source_body!=appearances.get(who):return {}
		if id=="300072" and not star_owner(snapshot,appearances,cast):return {}
		for pick in picks_shura:
			if not snapshot.is_empty() and not snapshot.get("units",[]).any(func(v):return v.get("id")==pick and v.get("side")=="enemy" and int(v.get("hp",0))>0):return {}
		limit=picks_shura.size()
	# 400020's verified original row is self-target charge only, not release.
	if id=="400020" and (cast.get("phase","")!="charge" or cast.get("target","")!=who):return {}
	var beats:=clampi(int(actions.get("uHitCount",0)),0,32) if int(actions.get("bHasHit",0)) else 0
	var gap:=maxi(int(actions.get("uHitInterval",0)),0)*.001
	var t:=maxi(int(actions.get("uTimeDelayBeforeStart",0)),0)*.001
	var timeline:Array=[]
	for p in [["bHasIntone","uIntoneAction","uIntoneDelay"],["bHasAtk","uAtkAction","uAtkDelay"]]:
		if int(actions.get(p[0],0))==0:continue
		var n:=int(actions.get(p[1],0));if n>0:timeline.append({"at":t,"code":n})
		t+=maxi(int(actions.get(p[2],0)),0)*.001
	var last:=t+maxi(0,beats-1)*gap
	if int(actions.get("bHasBack",0)) and int(actions.get("uBackAction",0))>0:timeline.append({"at":last,"code":int(actions.uBackAction)})
	var got={};var dead={};var result={};var extra_status={};var retained={};var drain=-1
	for i in range(idx+1,events.size()):
		var e:Dictionary=events[i];if e.get("kind")=="cast":break
		if str(e.get("skill",""))!=id or str(e.get("actor",""))!=result_actor:continue
		if not strict_control and not strict_disarm and not strict_ghost and requires_exact_grade(id) and (e.has("rank") or (Native.rank(cast)>1 and not ((id in ADVANCED_DOT or id in ["400032","200640","400027","400001"]) and e.get("kind")=="defeat"))) and Native.rank(e)!=Native.rank(cast):continue
		var dst:=str(e.get("target",""));if dst=="":continue
		if strict_control:
			if not control_bound_result(cast,e,appearances,snapshot):continue
			if not e.get("refreshed",false):
				if not got.has(dst) and not retained.has(dst):retained[dst]=i
				continue
			if retained.has(dst):continue
		if strict_disarm:
			if not disarm_bound_result(cast,e,appearances,snapshot):continue
			if not e.get("refreshed",false):
				if not got.has(dst) and not retained.has(dst):retained[dst]=i
				continue
			if retained.has(dst):continue
		if strict_ghost:
			if not ghost_bound_result(cast,e,appearances,snapshot):continue
			if not e.get("refreshed",false):
				if not got.has(dst) and not retained.has(dst):retained[dst]=i
				continue
			if retained.has(dst):continue
		if strict_charge and (not charge_result(e) or Native.rank(e)!=Native.rank(cast) or e.get("source_body")!=cast.get("source_body") or e.get("target_body")!=cast.get("target_body")):continue
		if conditional_exact(cast) and (not conditional_bound_result(cast,e) or (e.get("kind")=="defeat" and not got.has(dst))):continue
		if strict_shura:
			var kind=str(e.get("kind",""))
			var body=cast.get("main_pet_appearance") if id=="300072" else cast.get("source_body")
			if dst not in picks_shura or not e.has("rank") or Native.rank(e)!=Native.rank(cast) or e.get("source_id")!=result_actor or e.get("source_body")!=body or e.get("source_appearance")!=body or str(e.get("target_body","")).is_empty():continue
			if not appearances.is_empty() and e.target_body!=appearances.get(dst):continue
			if id=="300072" and (e.get("source_pet_key")!=cast.get("main_pet_key") or e.get("source_pet_uid")!=cast.get("main_pet_uid")):continue
			if id==GRADED_CURSE:
				if kind!="debuff" or not shura_curse_result(e) or not e.get("refreshed",false) or int(e.get("attempt_rank",0))!=Native.rank(cast):continue
			elif kind in ["damage","defeat"]:
				if e.get("phase")!="initial" or (kind=="defeat" and not got.has(dst)):continue
			elif kind=="debuff":
				if not dot_status(e) or not e.get("refreshed",false) or int(e.get("attempt_rank",0))!=Native.rank(cast):continue
			else:continue
		if CAP_STATUS.has(id) and e.get("kind")==SUPPORT_KINDS[id] and (Native.rank(cast)>1 or e.has("source_body")):
			if not e.has("rank") or e.get("rank")!=cast.get("rank") or not appearances.is_empty() and (e.get("source_body")!=appearances.get(who) or e.get("target_body")!=appearances.get(dst)):continue
			var recipient_side="ally" if CAP_SIGN[id]>0 else "enemy"
			if not snapshot.is_empty() and not snapshot.get("units",[]).any(func(v):return v.get("id")==dst and v.get("side")==recipient_side and int(v.get("hp",0))>0):continue
		if id in ["400027","400001"]:
			if dst!=str(cast.get("target","")):continue
			if id=="400001" and e.get("kind")=="damage" and (e.has("phase") or Native.rank(cast)>1) and e.get("phase")!="initial":continue
			if (Native.rank(cast)>1 or e.has("source_body")) and e.get("kind")=="damage" and (not e.has("rank") or (not appearances.is_empty() and (e.get("source_body")!=appearances.get(who) or e.get("target_body")!=appearances.get(dst)))):continue
		if id=="500052" and Native.rank(cast)>1 and e.get("kind") in ["damage","defeat"]:
			if not e.has("rank") or e.get("source_id")!=result_actor or e.get("source_body")!=cast.get("main_pet_appearance") or e.get("source_pet_key")!=cast.get("main_pet_key") or e.get("source_pet_uid")!=cast.get("main_pet_uid"):continue
			if not appearances.is_empty() and e.get("target_body")!=appearances.get(dst):continue
		if id=="300054" and Native.rank(cast)>1:
			if dst not in cast.wind_targets or e.get("kind") not in ["damage","defeat"] or not e.has("rank") or e.get("source_id")!=who or e.get("source_body")!=cast.get("source_body"):continue
			if not appearances.is_empty() and e.get("target_body")!=appearances.get(dst):continue
			if not snapshot.is_empty() and not snapshot.get("units",[]).any(func(v):return v.get("id")==dst and v.get("side")=="enemy" and int(v.get("hp",0))>0):continue
		if id=="400032":
			if dst not in cast.get("row_targets",[]):continue
			if e.get("kind")=="damage":
				if not e.has("rank") or e.get("source_id")!=result_actor or e.get("source_body")!=cast.get("main_pet_appearance") or e.get("source_pet_key")!=cast.get("main_pet_key") or e.get("source_pet_uid")!=cast.get("main_pet_uid"):continue
				if not appearances.is_empty() and e.get("target_body")!=appearances.get(dst):continue
		if id=="200640" and e.get("kind")=="damage":
			if Native.rank(cast)>1 and (not e.has("rank") or (not appearances.is_empty() and (e.get("source_body")!=appearances.get(who) or e.get("target_body")!=appearances.get(dst)))):continue
			if not snapshot.is_empty() and not snapshot.get("units",[]).any(func(v):return v.get("id")==dst and v.get("side")=="enemy" and int(v.get("hp",0))>0 and not bool(v.get("airborne",false)) and not bool(v.get("flying",false))):continue
		if ATTR_SIGN.has(id) and Native.rank(cast)>1:
			if dst not in cast.attribute_targets or e.get("kind") not in ["buff","debuff"] or not e.get("refreshed",false) or int(e.get("attempt_rank",0))!=Native.rank(cast) or e.get("source_body")!=cast.get("source_body") or e.get("source_id")!=who:continue
			if not appearances.is_empty() and e.get("target_body")!=appearances.get(dst):continue
			var side="ally" if ATTR_SIGN[id]>0 else "enemy"
			if not snapshot.is_empty() and not snapshot.get("units",[]).any(func(v):return v.get("id")==dst and v.get("side")==side and int(v.get("hp",0))>0):continue
		if id in ADVANCED_DOT and e.get("kind") in ["damage","debuff"] and not appearances.is_empty() and (e.get("target_body")!=appearances.get(dst) or e.get("source_body")!=appearances.get(who)):continue
		if DOT_KINDS.has(id) and dot_tick(e):continue # later victim-turn tick is not a first impact
		if DOT_KINDS.has(id) and dot_status(e):extra_status[dst]=i;continue
		if id in ADVANCED_DOT and e.get("kind")=="damage" and (e.get("phase")!="initial" or not e.has("rank") or e.get("source_id")!=who or str(e.get("source_body","")).is_empty() or str(e.get("target_body","")).is_empty() or (id=="500006" and dst!=str(cast.get("target","")))):continue
		if id=="600003" and drain_result(e):
			if drain<0:drain=i
			continue
		if e.get("kind")=="defeat":
			if (id not in ADVANCED_DOT and id not in ["400032","200640","400027","400001"]) or (got.has(dst) and e.get("phase","")!="tick"):dead[dst]=true
		elif not got.has(dst) and got.size()<limit:
			if SUPPORT_KINDS.has(id):
				if not support_result(id,e):continue
			elif id=="300005":
				if not disarm_result(e):continue
			elif CONTROL.has(id) or SLEEP_STATUS.has(id):
				if not control_result(e) or (id in NEW_CONTROL and dst!=str(cast.get("target",""))):continue
			elif CONDITIONAL.has(id):
				if dst!=str(cast.get("target","")) or not conditional_result(id,e):continue
			elif id=="400020":
				if e.get("kind")!="charge" or dst!=who or int(e.get("amount",0))<=0:continue
			elif e.get("kind")!="damage" or int(e.get("amount",0))<=0:continue
			got[dst]=i
	for dst in got:
		result[got[dst]]=t if dead.has(dst) else last
		if extra_status.has(dst) and not dead.has(dst):result[extra_status[dst]]=last
	for dst in retained:result[retained[dst]]=t
	if id=="600003" and drain>=0 and (not got.is_empty() or (int(events[drain].get("amount",-1))==0 and int(events[drain].get("actual_initial_loss",-1))==0)):result[drain]=last
	var pulses:Array=[]
	for i in beats:
		var entries=[];var mid=Vector2.ZERO
		for dst in got:
			if i>0 and dead.has(dst):continue
			var aim=chest.call(dst)
			if not aim is Vector2:continue
			entries.append({"id":dst,"pos":aim});mid+=Vector2(foot.call(dst))
		pulses.append({"contacts":entries,"ground":mid/maxi(1,entries.size())})
	return {"motions":timeline,"pulses":pulses,"effect_time":result,"first_impact":t,"retained_indices":retained.values()}

static func release_effect_time(events:Array,idx:int,appearances:Dictionary={},snapshot:Dictionary={})->Dictionary:
	# No release route is recovered. Use local result-label timing ONLY, not the
	# source charge timing, sound, actor movement, or caster/target groups.
	if idx<0 or idx>=events.size():return {}
	var cast:Dictionary=events[idx]
	if cast.get("kind")!="cast" or str(cast.get("skill"))!="400020" or cast.get("phase")!="release" or cast.get("actor")==cast.get("target"):return {}
	var exact=strict_charge_cast(cast)
	if exact and not charge_cast_bound(cast,appearances,snapshot):return {}
	var result={}
	for i in range(idx+1,events.size()):
		var e:Dictionary=events[i]
		if e.get("kind")=="cast":break
		if e.get("kind")=="damage" and str(e.get("skill"))=="400020" and e.get("actor")==cast.get("actor") and e.get("target")==cast.get("target") and int(e.get("amount",0))>0:
			if exact and (e.get("phase")!="release" or not e.has("rank") or Native.rank(e)!=Native.rank(cast) or int(e.get("charge_rank",0))!=Native.rank(cast) or e.get("source_id")!=cast.get("source_id") or e.get("source_body")!=cast.get("source_body") or e.get("source_appearance")!=cast.get("source_body") or e.get("target_body")!=cast.get("target_body")):continue
			result[i]=.15
			break
	return result
