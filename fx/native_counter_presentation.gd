extends RefCounted
## Visual receipt validation only. Source ID 900003 has no recovered
## MagicType row; never infer an active spell or borrow a different body.
const StarMelee=preload("res://game/pet_star_melee.gd")
const ID="900003"
const PASSIVES={"400033":"金刚护体","400039":"佛光护体","400043":"战意屏障"}
const THRESHOLDS={"400039":200,"400043":150}
const GUARD_PCTS=[10,20,30,40,50,60,70,80,90,92,94,95]

static func unit(s:Dictionary,id:String)->Dictionary:
	for q in s.get("units",[]):
		if q.get("id")==id:return q
	return {}

static func integer(v,low:int,high:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floor(float(v)) and int(v)>=low and int(v)<=high

static func pair(s:Dictionary,looks:Dictionary,e:Dictionary)->bool:
	var a=str(e.get("actor",""));var b=str(e.get("target",""))
	var own=unit(s,a);var target=unit(s,b)
	if a==b or own.is_empty() or target.is_empty() or int(own.get("hp",0))<=0 or int(target.get("hp",0))<=0:return false
	if own.get("side")==target.get("side") or own.get("local_counter_melee")!=true or target.get("local_counter_melee")!=true:return false
	if looks.get(a,"")=="" or looks.get(b,"")=="" or e.get("source_body")!=looks[a] or e.get("target_body")!=looks[b]:return false
	return e.get("source_body")==own.get("source_appearance") and e.get("target_body")==target.get("source_appearance") and integer(e.get("round"),1,100000) and int(e.round)==int(s.get("round",-1)) and e.get("amount")==0

static func initiating_attack(events:Array,index:int,attacker:String,defender:String)->bool:
	var actual=0
	for j in range(index-1,-1,-1):
		var q=events[j];var k=str(q.get("kind",""))
		if k in ["counter_attack","counter_immune"]:return false
		if k=="cast":
			return q.get("skill")=="attack" and q.get("actor")==attacker and q.get("target")==defender and actual>0
		if q.get("actor")==attacker and q.get("target")==defender and q.get("skill")=="attack":
			if k=="defeat":return false
			if k=="damage" and integer(q.get("amount"),1,1000000000):actual+=int(q.amount)
	return false

static func result_index(s:Dictionary,looks:Dictionary,events:Array,index:int)->int:
	if index<0 or index>=events.size():return -1
	var e=events[index]
	if e.get("kind")!="counter_attack" or e.get("skill") not in [ID,StarMelee.C1,StarMelee.C2] or not pair(s,looks,e):return -1
	var root=str(e.skill);var special=root!=ID
	if special:
		var proof=StarMelee.counter(unit(s,str(e.actor)))
		if proof.is_empty() or root!=proof.counter_id or e.get("pet_star_counter")!=true or e.get("source_pet_uid")!=proof.source_uid or e.get("source_pet_key")!=proof.source_key or e.get("source_type")!=proof.source_type or e.get("stars")!=proof.stars or e.get("gate")!=proof.gate or e.get("chance_pct")!=proof.counter or not integer(e.get("proc_roll"),1,proof.counter) or e.get("original_event_group")!=proof.original_counter_event_group or e.get("local_damage_pct")!=proof.policy.counter_damage_pct or e.get("original_ordinary_motion")!=401 or not integer(e.get("requested_damage"),1,1000000000):return -1
	if not integer(e.get("local_damage_pct"),1,200) or not initiating_attack(events,index,str(e.target),str(e.actor)):return -1
	var found=-1
	for j in range(index+1,events.size()):
		var hit=events[j];var k=str(hit.get("kind",""))
		if k in ["cast","counter_attack","counter_immune"]:break
		if hit.get("actor")!=e.actor or hit.get("target")!=e.target:continue
		var direct=k=="damage" and hit.get("skill")==root and integer(hit.get("amount"),0,1000000000)
		var miss=k=="evade" and hit.get("incoming_skill")==root and hit.get("amount")==0
		if direct or miss:
			if found>=0:return -1
			if special:
				for field in ["source_pet_uid","source_pet_key","source_type","source_body","target_body","stars","gate","chance_pct","proc_roll","requested_damage","pet_star_counter","original_event_group"]:
					if hit.get(field)!=e.get(field):return -1
			found=j
	return found

static func immunity_label(s:Dictionary,looks:Dictionary,events:Array,index:int)->String:
	if index<0 or index>=events.size():return ""
	var e=events[index];var id=str(e.get("skill",""))
	if e.get("kind")!="counter_immune" or not THRESHOLDS.has(id) or e.get("actor")!="hero1" or not pair(s,looks,e):return ""
	var u=unit(s,"hero1");var score=u.get("local_battle_power",{})
	if not score is Dictionary or score.get("schema")!="kx.local-battle-power/1" or u.get("counter_immune_skill")!=id:return ""
	if e.get("threshold")!=THRESHOLDS[id] or u.get("counter_immune_threshold")!=THRESHOLDS[id] or not integer(e.get("battle_power"),THRESHOLDS[id],1000000000) or e.battle_power!=score.get("total"):return ""
	if not initiating_attack(events,index,str(e.actor),str(e.target)):return ""
	for j in range(index+1,events.size()):
		var q=events[j]
		if q.get("kind")=="cast":break
		if q.get("kind")=="counter_attack" and q.get("actor")==e.target and q.get("target")==e.actor:return ""
	return PASSIVES[id]+" · 免反"

static func resistance_label(s:Dictionary,looks:Dictionary,e:Dictionary)->String:
	if e.get("kind")!="resist" or e.get("school_resist_skill")!="400033" or e.get("target")!="hero1" or e.get("amount")!=0:return ""
	var target=unit(s,"hero1");var who=unit(s,str(e.get("actor","")))
	if target.is_empty() or who.is_empty() or target.get("source_appearance") not in ["player_0001","player_0003"] or looks.get("hero1")!=target.get("source_appearance") or who.get("side")==target.get("side") or int(target.get("hp",0))<=0:return ""
	var rank=target.get("school_bad_resist_rank",0)
	if not integer(rank,1,12):return ""
	var pct=GUARD_PCTS[int(rank)-1]
	if e.get("school_resist_pct")!=pct or target.get("school_bad_resist_pct")!=pct or not integer(e.get("combined_resist_pct"),pct,100):return ""
	var total=int(e.combined_resist_pct)
	return "抵抗 · 金刚+%d%%"%pct+("（合计%d%%）"%total if total>pct else "")
