extends RefCounted
## Official mine + lumber guidance restricts auxiliary movement when a
## transport vehicle contains resources. This is a read-only movement gate:
## do not rewrite cargo, invent a cart, or require a full resource scan per key.
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Tools=preload("res://game/production_tools.gd")
const RAW="singleplayer_raw_collection"
const KEYS=["100","110","120","121","200","210","220"]
const BASE="res://rules/cargo_movement.json"
const LOCAL="user://cargo_movement.local.json"
const SCHEMA="kx.cargo-movement/1"
static func config()->Dictionary:
	var q=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not q is Dictionary or q.size()!=2 or q.get("schema")!=SCHEMA or not q.get("block_single_without_cart") is bool:return {}
	var d=DirAccess.open("user://")
	if not d or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var a=JSON.parse_string(f.get_as_text());f.close()
		if not a is Dictionary:return {}
		for k in a:
			if k!="block_single_without_cart" or not a[k] is bool:return {}
			q[k]=a[k]
	return q
static func bad(reason:String)->Dictionary:return {"ok":false,"cargo":0,"vehicle":"","loaded":false,"blocked":true,"message":reason+"；不丢原货、不扣卷，请先检查车载/存档。"}
static func cart_id(id:String)->bool:
	return id in ["840010","840011","840012","840013","840014","840020","840021","840022","840023","840024"]
static func cart_record(p:Dictionary,held:String)->bool:
	# Grant no movement through a malformed advanced cart record. The fully
	# source-backed tool ledger still decides actual transfer and capacity.
	if not p.has(Tools.KEY):return held in ["","840010"]
	var d=p[Tools.KEY]
	if not d is Dictionary or d.size()!=4 or d.get("schema")!=Tools.SCHEMA or d.get("owner")!=Rest.owner(p) or not Tools.digest(d.get("source")) or not d.get("families") is Dictionary:return false
	if not d.families.has("840"):return held in ["","840010"]
	var r=d.families["840"]
	if not r is Dictionary or r.size()!=4 or not Tools.digest(r.get("uid")) or r.get("current")!=held or not cart_id(held) or r.get("origin") not in ["legacy_base","actual_purchase"] or not r.get("steps") is Array or r.steps.is_empty() or r.steps.size()>Tools.LIMIT:return false
	var former="" if r.origin=="actual_purchase" else "840010"
	var at=0;var verifier=Tools.new()
	for i in r.steps.size():
		var a=r.steps[i]
		if not a is Dictionary or a.size()!=11 or a.get("uid")!=r.uid or a.get("from")!=former or not a.get("to") is String or not cart_id(a.to) or a.get("op") not in ["base","level","quality"] or not Tools.digest(a.get("proof")) or not Tools.digest(a.get("seal")) or not Role._exact_int(a.get("fee"),0,1000000000) or not Role._exact_int(a.get("stone"),0,1) or not Role._exact_int(a.get("pct"),1,100) or not Role._exact_int(a.get("div"),1,10000) or not Role._exact_int(a.get("at"),maxi(1,at),Rest.MAX_TIME):return false
		var wanted="840010" if a.op=="base" and i==0 and r.origin=="actual_purchase" else ""
		if cart_id(former) and a.op in ["level","quality"]:
			wanted=Tools.id_for("840",int(former.substr(3,2))+int(a.op=="level"),int(former.right(1))+int(a.op=="quality"))
		if a.to!=wanted or int(a.stone)!=int(a.op=="quality") or verifier.seal(a)!=a.seal:return false
		former=a.to;at=int(a.at)
	return former==held
static func status(p:Dictionary)->Dictionary:
	var q={"ok":true,"cargo":0,"vehicle":"","loaded":false,"blocked":false,"message":""}
	if not p.get("inventory",{}) is Dictionary:return bad("原背包状态异常")
	var held=Tools.hold(p,"840")
	if held=="!" or not cart_record(p,held):return bad("运输车保管记录异常")
	q.vehicle=held
	if not p.has(RAW):return q
	var d=p[RAW]
	if not d is Dictionary or d.size()!=6 or not Role._exact_int(d.get("schema"),1,1) or not Tools.digest(d.get("source")) or not d.get("cargo") is Dictionary or not d.get("until") is Dictionary or d.until.size()>16384 or not Role._exact_int(d.get("last"),0,4102444800) or not d.get("permit") is bool:return bad("原车载记录异常")
	for k in d.until:
		if not k is String or k.length()>150 or not Role._exact_int(d.until[k],0,4102444800):return bad("原车载时间记录异常")
	var total=0
	for k in d.cargo:
		if k not in KEYS or not Role._exact_int(d.cargo[k],1,25000):return bad("原货载数量或物料类别异常")
		total+=int(d.cargo[k])
	if total==0:return q
	if held=="" and total!=1:return bad("无运输车但原货载超过随身1单位")
	if held!="":
		var cap=int(Tools.CAPACITY[int(held.substr(3,2))-1][int(held.right(1))])
		if total>cap:return bad("原车载超过已核运输容量")
		q.cargo=total;q.loaded=true;q.blocked=true;q.message="运输车装有%d单位原料；请步行运输、加工后再使用跳跃、御剑或其它辅助移动。"%total
		return q
	# Official material specifies the *cart*. Optional stricter personal-bag
	# policy is independent and false by default.
	q.cargo=total
	var cfg=config()
	if cfg.is_empty():
		q.blocked=true;q.message="随身原料移动配置无效；请加工或检查配置。"
	elif cfg.block_single_without_cart:
		q.blocked=true;q.message="本机已启用随身原料辅助移动限制；请先加工。"
	return q
static func reason(p:Dictionary)->String:return str(status(p).message)
