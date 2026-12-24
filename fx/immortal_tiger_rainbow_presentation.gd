extends RefCounted
## Exact ordinary-rank source contracts; actual HP/status is owned by the
## simulator. No rank-92 fallthrough, borrowed state group, or fictitious
## third target merely because the original recipe declares three beats.
const NAMES={"400041":"白虎星煞","500056":"长虹贯日"}
const GP=300
const MP={"400041":121,"500056":68}
const TIGER="400041"
const RAINBOW="500056"
const SOUND="sound/skill-wjcx.wav"
const Native=preload("res://fx/native_pet_presentation.gd")
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")

static func original(id:String,grade:int,r:Dictionary)->bool:
	if not NAMES.has(id) or grade<1 or grade>12 or not r.get("actions") is Dictionary:return false
	var ray=id==RAINBOW;var a=r.actions
	if [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]!=(["1","901","0","1","751","0","0","0","1","320","3","150","1","0","0","1000"] if ray else ["0","0","0","1","607","1000","0","0","1","320","1","0","0","0","0","1000"]):return false
	if not ray:return r.get("groups")==[] and r.get("sounds")=={}
	var variant=mini(5,1+floori(float(grade-1)/2.))
	var group="magic_406"+("_"+str(variant) if variant>1 else "")
	return r.get("groups")==[{"field":"strAtkEffect","phase":"attack","anchor":"caster","name":group},{"field":"strHitEffect","phase":"hit","anchor":"target","name":"beat_shot"}] and r.get("sounds")=={"attack":SOUND}

## Actual 5670 status table and original media, not gameplay authority.
## Rainbow's older contradictory status description is not a supported
## periodic mechanic. Its late ranks contain no row at all.
static func source_status_specs()->Dictionary:
	var out={}
	for id in NAMES:
		for grade in range(1,13 if id==TIGER else 10):
			out[id+":"+str(grade)]=[id+"%02d"%grade,"NULL","NULL","3"]
	return out

const PCT={TIGER:[150,151,152,153,154,155,156,158,160,160,160,160],RAINBOW:[61,62,63,65,67,69,71,73,75,76,77,78]}
const WOUND=[5,6,7,8,9,10,11,13,15,16,17,18]
static func identity(u:Dictionary,e:Dictionary,target:bool)->bool:
	if u.is_empty() or str(u.get("source_appearance","")).is_empty():return false
	if target:
		return e.get("target")==u.get("id") and e.get("target_id")==u.get("id") and e.get("target_seat")==u.get("id") and e.get("target_body")==u.get("source_appearance") and e.get("target_pet_key")==str(u.get("source_pet_id","")) and e.get("target_pet_uid")==str(u.get("assist_uid",""))
	return e.get("actor")==u.get("id") and e.get("source_id")==u.get("id") and e.get("source_body")==u.get("source_appearance") and e.get("source_appearance")==u.get("source_appearance") and e.get("source_pet_key")==str(u.get("source_pet_id","")) and e.get("source_pet_uid")==str(u.get("assist_uid",""))

static func selected(snap:Dictionary,looks:Dictionary,c:Dictionary)->Dictionary:
	var id=str(c.get("skill",""));var ray=id==RAINBOW
	var all={}
	for u in snap.get("units",[]):
		var uid=str(u.get("id",""))
		if u.get("side")=="enemy" and int(u.get("hp",0))>0 and not str(u.get("source_appearance","")).is_empty() and looks.get(uid)==u.source_appearance:all[uid]=u
	var picks=c.get("random_enemy_targets" if ray else "immortal_direct_targets",[])
	if not picks is Array or not Thunder.integer(c.get("target_count"),1,3 if ray else 1) or int(c.target_count)!=picks.size() or picks.size()!=(mini(3,all.size()) if ray else 1):return {}
	if ray and c.get("target")!="hero1" or not ray and c.get("target")!=picks[0]:return {}
	var out={}
	for k in picks:
		if not k is String or out.has(k) or not all.has(k):return {}
		out[k]=all[k]
	return out

static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var id=str(c.get("skill",""));var grade=Native.rank(c);var ray=id==RAINBOW
	if not NAMES.has(id) or not Thunder.integer(c.get("rank"),1,12) or c.get("kind")!="cast" or c.get("actor")!="hero1" or c.get("active_skill")!=id or c.get("learned_immortal")!=true or c.get("source_mode")!=("official_direct" if ray else "actual_5670") or not Thunder.integer(c.get("source_visual_beats"),3 if ray else 1,3 if ray else 1) or c.get("percent")!=PCT[id][grade-1] or c.get("gp_cost")!=GP or c.get("amount")!=MP[id] or c.get("mp_cost")!=MP[id]:return false
	var u=Thunder.owner(snap,looks);var picked=selected(snap,looks,c)
	if u.is_empty() or int(u.get("hp",0))<=0 or picked.is_empty() or not identity(u,c,false) or not identity(u if ray else picked[c.target],c,true):return false
	if not Thunder.integer(c.get("gp_before"),GP,int(u.max_god_power)) or not Thunder.integer(c.get("gp_after"),0,int(u.max_god_power)) or int(c.gp_before)!=int(u.god_power) or int(c.gp_before)-int(c.gp_after)!=GP:return false
	if not Thunder.integer(c.get("mp_before"),MP[id],1000000000) or not Thunder.integer(c.get("mp_after"),0,1000000000) or int(c.mp_before)!=int(u.get("mp",-1)) or int(c.mp_before)-int(c.mp_after)!=MP[id]:return false
	if not ray and (c.get("max_hp_pct")!=WOUND[grade-1] or c.get("source_status_group")!="NULL" or c.get("source_event_group")!="NULL"):return false
	return c.get("source_route") is Dictionary and original(id,grade,c.source_route)

