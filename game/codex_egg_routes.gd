extends RefCounted
## This read-only information layer has no access to a player's save or money;
## it cannot purchase, hatch, mint, bind a model, or grant an item.
const F=preload("res://game/family_incubator.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const P=F.P
var model
var families=F.E.new()
var positive={}
var hints={}
var stamp=""
var message=""
func build(root:String,index:String)->bool:
	positive={};hints={};message="";stamp=""
	if root=="" or index=="":message="未指定本机客户端目录或宝典。";return false
	var born=Birth.new()
	if not born.open(root,index).ok:message="本机原出生数据不可读，仅能查宝典资料。";return false
	# Do not use Packs.source static cache in worker: independent objects and
	# plain snapshots; the actual buying screen does its own live check.
	model=P.new();if not model.prepare(root,born):message="本机原实物或专用购蛋目录未核，不把未核当成不可获得。";return false
	families.prepare(model)
	if not families.catalog.valid or not families.current(true) or not model.fresh(true):message="缺本次有效的本地宝典和原蛋交叉证据。";return false
	stamp=families.catalog.hash_
	var db=P.DB.new();db.root_path=root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var bytes=P.Role._read(db,"ini/BuyEggType.ini",1048576)
	if bytes.is_empty() or bytes.has(0):message="原专用名录未核。";return false
	# Name-only leads are kept on a different path: never release a price,
	# species ID, portrait, or a route from these.
	for line in db._decode(bytes,db._utf8_probe(bytes)).split("\n",false):
		var row=line.strip_edges().replace("\t"," ").split(" ",false)
		if row.size()==3 and P.Links.digits(row[1],9):hints[row[0]]=true
	for e in families.by_egg:
		var s=families.by_egg[e];var c=families.catalog.rows.get(s.name,{})
		var fact=model.facts.get(e,{});var b=born.rows.get(s.type_id,{})
		if s.origin!="local_catalog" or c.is_empty() or b.is_empty() or fact.is_empty() or c.get("pid")!=s.pid or c.get("family")!=s.family or c.get("bounds")!=b.local_bounds or fact.type_id!=s.type_id or fact.name!=s.name:continue
		var pid=str(int(s.pid))
		# Duplicate possible source links must remain unresolved, never pick first.
		if positive.has(pid):positive[pid]={};continue
		var packs=[]
		for id in P.PACKS:
			if model.pack_rows.has(id) and e in P.choices(id):
				packs.append({"id":id,"name":P.PACKS[id].name,"qty":P.PACKS[id].qty,"yuan":P.PACKS[id].price})
		var direct=model.offer_for(e)
		positive[pid]={"egg":e,"species":s.type_id,"name":s.name,"family":s.family,"pid":s.pid,"bounds":b.local_bounds.duplicate(true),"direct":int(direct.price) if not direct.is_empty() else -1,"packs":packs}
	message="本机证据与购买额度分开；点击查看不消费。";return true
func describe(p:Dictionary)->Dictionary:
	var unknown={"state":"unverified","text":"未核实此宝典个体的本机购蛋路线。未核不是原游戏没有，也不会添加进商店。"}
	if message=="" or stamp=="" or model==null:return {"state":"unavailable","text":message if message!="" else "还未核对本机原资料。"}
	if not P.n(p.get("pid"),0,999999) or not p.get("name") is String:return unknown
	# All displayed IDs and prices bound to the exact catalog row, not just PID.
	var s=positive.get(str(int(p.pid)),{})
	if s.is_empty() or s.name!=p.name or s.family!=p.get("category") or F.E.Catalog.pair(p)!=s.bounds:
		if hints.has(p.name):unknown.text="专用购蛋名录中有同名条目；物种、外键、初始范围或实物等证据未齐，不能认定属于此宝典条目，不给价格或购买入口。"
		return unknown
	if not model.fresh() or not families.current():return {"state":"changed","text":"本机来源已变；请重新核对，旧价格不继续显示。"}
	var lines=["本机取得参考 · %s　原蛋物品 %s　原物种 %s"%[s.name,s.egg,s.species]]
	var why=model.disabled_reason(s.egg)
	if s.direct>0:
		lines.append("已核专用购蛋价：%d 灵石 / 枚（非普通灵石商店）。"%s.direct)
		lines.append("入口：地图 → 捕兽与出征 → 孵化所 → 原灵石购蛋。" if why=="" else "本机当前未开放新购："+why)
	else:lines.append("仅核原表候选，当前未开放："+why if why!="" and model.limited_reviewed.has(s.egg) else "未核实可用的专用灵石单买价，不作免费。")
	for box in s.packs:lines.append("组合取得：%s，原包%d仙元；背包右键可选本种，一包%d枚。入口：今日推荐 → 仙元实际兑换。"%[box.name,box.yuan,box.qty])
	var controls=F.cfg();var fr=families.admission_reason(s.egg)
	if controls.is_empty() or not controls.enabled:fr="本机并孵配置停用或无效。"
	lines.append("四系批量孵化：%s。%s"%[s.family,"背包中真实已付蛋可入本系。" if fr=="" else fr])
	lines.append("仅作来源导航，不代表你已持有、有足够货币、能在当前地图捕到，或该角色身体动作齐全。")
	return {"state":"verified","egg":s.egg,"species":s.species,"family":s.family,"direct":s.direct,"pack_count":s.packs.size(),"text":"\n".join(lines)}
