extends RefCounted
## Original office 115: activate only the positively identified fifth source
## field on the actual owner's already-implemented 500052 main-pet assistance.
## Never turn the unknown auxiliary columns into rules or global damage.
const ID="115"
const SKILL="500052"
const SPECIES="201600"
const BASE="res://rules/wangyue_office_assist.json"
const LOCAL="user://wangyue_office_assist.local.json"
const SCHEMA="kx.wangyue-office-assist/1"
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=2 or p.get("schema")!=SCHEMA:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k!="damage_mode":return {}
			p[k]=q[k]
	return p if p.get("damage_mode") in ["relative","additive","off"] else {}
static func valid_typeinfo(text:String)->bool:
	var start=text.find("[115]")
	if start<0:return false
	var next=text.find("\n[",start+5);var block=text.substr(start,next-start if next>=0 else -1)
	# Distinct labels and examples, not a positional guess based on equal
	# values of the first/fifth columns at 50–100 stars.
	for token in ["Name=御战将军","协防伤害","降防","协攻伤害从20★后开始有效果","协防伤害+13%","降防-1★","协攻伤害+5%","协攻伤害+10%","协攻伤害+15%","协攻伤害+20%","协攻伤害+22%","协攻伤害+24%"]:
		if token not in block:return false
	return true
static func expected_fifth(n:int)->int:
	if n<20:return 0
	if n<=50:return 50+5*(n-20)
	return 200+2*(n-50)
static func table_valid(ranks:Dictionary)->bool:
	if ranks.size()!=101:return false
	for n in range(101):
		var a=ranks.get(n,[])
		if not a is Array or a.size()!=6 or a[4]!=expected_fifth(n):return false
	for n in [20,30,40,50,60,70]:
		if ranks[n][2]!=100+5*(n-20):return false
	return ranks[20][0]==130 and ranks[70][0]==240
static func effect(r:Dictionary,ranks:Dictionary,best:int)->Dictionary:
	var conf=cfg()
	if conf.is_empty() or r.get("type")!=SPECIES or best<0:return {"assist_out_bp":0,"assist_mode":"off","assist_source_bp":0,"assist_config_valid":false}
	var row=ranks.get(best,[])
	if row.size()!=6:return {"assist_out_bp":0,"assist_mode":"off","assist_source_bp":0,"assist_config_valid":false}
	var bp=int(row[4])*10 if int(r.stars)>=20 else 0
	return {"assist_out_bp":bp if conf.damage_mode!="off" else 0,"assist_mode":conf.damage_mode,"assist_source_bp":bp,"assist_config_valid":true}
static func verified_part(u:Dictionary,pet:Dictionary,id:String)->Dictionary:
	if id!=SKILL or u.get("id")!="hero1" or u.get("side")!="ally" or u.get("source_type","") in ["","yuan"] or id not in u.get("skills",[]) or pet.get("id")!="pet1" or pet.get("side")!="ally" or int(pet.get("hp",0))<=0 or str(pet.get("source_pet_id","")).is_empty() or str(pet.get("assist_uid","")).is_empty() or str(pet.get("source_appearance","")).is_empty() or pet.get("auto_template")=="unknown_pet" or int(pet.get("assist_stars",-1))<0:return {}
	# Office.bonuses has already verified unique UID, source table,
	# physical roster, levels and school. The serving animal need not be the
	# current attacker; any additionally admitted contribution remains bound.
	var parts=u.get("local_pet_office",{}).get("parts",[]).filter(func(p):return p.get("role")==ID)
	if parts.size()!=1:return {}
	var p=parts[0]
	if p.get("assist_config_valid")!=true or p.get("type")!=SPECIES or str(p.get("uid","")).is_empty() or str(p.get("key","")).is_empty() or int(p.get("stars",-1))<0 or int(p.get("rank",-1))<0 or not p.get("assist_mode") in ["relative","additive","off"]:return {}
	var n=int(p.stars);var rank=int(p.rank);var bp=int(p.get("assist_out_bp",-1))
	if rank>mini(n,100) or rank not in [mini(n,100),mini(n,70)] or bp!=(expected_fifth(rank)*10 if p.assist_mode!="off" and n>=20 else 0):return {}
	return p
static func damage(raw:int,percent:int,p:Dictionary)->int:
	var amount=raw*.01*percent;var bp=int(p.get("assist_out_bp",0))
	if bp>0:
		if p.get("assist_mode")=="relative":amount*=1.+float(bp)/10000.
		elif p.get("assist_mode")=="additive":amount+=raw*float(bp)/10000.
	return maxi(1,roundi(amount))