static func state_bound(u:Dictionary,r:Dictionary)->bool:
	var grade=Native.rank(r)
	if u.is_empty() or not Thunder.integer(r.get("rank"),1,12) or r.get("skill")!=TIGER or r.get("active_skill")!=TIGER or r.get("scope")!="immortal_max_hp_wound" or r.get("learned_immortal")!=true or r.get("source_mode")!="actual_5670" or r.get("percent")!=PCT[TIGER][grade-1] or r.get("max_hp_pct")!=WOUND[grade-1] or not Thunder.integer(r.get("turns"),1,3) or not Thunder.integer(r.get("max_hp_at_cast"),1,1000000000) or not Thunder.integer(r.get("initial_loss"),1,1000000000) or r.get("basis") not in ["live_max","cast_max"] or r.get("rounding") not in ["nearest","floor","ceil"] or r.get("status_group")!="NULL" or r.get("tick_group")!="NULL":return false
	return r.get("source_id")=="hero1" and not str(r.get("source_body","")).is_empty() and r.get("source_body")==r.get("source_appearance") and r.get("target_id")==u.get("id") and r.get("target_seat")==u.get("id") and r.get("target_body")==u.get("source_appearance") and r.get("target_pet_key")==str(u.get("source_pet_id","")) and r.get("target_pet_uid")==str(u.get("assist_uid",""))

static func state(u:Dictionary)->Dictionary:
	var q=u.get("school_support_status",{})
	if not q is Dictionary:return {}
	var r=q.get(TIGER,{})
	return r if r is Dictionary and state_bound(u,r) else {}

static func raw_wound(basis:int,r:Dictionary)->int:
	var n=float(basis)*float(r.max_hp_pct)*.01
	return floori(n) if r.rounding=="floor" else ceili(n) if r.rounding=="ceil" else roundi(n)

static func state_match(a:Dictionary,b:Dictionary)->bool:
	return ["rank","turns","scope","skill","active_skill","source_id","source_body","source_appearance","source_pet_key","source_pet_uid","target_id","target_seat","target_body","target_pet_key","target_pet_uid","percent","max_hp_pct","basis","rounding","max_hp_at_cast","initial_loss","status_group","tick_group","source_mode","learned_immortal"].all(func(k):return a.has(k) and a.get(k)==b.get(k))

static func tick_valid(snap:Dictionary,looks:Dictionary,e:Dictionary)->bool:
	if e.get("skill")!=TIGER or e.get("kind")!="damage" or e.get("phase")!="tick" or e.get("source_status_group")!="NULL" or e.get("source_event_group")!="NULL":return false
	for u in snap.get("units",[]):
		if u.get("id")!=e.get("target") or int(u.get("hp",0))<=0 or looks.get(u.id)!=u.get("source_appearance"):continue
		var st=state(u)
		if st.is_empty() or not state_match(st,e) or not identity(u,e,true) or e.get("actor")!=st.source_id:return false
		var basis=int(u.get("max_hp",0)) if st.basis=="live_max" else int(st.max_hp_at_cast)
		return basis>0 and e.get("max_hp_basis")==basis and e.get("raw_max_hp_damage")==raw_wound(basis,st) and Thunder.integer(e.get("amount"),0,mini(int(u.hp),int(e.raw_max_hp_damage)))
	return false

static func result_bound(c:Dictionary,e:Dictionary,u:Dictionary,index:int)->bool:
	return e.get("active_skill")==c.get("skill") and e.get("learned_immortal")==true and e.get("source_mode")==c.get("source_mode") and e.get("source_visual_beats")==c.get("source_visual_beats") and e.get("target_index")==index and Native.rank(e)==Native.rank(c) and e.get("percent")==c.get("percent") and e.get("actor")==c.get("actor") and ["source_id","source_body","source_appearance","source_pet_key","source_pet_uid"].all(func(k):return c.has(k) and e.get(k)==c.get(k)) and identity(u,e,true)

