extends RefCounted
## NPC shop evidence and small atomic local transactions. No cross-currency exchange.
const Content=preload("res://runtime/content_db.gd")
const Rules=preload("res://rules/rule_book.gd")
const Prog=preload("res://game/progression.gd")
const DEFAULT="res://rules/jewelry_shop_policy.json"
const ALT=["uEmoneyPrice","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice"]
const REQ=["uID","szName","uPrice","usRequiredLevel","ucRequiredProfession","ucRequiredSex","unMonopoly","unReqStatus","uReqWeaponSkillLev","unAttrPercentAdd_0","unAttrPercentAdd_1","unAttrPercentAdd_2","unAttrValueAdd_0","unAttrValueAdd_1","unAttrValueAdd_2"]
const CAP=1000000000
var book=Rules.new()
var growth=Prog.new()
var ids:Array=[]
var items:Dictionary={}
var policy:Dictionary={}
var error:=""
var loaded:=false
var pending:Dictionary={}
var serial:=0
var store_name:=""
var item_source:=""
var store_source:=""
func _uint(v:Variant,max_value:int=CAP)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=0 and v<=max_value
func _num(s:String)->bool:return s.length() in range(1,11) and s.is_valid_int() and s==str(int(s)) and int(s)>=0 and int(s)<=CAP
func ret(ok:bool,why:String,msg:String)->Dictionary:return {"ok":ok,"code":why,"message":msg,"changed":false}
func _bad(msg:String)->Dictionary:error=msg;loaded=false;return ret(false,"unavailable",msg)
func configure(overrides:Dictionary={})->Dictionary:
	var op=JSON.parse_string(FileAccess.get_file_as_string(DEFAULT))
	if not op is Dictionary:return _bad("试营业规则缺失。")
	var changed=op.duplicate(true)
	for k in overrides:
		if not k in ["local_price_percent","local_prices"]:return _bad("不接收未知价格或币种参数："+str(k))
		changed[k]=overrides[k]
	if not _uint(changed.local_price_percent,200) or changed.local_price_percent<=0 or not changed.local_prices is Dictionary:return _bad("本地价格比例需为1–200%的整数。")
	for k in changed.local_prices:
		if not k in ["110010","111010"] or not _uint(changed.local_prices[k],1000000) or changed.local_prices[k]<1:return _bad("本地覆盖价格、ID无效。")
	policy=changed;pending.clear();return ret(true,"ready","")
func load_local(root_dir:String,overrides:Dictionary={})->Dictionary:
	loaded=false;error="";ids.clear();items.clear();pending.clear();store_name=""
	if not configure(overrides).ok:return _bad(error)
	if not book.setup().ok:return _bad("战斗配置不完整，不能出售装备。")
	growth.setup(book)
	var db=Content.new();db.root_path=root_dir
	store_source=db._safe_file(["ini","shop.dat"]);item_source=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	if store_source.is_empty() or item_source.is_empty():return _bad("未找到普通商店 shop.dat 或物品表 ItemType.tsv。")
	var f=FileAccess.open(store_source,FileAccess.READ)
	if not f or f.get_length()>2097152:return _bad("普通商店配置无效或过大。")
	var bytes=f.get_buffer(f.get_length())
	# This one section only; GBK is decoded without executing game data.
	var ascii=bytes.get_string_from_ascii();var seek=ascii.find("[Shop3]")
	if seek<0 or (seek>0 and ascii.unicode_at(seek-1)!=10):return _bad("没有饰品店原商户段。")
	var stop=ascii.find("\n[",seek);if stop<0:stop=bytes.size()
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var body=db._decode(bytes.slice(seek,stop),false)
	var d={}
	for ln in body.split("\n"):
		var eq=ln.find("=");if eq<0:continue
		var key=ln.left(eq).strip_edges()
		if d.has(key):return _bad("商户字段重复。")
		d[key]=ln.substr(eq+1).strip_edges()
	if d.get("ID")!="4" or d.get("Type")!="1" or d.get("Name")!="饰品商" or not _num(d.get("ItemAmount","")):return _bad("商户不是核对过的普通饰品店。")
	var num=int(d.ItemAmount)
	if num!=17:return _bad("货架数量和已核版本不符，不开放交易。")
	store_name=d.Name
	for i in num:
		var id=str(d.get("Item"+str(i),""))
		if not _num(id) or id in ids:return _bad("货架ID重复、非普通条目或缺失。")
		ids.append(id)
	f=FileAccess.open(item_source,FileAccess.READ)
	if not f or f.get_length()>33554432:return _bad("物品表不可读或超限。")
	var head=f.get_line().trim_prefix("\uFEFF").split("\t",true)
	var cols={}
	for i in head.size():
		if cols.has(head[i]):return _bad("物品列重复。")
		cols[head[i]]=i
	for k in REQ+ALT:
		if not cols.has(k):return _bad("缺少物品列："+k)
	while f.get_position()<f.get_length():
		var ln=f.get_line();var sep=ln.find("\t")
		if sep<0:continue
		var id=ln.left(sep) if cols.uID==0 else ln.get_slice("\t",cols.uID)
		if not id in ids:continue
		var r=ln.split("\t",true)
		if r.size()!=head.size() or items.has(id):return _bad("装备行重复或结构损坏："+id)
		var obj={"id":id,"name":r[cols.szName]}
		for k in REQ+ALT:
			if k in ["uID","szName"]:continue
			if not _num(r[cols[k]]):return _bad("装备的价格或属性为非法数值："+id+"/"+k)
			obj[k]=int(r[cols[k]])
		obj.reason=_block_reason(id,obj);items[id]=obj
	if items.size()!=num:return _bad("货架未能完整匹配物品行。")
	loaded=true;return ret(true,"ready","完整读取17件饰品。")
