extends RefCounted
## A receipt-only visual adapter, never a source of revival permission, HP or a target.
const ID="300078"
const NAME="回魂术"
const PCT=[20,22,24,26,28,30,33,36,40]
const Num=preload("res://fx/immortal_thunder_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")

static func original(r:Dictionary,grade:int)->bool:
	if grade<1 or grade>9 or not r.get("actions") is Dictionary:return false
	var seq=["0","0","0","1","612","1800","0","0","1","0","1","0","0","0","0","1000"]
	var a:Dictionary=r.actions
	for i in Native.A.size():
		if a.get(Native.A[i])!=seq[i]:return false
	var group="magic_200032"+["","","_2","_2","_3","_3","_4","_4","_5"][grade-1]
	return r.get("sounds")=={"attack":"sound/tskill-magic.wav"} and r.get("groups")==[{"field":"strAtkEffect","phase":"attack","anchor":"caster","name":group},{"field":"strHitEffect","phase":"hit","anchor":"target","name":"magic_200032"}]

static func plan(snapshot:Dictionary,looks:Dictionary,events:Array,idx:int,chest:Callable,foot:Callable)->Dictionary:
	if idx<0 or idx>=events.size() or not chest.is_valid() or not foot.is_valid():return {}
	var c=events[idx]
	if not c is Dictionary or c.get("kind")!="cast" or c.get("skill")!=ID or c.get("actor")!="hero1" or not Num.integer(c.get("rank"),1,9):return {}
	var g=int(c.rank);var dst=c.get("target")
	if dst not in ["pet1","pet2"] or c.get("amount")!=280+(g-1)*15 or not c.get("source_route") is Dictionary or not original(c.source_route,g):return {}
	for k in ["source_body","target_body","target_type","target_pet_uid","source_pet_id"]:
		if not c.get(k) is String or c[k]=="":return {}
	if looks.get("hero1")!=c.source_body or looks.get(dst)!=c.target_body:return {}
	var owner=[];var corpses=[]
	for u in snapshot.get("units",[]):
		if u.get("id")=="hero1":owner.append(u)
		if u.get("id")==dst:corpses.append(u)
	if owner.size()!=1 or corpses.size()!=1:return {}
	var who=owner[0];var v=corpses[0]
	if who.get("side")!="ally" or int(who.get("hp",0))<=0 or who.get("source_appearance")!=c.source_body or not ID in who.get("skills",[]):return {}
	var key=[c.source_pet_id,c.target_pet_uid,c.target_type,c.target_body]
	if v.get("side")!="ally" or v.get("hp")!=0 or v.get("source_pet_id")!=key[0] or v.get("assist_uid")!=key[1] or v.get("source_type")!=key[2] or v.get("source_appearance")!=key[3] or v.get("shura_revival_individual")!=key:return {}
	var found=-1
	for j in range(idx+1,events.size()):
		var e=events[j]
		if e.get("kind")=="cast":break
		if e.get("skill")!=ID or e.get("kind")!="revive":continue
		if found>=0 or e.get("actor")!="hero1" or e.get("target")!=dst or e.get("rank")!=g or e.get("source_body")!=c.source_body or e.get("target_body")!=c.target_body or e.get("uid")!=c.target_pet_uid or e.get("target_type")!=c.target_type or e.get("source_pet_id")!=c.source_pet_id:return {}
		if e.get("base_percent")!=PCT[g-1] or e.get("before_hp")!=0 or e.get("target_max_hp")!=v.get("max_hp") or not Num.integer(e.get("target_max_hp"),1,1000000000) or not Num.integer(e.get("amount"),1,int(e.target_max_hp)) or e.get("after_hp")!=e.get("amount"):return {}
		found=j
	if found<0:return {}
	var aim=chest.call(dst);var floor_=foot.call(dst)
	if not aim is Vector2 or not floor_ is Vector2:return {}
	return {"effect_time":{found:1.8},"pulses":[{"contacts":[{"id":dst,"pos":aim}],"ground":floor_}],"motions":[{"at":0.,"code":612}],"first_impact":1.8}
