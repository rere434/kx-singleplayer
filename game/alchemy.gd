extends RefCounted
## External classic prescriptions + a clearly separate, finite offline source of ingredients.
const Db=preload("res://runtime/content_db.gd")
const Medicine=preload("res://game/battle_medicine.gd")
const KEY="singleplayer_alchemy"
const LOCAL="user://alchemy.local.json"
const IDS=["10001","10002","10101","10102"]
# Product, native boiler grade, raw Time field, ordered native ingredients (each ×1).
const INDEX={
	"10001":["1100000",1,60,["4130001","4131301"]],
	"10002":["1100001",2,120,["4140202","1100000","4131702"]],
	"10101":["1100006",1,60,["4130001","4138601"]],
	"10102":["1100007",2,120,["4130302","1100006","4132702"]]}
const HERBS={"4130001":"蒙玛象齿","4131301":"麝香","4140202":"雄黄","4131702":"灵蛇胆","4138601":"硫磺","4130302":"天鹅蛋","4132702":"睡莲"}
const CAP=999999
var recipes={}
var cfg={}
var med=Medicine.new()
var db=Db.new()
var base=""
var reason=""
var stamps={}
var pending={}
var serial=0
var loaded=false
func ckint(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
func res(ok:bool,msg:String)->Dictionary:return {"ok":ok,"message":msg}
func bad(msg:String)->Dictionary:
	loaded=false;reason=msg;recipes.clear();pending.clear();return res(false,msg)
func stamp(p:String)->Array:
	if p=="":return []
	var f=FileAccess.open(p,FileAccess.READ)
	if not f:return []
	return [p,FileAccess.get_modified_time(p),f.get_length()]
func load_local(root_dir:String,override_path:String=LOCAL,medicine_override:String=Medicine.LOCAL)->Dictionary:
	loaded=false;reason="";recipes={};cfg={};stamps={};pending={};base=root_dir;db.root_path=base
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://rules/alchemy_policy.json"))
	if not data is Dictionary or data.get("schema")!="kx.offline.field_alchemy/1":return bad("单机炼丹配置不可用。")
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>8192:return bad("炼丹覆盖文件太大或不能读取。")
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return bad("炼丹覆盖必须是JSON对象。")
		for k in j.data:
			if not k in ["enabled","first_tier_fee","second_tier_fee","boiler_grade"]:return bad("未知炼丹规则："+str(k))
			data[k]=j.data[k]
	if not data.get("enabled") is bool or not data.enabled or not ckint(data.get("first_tier_fee"),1,1000000) or not ckint(data.get("second_tier_fee"),1,1000000) or not ckint(data.get("boiler_grade"),1,2):return bad("炼丹已关闭，或品级/费用参数非法。")
	cfg=data
	if not med.load_source(base,medicine_override):return bad("战斗丹药未校验："+med.why)
	var pp=db._safe_file(["ini","PrescriptionType.ini"])
	var tab=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var fp=FileAccess.open(pp,FileAccess.READ) if pp!="" else null
	if not fp or fp.get_length()>2097152:return bad("缺少可读的原丹方 PrescriptionType.ini。")
	var bytes=fp.get_buffer(fp.get_length());db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var text=db._decode(bytes,db._utf8_probe(bytes));var sections={};var cur=""
	for s in text.split("\n"):
		s=s.strip_edges()
		if s.begins_with("["):
			cur=s.substr(1,s.length()-2) if s.ends_with("]") else ""
			if cur in IDS:
				if sections.has(cur):return bad("原丹方段重复："+cur)
				sections[cur]={}
		elif cur in IDS and s.contains("="):
			var pos=s.find("=");var key=s.left(pos);var value=s.substr(pos+1)
			if sections[cur].has(key):return bad("原丹方字段重复："+cur+"/"+key)
			sections[cur][key]=value
	for id in IDS:
		var x=INDEX[id];var prod:String=x[0];var d:Dictionary=sections.get(id,{})
		if d.get("Name")!=Medicine.FACTS[prod][0] or d.get("Newitem")!=prod or d.get("Newnum")!="1" or d.get("Boiler_lev")!=str(x[1]) or d.get("Time")!=str(x[2]) or d.get("Baby_num")!="0" or d.get("Prescription_Lev")!="0":
			return bad("原丹方缺项或本版本未审核："+id)
		for i in 9:
			var material=str(x[3][i]) if i<x[3].size() else "0"
			if d.get("Item"+str(i+1))!=material or d.get("Num"+str(i+1))!=("0" if material=="0" else "1"):return bad("原方原料不符："+id)
		if med.items.has(prod):recipes[id]={"product":prod,"name":str(d.Name),"grade":int(d.Boiler_lev),"time_field":int(d.Time),"ingredients":x[3].duplicate(),"stat":med.items[prod].stat,"amount":med.items[prod].amount}
	if recipes.is_empty():return bad("当前外部包不含已核战斗药。")
	var t=FileAccess.open(tab,FileAccess.READ)
	if not t or t.get_length()>64*1024*1024:return bad("物品表缺失或超限。")
	var h=t.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var keys=["uID","szName","strTypeDesc"];var cols=[]
	for k in keys:
		if h.count(k)!=1:return bad("药材表头不兼容："+k)
		cols.append(h.find(k))
	var found={}
	while t.get_position()<t.get_length():
		var line=t.get_line()
		if line.length()>32000:return bad("物品表行超长。")
		if cols[0]==0 and not HERBS.has(line.get_slice("\t",0)):continue
		var row=line.split("\t")
		if row.size()<=cols[0] or not HERBS.has(row[cols[0]]):continue
		var id=row[cols[0]]
		if found.has(id) or row.size()!=h.size() or row[cols[1]]!=HERBS[id] or row[cols[2]]!="草药":return bad("药材记录不符："+id)
		found[id]=true
	if found.size()!=HERBS.size():return bad("七种投料草药未全部匹配。")
	stamps={"recipe":stamp(pp),"item":stamp(tab)};loaded=true;return res(true,"可查看本机原丹方。")
func ready()->bool:
	return loaded and med.available(base,true) and stamp(db._safe_file(["ini","PrescriptionType.ini"]))==stamps["recipe"] and stamp(db._safe_file(["ini","sdb_tsv","ItemType.tsv"]))==stamps["item"]
func item_name(id:String)->String:
	return str(HERBS.get(id,"")) if HERBS.has(id) else str(Medicine.FACTS.get(id,["未知"])[0])
func fee(id:String)->int:return int(cfg.first_tier_fee if recipes[id].grade==1 else cfg.second_tier_fee)
func valid(p:Dictionary)->bool:
	if not p.get("inventory") is Dictionary or not p.get("claimed") is Array or not ckint(p.get("gold"),0,1000000000) or not ckint(p.get("wins"),0,100000000):return false
	for id in HERBS.keys()+Medicine.FACTS.keys():
		if p.inventory.has(id) and not ckint(p.inventory[id],0,CAP):return false
	if not p.has(KEY):return true
	var l=p[KEY]
	return l is Dictionary and l.size()==2 and ckint(l.get("version"),1,1) and ckint(l.get("commissions"),0,100000000)
func remaining(p:Dictionary)->int:
	if not valid(p):return 0
	var u={}
	for r in p.claimed:
		if r is String and not r.is_empty():u[r]=true
	return maxi(0,mini(int(p.wins),u.size())-int(p.get(KEY,{}).get("commissions",0)))
func check(p:Dictionary,id:String,kind:String,ordinary:bool)->Dictionary:
	if not ordinary or not ready():return res(false,"练手档、资料不齐或已更换时，不可委托或炼丹。请重新载入原资料。")
	if not recipes.has(id) or kind not in ["collect","craft"] or not valid(p):return res(false,"丹方、操作或背包状态无效。")
	var rec:Dictionary=recipes[id];var inv:Dictionary=p.inventory
	if rec.grade>cfg.boiler_grade:return res(false,"此方需%d级鼎，当前练习鼎%d级。"%[rec.grade,cfg.boiler_grade])
	if kind=="collect":
		if remaining(p)<1:return res(false,"还没有可用的采药委托次数：打一场普通斗法并领取奖励。")
		if p.gold<fee(id):return res(false,"本机采药委托运费%d两，余额不足。"%fee(id))
	var needs=[]
	for mat in rec.ingredients:
		if kind=="collect":
			if HERBS.has(mat) and int(inv.get(mat,0))>=CAP:return res(false,"药材已满："+item_name(mat))
		elif int(inv.get(mat,0))<1:needs.append(item_name(mat))
	if kind=="craft" and not needs.is_empty():return res(false,"缺少："+("、".join(needs))+"。委托只送草药；进阶方须先炼基础丹。")
	if kind=="craft" and int(inv.get(rec.product,0))>=CAP:return res(false,"成药数量已达上限。")
	return res(true,"采买这份草药，消耗1次已领奖胜场资格及%d两？不含已炼成的基础丹。"%fee(id) if kind=="collect" else "消耗上述材料各一，炼成「%s」×1？"%rec.name)
func quote(p:Dictionary,id:String,kind:String,ordinary:bool)->Dictionary:
	pending={};var out=check(p,id,kind,ordinary)
	if not out.ok:return out
	serial+=1;var counts={}
	for key in recipes[id].ingredients+[recipes[id].product]:counts[key]=int(p.inventory.get(key,0))
	pending={"token":serial,"id":id,"kind":kind,"counts":counts,"remaining":remaining(p),"gold":p.gold,"price":fee(id)}
	out.token=serial;return out
func cancel()->void:pending={}
func commit(p:Dictionary,token:int,ordinary:bool,write:Callable)->Dictionary:
	if pending.get("token",-1)!=token or pending.is_empty():return res(false,"确认已取消、过期或已交付。")
	var q=pending.duplicate(true);pending={};var out=check(p,q.id,q.kind,ordinary)
	if not out.ok:return out
	if remaining(p)!=q.remaining or q.gold!=p.gold or fee(q.id)!=q.price:return res(false,"余额、委托次数或费用已改变，请重新查看。")
	for id in q.counts:
		if int(p.inventory.get(id,0))!=q.counts[id]:return res(false,"相关物资已改变，请重新查看。")
	var after=p.duplicate(true);var inv:Dictionary=after.inventory;var rec:Dictionary=recipes[q.id]
	if q.kind=="collect":
		after.gold=int(after.gold)-fee(q.id);after[KEY]={"version":1,"commissions":int(p.get(KEY,{}).get("commissions",0))+1}
		for mat in rec.ingredients:
			if HERBS.has(mat):inv[mat]=int(inv.get(mat,0))+1
	else:
		for mat in rec.ingredients:
			var count=int(inv[mat])-1
			if count==0:inv.erase(mat)
			else:inv[mat]=count
		inv[rec.product]=int(inv.get(rec.product,0))+1
	if not write.is_valid():return res(false,"没有接上真实存档，未进行操作。")
	var persisted=write.call(after)
	if not persisted is Dictionary or persisted.get("ok")!=true:return res(false,"存档失败：银两、次数、原料、成药均未改变。")
	p.inventory=inv;p.gold=after.gold
	if after.has(KEY):p[KEY]=after[KEY]
	return res(true,"已付%d两，收到所选草药各1份。"%q.price if q.kind=="collect" else "「%s」×1 已放入随身背包；普通斗法→辅助→道具可用。"%rec.name)
