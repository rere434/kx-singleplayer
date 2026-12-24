extends RefCounted
## Evidence gates: numeric join, two independent fields in one original quest, and unique item rows.
## No inventory/use/reward is derived from the item names or the embedded action IDs.
const STOCK=["2020164","2020165","2012131"]
const EXPECTED={"2020164":["百岁鱼",10000,10,"任务物品","9200000","0"],"2020165":["百岁鱼团",130000,5,"任务物品","9200000","0"],"2012131":["虾味排骨",10000,5,"说明","0","87"]}
const ZERO=["uEmoneyPrice","uGodBillPrice","uIntegralPrice","unArenaTLPrice","unMedalPrice","unContributionPrice","unExploitPrice","ucRequiredProfession","usRequiredLevel","ucRequiredSex","ucUseRule","unReqStatus"]
const TABLE="ini/sdb_tsv/ItemType.tsv"
var towns={}
var items={}
var sellers={}
var source_proof
var why=""
func current(deep:=false)->bool:return source_proof!=null and source_proof.current(deep,"fish_goods") and not sellers.is_empty()
func reject(s:String)->bool:
	why=s;items={};sellers={};towns={};return false
func open(pr)->bool:
	source_proof=pr;items={};towns={};sellers={}
	var r=pr.records.get("2912",{})
	if r.get("domain")!="1000" or r.get("cell")!=[327,304] or r.get("shop")!="Shop33" or not pr.extra_files.has(TABLE) or not pr.current(true,"fish_goods"):return reject("原鱼商、原格或货架无法核实。")
	var f=FileAccess.open(pr.extra_files[TABLE][0],FileAccess.READ);if f==null:return reject("原物品表不可读。")
	var headers=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t",true);var col={}
	for key in ["uID","szName","uPrice","ucPackNumLimit","strTypeDesc","uIDAction","unMonopoly","uAmountLimit"]+ZERO:
		if headers.count(key)!=1:return reject("原物品字段有缺失或重复。")
		col[key]=headers.find(key)
	if col.uID!=0:return reject("不支持的物品ID列。")
	while f.get_position()<f.get_length():
		var line=f.get_line().trim_suffix("\r");var id=line.get_slice("\t",0);if id not in STOCK:continue
		var a=line.split("\t",true);var e=EXPECTED[id]
		if items.has(id) or a.size()!=headers.size():return reject("重复或损坏的鱼货行。")
		if [a[col.szName],a[col.uPrice],a[col.ucPackNumLimit],a[col.strTypeDesc],a[col.uIDAction],a[col.unMonopoly],a[col.uAmountLimit]]!=[e[0],str(e[1]),str(e[2]),e[3],e[4],e[5],"1"]:return reject("来源版本的鱼货名称、价格、可堆数或限制不同。")
		for key in ZERO:
			if a[col[key]]!="0":return reject("有额外货币或资格要求，不能按普通价出售。")
		items[id]={"id":id,"name":a[col.szName],"price":int(a[col.uPrice]),"stack":int(a[col.ucPackNumLimit]),"category":a[col.strTypeDesc]}
	if items.size()!=STOCK.size() or not pr.current(true,"fish_goods"):return reject("鱼货不全或读取过程中被改。")
	sellers["2912"]={"domain":"1000","stock":STOCK.duplicate(),"title":"鱼商·于掌柜","cell":r.cell.duplicate()}
	towns["1000"]={"physical":pr.physical,"name":"仙隐城"};return true
