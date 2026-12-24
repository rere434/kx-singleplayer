extends RefCounted
## Independent original raw31--36 qualification only. No raw30 or 37+, no
## auto conversion of previously earned Heaven. Original 200/980 separate.
const Rec=preload("res://game/heaven_ascension_record.gd")
const Role=preload("res://game/role_creation.gd")
const Earth=preload("res://game/immortal_progress_record.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const KEY="local_golden_progress_v1"
const CURRENT="local_golden_next_v1"
const SCHEMA="kx.local-golden-progress/1"
const STAGE="kx.local-golden-next/1"
const BASE="res://rules/golden_progress.json"
const OVER="user://golden_progress.local.json"
const FIRST="2002352"
const DISK="2002353"
const GRADE=31
const MAX_RANK=36
const REQUIREMENTS=[190,192,195,197,199,201]
const CAPS=[5560,6116,6727,7400,8140,8954]
const POINTS=[5,5,10,10,15,15]
const TITLES=["金仙一阶","金仙二阶","金仙三阶","金仙四阶","金仙五阶","金仙六阶"]
const TICKET_PREFIX="local-golden/"
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func valid_policy(p)->bool:return Rec.valid_policy(p) and p.payment_mode in ["source_spirit","guide_contribution","original_either"]
static func settings()->Dictionary:
	var p=Rec.settings(BASE,OVER)
	return p if valid_policy(p) else {}
static func need_level(r:int)->int:return REQUIREMENTS[r-GRADE] if r>=GRADE and r<=MAX_RANK else 0
static func next_rank(r:int)->int:return GRADE if r==29 else r+1 if r in range(GRADE,MAX_RANK) else 0
static func material(r:int)->String:return FIRST if r==GRADE else DISK if r>GRADE and r<=MAX_RANK else ""
static func material_name(r:int)->String:return "飞升令·金仙" if material(r)==FIRST else "金仙渡劫盘"
static func payment_modes(policy:Dictionary,target:int)->Array:
	if not valid_policy(policy) or material(target)=="":return []
	return Rec.payment_modes(policy) if target==GRADE else ["guide_contribution"]
static func price_for(policy:Dictionary,target:int,mode:String)->int:
	if mode not in payment_modes(policy,target):return 0
	return 980 if mode=="source_spirit" else 200
static func amount(p:Dictionary,item:String)->int:
	var inv=p.get("inventory")
	return int(inv.get(item,0)) if item in [FIRST,DISK] and inv is Dictionary and Role._exact_int(inv.get(item,0),0,999999) else -1
static func fresh_history(owner:Dictionary,src:String,heaven_last:Dictionary)->Dictionary:
	return {"schema":SCHEMA,"owner":owner.duplicate(true),"source_sha":src,"heaven_last_uid":str(heaven_last.purchase.uid),"stages":[]}
static func _prior(b:Dictionary,t:int)->Dictionary:
	var q=b.duplicate(true);q.time=t;return q
static func _valid_stage(p:Dictionary,r,owner:Dictionary,src:String,target:int,history:bool,prior:Dictionary,seen:Dictionary,previous_time:int)->bool:
	var lvl=need_level(target);var item=material(target);var inventory=amount(p,item)
	if lvl==0 or inventory<0 or not r is Dictionary or r.size()!=13 or r.get("schema")!=STAGE or not Earth.owner_matches(r.get("owner"),owner) or r.get("rank_sha")!=src or not Rec.hash_ok(r.get("item_sha")) or r.get("target")!=target or r.get("phase") not in (["ascended"] if history else ["token","ready","pending","failed"]) or not valid_policy(r.get("policy")) or not r.policy.enabled or not r.policy.allow_local or not Role._exact_int(r.get("hero_level"),lvl,1000000) or r.get("yuan_level")!=lvl or int(p.get("level",0))<lvl or not p.get("local_yuanying") is Dictionary or not Role._exact_int(p.local_yuanying.get("level"),lvl,201 if history else lvl) or not Role._exact_int(r.get("time"),maxi(1,previous_time),99999999999) or not r.get("waves") is Array or not r.get("consumed") is bool:return false
	var b=r.get("purchase")
	if not b is Dictionary:return false
	var channel=str(b.get("currency",""));var price=price_for(r.policy,target,channel);var wallet=Rec.payment_ledger(p,channel)
	if price<1 or wallet.is_empty() or b.size()!=10 or b.get("item")!=item or b.get("price")!=price or not Role._exact_int(b.get("baseline"),0,999998) or not Role._exact_int(b.get("earned"),price,int(wallet.earned)) or not Role._exact_int(b.get("spent_before"),0,int(b.get("earned",0))-price) or b.get("spent_after")!=int(b.spent_before)+price or int(wallet.spent)<int(b.spent_after) or not p.get("claimed") is Array or not Role._exact_int(b.get("claim_count"),0,p.claimed.size()) or not Rec.hash_ok(b.get("uid")) or seen.has(b.uid):return false
	var prev=prior.get(channel,{})
	if not prev.is_empty() and (int(b.spent_before)<int(prev.spent_after) or int(b.earned)<int(prev.earned) or int(b.claim_count)<int(prev.claim_count) or int(r.time)<int(prev.time)):return false
	if channel=="source_spirit":
		if target!=GRADE or not Role._exact_int(b.get("serial"),1,int(wallet.count)) or (not prev.is_empty() and int(b.serial)<=int(prev.serial)):return false
		if int(b.serial)==int(wallet.count):
			var last=wallet.purchase
			if last.get("id")!=item or last.get("price")!=price or last.get("serial")!=b.serial or last.get("uid")!=b.uid or last.get("time")!=r.time:return false
	elif channel!="guide_contribution" or b.get("serial")!=0 or b.uid!=Rec.receipt_id(owner,src,r.item_sha,int(r.time),int(b.spent_before),int(b.baseline)):return false
	if r.phase=="token":
		if r.consumed or not r.waves.is_empty() or inventory<int(b.baseline)+1:return false
	else:
		if not r.consumed or (not history and inventory<int(b.baseline)):return false
		if r.phase=="ready" and not r.waves.is_empty():return false
		if r.phase in ["pending","ascended"] and r.waves.size()!=9:return false
		if r.phase=="failed" and (r.policy.retry_on_defeat or r.waves.is_empty() or r.waves.size()>9):return false
		for i in r.waves.size():
			if not Rec._wave(r.waves[i],i,r,r.phase!="failed" or i<r.waves.size()-1,TICKET_PREFIX):return false
	seen[b.uid]=true;return true
static func status(p:Dictionary,heaven:Dictionary,first:Dictionary,owner:Dictionary,src:String)->Dictionary:
	var rank=int(heaven.get("rank",0))
	if not heaven.get("ok",false):return no("前一真实天仙履历不符。")
	if rank!=29:
		if p.has(KEY) or p.has(CURRENT):return no("未完整真实天仙九阶，不承认金仙记录。")
		return {"ok":true,"rank":rank,"history":[],"stage":{}}
	var earlier=heaven.get("history",[])
	if not earlier is Array or earlier.size()!=8 or not heaven.get("stage",{}).is_empty() or not first.get("purchase") is Dictionary or not Rec.hash_ok(src):return no("真实天仙历史不是已完成首阶及八次全部实际后阶。")
	var hist=p.get(KEY,fresh_history(owner,src,earlier.back()))
	if not hist is Dictionary or hist.size()!=5 or hist.get("schema")!=SCHEMA or not Earth.owner_matches(hist.get("owner"),owner) or hist.get("source_sha")!=src or hist.get("heaven_last_uid")!=earlier.back().purchase.uid or not hist.get("stages") is Array or hist.stages.size()>6 or (p.has(KEY) and hist.stages.is_empty()):return no("独立金仙历史或前一天仙原身份不符；不覆盖。")
	var prior={};var seen={};seen[str(first.purchase.uid)]=true
	if first.purchase.currency=="source_spirit":prior.source_spirit=_prior(first.purchase,int(first.time))
	for e in earlier:
		seen[str(e.purchase.uid)]=true;prior.guide_contribution=_prior(e.purchase,int(e.time))
	var last_time=int(earlier.back().time)
	for i in hist.stages.size():
		var r=hist.stages[i];var target=GRADE+i
		if not _valid_stage(p,r,owner,src,target,true,prior,seen,last_time):return no("金仙真实第%d阶九胜/实际付款或身份不符。"%target)
		prior[str(r.purchase.currency)]=_prior(r.purchase,int(r.time));last_time=int(r.time);rank=target
	var active={}
	if p.has(CURRENT):
		var target=next_rank(rank)
		if target==0:return no("已到官网明证金仙六阶；37及以上锁定。")
		active=p[CURRENT]
		if not _valid_stage(p,active,owner,src,target,false,prior,seen,last_time):return no("当前金仙唯一原令/盘、实付款与本轮记录不符。")
	var cap=need_level(next_rank(rank)) if next_rank(rank)>0 else need_level(rank)
	var minimum=188 if rank==29 else need_level(rank)
	if not p.get("local_yuanying") is Dictionary or not Role._exact_int(p.local_yuanying.get("level"),minimum,cap):return no("元婴不能越过已真实所得阶段的下一原等级。")
	return {"ok":true,"rank":rank,"history":hist.stages.duplicate(true),"stage":active.duplicate(true)}
static func purchase_candidate(p:Dictionary,e:Dictionary,signature:String,t:int,mode:String)->Dictionary:
	var cfg=e.get("policy",{});var target=int(e.get("target",{}).get("rank",0));var owner=e.get("owner",{});var src=str(e.get("target",{}).get("sha",""));var lvl=need_level(target);var item=material(target);var base=amount(p,item);var price=price_for(cfg,target,mode)
	if not e.get("ok",false) or lvl==0 or target!=next_rank(int(e.rank.rank)) or p.has(CURRENT) or price<1 or not valid_policy(cfg) or not cfg.enabled or not cfg.allow_local or not Rec.hash_ok(signature) or not Rec.hash_ok(src) or not Role._exact_int(t,1,99999999999) or not Role._exact_int(p.get("level"),lvl,1000000) or not p.get("local_yuanying") is Dictionary or p.local_yuanying.get("level")!=lvl or base<0 or base>=999999 or not p.get("claimed") is Array:return no("不能跳过前真仙阶、物品、付款路线或双等级。")
	var wallet=Rec.payment_ledger(p,mode)
	if wallet.is_empty() or int(wallet.earned)-int(wallet.spent)<price:return no("须真实余额%d%s。"%[price,Rec.payment_label(mode)])
	var before=int(wallet.spent);var serial=0;var uid="";var after=p.duplicate(true)
	if mode=="source_spirit":
		var shop=load("res://game/local_spirit_shop.gd");var conf=shop.config()
		if conf.is_empty() or not conf.enabled:return no("原商城灵石渠道未启用。")
		var pay=shop.debit_verified(p,item,price,t)
		if not pay.ok:return pay
		after[shop.KEY]=pay.record;uid=str(pay.record.purchase.uid);serial=int(pay.record.count)
	else:
		var conf=Credit.config()
		if conf.is_empty() or not conf.enabled:return no("师门贡献渠道关闭。")
		wallet.spent=before+price;after[Credit.KEY]=wallet;uid=Rec.receipt_id(owner,src,signature,t,before,base)
	var receipt={"item":item,"price":price,"currency":mode,"baseline":base,"earned":int(wallet.earned),"spent_before":before,"spent_after":before+price,"claim_count":p.claimed.size(),"serial":serial,"uid":uid}
	after[CURRENT]={"schema":STAGE,"owner":owner.duplicate(true),"rank_sha":src,"item_sha":signature,"target":target,"phase":"token","policy":cfg.duplicate(true),"hero_level":int(p.level),"yuan_level":lvl,"purchase":receipt,"consumed":false,"waves":[],"time":t};after.inventory[item]=base+1
	return {"ok":true,"profile":after,"message":"真实支付%d%s购得唯一%s；仍为前一真实仙阶。"%[price,Rec.payment_label(mode),material_name(target)]}
