extends RefCounted
## Four original ordinary guarded formation activation routes.
## The independent BattleArray lifecycle remains a distinct source diagnostic.
## Not a claim of original placement, full lifecycle, or an extra damage hit.
const NAMES={"100705":"火云剑阵","100706":"红莲剑阵","100740":"冲霄仙阵","100741":"怒涛仙阵"}
const MP={"100705":[41,46,63,68,80,91,100,109,119,130,145,160],"100706":[69,81,92,101,110,120,130,132,139,150,165,180],"100740":[28,32,45,50,67,73,85,96,105,115,130,150],"100741":[51,68,74,86,97,106,115,125,134,145,160,175]}
const STARS={"100705":15,"100706":20,"100740":12,"100741":18}
const SOUND={"100705":"sound/skill-ss-hyjz.wav","100706":"sound/skill-ss-hljz.wav","100740":"sound/skill-ss-cxxz.wav","100741":"sound/skill-ss-ntxz.wav"}
const Native=preload("res://fx/native_pet_presentation.gd")
static func original(id:String,grade:int,r:Dictionary)->bool:
	if not NAMES.has(id) or grade<1 or grade>12 or not r.get("actions") is Dictionary:return false
	var a=r.actions
	return [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["1","901","0","1","0","0","0","0","1","320","1","0","0","0","0","1000"] and r.get("groups")==[{"field":"strIntoneEffect","phase":"intone","anchor":"caster","name":"lineupchange"}] and r.get("sounds")=={"attack":SOUND[id]}

static func source_activation(id:String,grade:int,route:Dictionary)->Dictionary:
	if not original(id,grade,route):return {}
	# The raw 320 hit stub has no hit graphics, and the original array
	# placement/target-motion mapping is unverified. Suppress a fabricated
	# target hit when deploying a formation; only the caster's 901 is used.
	return {"motions":[{"code":901,"at":0.}],"pulses":[{"contacts":[]}],"mp":MP[id][grade-1],"guard_min_stars":STARS[id],"local_activation_only":true}

static func integer(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi

static func selected(snap:Dictionary,looks:Dictionary,c:Dictionary)->Dictionary:
	var picked=c.get("array_targets")
	if not picked is Array or picked.is_empty() or not integer(c.get("target_count"),1,10) or int(c.target_count)!=picked.size() or c.get("target") not in picked:return {}
	var actual={}
	for u in snap.get("units",[]):
		if u.get("side")=="ally" and int(u.get("hp",0))>0 and not str(u.get("source_appearance","")).is_empty() and looks.get(u.get("id"))==u.source_appearance:actual[u.id]=u
	var out={}
	for key in picked:
		if not key is String or out.has(key) or not actual.has(key):return {}
		out[key]=actual[key]
	if c.get("target_body")!=out[c.target].source_appearance:return {}
	return out

static func office_valid(snap:Dictionary,c:Dictionary)->bool:
	var id=str(c.get("skill",""))
	if not STARS.has(id) or c.get("office_type")!="402700" or str(c.get("office_uid","")).is_empty() or not integer(c.get("office_stars"),STARS[id],1000):return false
	var parts=[]
	for u in snap.get("units",[]):
		if u.get("id")!="hero1" or u.get("side")!="ally":continue
		var office=u.get("local_pet_office",{})
		if not office is Dictionary or not office.get("parts") is Array:return false
		parts=office.parts
	var matching=parts.filter(func(x):return x is Dictionary and x.get("role")=="111")
	if matching.size()!=1:return false
	var proof=matching[0]
	return proof.get("uid")==c.office_uid and proof.get("type")==c.office_type and not str(proof.get("key","")).is_empty() and integer(proof.get("stars"),STARS[id],1000) and int(proof.stars)==int(c.office_stars) and integer(proof.get("formation_break_resist_bp"),0,10000)

# Source amounts, but not original row placement geometry. The two row seats
# below are explicitly the project's actual local placement, not original client.
static func expected_rates(id:String,grade:int,row:String)->Array:
	if grade<1 or grade>12:return []
	var v=grade+1
	match id:
		"100705":return [v,0,-mini(10,v)] if row=="all" else []
		"100706":return [v,0,-[10,11,12,13,14,15,16,18,20,21,22,23][grade-1]] if row=="all" else []
		"100740":return [0,v,v] if row=="all" else []
		"100741":return [0,0,v] if row=="front" else [0,-v,0] if row=="rear" else []
	return []

static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var id=str(c.get("skill",""));var grade=Native.rank(c)
	if not NAMES.has(id) or not integer(c.get("rank"),1,12) or c.get("formation_id")!=id or c.get("formation_source")!="shushan_battle_array" or c.get("kind")!="cast" or c.get("actor")!="hero1" or c.get("source_id")!="hero1" or c.get("source_appearance")!=c.get("source_body") or not integer(c.get("formation_serial"),1,1000000000) or not c.get("source_route") is Dictionary or not original(id,grade,c.source_route):return false
	var picked=selected(snap,looks,c)
	if picked.is_empty() or not picked.has("hero1") or c.source_body!=picked.hero1.source_appearance or picked.hero1.get("source_type")=="yuan" or not office_valid(snap,c):return false
	var cost=MP[id][grade-1];var owner=picked.hero1
	if not integer(c.get("mp_cost"),cost,cost) or not integer(c.get("mp_before"),cost,1000000000) or not integer(c.get("mp_after"),0,1000000000) or c.get("mp_before")!=owner.get("mp") or int(c.mp_before)-int(c.mp_after)!=cost:return false
	var groups=c.get("battle_array_groups",[])
	if not groups is Array or groups.size()!=3:return false
	var check=RegEx.new();check.compile("^[A-Za-z0-9_-]{1,96}$")
	if groups.any(func(g):return not g is String or check.search(g)==null):return false
	return c.get("amount")==cost

static func match_array_groups(c:Dictionary,source_refs)->bool:
	var recorded=c.get("battle_array_groups",[])
	return source_refs is Array and source_refs.size()==3 and recorded is Array and recorded.size()==3 and source_refs==recorded.map(func(g):return str(g).to_lower())

static func result_bound(c:Dictionary,e:Dictionary,u:Dictionary)->bool:
	if e.get("kind")!="buff" or e.get("skill")!=c.get("skill") or e.get("stat")!="formation" or e.get("actor")!=c.get("actor") or e.get("formation_id")!=c.get("formation_id") or not integer(e.get("formation_serial"),1,1000000000) or int(e.formation_serial)!=int(c.formation_serial) or Native.rank(e)!=Native.rank(c) or not e.has("rank") or not integer(e.rank,1,12):return false
	if not ["source_id","source_body","source_appearance"].all(func(k):return c.get(k)==e.get(k)) or e.get("target")!=u.get("id") or e.get("target_seat")!=u.get("id") or e.get("target_body")!=u.get("source_appearance") or not integer(e.get("turns"),1,12) or int(e.get("amount",0))!=int(e.turns) or e.get("source_status_group")!="noconfirm074" or e.get("source_event_group")!="NULL" or e.get("office_uid")!=c.get("office_uid"):return false
	var row=str(e.get("row_role",""))
	var correct_row=("front" if u.id in ["hero1","pet1"] else "rear") if c.skill=="100741" else "all"
	if row!=correct_row:return false
	var rates=expected_rates(str(c.skill),Native.rank(c),row)
	if rates.is_empty():return false
	var fields=["out_pct","in_pct","speed_pct"]
	for i in fields.size():
		if not integer(e.get(fields[i]),-100,100) or int(e[fields[i]])!=rates[i]:return false
	for k in ["before_speed","after_speed"]:
		var v=e.get(k)
		if not typeof(v) in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)) or float(v)<1.:return false
	if u.has("spd") and not is_equal_approx(float(u.spd),float(e.before_speed)):return false
	var previous=""
	if int(u.get("formation",0))>0:
		var old=u.get("formation_state",{})
		if old is Dictionary and not old.is_empty():
			if (not NAMES.has(str(old.get("skill",""))) and str(old.get("skill","")) not in ["100022","100023","100024","100025"]) or old.get("target_body")!=u.get("source_appearance") or old.get("target_seat")!=u.id or not integer(old.get("serial"),1,1000000000) or int(old.serial)>=int(e.formation_serial):return false
			previous=str(old.skill)
		else:previous="100001"
	return e.get("previous_id")==previous

