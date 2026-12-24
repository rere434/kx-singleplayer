extends RefCounted
## Separate first-heaven contract; original raw grade 21, not nonexistent
## 20. This is an explicit local substitute, not the original server's waves.
## No dependency on Yuan.status or GP.authority (prevents authority recursion).
const Role=preload("res://game/role_creation.gd")
const Earth=preload("res://game/immortal_progress_record.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const KEY="local_heaven_ascension_v1"
const SCHEMA="kx.local-heaven-ascension/1"
const BASE="res://rules/heaven_ascension.json"
const OVER="user://heaven_ascension.local.json"
const TOKEN="2001994"
const SPIRIT_PRICE=980
const GUIDE_CONTRIBUTION_PRICE=200
const GUIDE_URL="https://kx.99.com/guide/task/talisman507.shtml"
const GRADE=21
const LEVEL=172
const CAP=2358
const POINTS=5
const RECOVERY=19
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func hash_ok(s)->bool:
	if not s is String or s.length()!=64:return false
	for c in s:
		if not c in "0123456789abcdef":return false
	return true
static func valid_policy(p)->bool:
	if not p is Dictionary or p.size()!=19 or p.get("schema")!="kx.local-heaven-policy/1":return false
	for k in ["enabled","allow_local","require_earth_allocated","retry_on_defeat"]:
		if not p.get(k) is bool:return false
	if p.get("payment_mode") not in ["source_spirit","guide_contribution","original_either","local_contribution"] or not Role._exact_int(p.get("local_contribution_price"),1,1000000):return false
	if p.get("between_waves") not in ["carry","refill"] or p.get("lightning_basis") not in ["max","current"]:return false
	for trio in [["hp_base",1,100000],["hp_step",0,10000],["atk_base",1,10000],["atk_step",0,2000],["def_base",1,10000],["def_step",0,2000],["spd",1,1000],["mp",1,10000]]:
		if not Role._exact_int(p.get(trio[0]),trio[1],trio[2]):return false
	if int(p.hp_base)+8*int(p.hp_step)>100000 or int(p.atk_base)+8*int(p.atk_step)>100000 or int(p.def_base)+8*int(p.def_step)>100000:return false
	for k in ["counts","lightning"]:
		var a=p.get(k)
		if not a is Array or a.size()!=9:return false
		for n in a:
			if not Role._exact_int(n,1 if k=="counts" else 0,10 if k=="counts" else 100):return false
	return true
static func settings(base:String=BASE,override_path:String=OVER)->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(base))
	if not valid_policy(p):return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(override_path.get_file()) or d.dir_exists(override_path.get_file()):return {}
	if FileAccess.file_exists(override_path):
		var h=FileAccess.open(override_path,FileAccess.READ)
		if h==null or h.get_length()>8192:return {}
		var q=JSON.parse_string(h.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not p.has(k):return {}
			p[k]=q[k]
	return p if valid_policy(p) else {}
static func material_sha(s:Dictionary)->String:return JSON.stringify(s,"",true).sha256_text()
static func amount(p:Dictionary)->int:
	var a=p.get("inventory")
	if not a is Dictionary or not Role._exact_int(a.get(TOKEN,0),0,999999):return -1
	return int(a.get(TOKEN,0))
static func receipt_id(owner:Dictionary,source:String,item:String,time:int,spent:int,baseline:int)->String:
	return JSON.stringify([str(owner.name),int(owner.school),int(owner.leader),source,item,time,spent,baseline]).sha256_text()
static func payment_modes(policy:Dictionary)->Array:
	var choice=str(policy.get("payment_mode",""))
	return ["source_spirit","guide_contribution"] if choice=="original_either" else [choice] if choice in ["source_spirit","guide_contribution","local_contribution"] else []
static func permits(policy:Dictionary,mode:String)->bool:return mode in payment_modes(policy)
static func price_for(policy:Dictionary,mode:String="")->int:
	var actual=str(policy.get("payment_mode","")) if mode=="" else mode
	if not permits(policy,actual):return 0
	if actual=="source_spirit":return SPIRIT_PRICE
	if actual=="guide_contribution":return GUIDE_CONTRIBUTION_PRICE
	return int(policy.get("local_contribution_price",0))
static func payment_label(mode:String)->String:
	return "原商城灵石" if mode=="source_spirit" else "官网师门贡献" if mode=="guide_contribution" else "明确本机贡献（非原价）"

static func payment_ledger(p:Dictionary,mode:String)->Dictionary:
	if mode=="source_spirit":
		# Dynamic load: Spirit Mall has its own consumer integration; avoid a
		# static authority/consumer dependency loop. Pure read, no file writes.
		return load("res://game/local_spirit_shop.gd").ledger(p)
	if mode in ["guide_contribution","local_contribution"]:return Credit.ledger(p)
	return {}
static func buy_candidate(p:Dictionary,owner:Dictionary,source:String,item:String,policy:Dictionary,t:int,selected_mode:String="")->Dictionary:
	var base=amount(p)
	if not p.get("claimed") is Array or not p.get("local_yuanying") is Dictionary or p.local_yuanying.get("level")!=LEVEL or not Role._exact_int(p.get("level"),LEVEL,1000000) or not Earth.owner_matches(owner,owner):return no("天仙原本人双172或实际收据记录不符。")
	if p.has(KEY) or base<0 or base>=999999 or not valid_policy(policy) or not policy.enabled or not policy.allow_local or not hash_ok(source) or not hash_ok(item) or not Role._exact_int(t,1,99999999999):return no("只有合法新天仙购买才可发实际原令。")
	var mode=str(policy.payment_mode) if selected_mode=="" else selected_mode;var price=price_for(policy,mode)
	if price<1:return no("须明确选择经过核验的灵石或师门贡献路径。")
	var ledger=payment_ledger(p,mode)
	if ledger.is_empty() or int(ledger.earned)-int(ledger.spent)<price:return no("须有实际已赚%d%s，不赠。"%[price,payment_label(mode)])
	var after=p.duplicate(true);var spent=int(ledger.spent);var serial=0;var uid=""
	if mode=="source_spirit":
		var mall=load("res://game/local_spirit_shop.gd");var config=mall.config()
		if config.is_empty() or not config.enabled:return no("原灵石渠道未启用。")
		var debit=mall.debit_verified(p,TOKEN,SPIRIT_PRICE,t)
		if not debit.ok:return debit
		after[mall.KEY]=debit.record;serial=int(debit.record.count);uid=str(debit.record.purchase.uid)
	else:
		var c=Credit.config()
		if c.is_empty() or not c.enabled:return no("师门贡献渠道未启用。")
		var updated=ledger.duplicate(true);updated.spent=spent+price;after[Credit.KEY]=updated
		uid=receipt_id(owner,source,item,t,spent,base)
	var rec={"schema":SCHEMA,"owner":owner.duplicate(true),"rank_sha":source,"item_sha":item,"target":GRADE,"phase":"token","policy":policy.duplicate(true),"hero_level":int(p.level),"yuan_level":int(p.local_yuanying.level),"purchase":{"item":TOKEN,"price":price,"currency":mode,"baseline":base,"earned":int(ledger.earned),"spent_before":spent,"spent_after":spent+price,"claim_count":p.claimed.size(),"serial":serial,"uid":uid},"consumed":false,"waves":[],"time":t}
	after[KEY]=rec;after.inventory[TOKEN]=base+1
	return {"ok":true,"profile":after,"message":"已真实购得一件飞升令·天仙。"+("原表980灵石。" if mode=="source_spirit" else "官网兑换价200师门贡献。" if mode=="guide_contribution" else "本机明确贡献%d（非原价）。"%price)}
static func _wave(q,index:int,r:Dictionary,win:bool,prefix:String="local-heaven/")->bool:
	if not q is Dictionary or q.size()!=7 or q.get("index")!=index+1 or q.get("ticket")!=prefix+str(r.purchase.uid)+"/"+str(index+1) or q.get("result")!=("win" if win else "lose") or not Role._exact_int(q.get("rounds"),1,10000) or q.get("lightning_pct")!=r.policy.lightning[index] or not Role._exact_int(q.get("actual_lightning_loss"),0,4000000000) or (q.lightning_pct==0 and q.actual_lightning_loss!=0) or not q.get("foes") is Array or q.foes.size()!=int(r.policy.counts[index]):return false
	var expected_hp=int(r.policy.hp_base)+index*int(r.policy.hp_step);var alive=false
	for a in q.foes:
		if not a is Dictionary or a.size()!=4 or not a.get("type") is String or not a.type.is_valid_int() or not a.get("body") is String or not a.body.begins_with("monster_") or not a.body.trim_prefix("monster_").is_valid_int() or a.get("start_hp")!=expected_hp or not Role._exact_int(a.get("final_hp"),0,expected_hp):return false
		alive=alive or a.final_hp>0
	return alive!=win
static func status(p:Dictionary,earth:Dictionary,owner:Dictionary,source_sha:String)->Dictionary:
	if not p.has(KEY):return {"ok":true,"exists":false,"rank":earth.get("rank",0)}
	var r=p[KEY];var base=amount(p)
	if not p.get("claimed") is Array or not earth.ok or earth.rank!=19 or earth.history.size()!=8 or not r is Dictionary or r.size()!=13 or r.get("schema")!=SCHEMA or not Earth.owner_matches(r.get("owner"),owner) or r.get("rank_sha")!=source_sha or not hash_ok(r.get("rank_sha")) or not hash_ok(r.get("item_sha")) or r.get("target")!=GRADE or r.get("phase") not in ["token","ready","pending","ascended","failed"] or not valid_policy(r.get("policy")) or not r.policy.enabled or not r.policy.allow_local or not Role._exact_int(r.get("hero_level"),LEVEL,1000000) or r.get("yuan_level")!=LEVEL or not Role._exact_int(p.get("level"),LEVEL,1000000) or not p.get("local_yuanying") is Dictionary or not Role._exact_int(p.local_yuanying.get("level"),LEVEL,201 if r.phase=="ascended" else LEVEL) or not Role._exact_int(r.get("time"),1,99999999999) or base<0 or not r.get("waves") is Array or not r.get("consumed") is bool:return no("独立天仙原资格、实际贡献账或流水不符；不降阶、不覆盖。")
	var b=r.get("purchase")
	if not b is Dictionary:return no("天仙令真实付款收据不一致。")
	var mode=str(b.get("currency",""));var price=price_for(r.policy,mode)
	if price<1:return no("天仙令付款渠道不属于其已存真实政策。")
	var ledger=payment_ledger(p,mode)
	if ledger.is_empty() or not b is Dictionary or b.size()!=10 or b.get("item")!=TOKEN or b.get("currency")!=mode or b.get("price")!=price or not Role._exact_int(b.get("baseline"),0,999998) or not Role._exact_int(b.get("earned"),price,int(ledger.earned)) or not Role._exact_int(b.get("spent_before"),0,int(b.get("earned",0))-price) or b.get("spent_after")!=int(b.spent_before)+price or int(ledger.spent)<int(b.spent_after) or not Role._exact_int(b.get("claim_count"),0,p.claimed.size()) or not hash_ok(b.get("uid")):return no("天仙令真实付款收据不一致；不晋升。")
	if mode=="source_spirit":
		if not Role._exact_int(b.get("serial"),1,int(ledger.count)):return no("商城真实付款序列不符。")
		if int(b.serial)==int(ledger.count):
			var last=ledger.purchase
			if last.get("id")!=TOKEN or last.get("price")!=SPIRIT_PRICE or last.get("serial")!=b.serial or last.get("uid")!=b.uid or last.get("time")!=r.time:return no("最近原980灵石付款唯一凭证不符。")
	elif b.get("serial")!=0 or b.get("uid")!=receipt_id(owner,r.rank_sha,r.item_sha,int(r.time),int(b.spent_before),int(b.baseline)):return no("独立本机贡献付款收据不符。")
	if r.phase=="token":
		if r.consumed or not r.waves.is_empty() or base<int(b.baseline)+1:return no("实际本次天仙令不存在，不能冒用。")
	else:
		if not r.consumed:return no("本次实际天仙令未消耗。")
		if r.phase!="ascended" and base<int(b.baseline):return no("原库存基线不符。")
		if r.phase=="ready" and not r.waves.is_empty():return no("待战不能提前填胜场。")
		if r.phase in ["pending","ascended"] and r.waves.size()!=9:return no("真实九胜未齐，未授资格。")
		if r.phase=="failed" and (r.policy.retry_on_defeat or r.waves.is_empty() or r.waves.size()>9):return no("真正失败锁流水不符。")
		for i in r.waves.size():
			var win=r.phase!="failed" or i<r.waves.size()-1
			if not _wave(r.waves[i],i,r,win):return no("九战实际编号、敌方原身份或结果不符；未授资格。")
	return {"ok":true,"exists":true,"rank":GRADE if r.phase=="ascended" else 19,"record":r.duplicate(true)}
