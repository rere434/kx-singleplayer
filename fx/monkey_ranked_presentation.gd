extends RefCounted
## Real earned pet identity and exact rank before the original action.
## Legacy I loan/test envelopes remain on the prior presentation path;
## II–IX never borrow an unproved rank/actor/target.
const ID="6101342"
const EXPECTED=[[900,140,20,40],[950,143,21,42],[1000,146,22,44],[1050,150,23,46],[1100,154,25,48],[1400,159,27,54],[1600,165,30,60],[1800,172,34,68],[2000,180,40,80]]
static func whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and floor(float(v))==float(v) and v>=lo and v<=hi
static func unit(s:Dictionary,key:String)->Dictionary:
	for u in s.get("units",[]):
		if u.get("id")==key:return u
	return {}
static func actual_route(r:Dictionary)->bool:
	var a=r.get("actions")
	return a is Dictionary and [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["1","975","0","1","975","1000","0","0","1","320","1","0","0","0","0","1000"] and r.get("groups")==[{"field":"strAtkEffect","phase":"attack","anchor":"caster","name":"monkeyattack"},{"field":"strHitEffect","phase":"hit","anchor":"target","name":"5_000_320"}] and r.get("sounds")=={}
static func verified(s:Dictionary,looks:Dictionary,events:Array,i:int,route:Dictionary)->bool:
	if i<0 or i>=events.size() or not events[i] is Dictionary:return false
	var c=events[i];var n=c.get("rank")
	if not whole(n,1,9) or c.get("kind")!="cast" or c.get("skill")!=ID or c.get("art_scope")!="owned_ascension_monkey" or not actual_route(route) or c.get("source_route")!=route:return false
	var who=str(c.get("actor",""));var target=str(c.get("target",""));var u=unit(s,who);var v=unit(s,target)
	if who not in ["pet1","pet2"] or u.is_empty() or v.is_empty() or u.side!="ally" or v.side!="enemy" or u.hp<=0 or v.hp<=0 or not ID in u.get("skills",[]) or u.get("auto_template")!="ascension_monkey" or u.get("source_type")!="211300" or u.get("source_appearance")!="monster_443" or looks.get(who)!="monster_443" or c.get("source_type")!="211300" or c.get("source_id")!=who or c.get("source_body")!="monster_443" or c.get("source_appearance")!="monster_443" or c.get("source_pet_key")!=u.get("source_pet_id") or c.get("source_pet_uid")!=u.get("assist_uid") or not str(c.get("source_pet_uid","")).begins_with("asc-monkey-") or str(c.get("source_pet_uid","")).length()!=75:return false
	if c.get("target_id")!=target or c.get("target_body")!=v.get("source_appearance") or looks.get(target)!=c.target_body or c.target_body.is_empty() or c.get("hp_before")!=v.hp or c.get("target_count")!=1:return false
	var a=EXPECTED[int(n)-1];var monster=v.get("original_monster_target",false)==true
	if c.get("target_original_monster")!=monster or c.get("damage_pct")!=a[1] or c.get("chance_pct")!=a[3 if monster else 2] or c.get("mp_cost")!=a[0] or c.get("amount")!=a[0] or c.get("mp_before")!=u.mp or c.get("mp_after")!=int(u.mp)-a[0] or int(c.mp_after)<0 or not whole(c.get("normal_hit_baseline"),1,1000000000) or c.get("requested_damage")!=maxi(1,roundi(.01*float(a[1])*int(c.normal_hit_baseline))):return false
	var contact=0;var damage=0;var evade=false;var defeated=false;var control=0
	for j in range(i+1,events.size()):
		var e=events[j]
		if not e is Dictionary:return false
		if e.get("kind")=="cast":break
		if e.get("skill")!=ID and e.get("incoming_skill")!=ID:continue
		if e.get("kind") not in ["damage","defeat","stun","resist","evade"]:continue
		if e.get("actor")!=who or e.get("target")!=target or not ["rank","source_id","source_type","source_body","source_pet_uid","source_pet_key","target_id","target_body","target_original_monster","chance_pct","damage_pct","hp_before","art_scope"].all(func(k):return e.has(k) and e.get(k)==c.get(k)):return false
		match e.kind:
			"damage":
				if contact>0 or evade or not whole(e.get("amount"),0,int(v.hp)) or e.get("hp_after")!=int(v.hp)-int(e.amount):return false
				contact=1;damage=int(e.amount)
			"evade":
				if contact>0 or evade or e.get("incoming_skill")!=ID or e.get("amount")!=0 or e.get("hp_after")!=v.hp:return false
				evade=true
			"defeat":
				if defeated or contact!=1 or damage!=int(v.hp) or e.get("hp_after")!=0:return false
				defeated=true
			"stun","resist":
				if contact!=1 or defeated or damage==int(v.hp) or control>0 or e.get("amount")!=(2 if e.kind=="stun" else 0):return false
				control+=1
	if evade:return contact==0 and not defeated and control==0
	return contact==1 and defeated==(damage==int(v.hp))
