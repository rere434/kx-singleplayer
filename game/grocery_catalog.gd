extends RefCounted
## Reads two owner-provided plaintext tables. Never loads an item script or substitutes a similar ID.
const Incense=preload("res://game/avoid_incense.gd")
const ReturnScroll=preload("res://game/return_scroll.gd")
const Tool=preload("res://game/production_tools.gd")
const DB=preload("res://runtime/content_db.gd")
const STOCK=["1000000","1000010","1000020","1001000","1001010","1001020","2010014","8003040","8003041","2001381","8000022","8000023","811010","811020","812010","812020"]
const POTIONS={"1000000":["跌打药","hp",600,10],"1000010":["金创药","hp",1500,5],"1000020":["续命露","hp",3000,5],"1001000":["回灵药","mp",300,5],"1001010":["还灵水","mp",800,5],"1001020":["凝神露","mp",1500,5]}
const BIND_SYMBOLS={"8003040":["永恒之符","装备绑定","将与你绑定"],"8003041":["解封之符","解除绑定","将与您解除绑定"]}
const PRICE_FIELDS=["uEmoneyPrice","uGodBillPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice"]
const ZERO=["uIDAction","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","unMonopoly","uReqWeaponSkillLev","unAttrPercentAdd_0","unAttrPercentAdd_1","unAttrPercentAdd_2","unAttrValueAdd_2","unAttrValueAdd_3","unAttrValueAdd_4","unAttrValueAdd_5","unAttrValueAdd_6","unAttrValueAdd_7","unAttrPercentAdd_3","unAttrPercentAdd_4","ucZhenFaEffect_0","ucZhenFaEffect_1","ucZhenFaEffect_2","ucTypeMask","unAddBat","ucChangeMap","ucAddLevelLimit","ucGem1","ucGem2","ucOnSale"]
var root:String
var rows:Dictionary={}
var sources:Array=[]
var why:String
var scroll
var incense
func fail(s:String)->bool:why=s;rows.clear();sources.clear();return false
func read(path:String)->bool:
	root=path;why="";rows.clear();sources.clear();scroll=null;incense=null
	if path=="":return fail("未指定资源目录。")
	var db=DB.new();db.root_path=path
	var rels=[["ini","shop.dat"],["ini","sdb_tsv","ItemType.tsv"]]
	for i in 2:
		var p=db._safe_file(rels[i])
		var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if not f or f.get_length()<=0 or f.get_length()>[2097152,67108864][i]:return fail("缺少有效的普通商店或本机物品表。")
		sources.append([p,FileAccess.get_modified_time(p),f.get_length(),FileAccess.get_sha256(p),rels[i]])
	var data=FileAccess.get_file_as_bytes(sources[0][0]);var ascii=data.get_string_from_ascii()
	var begin=ascii.find("[Shop0]");var end=ascii.find("\n[",begin)
	if begin<0 or (begin>0 and ascii.unicode_at(begin-1)!=10) or ascii.find("[Shop0]",begin+7)>=0:return fail("普通商店 Shop0 段缺失或重复。")
	if end<0:end=data.size()
	db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var fields={}
	for line in db._decode(data.slice(begin,end),false).split("\n"):
		line=line.strip_edges()
		if line=="" or line=="[Shop0]":continue
		var eq=line.find("=");var k=line.left(eq)
		if eq<=0 or fields.has(k):return fail("商户键无效。")
		fields[k]=line.substr(eq+1)
	if fields.get("ID")!="1" or fields.get("Name")!="杂货商" or fields.get("Type")!="1" or fields.get("ItemAmount")!="16":return fail("商户或货位不是已核对的杂货商。")
	for i in STOCK.size():
		if fields.get("Item"+str(i))!=STOCK[i]:return fail("该版本货位不同，不借别的道具。")
	var f=FileAccess.open(sources[1][0],FileAccess.READ);var header=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t");var col={}
	for key in ["uID","szName","strTypeDesc","strDesc","uPrice","ucUseRule","uAmountLimit","ucPackNumLimit","unAttrValueAdd_0","unAttrValueAdd_1"]+ZERO+PRICE_FIELDS:
		if header.count(key)!=1:return fail("物品表缺列或列重复："+key)
		col[key]=header.find(key)
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32000:return fail("物品表行超限。")
		if col.uID==0 and not line.get_slice("\t",0) in STOCK:continue
		var a=line.split("\t")
		if a.size()<=col.uID or not a[col.uID] in STOCK:continue
		var id=a[col.uID]
		if rows.has(id) or a.size()!=header.size() or a[col.szName].is_empty():return fail("货位物品记录不完整、重复或无名："+id)
		var is_potion=POTIONS.has(id)
		var row={"id":id,"name":a[col.szName],"category":a[col.strTypeDesc],"reason":"仅陈列：原用途或交易条件未在本机实现。","uPrice":0,"usRequiredLevel":0}
		if Tool.SHOP0.has(id):
			var t=Tool.SHOP0[id]
			var good=STOCK[int(t[5])]==id and a[col.szName]==t[0] and a[col.strTypeDesc]=="物品说明" and a[col.uPrice]==str(t[1]) and a[col.usRequiredLevel]==str(t[2]) and a[col.unAttrValueAdd_5]==str(t[3]) and a[col.uAmountLimit]==str(t[4]) and a[col.ucPackNumLimit]=="0" and a[col.ucUseRule]=="0" and a[col.unMonopoly]=="0" and a[col.uIDAction]=="0"
			for k in PRICE_FIELDS:good=good and a[col[k]]=="0"
			if good:row.merge({"kind":"production_tool","stack":1,"uPrice":t[1],"reason":"","profession_req":t[2],"effect":t[3]},true)
			else:row.reason="原货位或工具规格与用途不符；仅陈列。"
		elif is_potion:
			var fact=POTIONS[id];var good=a[col.szName]==fact[0] and a[col.strTypeDesc]=="药品" and a[col.ucUseRule]=="2" and a[col.uAmountLimit]=="1" and a[col.ucPackNumLimit]==str(fact[3])
			for k in ZERO+PRICE_FIELDS:good=good and a[col[k]]=="0"
			var hp=a[col.unAttrValueAdd_0];var mp=a[col.unAttrValueAdd_1];var silver=a[col.uPrice]
			good=good and hp==str(fact[2] if fact[1]=="hp" else 0) and mp==str(fact[2] if fact[1]=="mp" else 0) and silver.is_valid_int() and silver==str(int(silver)) and int(silver)>0 and int(silver)<=1000000
			if good:row.merge({"stat":fact[1],"amount":fact[2],"stack":fact[3],"uPrice":int(silver),"reason":""},true)
			else:row.reason="本机版本的名称、药效、限制或价格未通过校验；不买也不用。"
		elif preload("res://game/pet_soul_pact.gd").NAMES.has(id):
			var record={}
			for k in col:record[k]=a[col[k]]
			if preload("res://game/pet_soul_pact.gd").table_row(record,id) and preload("res://game/pet_soul_pact.gd").source_sig(root)!="":row.merge({"kind":"pet_pact","stack":1,"uPrice":300000,"reason":""},true)
			else:row.reason="本机血契资料不符，仅陈列。"
		elif BIND_SYMBOLS.has(id):
			var fact=BIND_SYMBOLS[id];var good=a[col.szName]==fact[0] and a[col.strTypeDesc]==fact[1] and a[col.strDesc].contains(fact[2]) and a[col.ucUseRule]=="0" and a[col.uAmountLimit]=="1" and a[col.ucPackNumLimit]=="0" and a[col.unMonopoly]=="96" and a[col.uPrice]=="1"
			for k in ZERO+PRICE_FIELDS:
				if k!="unMonopoly":good=good and a[col[k]]=="0"
			good=good and a[col.unAttrValueAdd_0]=="0" and a[col.unAttrValueAdd_1]=="0"
			if good:row.merge({"kind":"binding_symbol","stack":1,"uPrice":1,"reason":""},true)
			else:row.reason="原绑定符身份、限制或价格不符；未开放。"
		rows[id]=row
	if rows.size()!=STOCK.size():return fail("本机物品表未提供16项完整记录。")
	scroll=ReturnScroll.new()
	var item=rows[ReturnScroll.SHOP_ID]
	if scroll.discover(root) and scroll.finish_check() and scroll.rows.has(ReturnScroll.SHOP_ID):
		var proof=scroll.rows[ReturnScroll.SHOP_ID]
		item.merge({"stat":"map","stack":proof.stack,"uPrice":proof.price,"reason":""},true)
	else:item.reason=scroll.why if scroll.why!="" else "原回城卷身份未核；只陈列。"
	incense=Incense.new()
	if incense.prepare(root):rows[Incense.ID].merge({"stat":"avoid","amount":incense.settings.duration_seconds,"stack":5,"uPrice":5000,"reason":""},true)
	else:rows[Incense.ID].reason=incense.why
	if not current(root,true):return fail("加载中原资料有变，请重开。")
	return true
func current(base:String,deep:=false)->bool:
	if base!=root or base=="" or rows.size()!=16 or sources.size()!=2:return false
	var db=DB.new();db.root_path=base
	for s in sources:
		var p=db._safe_file(s[4]);if p=="" or p!=s[0] or FileAccess.get_modified_time(p)!=s[1]:return false
		var f=FileAccess.open(p,FileAccess.READ)
		if not f or f.get_length()!=s[2] or (deep and FileAccess.get_sha256(p)!=s[3]):return false
	return true