static func label(e:Dictionary)->String:
	var notes=[NAMES[str(e.skill)]]
	if e.get("row_role") in ["front","rear"]:notes.append("本机前排" if e.row_role=="front" else "本机后排")
	for k in ["out_pct","in_pct","speed_pct"]:
		var v=float(e[k])
		if not is_zero_approx(v):
			var sign="+" if v>0. else "−"
			var title={"out_pct":"伤害","in_pct":"承伤","speed_pct":"敏捷"}[k]
			notes.append(title+sign+str(absi(int(v)))+"%")
	notes.append("本机%d回合"%int(e.turns))
	return " · ".join(notes)

static func plan(snap:Dictionary,looks:Dictionary,events:Array,i:int)->Dictionary:
	if i<0 or i>=events.size():return {}
	var c:Dictionary=events[i]
	if not cast_valid(snap,looks,c):return {}
	var id=str(c.skill);var picked=selected(snap,looks,c);var actual={};var labels={}
	for j in range(i+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("skill")!=id:continue
		var who=str(e.get("target",""))
		if not picked.has(who) or actual.has(who) or not result_bound(c,e,picked[who]):return {}
		actual[who]=true;labels[j]=label(e)
	if actual.size()!=picked.size():return {}
	var activation=source_activation(id,Native.rank(c),c.source_route)
	activation.labels=labels
	return activation
