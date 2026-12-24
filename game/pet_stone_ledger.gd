extends RefCounted
## Pure conservation for actual refined crystals and local stone synthesis.
## No original server execution; existing earned stone account is migrated
## only at the first successful actual transaction.
const Role=preload("res://game/role_creation.gd")
const Temper=preload("res://game/pet_tempering_receipts.gd")
const KEY="local_pet_stone_workshop_v1"
const SCHEMA="kx.local-pet-stone-workshop/1"
const POLICY="kx.local-pet-stone-policy/1"
const LIMIT=1000000000
const CRYSTALS={"2014856":0,"2014892":1,"2014893":2,"2014894":3,"2014895":4,"2014896":5,"2014897":6,"2014898":7,"2014899":8}
const NAME=["仙兽初阶","仙兽中阶","仙兽高阶","圣兽初阶","圣兽中阶","圣兽高阶","超神兽初阶","超神兽中阶","超神兽高阶"]
static func num(v,lo:int=0,hi:int=LIMIT)->bool:return Role._exact_int(v,lo,hi)
static func sha(v)->bool:return v is String and v.length()==64 and v.is_valid_hex_number()
static func norm(q)->Dictionary:
	if not q is Dictionary or q.size()!=5 or q.get("schema")!=POLICY or not q.get("enabled") is bool or not q.get("merge_fail_consumes") is bool or not num(q.get("refine_yield"),1,100) or not num(q.get("merge_bp_per_stone"),1,10000):return {}
	return {"schema":POLICY,"enabled":q.enabled,"merge_fail_consumes":q.merge_fail_consumes,"refine_yield":int(q.refine_yield),"merge_bp_per_stone":int(q.merge_bp_per_stone)}
static func roll(uid:String)->int:return int(uid.sha256_text().left(8).hex_to_int()%10000)
static func add(d:Dictionary,k:String,n:int)->void:
	if n>0:d[k]=int(d.get(k,0))+n
static func balance_add(d:Dictionary,k:String,n:int)->void:
	var v=int(d.get(k,0))+n
	if v==0:d.erase(k)
	else:d[k]=v
static func grades(v)->bool:
	if not v is Dictionary:return false
	for k in v:
		if not k is String or k not in ["0","1","2","3","4","5","6","7","8"] or not num(v[k],1,LIMIT):return false
	return true
static func same_counts(x:Dictionary,y:Dictionary)->bool:
	if x.size()!=y.size():return false
	for k in x:
		if not y.has(k) or int(x[k])!=int(y[k]):return false
	return true
static func record(p:Dictionary,owner:String,source:String)->Dictionary:
	return p.get(KEY,{"schema":SCHEMA,"owner":owner,"source":source,"receipts":[]})
static func validate(p:Dictionary,d:Dictionary,owner:String)->Dictionary:
	var temper=Temper.state(p,owner)
	if temper.is_empty():return {}
	if not d.has("stone_history"):
		return {} if p.has(KEY) or not temper.stones.is_empty() else {"opened":{}}
	var h=d.stone_history
	if not d.get("stones") is Dictionary or not grades(d.stones):return {}
	if not h is Dictionary or h.size()!=2 or not grades(h.get("received")) or not grades(h.get("used")):return {}
	for i in range(9):
		var k=str(i);var a=int(h.received.get(k,0));var b=int(h.used.get(k,0))
		if b>a or int(d.stones.get(k,0))!=a-b:return {}
	var x=p.get(KEY,{})
	if not x is Dictionary or x.size()!=4 or x.get("schema")!=SCHEMA or x.get("owner")!=owner or not sha(x.get("source")) or not x.get("receipts") is Array or x.receipts.is_empty() or x.receipts.size()>10000:return {}
	var used={};var gain={};var opened={};var uids={};var at=0
	for r in x.receipts:
		if not r is Dictionary or r.size()!=11 or not sha(r.get("uid")) or uids.has(r.uid) or not sha(r.get("proof")) or not num(r.get("at"),maxi(1,at),99999999999) or r.get("kind") not in ["refine","merge"] or not num(r.get("grade"),0,8) or not r.get("success") is bool:return {}
		var q=norm(r.get("policy"))
		if q.is_empty() or not q.enabled:return {}
		var k=str(int(r.grade))
		if r.kind=="refine":
			if not CRYSTALS.has(r.get("parcel")) or CRYSTALS[r.parcel]!=int(r.grade) or not r.success or not num(r.get("qty"),1,1) or not num(r.get("used"),0,0) or not num(r.get("made"),q.refine_yield,q.refine_yield):return {}
			add(opened,r.parcel,1);add(gain,k,int(r.made))
		else:
			if r.get("parcel")!="" or int(r.grade)>=8 or not num(r.get("qty"),2,4):return {}
			var success=roll(r.uid)<mini(10000,int(r.qty)*int(q.merge_bp_per_stone))
			var n=int(r.qty) if success or q.merge_fail_consumes else 0
			if r.success!=success or not num(r.get("used"),n,n) or not num(r.get("made"),int(success),int(success)):return {}
			add(used,k,n);add(gain,str(int(r.grade)+1),int(r.made))
		uids[r.uid]=true;at=int(r.at)
	for r in temper.data.receipts:
		if r.stone_source!=x.source:return {}
		add(used,str(int(r.grade)),int(r.qty))
	if not same_counts(used,h.used):return {}
	for k in gain:
		if int(h.received.get(k,0))<int(gain[k]):return {}
	return {"opened":opened,"record":x.duplicate(true),"last":at}
