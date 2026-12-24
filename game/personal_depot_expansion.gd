extends RefCounted
## Native 40, five 10-slot stages, upper bound 90. Original prices UNKNOWN.
## No network, only earned single-player spirit stones. No default price is supplied.
const Rest=preload("res://game/local_rest.gd")
const Role=preload("res://game/role_creation.gd")
const KEY="kx_personal_depot_expansions_v1"
const WALLET="local_spirit_shop"
const BASE="res://rules/depot_expansion.json"
const LOCAL="user://depot_expansion.local.json"
const RULES="local_prices"
const HOLD="reference_only"
const NATIVE_BASE=40
const NATIVE_END=90
const FILES=["ini/skin/default/GUI.ini","ini/StrRes.ini"]
var d
var source={}
var verified={}
var pending={}
var subject={}
var serial=0
var note=""
static func exact(v,lo,hi)->bool:return Role._exact_int(v,lo,hi)
static func who(p:Dictionary)->Array:
	var r=Role.get_role(p);return [] if r.is_empty() else [str(r.name),str(int(r.school_id)),str(int(r.leader)),str(r.starter_type)]
static func policy()->Dictionary:
	var cfg=JSON.parse_string(FileAccess.get_file_as_string(BASE));var dir=DirAccess.open("user://")
	if not cfg is Dictionary or cfg.get("schema")!="kx.depot-expansion/1" or dir==null or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		var ov=JSON.parse_string(f.get_as_text());if not ov is Dictionary:return {}
		for k in ov:
			if k=="schema" or not cfg.has(k):return {}
			cfg[k]=ov[k]
	if cfg.get("mode") not in [HOLD,RULES]:return {}
	for i in range(1,6):
		if not exact(cfg.get("fee_"+str(i)),0,1000000):return {}
	return cfg
static func history(p:Dictionary)->Dictionary:
	var owner=who(p);if owner.is_empty():return {}
	if not p.has(KEY):return {"v":1,"owner":owner,"orders":[]}
	var h=p[KEY];if not h is Dictionary or h.size()!=3 or not exact(h.get("v"),1,1) or h.get("owner")!=owner or not h.get("orders") is Array or h.orders.size()>5:return {}
	if h.orders.is_empty():return h
	# Read existing wallet; the original wallet's validator is called when making a new charge.
	var w=p.get(WALLET)
	if not w is Dictionary or w.get("owner")!=Rest.owner(p) or not w.get("purchase") is Dictionary or not exact(w.get("spent"),1,1000000000) or not exact(w.get("count"),1,1000000000) or not exact(w.get("balance"),0,1000000000) or not exact(w.get("earned"),0,1000000000) or w.get("earned")!=w.spent+w.balance:return {}
	var total=0;var prev=0;var got={}
	for i in h.orders.size():
		var r=h.orders[i]
		if not r is Dictionary or r.size()!=5 or r.get("kind")!="depot_expand_local" or r.get("id")!=str(i+1) or not exact(r.get("price"),1,1000000) or not exact(r.get("serial"),prev+1,int(w.count)) or not r.get("uid") is String or r.uid.length()!=64 or not r.uid.is_valid_hex_number() or got.has(r.uid):return {}
		got[r.uid]=true;total+=int(r.price);prev=int(r.serial)
		if prev==int(w.count):
			for k in r:
				if w.purchase.get(k)!=r[k]:return {}
	if int(w.spent)<total:return {}
	return h
static func cap(p:Dictionary)->int:
	if not p.has(KEY):
		var w=p.get(WALLET,{})
		if w is Dictionary and w.get("purchase") is Dictionary and w.purchase.get("kind")=="depot_expand_local":return 0
		return NATIVE_BASE
	var v=history(p);return 0 if v.is_empty() else NATIVE_BASE+10*v.orders.size()
static func admitted(p:Dictionary,cfg:Dictionary)->int:
	var old=cap(p)
	# Existing legacy limit stays a strict test throttle if smaller than 40.
	return mini(old,int(cfg.admission_limit)) if int(cfg.admission_limit)<40 else old
