extends RefCounted
## Optional offline exchange; NEVER reads or creates any online, gift or recharge balance.
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const ID="2010024"
const KEY="local_golden_purse_v1"
const NAME="梦幻黄金袋"
const FACE=5000000
const COST=70
# Conservative common wallet bound: egg hatching alone has this lower cap.
const MAX_SILVER=100000000
const BASE="res://rules/golden_purse.json"
const LOCAL="user://golden_purse.local.json"
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func n(v,l:int,h:int)->bool:return Role._exact_int(v,l,h)
static func config()->Dictionary:
	var d=DirAccess.open("user://");var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()) or not c is Dictionary or c.get("schema")!="kx.golden-purse/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k not in ["allow_earned_spirit","silver_divisor"]:return {}
			c[k]=v[k]
	if not c.get("allow_earned_spirit") is bool or not n(c.get("silver_divisor"),1,FACE):return {}
	c.silver_divisor=int(c.silver_divisor)
	return c
static func exact(svc)->bool:
	var r=svc.goods.get(ID,{})
	return r.get("id")==ID and r.get("szName")==NAME and r.get("price")==COST and r.get("stack")==0 and r.get("uAmountLimit")=="1" and r.get("ucUseRule")=="4" and r.get("uIDAction")=="8000656" and r.get("uPrice")=="0" and r.get("unMonopoly")=="0" and r.get("usRequiredLevel")=="0" and r.get("ucRequiredSex")=="0" and r.get("ucRequiredProfession")=="0" and r.get("unReqStatus")=="0" and r.get("gift_forbidden")==true and r.get("list")==[{"cat":"404","flags":16,"old":0}] and str(r.get("strDesc","")).contains("不可使用灵石赠购买") and str(r.get("strDesc","")).contains("500万两") and str(r.get("strDesc","")).contains("右键点击打开")
static func note(c:Dictionary)->String:
	if c.is_empty():return "本机黄金袋参数无效，不扣款。"
	return "原袋500万两；原价70灵石，禁用赠灵石。本机实际战斗所得灵石替代为单机选项，%s。"%("已启用：本次购袋核定可兑%d普通银（÷%d）；买后需右键确认。" % [FACE/int(c.silver_divisor),c.silver_divisor] if c.allow_earned_spirit else "默认关闭，只可查看")
static func state(p:Dictionary,w:Dictionary)->Dictionary:
	var o=Rest.owner(p)
	if o=="" or w.is_empty() or w.get("owner")!=o or not p.get("inventory") is Dictionary:return {}
	var held=p.inventory.get(ID,0)
	if not n(held,0,1):return {}
	if not p.has(KEY):return {"schema":1,"owner":o,"issued":0,"opened":0,"ticket":{}} if held==0 else {}
	var a=p[KEY]
	if not a is Dictionary or a.size()!=5 or a.get("schema")!=1 or a.get("owner")!=o or not n(a.get("issued"),1,1000000) or not n(a.get("opened"),0,int(a.issued)) or a.issued-a.opened!=held or int(w.spent)<int(a.issued)*COST or not a.get("ticket") is Dictionary:return {}
	var t:Dictionary=a.ticket
	if t.size()!=7 or t.get("id")!=ID or t.get("price")!=COST or not n(t.get("serial"),int(a.issued),int(w.count)) or not n(t.get("time"),1,int(w.last)) or not n(t.get("divisor"),1,FACE) or not n(t.get("payout"),1,FACE) or int(t.payout)!=FACE/int(t.divisor) or not t.get("uid") is String or t.uid.length()!=64 or not t.uid.is_valid_hex_number():return {}
	if t.serial==w.count:
		for k in ["id","price","serial","time","uid"]:
			if w.purchase.get(k)!=t.get(k):return {}
	return a.duplicate(true)
static func can_buy(p:Dictionary,svc)->Dictionary:
	var c=config()
	if not c.get("allow_earned_spirit",false) or not exact(svc):return no(note(c))
	var w=svc.ledger(p);var s=state(p,w)
	if s.is_empty() or s.issued>=1000000 or s.opened!=s.issued:return no("仅按本人有效签发账购一袋；先开完已有袋。")
	if not n(p.get("gold"),0,MAX_SILVER-FACE/int(c.silver_divisor)):return no("兑付将超出本机银两安全上限，不先扣灵石。")
	return {"ok":true,"divisor":int(c.silver_divisor)}
static func issue(p:Dictionary,svc,w:Dictionary,divisor:int)->Dictionary:
	var q=can_buy(p,svc);var old=svc.ledger(p)
	if not q.ok or q.divisor!=divisor or w.is_empty() or w.get("owner")!=old.owner or w.get("balance")!=int(old.balance)-COST or w.get("spent")!=int(old.spent)+COST or w.get("count")!=int(old.count)+1 or w.get("earned")!=old.earned or w.purchase.get("id")!=ID or w.purchase.get("price")!=COST:return no("原70与本机签发确认不符；不扣款。")
	var s=state(p,old);var a=p.duplicate(true);s.issued=int(s.issued)+1;s.ticket=w.purchase.duplicate(true);s.ticket.divisor=divisor;s.ticket.payout=FACE/divisor
	a.inventory[ID]=1;a[KEY]=s;a[svc.KEY]=w.duplicate(true)
	if state(a,svc.ledger(a)).is_empty():return no("黄金袋入账核验失败。")
	return {"ok":true,"profile":a}
static func redemption(p:Dictionary,svc)->Dictionary:
	var c=config();var w=svc.ledger(p);var s=state(p,w)
	if not c.get("allow_earned_spirit",false) or not svc.fresh(true) or not exact(svc):return no("原货位或本机黄金袋未启用；旧袋不变。")
	if s.is_empty() or int(s.issued)-int(s.opened)!=1:return no("没有当前角色的未开封实名黄金袋。")
	if Rest.now()<int(w.last) or not n(p.get("gold"),0,MAX_SILVER-int(s.ticket.payout)):return no("本机时钟异常或银两将超限，不销毁袋。")
	var a=p.duplicate(true);a.inventory.erase(ID);a.gold=int(p.gold)+int(s.ticket.payout);s.opened=int(s.opened)+1;a[KEY]=s
	return {"ok":true,"profile":a,"payout":int(s.ticket.payout),"uid":s.ticket.uid}
