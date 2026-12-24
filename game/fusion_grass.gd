extends RefCounted
## Real original grass and the old tutorial-only scalar remain distinct conservation pools.
const REAL="8000020"
const RECEIPT="local_immortal_grass_purchases"
const WALLET="res://game/immortal_vessel.gd"
const Role=preload("res://game/role_creation.gd")
static func purchase_ready(source:String,p:Dictionary)->bool:
	if source=="" or Role.get_role(p).is_empty() or p.get("fusion_mode")!="guide" or not p.get("inventory") is Dictionary:return false
	# Consumer capability; original item and actual shop identity are independently
	# verified by the seller, not inferred from this local policy.
	var f=load("res://game/fusion_policy.gd").new()
	return f.error=="" and not f.cfg.is_empty()
static func actual(p:Dictionary,source:String)->int:
	var inv=p.get("inventory",{})
	if not inv is Dictionary:return -1
	if not p.has(RECEIPT) and inv.get(REAL,0)==0:return 0
	if not ResourceLoader.exists(WALLET) or source=="":return -1
	return load(WALLET).grass_available(p,source)
static func count(p:Dictionary,source:String)->Dictionary:
	var legacy=p.get("fusion_grass",0)
	if not Role._exact_int(legacy,0,1000000000):return {"ok":false,"legacy":0,"real":0,"total":0,"verified_real":false}
	var held=actual(p,source);var verified=held>=0;held=maxi(0,held)
	return {"ok":true,"legacy":int(legacy),"real":held,"total":int(legacy)+held,"verified_real":verified}
static func plan(p:Dictionary,source:String,qty:int,key:String,day_:String,ordinal:int,births)->Dictionary:
	var stock=count(p,source)
	if not stock.ok or qty<0 or qty>stock.total:return {"ok":false,"message":"幻化草记录异常或实物不足。"}
	if qty==0:return {"ok":true,"legacy":stock.legacy,"real_used":0}
	# Only a genuinely verified source individual can consume a paid original item.
	# The old tutorial never silently turns existing scalar stock into real inventory.
	var uid=""
	if births!=null and p.get("pets",{}).has(key):
		var proof=births.inspect(p.pets[key])
		if proof.get("ok",false):uid=str(proof.get("uid",""))
	var take=mini(qty,stock.real) if uid!="" else 0
	if stock.legacy<qty-take:return {"ok":false,"message":"付费原草仅可对已核真实主宠使用；旧教学库存不足。"}
	var out={"ok":true,"legacy":stock.legacy-(qty-take),"real_used":take}
	if take>0:
		var paid=load(WALLET).spend_grass(p,source,take,uid,day_,ordinal)
		if not paid.ok:return paid
		out.record=paid.record;out.held=paid.held
	return out
static func apply(p:Dictionary,plan_:Dictionary):
	p.fusion_grass=int(plan_.legacy)
	if int(plan_.real_used)>0:
		p[RECEIPT]=plan_.record
		if int(plan_.held)==0:p.inventory.erase(REAL)
		else:p.inventory[REAL]=int(plan_.held)