static func plan(snap:Dictionary,looks:Dictionary,events:Array,idx:int,chest:Callable,foot:Callable)->Dictionary:
	if idx<0 or idx>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var c=events[idx]
	if not c is Dictionary or not cast_valid(snap,looks,c):return {}
	var id=str(c.skill);var ray=id==RAINBOW;var chosen=selected(snap,looks,c)
	var selected_ids=c.random_enemy_targets if ray else c.immortal_direct_targets
	var results={};var dead={};var labels={};var times={};var wound_seen=false
	for i in range(idx+1,events.size()):
		var e=events[i]
		if not e is Dictionary:return {}
		if e.get("kind")=="cast":break
		var k=str(e.get("kind",""))
		if e.get("skill")!=id and e.get("incoming_skill")!=id:continue
		if e.get("phase")=="tick":continue
		var v=str(e.get("target",""))
		if not chosen.has(v):return {}
		var index=selected_ids.find(v)+1;var target=chosen[v]
		var at=.15*float(index-1) if ray else 1.
		if k in ["damage","evade","defeat"]:
			if e.get("phase")!="initial" or not result_bound(c,e,target,index):return {}
			if k=="damage" or k=="evade":
				if results.has(v) or not Thunder.integer(e.get("amount"),0,int(target.hp)) or (k=="evade" and (e.get("incoming_skill")!=id or e.amount!=0)):return {}
				results[v]={"i":i,"kind":k,"amount":int(e.amount)};times[i]=at
				labels[i]="闪避" if k=="evade" else "−%d"%int(e.amount)
			else:
				if not results.has(v) or results[v].kind!="damage" or dead.has(v) or results[v].amount<=0:return {}
				dead[v]=true
		elif not ray and k in ["resist","debuff"]:
			if wound_seen or not results.has(v) or results[v].kind!="damage" or results[v].amount<=0 or dead.has(v) or e.get("attempt_rank")!=c.rank:return {}
			wound_seen=true
			if k=="resist":
				if not result_bound(c,e,target,index):return {}
				labels[i]="抵抗星煞内伤";times[i]=at+.08;continue
			if e.get("stat")!="immortal_max_hp_wound" or e.get("source_status_group")!="NULL" or e.get("source_event_group")!="NULL" or not e.get("refreshed") is bool or not state_bound(target,e) or int(e.get("amount",0))!=int(e.turns):return {}
			if e.refreshed:
				if not result_bound(c,e,target,index) or e.turns!=3 or e.initial_loss!=results[v].amount or e.max_hp_at_cast!=target.get("max_hp"):return {}
			else:
				var old=state(target)
				if old.is_empty() or not state_match(old,e):return {}
			var basis=int(target.get("max_hp",0)) if e.basis=="live_max" else int(e.max_hp_at_cast)
			if basis<=0 or e.get("damage_per_turn")!=raw_wound(basis,e):return {}
			labels[i]="星煞内伤 · %d回合 · 血上限 %d%%"%[int(e.turns),int(e.max_hp_pct)];times[i]=at+.08
		else:return {}
	# Snapshot contains the actual selected live enemies. No visual contact is
	# manufactured for a missing resolution or a real evade. Current simulator
	# may omit a later target if it was killed by a prior actual event.
	if results.is_empty():return {}
	for v in selected_ids:
		if results.has(v):continue
		if not events.slice(idx+1).any(func(e):return e.get("kind")=="defeat" and e.get("target")==v):return {}
	var pulses=[]
	var count_=3 if ray else 1
	for j in range(count_):
		var at=.15*float(j) if ray else 1.;var contacts=[];var ground=Vector2.ZERO
		if j<selected_ids.size():
			var v=selected_ids[j];var found=results.get(v,{})
			if found.get("kind")=="damage":
				var cp=chest.call(v);var ft=foot.call(v)
				if not cp is Vector2 or not ft is Vector2:return {}
				contacts=[{"id":v,"pos":cp}];ground=ft
		pulses.append({"at":at,"contacts":contacts,"ground":ground})
	return {"motions":[{"at":0.,"code":901},{"at":0.,"code":751}] if ray else [{"at":0.,"code":607}],"pulses":pulses,"labels":labels,"effect_time":times,"last_impact":.30 if ray else 1.}

static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,idx:int)->String:
	if idx<0 or idx>=events.size():return ""
	var prior={}
	for i in idx:
		var c=events[i]
		if c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and NAMES.has(str(c.get("skill",""))):
			if not prior.is_empty() or not cast_valid(snap,looks,c):return ""
			prior=c
	if prior.is_empty():return ""
	var u=Thunder.owner(snap,looks);var e=events[idx]
	if u.is_empty() or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=u.source_appearance or e.get("god_rank")!=u.god_rank or e.get("max_god_power")!=u.max_god_power or e.get("gp_before")!=prior.gp_after:return ""
	if not Thunder.integer(e.get("amount"),1,int(u.max_god_power)) or not Thunder.integer(e.get("gp_after"),1,int(u.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