func stamps()->Dictionary:
	var res=d.Codec.new();res.root_path=d.root;var info={}
	for file in FILES:
		var f=res._safe_file(Array(file.split("/")));if f=="" or FileAccess.get_size(f)<1 or FileAccess.get_size(f)>8388608:return {}
		info[file]=[f,FileAccess.get_sha256(f)]
	return info
func open(depot)->bool:
	if depot==null:return false
	d=depot;source=stamps()
	if source.size()!=2:return false
	if verified==source:return d.current(true)
	var codec=d.Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var gb=FileAccess.get_file_as_bytes(source[FILES[0]][0]);var sb=FileAccess.get_file_as_bytes(source[FILES[1]][0]);var b=d.block(codec._decode(gb,codec._utf8_probe(gb)),"161-5121");var lines=codec._decode(sb,codec._utf8_probe(sb)).replace("\r","").split("\n")
	if d.kv(b,"Title")!="扩容" or d.kv(b,"AniSection")!="Depot_ExtendBtn" or d.kv(b,"x")!="100" or d.kv(b,"y")!="323":return false
	for row in ["281644=阁下将消耗%d灵石，扩充10格仓库容量，确定吗？","281647=点击扩充10格仓库容量，阁下剩余%d次扩容机会，本次需要%d灵石。"]:
		if lines.count(row)!=1:return false
	if source!=stamps() or not d.current(true):return false
	verified=source.duplicate(true);return true
func cancel():pending={};subject={}
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
func stage(p:Dictionary,site:Callable)->Dictionary:
	cancel()
	if not site.is_valid() or not site.call() or not open(d) or d.blocked(p):return no("未到秦老板柜台或原扩容条款未核。")
	var size_=cap(p);var cfg=policy()
	if size_<40 or size_>=90 or cfg.is_empty():return no("仓位登记异常、已到90格或本机配置无效。")
	if cfg.mode==HOLD:return no("原个人仓40格，每次加10格，最多90格。原价未见；默认只查看，不收费。")
	var stage_no=int((size_-40)/10)+1;var fee=int(cfg["fee_"+str(stage_no)])
	if fee<=0:return no("本档未配置单机灵石价格，不免费扩容。")
	var wallet=load("res://game/local_spirit_shop.gd").ledger(p)
	if wallet.is_empty() or int(wallet.balance)<fee:return no("本机自定价%d灵石；已赚余额不足，未扣。"%fee)
	serial+=1;subject=p;pending={"token":serial,"before":p.duplicate(true),"policy":cfg,"source":source.duplicate(true),"stage":stage_no,"fee":fee}
	return {"ok":true,"token":serial,"message":"本机自定价（非原服价）：%d→%d格，收%d已赚灵石。请再确认。"%[size_,size_+10,fee]}
func commit(p:Dictionary,token:int,site:Callable,write:Callable)->Dictionary:
	if not is_same(subject,p) or pending.get("token")!=token:return no("本次扩容确认已经失效。")
	var q=pending;cancel()
	if not write.is_valid() or not site.is_valid() or not site.call() or p!=q.before or policy()!=q.policy or not open(d) or source!=q.source or d.blocked(p):return no("地点、存档、原表或本机价已变，未付灵石。")
	var mod_=load("res://game/local_spirit_shop.gd");var t=int(Time.get_unix_time_from_system());var pay=mod_.debit_verified(p,str(q.stage),int(q.fee),t)
	if not pay.ok:return pay
	var record=pay.record.purchase;record.kind="depot_expand_local";var out=p.duplicate(true);out[WALLET]=pay.record
	var h=history(p).duplicate(true)
	if h.is_empty() or h.orders.size()!=int(q.stage)-1:return no("扩容序号异常。")
	h.orders.append({"kind":record.kind,"id":record.id,"serial":record.serial,"price":record.price,"uid":record.uid});out[KEY]=h
	if cap(out)!=cap(p)+10 or mod_.ledger(out).is_empty():return no("扣费与角色已开仓位无法对账。")
	var result=write.call(out.duplicate(true))
	if not result is Dictionary or not result.get("ok",false):return no("写盘失败，未扣费，未开仓位。")
	p.clear();p.merge(out,true);return {"ok":true,"message":"实际支付%d本机灵石；现有%d格。"%[int(q.fee),cap(p)]}
