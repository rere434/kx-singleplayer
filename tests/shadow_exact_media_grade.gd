extends SceneTree
## Controlled cache/receipt regression. Route fields are source shape, not
## fake audio/visual assets and not a real player's battle.
const S=preload("res://fx/secondary_school.gd")
const R=preload("res://game/martial_ranks.gd")
var n=0
var errors=[]
var calls=[]
var available={}
func ck(ok:bool,label:String):
	n+=1
	if not ok:errors.append(label)
func lookup(id:String,grade:int)->Dictionary:
	calls.append([id,grade]);return available.get(id+":"+str(grade),{})
func pos(id:String)->Vector2:return Vector2(200,180) if id=="enemy1" else Vector2(350,180)
func _initialize():
	var actions={"bHasHit":"1","uHitCount":"3","uHitInterval":"1800","bHasAtk":"1","uAtkDelay":"2000","uAtkAction":"610","uTimeDelayBeforeStart":"0"}
	var proof={"actions":actions,"groups":[],"sounds":{}}
	available["500052:1"]=proof.duplicate(true)
	var picked=S.choose_route_grade("500052",12,S.requires_exact_grade("500052"),lookup)
	ck(S.requires_exact_grade("500052") and picked.rank==12 and picked.route.is_empty() and calls==[["500052",12]] and not R.exact_route(proof,picked.route),"real arena selection function missing XII never even looks at I")
	available["500052:12"]=proof.duplicate(true);calls=[]
	picked=S.choose_route_grade("500052",12,S.requires_exact_grade("500052"),lookup)
	ck(picked.rank==12 and R.exact_route(proof,picked.route) and calls==[["500052",12]],"exact XII key accepted")
	available["500052:12"].actions.uHitCount="1";calls=[]
	picked=S.choose_route_grade("500052",12,true,lookup)
	ck(not R.exact_route(proof,picked.route) and calls==[["500052",12]],"corrupt XII does not fall back")
	available["100007:1"]=proof;calls=[]
	picked=S.choose_route_grade("100007",12,S.requires_exact_grade("100007"),lookup)
	ck(picked.rank==1 and R.exact_route(proof,picked.route) and calls==[["100007",12],["100007",1]],"existing separately approved equivalence unchanged")
	var cast={"kind":"cast","skill":"500052","rank":12,"actor":"hero1","target":"enemy1","target_count":2,"main_pet_id":"pet1","main_pet_key":"captured_actual","main_pet_uid":"example-fixture","main_pet_appearance":"monster_101","source_route":proof}
	var hit={"kind":"damage","skill":"500052","rank":12,"actor":"pet1","target":"enemy1","amount":177,"source_id":"pet1","source_body":"monster_101","target_body":"monster_295","source_pet_key":"captured_actual","source_pet_uid":"example-fixture"}
	var other=hit.duplicate();other.target="enemy2";other.target_body="monster_278"
	var looks={"pet1":"monster_101","enemy1":"monster_295","enemy2":"monster_278"}
	var p=S.plan([cast,hit,other],0,actions,pos,pos,looks)
	ck(p.pulses.size()==3 and p.pulses.all(func(x):return x.contacts.size()==2) and p.effect_time.size()==2,"both exact XII damage receipts, three source presentation pulses, one receipt each")
	other.rank=1;p=S.plan([cast,hit,other],0,actions,pos,pos,looks)
	ck(p.pulses.all(func(x):return x.contacts.size()==1 and x.contacts[0].id=="enemy1"),"wrong-rank contact rejected")
	other.rank=12;other.source_pet_uid="unrelated";p=S.plan([cast,hit,other],0,actions,pos,pos,looks)
	ck(p.pulses.all(func(x):return x.contacts.size()==1),"same visual but different UID refused")
	other.source_pet_uid=hit.source_pet_uid
	var death=other.duplicate();death.kind="defeat";death.amount=0
	p=S.plan([cast,hit,other,death],0,actions,pos,pos,looks)
	ck(p.pulses.size()==3 and p.pulses[0].contacts.size()==2 and p.pulses[1].contacts.size()==1 and p.pulses[2].contacts.size()==1,"actual same-grade defeat included only first source impact")
	print("SHADOW_EXACT_MEDIA_GUARD ",JSON.stringify({"checks":n,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