func _block_reason(id:String,o:Dictionary)->String:
	for k in ALT:
		if o[k]!=0:return "有另一币种，不能拿本机银两折算。"
	if not id in ["110010","111010"] or not book.catalog.items.has(id):return "仅陈列；本件的等级档/战斗属性尚未接入。"
	if o.uPrice<=0 or o.ucRequiredProfession!=0 or o.ucRequiredSex!=0 or o.unReqStatus!=0 or o.uReqWeaponSkillLev!=0 or o.unMonopoly!=0:return "原表价格或穿戴/绑定条件未能验证。"
	var supported:Dictionary=book.catalog.items[id]
	for k in ["usRequiredLevel","unAttrPercentAdd_0","unAttrPercentAdd_1","unAttrValueAdd_0","unAttrValueAdd_1"]:
		if int(supported[k])!=o[k]:return "原表与本机战斗实装数值不一致；停止出售。"
	if o.unAttrPercentAdd_2 or o.unAttrValueAdd_2:return "战斗尚未接该属性。"
	return ""
func price(id:String)->int:
	if not loaded or not items.has(id):return 0
	return int(policy.local_prices.get(id,ceili(float(items[id].uPrice)*float(policy.local_price_percent)/100.)))
func display_stats(id:String)->String:
	if not items.has(id):return ""
	var parts=[]
	for i in 3:
		var pct=items[id]["unAttrPercentAdd_"+str(i)];var val=items[id]["unAttrValueAdd_"+str(i)]
		if pct or val:parts.append("%s +%d%% / +%d"%[["生命","法力","攻击"][i],pct,val])
	return "；".join(parts)
func _can_buy(p:Dictionary,id:String)->Dictionary:
	if not loaded or not items.has(id):return ret(false,"absent","没有可验证货架/物品。")
	if not str(items[id].reason).is_empty():return ret(false,"display_only",items[id].reason)
	if not p.get("inventory") is Dictionary or not _uint(p.get("gold")) or not _uint(p.get("level"),9999) or not _uint(p.inventory.get(id,0),999998):return ret(false,"profile","余额或背包资料无效。")
	if int(p.level)<int(items[id].usRequiredLevel):return ret(false,"level","等级不足，试营业不出售暂时不能佩戴的装备。")
	var cost=price(id)
	if cost<=0 or cost>1000000:return ret(false,"price","本机价格错误。")
	if p.gold<cost:return ret(false,"funds","银两不足：需要%d，持有%d。可由普通斗法胜利或委托领取。"%[cost,int(p.gold)])
	return ret(true,"ready","可购买。")
func quote(p:Dictionary,id:String)->Dictionary:
	pending={}
	var r=_can_buy(p,id)
	if not r.ok:return r
	serial+=1;pending={"token":serial,"id":id,"price":price(id),"gold":int(p.gold),"before":int(p.inventory.get(id,0))}
	r.quote=pending.duplicate();r.message="以 %d 两购买「%s」×1？"%[pending.price,items[id].name]
	return r
func cancel():pending={}
func commit(p:Dictionary,token:int,persist:Callable)->Dictionary:
	if pending.is_empty() or int(pending.token)!=token:return ret(false,"stale","确认单已取消、已提交或过期。")
	var q=pending.duplicate();pending={}
	var r=_can_buy(p,q.id)
	if not r.ok:return r
	if price(q.id)!=q.price or p.gold!=q.gold or int(p.inventory.get(q.id,0))!=q.before:return ret(false,"changed","价格、余额或背包已变化，请重新确认。")
	var after=p.duplicate(true);after.gold=int(p.gold)-int(q.price);after.inventory[q.id]=q.before+1
	var saved=_store(after,persist);if not saved.ok:return saved
	p.gold=after.gold;p.inventory[q.id]=after.inventory[q.id]
	r=ret(true,"bought","已购「%s」×1，扣%d两，余额%d两。"%[items[q.id].name,q.price,p.gold]);r.changed=true;r.id=q.id;return r
func wear(p:Dictionary,id:String,persist:Callable)->Dictionary:
	if not loaded or not items.has(id) or not str(items[id].reason).is_empty():return ret(false,"display_only","未接入的物品不能佩戴。")
	if not p.get("inventory") is Dictionary or not _uint(p.get("level"),9999) or not _uint(p.inventory.get(id,0),999999):return ret(false,"profile","背包或等级异常。")
	if p.get("equipped","")==id:return ret(false,"same","已经佩戴。")
	var after=p.duplicate(true);var w=growth.equip(after,id)
	if not w.ok:return w
	var saved=_store(after,persist);if not saved.ok:return saved
	p.equipped=after.equipped;w.changed=true;return w
func _store(after:Dictionary,cb:Callable)->Dictionary:
	if not cb.is_valid():return ret(false,"readonly","未连接本机存档；此次不会扣款。")
	var response:Variant=cb.call(after)
	if not response is Dictionary or response.get("ok",false)!=true:return ret(false,"save","写入存档失败；银两、背包和装备没有改变。")
	return ret(true,"saved","")
func sell(_p:Dictionary,_id:String)->Dictionary:return ret(false,"no_sale_rule","未证实普通饰品店收购价格，出售未开放。")
