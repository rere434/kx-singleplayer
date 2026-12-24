extends RefCounted
## Independent daily actual practice receipts; never infer these free,
## special or potential points from the player's Earth/Heaven/Golden grade.
const Facts=preload("res://game/active_practice_facts.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Rest=preload("res://game/local_rest.gd")
const KEY="local_active_practice_v1"
const BASE="res://rules/active_practice.json"
const OVER="user://active_practice.local.json"
const SCHEMA="kx.local-active-practice/1"
const MAX_HISTORY=124
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func cfg_valid(q)->bool:
	return q is Dictionary and q.size()==5 and q.get("schema")=="kx.local-active-practice-policy/1" and q.get("enabled") is bool and q.get("allow_local") is bool and q.get("higher_heaven_catchup") is bool and Role._exact_int(q.get("day_offset_minutes"),-720,840)
static func settings()->Dictionary:
	var q=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not cfg_valid(q):return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var x=JSON.parse_string(f.get_as_text())
		if not x is Dictionary:return {}
		for k in x:
			if k=="schema" or not q.has(k):return {}
			q[k]=x[k]
	return q if cfg_valid(q) else {}
static func day(t:int,offset:int)->int:return floori(float(t+offset*60)/86400.0)
static func vector(v)->bool:
	return v is Array and v.size()==20 and v.all(func(n):return Role._exact_int(n,0,10))
static func empty_vector()->Array:
	var a=[];a.resize(20);a.fill(0);return a
static func sum(v:Array)->int:
	var n=0
	for x in v:n+=int(x)
	return n
static func amount(p:Dictionary,item:String)->int:
	var inv=p.get("inventory")
	return int(inv.get(item,0)) if inv is Dictionary and Role._exact_int(inv.get(item,0),0,999999) else -1
static func blank(owner:Dictionary,rank_sha:String,offset:int)->Dictionary:
	return {"schema":SCHEMA,"owner":owner.duplicate(true),"source_sha":Facts.canonical_signature(),"rank_sha":rank_sha,"day_offset":offset,"history":[],"allocated":empty_vector(),"active":{}}
static func valid_rank(r:int)->bool:return r in range(11,20) or r in range(21,30) or r in range(31,37)
static func options(tier:String,rank:int,free:int,special:int,allocated:int,potential:int,catchup:bool)->Array:
	if not valid_rank(rank) or not Role._exact_int(free,0,9) or not Role._exact_int(special,0,100) or not Role._exact_int(allocated,0,special) or not Role._exact_int(potential,0,15):return []
	if tier=="earth":
		var out=[]
		if free<9:out.append("free")
		if special<50:out.append("special")
		return out
	if tier=="heaven" and ((rank>=21 and rank<=29) or (rank>=31 and catchup)) and special>=50 and special<100 and allocated>=50:return ["special"]
	if tier=="golden" and rank>=31 and special==100 and allocated==100 and potential<15:return ["potential"]
	return []
static func uid(owner:Dictionary,src:String,tier:String,item:String,t:int,spent:int,base:int,claimed:int)->String:
	return JSON.stringify([str(owner.name),int(owner.school),int(owner.leader),src,tier,item,t,spent,base,claimed],"",true).sha256_text()
static func _payment(p:Dictionary,q,owner:Dictionary,src:String,current_rank:int,wallet:Dictionary,last:Dictionary,last_time:int,seen:Dictionary)->bool:
	if not q is Dictionary or q.size()!=14 or not Facts.MATERIALS.has(q.get("tier")) or not Role._exact_int(q.get("rank"),11,36) or not valid_rank(int(q.rank)) or int(q.rank)>current_rank or not q.get("catchup") is bool or not Role._exact_int(q.get("time"),maxi(1,last_time),Rest.MAX_TIME) or wallet.is_empty():return false
	var tier=str(q.tier);var m=Facts.MATERIALS[tier];var price=int(m.price)
	if q.get("item")!=m.id or q.get("item_sha")!=Facts.item_signature(tier) or q.get("price")!=price or q.get("currency")!="guide_contribution" or not Role._exact_int(q.get("baseline"),0,999998) or not Role._exact_int(q.get("earned"),price,int(wallet.earned)) or not Role._exact_int(q.get("spent_before"),0,int(q.earned)-price) or q.get("spent_after")!=int(q.spent_before)+price or int(wallet.spent)<int(q.spent_after) or not p.get("claimed") is Array or not Role._exact_int(q.get("claim_count"),1,p.claimed.size()) or q.get("uid")!=uid(owner,src,tier,str(q.item_sha),int(q.time),int(q.spent_before),int(q.baseline),int(q.claim_count)) or seen.has(q.uid):return false
	if not last.is_empty() and (int(q.spent_before)<int(last.spent_after) or int(q.earned)<int(last.earned) or int(q.claim_count)<int(last.claim_count)):return false
	seen[q.uid]=true;return true
static func status(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"ok":true,"exists":false,"free":0,"special":0,"potential":0,"allocated":empty_vector(),"allocated_total":0,"reserve":0,"last_day":-1,"last_time":0,"record":{}}
	var a=p[KEY];var role=Yuan.owner(p);var real=Rank.effective_status(p);var wallet=Credit.ledger(p)
	if not real.ok or role.is_empty() or not a is Dictionary or a.size()!=8 or a.get("schema")!=SCHEMA or not Yuan.owner_matches(a.get("owner"),role) or a.get("source_sha")!=Facts.canonical_signature() or a.get("rank_sha")!=real.record.source_sha or not Role._exact_int(a.get("day_offset"),-720,840) or not a.get("history") is Array or a.history.size()>MAX_HISTORY or not vector(a.get("allocated")) or not a.get("active") is Dictionary or (a.history.is_empty() and a.active.is_empty()):return no("历练真实本人、原来源、独立收据或日账异常；不覆盖。")
	var free=0;var special=0;var potential=0;var spent=0;var last_day=-1;var last_time=0;var last={};var seen={}
	for r in a.history:
		if not r is Dictionary or r.size()!=5 or not _payment(p,r.get("purchase"),role,a.rank_sha,int(real.rank),wallet,last,last_time,seen) or not Role._exact_int(r.get("completed"),int(r.purchase.time),Rest.MAX_TIME) or r.get("day")!=day(int(r.completed),int(a.day_offset)) or int(r.day)<=last_day or not Role._exact_int(r.get("allocated_before"),spent,special):return no("每日实际历练付款、消耗/分配或唯一编号不符。")
		var q=r.purchase;spent=int(r.allocated_before)
		if r.get("reward") not in options(str(q.tier),int(q.rank),free,special,spent,potential,bool(q.catchup)):return no("历练收据超出真实原分期或次数，禁止冒领。")
		match r.reward:
			"free":free+=1
			"special":special+=1
			"potential":potential+=1
		last=q;last_time=int(r.completed);last_day=int(r.day)
	var allocated=sum(a.allocated)
	if allocated<spent or allocated>special:return no("特殊属性实际已配超出实赚或旧已配丢失。")
	if not a.active.is_empty():
		var q=a.active
		if not _payment(p,q,role,a.rank_sha,int(real.rank),wallet,last,last_time,seen) or day(int(q.time),int(a.day_offset))<=last_day or amount(p,str(q.item))<int(q.baseline)+1 or options(str(q.tier),int(q.rank),free,special,allocated,potential,bool(q.catchup)).is_empty():return no("当前唯一已付原法宝或当前可领状态不符；不消费。")
	return {"ok":true,"exists":true,"free":free,"special":special,"potential":potential,"allocated":a.allocated.duplicate(),"allocated_total":allocated,"reserve":special-allocated,"last_day":last_day,"last_time":last_time,"record":a.duplicate(true)}
static func free_total(p:Dictionary)->int:
	var s=status(p);return int(s.free) if s.ok else -1
static func cooking_score(p:Dictionary)->int:
	var s=status(p)
	if not s.ok:return -1
	var n=0
	for id in Facts.COOK_IDS:n+=int(s.allocated[id])
	return n
static func allocate_candidate(p:Dictionary,delta:Array)->Dictionary:
	var s=status(p)
	if not s.ok:return s
	if not s.exists or not vector(delta) or sum(delta)<1 or sum(delta)>int(s.reserve):return no("不能超出实际已赚的未分配特殊点，或未选择。")
	var a=s.record
	for i in 20:
		if int(a.allocated[i])+int(delta[i])>10:return no("各原特殊属性最多10次，不重复发。")
		a.allocated[i]=int(a.allocated[i])+int(delta[i])
	var out=p.duplicate(true);out[KEY]=a
	var result=status(out)
	return {"ok":true,"profile":out,"message":"真实分配%d个特属性点；不改变基础五维、已赚自由点或潜力。"%sum(delta)} if result.ok else result
