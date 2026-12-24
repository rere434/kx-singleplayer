extends RefCounted
## Independent actual raw22--29 ledger, preserving original first-heaven
## receipt and Earth history. A numerical grade, token, or XP alone grants none.
const Rec=preload("res://game/heaven_ascension_record.gd")
const Role=preload("res://game/role_creation.gd")
const Earth=preload("res://game/immortal_progress_record.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const KEY="local_heaven_progress_v1"
const CURRENT="local_heaven_next_v1"
const SCHEMA="kx.local-heaven-progress/1"
const STAGE="kx.local-heaven-next/1"
const BASE="res://rules/heaven_progress.json"
const OVER="user://heaven_progress.local.json"
const TOKEN="2001995"
const PRICE=200
const MAX_RANK=29
const TITLES=["天仙一阶","天仙二阶","天仙三阶","天仙四阶","天仙五阶","天仙六阶","天仙七阶","天仙八阶","天仙九阶"]
const CAPS=[2358,2594,2853,3138,3452,3797,4177,4595,5054]
const POINTS=[5,5,10,10,15,15,20,20,25]
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func settings()->Dictionary:
	var cfg=Rec.settings(BASE,OVER)
	return cfg if cfg.get("payment_mode")=="guide_contribution" else {}
static func need_level(r:int)->int:return 172+2*(r-21) if r>=21 and r<=MAX_RANK else 0
static func amount(p:Dictionary)->int:
	var inv=p.get("inventory")
	return int(inv.get(TOKEN,0)) if inv is Dictionary and Role._exact_int(inv.get(TOKEN,0),0,999999) else -1
static func fresh_history(owner:Dictionary,src:String,first:Dictionary)->Dictionary:
	return {"schema":SCHEMA,"owner":owner.duplicate(true),"source_sha":src,"first_uid":str(first.purchase.uid),"stages":[]}
static func _valid_stage(p:Dictionary,r,owner:Dictionary,src:String,wallet:Dictionary,target:int,history:bool,prior:Dictionary,seen:Dictionary)->bool:
	var lvl=need_level(target)
	if not r is Dictionary or r.size()!=13 or r.get("schema")!=STAGE or not Earth.owner_matches(r.get("owner"),owner) or r.get("rank_sha")!=src or not Rec.hash_ok(r.get("item_sha")) or r.get("target")!=target or target<22 or target>MAX_RANK or r.get("phase") not in (["ascended"] if history else ["token","ready","pending","failed"]) or not Rec.valid_policy(r.get("policy")) or not r.policy.enabled or not r.policy.allow_local or r.policy.payment_mode!="guide_contribution" or not Role._exact_int(r.get("hero_level"),lvl,1000000) or r.get("yuan_level")!=lvl or int(p.get("level",0))<lvl or not p.get("local_yuanying") is Dictionary or not Role._exact_int(p.local_yuanying.get("level"),lvl,188 if history else lvl) or not Role._exact_int(r.get("time"),1,99999999999) or not r.get("waves") is Array or not r.get("consumed") is bool:return false
	var b=r.get("purchase");var inventory=amount(p)
	if wallet.is_empty() or inventory<0 or not b is Dictionary or b.size()!=10 or b.get("item")!=TOKEN or b.get("currency")!="guide_contribution" or b.get("price")!=PRICE or b.get("serial")!=0 or not Role._exact_int(b.get("baseline"),0,999998) or not Role._exact_int(b.get("earned"),PRICE,int(wallet.earned)) or not Role._exact_int(b.get("spent_before"),0,int(b.get("earned",0))-PRICE) or b.get("spent_after")!=int(b.spent_before)+PRICE or int(wallet.spent)<int(b.spent_after) or not p.get("claimed") is Array or not Role._exact_int(b.get("claim_count"),0,p.claimed.size()) or not Rec.hash_ok(b.get("uid")) or seen.has(b.uid) or b.uid!=Rec.receipt_id(owner,src,r.item_sha,int(r.time),int(b.spent_before),int(b.baseline)):return false
	if not prior.is_empty() and (int(b.spent_before)<int(prior.spent_after) or int(b.earned)<int(prior.earned) or int(b.claim_count)<int(prior.claim_count) or int(r.time)<int(prior.time)):return false
	if r.phase=="token":
		if r.consumed or not r.waves.is_empty() or inventory<int(b.baseline)+1:return false
	else:
		if not r.consumed or (not history and inventory<int(b.baseline)):return false
		if r.phase=="ready" and not r.waves.is_empty():return false
		if r.phase in ["pending","ascended"] and r.waves.size()!=9:return false
		if r.phase=="failed" and (r.policy.retry_on_defeat or r.waves.is_empty() or r.waves.size()>9):return false
		for i in r.waves.size():
			if not Rec._wave(r.waves[i],i,r,r.phase!="failed" or i<r.waves.size()-1):return false
	seen[b.uid]=true;return true
static func status(p:Dictionary,first:Dictionary,owner:Dictionary,src:String)->Dictionary:
	var rank=int(first.get("rank",0))
	if not first.get("ok",false):return no("原天仙首次履历未证。")
	if rank!=Rec.GRADE:
		if p.has(KEY) or p.has(CURRENT):return no("没有真实第一天仙不能借后阶履历。")
		return {"ok":true,"rank":rank,"history":[],"stage":{}}
	var f=first.get("record",{})
	if not f is Dictionary or f.get("phase")!="ascended" or not f.get("purchase") is Dictionary or not Rec.hash_ok(src):return no("缺真实首次天仙晋升与原源身份。")
	var hist=p.get(KEY,fresh_history(owner,src,f))
	if not hist is Dictionary or hist.size()!=5 or hist.get("schema")!=SCHEMA or not Earth.owner_matches(hist.get("owner"),owner) or hist.get("source_sha")!=src or hist.get("first_uid")!=f.purchase.uid or not hist.get("stages") is Array or hist.stages.size()>8 or (p.has(KEY) and hist.stages.is_empty()):return no("天仙后阶历史不是已验证连续真实流水；不覆盖。")
	var wallet=Credit.ledger(p)
	var prior={}
	if f.purchase.currency in ["guide_contribution","local_contribution"]:
		prior=f.purchase.duplicate(true);prior.time=f.time
	var seen={};seen[str(f.purchase.uid)]=true
	for i in hist.stages.size():
		var r=hist.stages[i]
		if not _valid_stage(p,r,owner,src,wallet,22+i,true,prior,seen):return no("天仙第%d阶已付款九战历史校验失败；保留原档。"%(22+i))
		prior=r.purchase.duplicate(true);prior.time=r.time;rank=22+i
	var active={}
	if p.has(CURRENT):
		if rank>=MAX_RANK:return no("真实天仙九阶已到顶，不能借不存在的30。")
		active=p[CURRENT]
		if not _valid_stage(p,active,owner,src,wallet,rank+1,false,prior,seen):return no("当前下一天仙阶付款、原盘或九战记录不符。")
	var cap=need_level(rank+1) if rank<MAX_RANK else need_level(rank)
	if not p.get("local_yuanying") is Dictionary or not Role._exact_int(p.local_yuanying.get("level"),need_level(rank),cap):return no("当前元婴等级超出已有真实仙阶的下一原等级；不授新阶。")
	return {"ok":true,"rank":rank,"history":hist.stages.duplicate(true),"stage":active.duplicate(true)}
static func purchase_candidate(p:Dictionary,e:Dictionary,signature:String,t:int)->Dictionary:
	var cfg=e.get("policy",{});var target=int(e.get("target",{}).get("rank",0));var owner=e.get("owner",{});var src=str(e.get("target",{}).get("sha",""));var lvl=need_level(target);var base=amount(p)
	if not e.get("ok",false) or target<22 or target>MAX_RANK or e.rank.rank!=target-1 or p.has(CURRENT) or not Rec.valid_policy(cfg) or not cfg.enabled or not cfg.allow_local or cfg.payment_mode!="guide_contribution" or not Rec.hash_ok(signature) or not Rec.hash_ok(src) or not Role._exact_int(t,1,99999999999) or not Role._exact_int(p.get("level"),lvl,1000000) or not p.get("local_yuanying") is Dictionary or p.local_yuanying.get("level")!=lvl or base<0 or base>=999999 or not p.get("claimed") is Array:return no("不足实际上一天仙阶、双等级或独立当前购买。")
	var wallet=Credit.ledger(p);var config=Credit.config()
	if wallet.is_empty() or config.is_empty() or not config.enabled or Credit.balance(wallet)<PRICE:return no("须真实师门贡献200；不赠、不重复扣。")
	var before=int(wallet.spent);var receipt={"item":TOKEN,"price":PRICE,"currency":"guide_contribution","baseline":base,"earned":int(wallet.earned),"spent_before":before,"spent_after":before+PRICE,"claim_count":p.claimed.size(),"serial":0,"uid":Rec.receipt_id(owner,src,signature,t,before,base)}
	var record={"schema":STAGE,"owner":owner.duplicate(true),"rank_sha":src,"item_sha":signature,"target":target,"phase":"token","policy":cfg.duplicate(true),"hero_level":int(p.level),"yuan_level":lvl,"purchase":receipt,"consumed":false,"waves":[],"time":t}
	var after=p.duplicate(true);wallet.spent=before+PRICE;after[Credit.KEY]=wallet;after.inventory[TOKEN]=base+1;after[CURRENT]=record
	return {"ok":true,"profile":after,"message":"真实支付官网200师门贡献，购得本次天仙渡劫盘；不授仙阶。"}
