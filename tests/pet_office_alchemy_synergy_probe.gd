extends SceneTree
const Office=preload("res://game/pet_offices.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Bonus=preload("res://game/office_transaction_bonus.gd")
const Aid=preload("res://game/school_assistance.gd")
const Alchemy=preload("res://game/alchemy.gd")
class Controlled:
	extends "res://game/office_transaction_bonus.gd"
	var permissible=true
	var stars=30
	var source_table
	func proof(_root:String,_p:Dictionary,id:String,_ledger=null)->Dictionary:
		if id!="131" or not permissible:return {}
		var e=source_table.effect(id,{"type":"202040","stars":stars},Office.cfg())
		e.uid="controlled-source-fixture";return e
class SimulatedOffice:
	extends "res://game/pet_offices.gd"
	# Explicit controlled receipt-validation boundary; not a real obtained officer.
	var allow_fixture=true
	func reward(_p:Dictionary,_r:Dictionary,_ordinary:bool,_base:int,_diverted:bool)->Dictionary:
		return {"ok":true,"bonus":0} if allow_fixture else {"ok":false,"message":"fixture validation rejected"}
class BookFixture:
	extends RefCounted
	var pet_offices
var n=0
var failed=[]
func ck(ok:bool,msg:String)->bool:
	n+=1
	if not ok:failed.append(msg)
	return ok
func put(d:Dictionary):
	var f=FileAccess.open(Office.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func _initialize():
	var src=OS.get_cmdline_user_args()[0];var births=Birth.new();births.open(src);var offices=Office.new()
	if not offices.load_original(src,births) or not offices.admitted.has("131"):
		ck(false,"actual source and original officer "+str(offices.admitted));finish();return
	var cfg=Office.cfg()
	for pair in [[0,1],[9,1],[10,2],[30,4],[80,9],[90,10],[120,10]]:
		ck(offices.effect("131",{"type":"202040","stars":pair[0]},cfg).alchemy_quality==pair[1],"native alchemy grade "+str(pair))
	for pair in [[0,0],[9,0],[10,50],[19,50],[20,75],[39,75],[40,100],[100,100]]:
		ck(Aid.healer_synergy_pct(pair[0])==pair[1],"native LingShou officer tier "+str(pair))
	var m=Alchemy.new()
	if not ck(m.load_local(src,"","").ok and m.recipes.has("10001") and m.recipes.has("10003"),"actual comparable native prescriptions"):finish();return
	var c=Controlled.new();c.source_table=offices;m.office=c
	var p={"inventory":{"4130001":3,"4131301":3},"wins":20,"gold":100,"claimed":[]}
	for i in range(20):p.claimed.append("controlled-actual-reward-"+str(i))
	var preview=m.check(p,"10001","craft",true)
	if not ck(preview.ok and preview.quality.id=="10003" and preview.quality.product=="1100002" and "1100006"!=preview.quality.product,"one genuine same-family native grade, no other medicine"):finish();return
	var q=m.quote(p,"10001","craft",true);var before=p.duplicate(true)
	c.permissible=false
	ck(not m.commit(p,q.token,true,func(_x):return {"ok":true}).ok and p==before,"actual role changed after preview, no material consumed")
	c.permissible=true
	q=m.quote(p,"10001","craft",true)
	ck(not m.commit(p,q.token,true,func(_x):return {"ok":false}).ok and p==before,"write failure preserves recipe ingredients and inventory")
	q=m.quote(p,"10001","craft",true)
	ck(m.commit(p,q.token,true,func(_x):return {"ok":true}).ok and p.inventory.get("1100002")==1 and not p.inventory.has("1100000") and int(p.inventory["4130001"])==2 and int(p.inventory["4131301"])==2 and p.gold==100 and not p.has(Alchemy.KEY),"one real source product upgraded, one original ingredient set, no commission or spending")
	var locked=p.duplicate(true);locked.claimed=[];locked.wins=0
	ck(m.check(locked,"10001","craft",true).quality.id=="10002","higher cauldron not unlocked cannot be bypassed")
	p.inventory["1100002"]=Alchemy.CAP
	ck(not m.check(p,"10001","craft",true).ok,"actual output capacity checked before consumption")
	p.inventory.erase("1100002")
	put({"alchemy_quality_mode":"off"})
	ck(m.check(p,"10001","craft",true).quality.product=="1100000","explicit disable keeps original base process")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Office.LOCAL))
	var book=BookFixture.new();book.pet_offices=SimulatedOffice.new()
	var receipt={"battle_id":"controlled","schema":"kx.civil-office-xp/2","parts":[{"role":"112","stars":20}]}
	var rs={"battle_id":"controlled"};rs[Office.XP_RECEIPT]=receipt
	ck(Aid.healer_reward_synergy({},rs,book,true,6,"nearest").extra==5,"75% of six skill extra, never full victory XP")
	receipt.parts[0].stars=40
	ck(Aid.healer_reward_synergy({},rs,book,true,6,"nearest").extra==6 and Aid.healer_reward_synergy({},rs,book,false,6,"nearest").extra==0,"40-star once, ordinary only")
	book.pet_offices.allow_fixture=false
	ck(not Aid.healer_reward_synergy({},rs,book,true,6,"nearest").ok,"shared existing actual-office validation rejection propagated")
	book.pet_offices=offices
	ck(not Aid.healer_reward_synergy({},rs,book,true,6,"nearest").ok,"forged true receipt with no actual role rejected by real validator")
	put({"healer_passive_synergy":false})
	ck(Aid.healer_reward_synergy({},rs,book,true,6,"nearest").extra==0,"explicit local disable unchanged base school behavior")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Office.LOCAL))
	finish()
func finish():
	print("PET_OFFICE_ALCHEMY_SYNERGY_PROBE ",JSON.stringify({"checks":n,"errors":failed,"scope":"authentic original table, controlled transactions and receipt guards; no claimed live officer"}))
	quit(0 if failed.is_empty() else 1)
