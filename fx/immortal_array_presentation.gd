extends RefCounted
## Four original immortal formation activations are NOT the ordinary
## guarded array's 901/lineupchange/WAV. Native Mage recipe is only 902;
## independently listed BattleArray slots have unproven lifecycle/position.
const NAMES={"100022":"金仙剑阵","100023":"灵霄剑阵","100024":"焚天剑阵","100025":"狂涛仙阵"}
const MP={"100022":68,"100023":105,"100024":119,"100025":172}
const GP={"100022":100,"100023":100,"100024":100,"100025":300}
const STARS={"100022":0,"100023":12,"100024":15,"100025":18}
const NEED={"100022":3,"100023":6,"100024":3,"100025":6}
const GROUPS={"100022":["lineup2-leaflatent","LeafConcealed_persist","LeafConcealed_disappear"],"100023":["wolftooth_appear","wolftooth_Cyc","wolftooth_disappear"],"100024":["MulticolorLevin_appear","MulticolorLevin_persist","MulticolorLevin_disappear"],"100025":["wushu_appear","wushu_Cyc","wushu_disappear"]}
const PCT=[10,11,12,13,14,15,16,18,20,21,22,23]
const LING=[2,3,4,5,6,7,8,9,10,10,10,10]
const BACK=[10,11,12,13,14,15,16,18,20,20,20,20]
const Native=preload("res://fx/native_pet_presentation.gd")
const Guard=preload("res://fx/guard_formation_presentation.gd")
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")
static func original(id:String,g:int,r:Dictionary)->bool:
	if not NAMES.has(id) or g<1 or g>12 or not r.get("actions") is Dictionary:return false
	var a=r.actions
	return [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["1","902","0","1","0","0","0","0","1","320","1","0","0","0","0","1000"] and r.get("groups")==[] and r.get("sounds")=={}
static func source_status_specs()->Dictionary:
	var out={}
	for id in NAMES:
		for g in range(1,13):out[id+":"+str(g)]=[id+"%02d"%g,"noconfirm074","NULL","0"]
	return out
static func slots(id:String,g:int)->Array:
	if not GROUPS.has(id) or g<1 or g>12:return []
	return GROUPS[id].map(func(k):return str(k)+str(mini(5,ceili(g/2.))))
static func gate(id:String,mode:String)->int:
	if not NAMES.has(id):return 0
	if id=="100023":
		if mode=="actual_5670":return 16
		if mode=="historical_guide":return 19
		return 0
	return 10+int(NEED[id]) if mode=="source_agree" else 0
static func rates(id:String,g:int,seat:String)->Dictionary:
	if not NAMES.has(id) or g<1 or g>12:return {}
	var p=PCT[g-1]
	match id:
		"100022":return {"out_pct":p,"in_pct":g+1,"speed_pct":0,"row_role":"all"}
		"100023":return {"out_pct":0,"in_pct":LING[g-1],"speed_pct":p,"row_role":"all"}
		"100024":return {"out_pct":p,"in_pct":0,"speed_pct":-g-1,"row_role":"all"}
		"100025":
			var front=seat in ["hero1","pet1"]
			return {"out_pct":0,"in_pct":0 if front else -BACK[g-1],"speed_pct":p if front else 0,"row_role":"front" if front else "rear"}
	return {}
static func office_valid(u:Dictionary,c:Dictionary,id:String)->bool:
	var needed=int(STARS[id])>0
	if c.get("office_required")!=needed or c.get("stars_required")!=STARS[id]:return false
	# Original gold array has no guard requirement. Never borrow an existing
	# office identity merely because the same player might have one.
	if not needed:return c.get("office_uid")=="" and c.get("office_type")=="" and c.get("office_stars")==0
	if c.get("office_type")!="402700" or str(c.get("office_uid","")).is_empty() or not Guard.integer(c.get("office_stars"),STARS[id],1000):return false
	var o=u.get("local_pet_office",{})
	if not o is Dictionary or not o.get("parts") is Array:return false
	var matches=o.parts.filter(func(x):return x is Dictionary and x.get("role")=="111")
	if matches.size()!=1:return false
	var q=matches[0]
	return q.get("type")=="402700" and q.get("uid")==c.office_uid and not str(q.get("key","")).is_empty() and q.get("stars")==c.office_stars and Guard.integer(q.get("stars"),STARS[id],1000) and Guard.integer(q.get("formation_break_resist_bp"),0,10000)
static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var id=str(c.get("skill",""));var g=Native.rank(c);var mode=str(c.get("source_mode",""));var required=gate(id,mode)
	var u=Thunder.owner(snap,looks)
	if required==0 or u.is_empty() or int(u.get("hp",0))<=0 or int(u.god_rank)<required or not Guard.integer(c.get("rank"),1,12) or c.get("learned_immortal")!=true or c.get("source_needgod")!=NEED[id] or c.get("source_original_god_rank")!=10+int(NEED[id]) or c.get("required_god_rank")!=required:return false
	if c.get("kind")!="cast" or c.get("actor")!="hero1" or c.get("source_id")!="hero1" or c.get("source_body")!=u.source_appearance or c.get("source_appearance")!=u.source_appearance or c.get("source_pet_key")!=str(u.get("source_pet_id","")) or c.get("source_pet_uid")!=str(u.get("assist_uid","")) or not c.get("source_route") is Dictionary or not original(id,g,c.source_route):return false
	if c.get("formation_source")!="shushan_battle_array" or c.get("formation_id")!=id or not Guard.integer(c.get("formation_serial"),1,1000000000) or c.get("source_status_group")!="noconfirm074" or c.get("source_event_group")!="NULL" or c.get("first_turn_remaining")!=[] or c.get("battle_array_groups")!=slots(id,g):return false
	var picked=Guard.selected(snap,looks,c)
	if picked.is_empty() or not picked.has("hero1") or not office_valid(u,c,id):return false
	for member in snap.get("units",[]):
		if member.get("side")=="ally" and int(member.get("hp",0))>0 and not picked.has(member.get("id")):return false
	var mp=int(MP[id]);var gp=int(GP[id])
	return c.get("amount")==mp and c.get("mp_cost")==mp and Guard.integer(c.get("mp_before"),mp,1000000000) and Guard.integer(c.get("mp_after"),0,1000000000) and c.mp_before==u.get("mp") and int(c.mp_before)-int(c.mp_after)==mp and c.get("gp_cost")==gp and Guard.integer(c.get("gp_before"),gp,int(u.max_god_power)) and Guard.integer(c.get("gp_after"),0,int(u.max_god_power)) and c.gp_before==u.god_power and int(c.gp_before)-int(c.gp_after)==gp
static func result_bound(c:Dictionary,e:Dictionary,u:Dictionary)->bool:
	var id=str(c.skill);var g=Native.rank(c)
	if e.get("kind")!="buff" or e.get("skill")!=id or e.get("stat")!="formation" or e.get("actor")!="hero1" or e.get("formation_id")!=id or e.get("formation_serial")!=c.formation_serial or e.get("serial")!=c.formation_serial or not Guard.integer(e.get("rank"),1,12) or e.rank!=g or e.get("source_mode")!=c.source_mode or e.get("learned_immortal")!=true or e.get("office_required")!=c.office_required or e.get("office_uid")!=c.office_uid:return false
	if not ["source_id","source_body","source_appearance","source_pet_key","source_pet_uid"].all(func(k):return c.get(k)==e.get(k)) or e.get("target")!=u.get("id") or e.get("target_seat")!=u.get("id") or e.get("target_body")!=u.get("source_appearance") or not Guard.integer(e.get("turns"),1,12) or e.get("amount")!=e.turns or e.get("source_status_group")!="noconfirm074" or e.get("source_event_group")!="NULL":return false
	var expected=rates(id,g,str(e.target))
	if expected.is_empty() or not expected.keys().all(func(k):return e.get(k)==expected[k]):return false
	for k in ["before_speed","after_speed"]:
		if not Guard.integer(e.get(k),1,1000000000):return false
	if e.before_speed!=u.get("spd"):return false
	var previous=""
	if int(u.get("formation",0))>0:
		var old=u.get("formation_state",{})
		if old is Dictionary and not old.is_empty():
			if (not NAMES.has(str(old.get("skill",""))) and not Guard.NAMES.has(str(old.get("skill","")))) or old.get("target_body")!=u.get("source_appearance") or old.get("target_seat")!=u.id or not Guard.integer(old.get("serial"),1,1000000000) or int(old.serial)>=int(e.formation_serial):return false
			previous=str(old.skill)
		else:previous="100001"
	return e.get("previous_id")==previous
static func label(e:Dictionary)->String:
	var notes=[NAMES[str(e.skill)]]
	if e.row_role in ["front","rear"]:notes.append("本机前排" if e.row_role=="front" else "本机后排")
	for k in ["out_pct","in_pct","speed_pct"]:
		var v=int(e[k])
		if v!=0:notes.append({"out_pct":"伤害","in_pct":"承伤","speed_pct":"敏捷"}[k]+("+" if v>0 else "−")+str(absi(v))+"%")
	notes.append("本机%d回合"%int(e.turns))
	return " · ".join(notes)
static func plan(snap:Dictionary,looks:Dictionary,events:Array,i:int)->Dictionary:
	if i<0 or i>=events.size() or not events[i] is Dictionary:return {}
	var c:Dictionary=events[i]
	if not cast_valid(snap,looks,c):return {}
	var picked=Guard.selected(snap,looks,c);var received={};var labs={};var turn_count=0
	for j in range(i+1,events.size()):
		var e=events[j]
		if not e is Dictionary:return {}
		if e.get("kind")=="cast":break
		if e.get("skill")!=c.skill:continue
		var who=str(e.get("target",""))
		if not picked.has(who) or received.has(who) or not result_bound(c,e,picked[who]):return {}
		if turn_count==0:turn_count=int(e.turns)
		elif turn_count!=int(e.turns):return {}
		received[who]=true;labs[j]=label(e)
	if received.size()!=picked.size():return {}
	return {"motions":[{"code":902,"at":0.}],"pulses":[{"contacts":[]}],"labels":labs,"source_mode":c.source_mode}
static func state(u:Dictionary)->Dictionary:
	var r=u.get("formation_state",{})
	if u.get("side")!="ally" or int(u.get("hp",0))<=0 or not r is Dictionary or not NAMES.has(str(r.get("skill",""))):return {}
	var id=str(r.skill);var g=Native.rank(r);var need=int(STARS[id])>0
	if not Guard.integer(r.get("rank"),1,12) or gate(id,str(r.get("source_mode","")))==0 or r.get("source_id")!="hero1" or str(r.get("source_body","")).is_empty() or r.get("source_body")!=r.get("source_appearance") or r.get("target_body")!=u.get("source_appearance") or r.get("target_seat")!=u.get("id") or r.get("learned_immortal")!=true or not Guard.integer(r.get("turns"),1,12) or r.turns!=u.get("formation") or not Guard.integer(r.get("serial"),1,1000000000) or r.get("office_required")!=need or (not str(r.get("office_uid","")).is_empty())!=need or r.get("source_status_group")!="noconfirm074" or r.get("source_event_group")!="NULL":return {}
	var want=rates(id,g,str(u.id))
	return r if not want.is_empty() and want.keys().all(func(k):return r.get(k)==want[k]) else {}
static func state_label(u:Dictionary)->String:
	var r=state(u)
	return {"100022":"金仙","100023":"灵霄","100024":"焚天","100025":"狂涛"}[r.skill]+str(int(r.turns)) if not r.is_empty() else ""
static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,i:int)->String:
	if i<0 or i>=events.size() or not events[i] is Dictionary:return ""
	var prior={}
	for j in i:
		var c=events[j]
		if not c is Dictionary or c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and NAMES.has(str(c.get("skill",""))):
			if not prior.is_empty() or not cast_valid(snap,looks,c):return ""
			prior=c
	if prior.is_empty():return ""
	var u=Thunder.owner(snap,looks);var e=events[i]
	if u.is_empty() or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=u.source_appearance or e.get("god_rank")!=u.god_rank or e.get("max_god_power")!=u.max_god_power or e.get("gp_before")!=prior.gp_after:return ""
	if not Guard.integer(e.get("amount"),1,int(u.max_god_power)) or not Guard.integer(e.get("gp_after"),1,int(u.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
