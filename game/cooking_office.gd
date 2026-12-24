extends RefCounted
## Source-backed chef officer 130, independent of actual battle statistics and bun payments.
const Office=preload("res://game/pet_offices.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
const Owner=preload("res://game/local_rest.gd")
const Role=preload("res://game/role_creation.gd")
const ID="130"
const SPECIES="200600"
static func source_id(model)->String:
	if model==null or not model.fresh() or not model.admitted.get(ID,{}).has(SPECIES):return ""
	var stamps=[]
	for f in Office.FILES:stamps.append(model.hashes.get(f,""))
	return JSON.stringify([ID,SPECIES,stamps]).sha256_text()
static func capture(p:Dictionary,model)->Dictionary:
	var cfg=Office.cfg();var records=Office.records(p)
	if model==null or cfg.is_empty() or not cfg.enabled or records.is_empty() or not records.roles.has(ID):return {}
	var proof=source_id(model);var a=records.roles[ID]
	if proof=="":return {}
	var active=model.candidate(p,ID,a.key)
	if active.is_empty() or active.uid!=a.uid or active.type!=SPECIES or a.type!=SPECIES:return {}
	var v=model.effect(ID,active,cfg)
	if int(v.get("cook_bp",0))<=0:return {}
	return {"version":1,"owner":Owner.owner(p),"key":active.key,"uid":active.uid,"type":SPECIES,"stars":int(active.stars),"rank":int(v.rank),"bp":int(v.cook_bp),"fresh_seconds":int(v.cook_fresh_seconds),"rounding":str(cfg.xp_rounding),"source":proof}
static func original_effect_ok(receipt:Dictionary,model)->bool:
	if receipt.size()!=11 or receipt.get("version")!=1 or receipt.get("type")!=SPECIES or not receipt.get("owner") is String or receipt.owner=="" or not receipt.get("key") is String or receipt.key=="" or not receipt.get("uid") is String or receipt.uid=="" or receipt.get("rounding") not in ["nearest","floor","ceil"] or not Role._exact_int(receipt.get("stars"),10,1000) or not Role._exact_int(receipt.get("rank"),10,105) or not Role._exact_int(receipt.get("bp"),1,35000) or not Role._exact_int(receipt.get("fresh_seconds"),1,630):return false
	var proof=source_id(model)
	if proof=="" or proof!=receipt.get("source"):return false
	var e=Civil.effect(ID,{"type":SPECIES,"stars":int(receipt.stars)},model.rows.get(ID,{}).get(SPECIES,{}),Office.cfg())
	return not e.is_empty() and e.rank==receipt.rank and e.get("cook_bp")==receipt.bp and e.get("cook_fresh_seconds")==receipt.fresh_seconds
static func verify(p:Dictionary,model,receipt:Dictionary)->bool:
	var cfg=Office.cfg()
	if cfg.is_empty() or not cfg.enabled or Owner.owner(p)!=receipt.get("owner") or not original_effect_ok(receipt,model):return false
	# The chosen officer/rank at start is frozen. If the individual still belongs to this
	# character and has at least its originally verified stars, subsequent appointment
	# changes cannot mint a larger bonus. A missing/invalid individual gets base cooking.
	var active=model.candidate(p,ID,str(receipt.key))
	return not active.is_empty() and active.uid==receipt.uid and active.type==SPECIES and int(active.stars)>=int(receipt.stars)
static func extra(amount:int,receipt:Dictionary)->int:
	if amount<=0 or receipt.is_empty():return 0
	return maxi(0,Civil.rounded(float(amount)*float(receipt.bp)/10000.,str(receipt.rounding)))
static func benefit_text(receipt:Dictionary)->String:
	if receipt.is_empty():return ""
	return "厨王军师%d★：两类烹饪经验 +%.1f%%、保质 +%d秒。"%[int(receipt.stars),float(receipt.bp)/100.,int(receipt.fresh_seconds)]
