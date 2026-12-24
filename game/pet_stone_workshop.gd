extends RefCounted
## Actual original crystal identities, 9 source levels and 124x9 original
## ascension probability rows. Refining amount/synthesis rule are explicit
## LOCAL config. Never creates an ascended pet or equips it.
const Ledger=preload("res://game/pet_stone_ledger.gd")
const Secret=preload("res://game/pet_expedition.gd")
const Reader=preload("res://world/source_reader.gd")
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Rest=preload("res://game/local_rest.gd")
const CFG="res://rules/local_pet_stone.json"
const LOCAL="user://local_pet_stone.local.json"
const STAGES=["初阶仙兽","中阶仙兽","高阶仙兽","初阶圣兽","中阶圣兽","高阶圣兽","初阶超神兽","中阶超神兽","高阶超神兽"]
const GUI={"[2335-5591]":"1","[2335-5592]":"1","[2335-5593]":"1","[2335-5594]":"1","[2335-5595]":"预览","[2335-5596]":"成功率:50%","[2335-5601]":"一键放入","[2335-5602]":"合成","[2335-5640]":"飞升物品合成","[2336-5603]":"飞升物品合成界面","[2336-5606]":"每放入一颗飞升石均可提高飞升成功率"}
var source=""
var seals={}
var settings={}
var prices={}
var rates={}
var crystals={}
var signature=""
var error=""
var secret
static var source_cache={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not p is Dictionary:return {}
	var dir=DirAccess.open("user://")
	if not dir or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if not p.has(k) or k=="schema":return {}
			p[k]=q[k]
	return Ledger.norm(p)
func fail(s:String)->bool:error=s;signature="";return false
static func num(s:String,lo:int,hi:int)->bool:return s.is_valid_int() and s==str(int(s)) and int(s)>=lo and int(s)<=hi
func prepare(root:String,existing=null)->bool:
	source=root;settings=config();seals={};prices={};rates={};crystals={};signature="";error=""
	if settings.is_empty():return fail("本机飞升石参数异常。")
	secret=existing
	if secret==null:
		secret=Secret.new()
		if not secret.prepare(source):return fail("原秘境数据无法核对。")
	elif secret.source!=root or not secret.fresh():return fail("原秘境来源已改变。")
	var r=Reader.new();r.open(root)
	for rel in ["ini/PetParadise.dat","ini/sdb_tsv/ItemType.tsv","ini/skin/default/GUI.ini"]:
		var path=r.locate(rel)
		if path=="" or FileAccess.get_size(path)<1 or FileAccess.get_size(path)>67108864:return fail("缺原飞升资料："+rel)
		seals[rel]={"path":path,"sha":FileAccess.get_sha256(path)}
	if source_cache.get("seals")==seals and source_cache.get("prices")==secret.stones:
		prices=source_cache.prices;rates=source_cache.rates;crystals=source_cache.crystals;signature=source_cache.signature;return true
	var raw=FileAccess.get_file_as_bytes(seals["ini/PetParadise.dat"].path)
	if raw.has(0):return fail("原飞升表非明文。")
	var section="";var blocks={};var build=0
	for line in raw.get_string_from_ascii().split("\n",false):
		var a=line.strip_edges()
		if a=="" or a.begins_with(";"):continue
		if a.begins_with("["):
			section=a;blocks[a]=int(blocks.get(a,0))+1;continue
		var v=a.replace("\t"," ").split(" ",false)
		if section=="[Building]" and v[0]=="3":
			if v!=PackedStringArray(["3","1000000","130","1","90","0","0","0","0"]):return fail("原飞升建筑90星与通用门槛已改变。")
			build+=1
		elif section=="[FlyGodItem]":
			if v.size()!=3 or not num(v[0],0,8) or not num(v[1],1,100000000) or not num(v[2],0,100000000) or prices.has(v[0]):return fail("原飞升石等级行缺损。")
			prices[v[0]]={"purchase_raw":int(v[1]),"combine_raw":int(v[2])}
		elif section=="[FlyGodSucRate]":
			if v.size()!=4 or not num(v[0],1,99999999) or not num(v[1],0,8) or not num(v[2],1,10000) or v[3]!="4":return fail("原飞升成功率行缺损。")
			if not rates.has(v[0]):rates[v[0]]={}
			if rates[v[0]].has(v[1]):return fail("原飞升成功率重复。")
			rates[v[0]][v[1]]={"per_stone_raw":int(v[2]),"max_stones":4}
	if build!=1 or blocks.get("[FlyGodItem]")!=1 or blocks.get("[FlyGodSucRate]")!=1 or prices.size()!=9 or prices!=secret.stones or rates.size()!=124:return fail("原飞升石9阶/124物种源未完整核对。")
	for key in prices:
		if prices[key].combine_raw!=0:return fail("原合成费用数据变化，不能假称免费。")
	for key in rates:
		if rates[key].size()!=9:return fail("原物种没有每个飞升阶的独立概率。")
	var gui=FileAccess.get_file_as_bytes(seals["ini/skin/default/GUI.ini"].path)
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var labels={};section=""
	for line in codec._decode(gui,codec._utf8_probe(gui)).split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("["):section=s
		elif GUI.has(section) and s.begins_with("Title="):
			if labels.has(section):return fail("原飞升合成控件重复。")
			labels[section]=s.trim_prefix("Title=")
	if labels!=GUI:return fail("原四投入格、50%预览或合成控件源不符。")
	var f=FileAccess.open(seals["ini/sdb_tsv/ItemType.tsv"].path,FileAccess.READ)
	if not f:return fail("原物品源不可读。")
	var h=f.get_line().trim_prefix("\uFEFF").split("\t",true)
	var fields=["uID","szName","strDesc","strTypeDesc","uIDAction","uAmountLimit","ucPackNumLimit","ucUseRule","unMonopoly","uPrice","uGodBillPrice","uEmoneyPrice","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]
	for key in fields:
		if h.count(key)!=1:return fail("原晶石必要字段缺损。")
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if l.length()>65536:return fail("原晶石行超限。")
		var id=l.get_slice("\t",h.find("uID"))
		if not Ledger.CRYSTALS.has(id):continue
		var v=l.split("\t",true)
		if v.size()!=h.size() or crystals.has(id):return fail("原晶石行重复/缺损。")
		var it={}
		for key in fields:it[key]=v[h.find(key)]
		var grade=Ledger.CRYSTALS[id];var name=Ledger.NAME[grade]+"神石结晶"
		if it.szName!=name or it.strTypeDesc!="物品说明" or not it.strDesc.contains("飞升成为"+STAGES[grade]+"的飞升神石") or not it.strDesc.contains("提炼后获得的幻兽飞升神石将存储在阁下幻兽乐园的飞升台中") or not it.strDesc.contains("右键点击进行提炼") or it.uIDAction!="9200000" or it.uAmountLimit!="1" or it.ucPackNumLimit!="99" or it.unMonopoly!="116":return fail("原晶石阶、物品名或提炼入飞升台说明不符。")
		for key in ["ucUseRule","uPrice","uGodBillPrice","uEmoneyPrice","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]:
			if it[key]!="0":return fail("原晶石另有未核费用或限制。")
		var proof=JSON.stringify([it,grade,prices[str(grade)]],"",true).sha256_text()
		crystals[id]={"grade":grade,"name":name,"stage":STAGES[grade],"proof":proof}
	f.close()
	if crystals.size()!=9:return fail("原九种逐阶晶石没有完整明证。")
	signature=JSON.stringify([seals["ini/PetParadise.dat"].sha,labels,crystals],"",true).sha256_text()
	source_cache={"seals":seals.duplicate(true),"prices":prices,"rates":rates,"crystals":crystals,"signature":signature}
	return true
func fresh()->bool:
	if signature=="" or config()!=settings or secret==null or not secret.fresh():return false
	var r=Reader.new();r.open(source)
	for rel in seals:
		var path=r.locate(rel)
		if path=="" or path!=seals[rel].path or FileAccess.get_sha256(path)!=seals[rel].sha:return false
	return true
func merge_proof(grade:int)->String:
	return JSON.stringify([signature,grade,prices.get(str(grade)),prices.get(str(grade+1)),"four_slots_local_merge"],"",true).sha256_text()
func ledger(p:Dictionary)->Dictionary:
	var money=secret.ledger(p) if secret!=null else {};var owner=Rest.owner(p)
	if money.is_empty() or owner=="" or signature=="":return {}
	var r=Ledger.record(p,owner,signature);var valid=Ledger.validate(p,money,owner)
	if valid.is_empty() or r.get("source")!=signature:return {}
	for a in r.receipts:
		if a.kind=="refine":
			if crystals.get(a.parcel,{}).get("proof")!=a.proof:return {}
		elif a.proof!=merge_proof(int(a.grade)):return {}
	return {"money":money,"record":r.duplicate(true),"last":int(valid.get("last",0))}
func quote(p:Dictionary,kind:String,key:String,qty:int,facility:Callable)->Dictionary:
	if not settings.get("enabled",false) or not facility.is_valid() or not facility.call(p) or not fresh():return no("本机飞升物品入口或原源不符，不消费。")
	var d=ledger(p)
	if d.is_empty() or d.record.receipts.size()>=10000:return no("独立原石币/晶石账本无效或记录上限。")
	var grade=-1;var proof="";var chance=10000
	if kind=="refine":
		if qty!=1 or not crystals.has(key) or int(d.money.parcels.get(key,0))<1:return no("无真实已得该原晶石；不凭空加入。")
		grade=crystals[key].grade;proof=crystals[key].proof
		if int(d.money.stones.get(str(grade),0))+int(settings.refine_yield)>Ledger.LIMIT:return no("该阶石仓容量不足。")
	elif kind=="merge":
		if not num(key,0,7) or qty<2 or qty>4 or int(d.money.stones.get(key,0))<qty:return no("请选择2至4枚本人同阶已得石（最高8阶不能再升）。")
		grade=int(key);proof=merge_proof(grade);chance=mini(10000,qty*int(settings.merge_bp_per_stone))
		if int(d.money.stones.get(str(grade+1),0))+1>Ledger.LIMIT:return no("下一阶石仓已满。")
	else:return no("未知的原晶石操作。")
	return {"ok":true,"kind":kind,"key":key,"qty":qty,"grade":grade,"proof":proof,"policy":settings.duplicate(true),"chance":chance,"state":d}
func apply(p:Dictionary,q:Dictionary,facility:Callable,writer:Callable,t:int)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid() or not Role._exact_int(t,1,Rest.MAX_TIME) or not Role._exact_int(q.get("qty"),1,4):return no("需要原石操作明确有效确认。")
	var old=quote(p,str(q.get("kind","")),str(q.get("key","")),int(q.qty),facility)
	if not old.ok or old!=q or t<int(q.state.last):return no("原规则、石库存或确认已变化；不消费。")
	var d=q.state.money.duplicate(true);var record=q.state.record.duplicate(true);var grade=int(q.grade);var key=str(grade)
	if not d.has("stone_history"):d.stone_history={"received":d.stones.duplicate(true),"used":{}}
	var uid=Crypto.new().generate_random_bytes(32).hex_encode()
	if not Ledger.sha(uid):return no("无法生成唯一操作号。")
	var success=Ledger.roll(uid)<int(q.chance)
	var a={"uid":uid,"proof":q.proof,"at":t,"kind":q.kind,"grade":grade,"qty":int(q.qty),"parcel":"","policy":q.policy.duplicate(true),"success":success,"used":0,"made":0}
	if q.kind=="refine":
		if not d.has("parcel_history"):d.parcel_history={"received":d.parcels.duplicate(true),"opened":{}}
		Ledger.balance_add(d.parcels,q.key,-1);Ledger.add(d.parcel_history.opened,q.key,1)
		a.parcel=q.key;a.success=true;a.made=int(q.policy.refine_yield)
		if int(d.stone_history.received.get(key,0))+a.made>Ledger.LIMIT:return no("累计石账户达到容量。")
		Ledger.add(d.stone_history.received,key,a.made);Ledger.balance_add(d.stones,key,a.made)
	else:
		a.used=int(q.qty) if success or q.policy.merge_fail_consumes else 0
		a.made=int(success)
		var next=str(grade+1)
		if int(d.stone_history.received.get(next,0))+a.made>Ledger.LIMIT or int(d.stone_history.used.get(key,0))+a.used>Ledger.LIMIT:return no("累计合成账户达到容量。")
		Ledger.add(d.stone_history.used,key,a.used);Ledger.balance_add(d.stones,key,-a.used)
		Ledger.add(d.stone_history.received,next,a.made);Ledger.balance_add(d.stones,next,a.made)
	record.receipts.append(a)
	var c=p.duplicate(true);c[Secret.KEY]=d;c[Ledger.KEY]=record
	if ledger(c).is_empty():return no("实际晶石/各阶石与账户守恒不符。")
	var result=writer.call(c)
	if not result is Dictionary or not result.get("ok",false):return no("本机写档未成功，保留真实晶石和石余额。")
	p.assign(c)
	return {"ok":true,"receipt":a,"message":("已提炼真实原晶石，取得本机%d枚对应石。"%a.made) if q.kind=="refine" else ("本机合成成功，投入%d枚，得下一阶1枚。"%a.used if success else ("本机合成未成功；实际消耗%d枚。"%a.used))}
func pet_preview(p:Dictionary,id:String)->Dictionary:
	var pet=p.get("pets",{}).get(id,{})
	if pet.is_empty() or secret==null or not secret.camp.births.inspect(pet).ok or not rates.has(pet.get("type_id","")):return no("没有核实的本人原物种个体。")
	var raw=Star.base_star(pet);var row=rates[pet.type_id]["0"];var local=Star.saved(pet)
	if raw<0:return no("档内普通星字段无效，不按本机分数替代。")
	# Initial assessment is configurable and never proves the original gate.
	return {"ok":true,"name":pet.name,"stars":int(local.get("stars",0)),"local_score":int(local.get("score",0)),"local_assessed":not local.is_empty(),"ordinary_stars":raw,"gate":raw>=90,"raw_per":row.per_stone_raw,"max":row.max_stones,"message":"档内原普通星未达90★；本机初值分不计此门槛。" if raw<90 else "档内原普通星已达90★；真实仙兽能力/装备位未核，仍不执行飞升。"}
