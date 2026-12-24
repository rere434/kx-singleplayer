extends RefCounted
## Only the auditable, ordinary 5670 Water Crystal. Points are a configurable
## offline amount; the historical client documents NO per-donor formula.
const Parcel=preload("res://game/crystal_donor.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Grass=preload("res://game/fusion_grass.gd")
const R=Parcel.Role
const KEY="local_crystal_cultivation_v1"
const BASE="res://rules/crystal_cultivation.json"
const LOCAL="user://crystal_cultivation.local.json"
const CAP=3819500
const MAX=512
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE));var dir=DirAccess.open("user://")
	if not d is Dictionary or dir==null or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>1024:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k not in ["enabled","points_per_donor"]:return {}
			d[k]=v[k]
	return d if d.size()==3 and d.get("schema")=="kx.crystal-cultivation/1" and d.get("enabled") is bool and R._exact_int(d.get("points_per_donor"),1,100000) else {}
static func hash_fields(r:Dictionary)->String:
	return JSON.stringify([r.owner,r.main,r.mtype,r.mfp,r.donor,int(r.serial),r.ticket,int(r.points),int(r.configured),r.day,int(r.ordinal)]).sha256_text()
## No source scans on unrelated battle HUD calls; authoritative immutable egg
## receipts stay on the account after removing the physical individual.
static func audit(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"ok":true,"totals":{},"used":{}}
	var raw=p[KEY];var owner=Parcel.Rest.owner(p);var packs=p.get("local_native_egg_packages",{});var purchases=p.get(Parcel.KEY,{})
	if owner=="" or not raw is Array or raw.is_empty() or raw.size()>MAX or not packs is Dictionary or not purchases is Dictionary or purchases.get("owner")!=owner or packs.get("owner")!=owner or not packs.get("receipts") is Dictionary or not purchases.get("receipts") is Array:return no("水晶修行账或实际出生收据异常。")
	var eggs={};var bought={}
	for x in purchases.receipts:
		if not x is Dictionary or x.get("id")!=Parcel.BOX or x.get("price")!=27 or not x.get("uid") is String or x.uid.length()!=64 or bought.has(x.uid):return no("水晶儿原27灵石实付收据异常。")
		bought[x.uid]=true
	var order=[]
	for k in packs.receipts:
		if not k is String or not k.is_valid_int() or str(int(k))!=k or not packs.receipts[k] is Dictionary:return no("蛋出生序列异常。")
		if packs.receipts[k].get("egg")==Parcel.EGG:order.append(int(k))
	order.sort()
	if order.size()>purchases.receipts.size():return no("水晶出生数多于实名购买。")
	for i in order.size():eggs[order[i]]=purchases.receipts[i].uid
	var totals={};var used={};var seen={}
	for r in raw:
		if not r is Dictionary or r.size()!=13 or r.get("owner")!=owner or not r.get("main") is String or str(r.main).is_empty() or str(r.main).length()>160 or not r.get("mtype") is String or not str(r.mtype).is_valid_int() or not r.get("mfp") is String or str(r.mfp).length()!=64 or not r.get("donor") is String or not r.get("ticket") is String or r.donor==r.main or used.has(r.donor) or seen.has(r.ticket) or not R._exact_int(r.get("serial"),1,100000000) or not R._exact_int(r.get("configured"),1,100000) or not R._exact_int(r.get("points"),1,int(r.configured)) or not preload("res://game/pet_feed.gd").valid_day(r.get("day")) or not R._exact_int(r.get("ordinal"),1,1000000000) or r.get("egg")!=Parcel.EGG:return no("水晶修行序列或额度异常。")
		var k=str(int(r.serial));var token=packs.receipts.get(k,{});var id="hatched_"+k
		if token.get("uid")!=r.donor or token.get("egg")!=Parcel.EGG or eggs.get(int(r.serial))!=r.ticket or r.get("seal")!=hash_fields(r) or p.get("pets",{}).has(id):return no("已耗水晶儿重复出现或出生付款归属不符。")
		used[r.donor]=true;seen[r.ticket]=true
		var who=totals.get(r.main,{"points":0,"type":r.mtype,"fp":r.mfp})
		if who.type!=r.mtype or who.fp!=r.mfp:return no("主宠原种或个体档案冲突。")
		who.points+=int(r.points);totals[r.main]=who
		if int(who.points)>CAP:return no("个体水晶修为超过原修为上限。")
	# Check all physical custody containers once, not once per historic donor.
	if Custody.conflict(p,"@crystal-audit","@crystal-audit","roster","@crystal-audit")!="" or load("res://game/local_cultivation_rating.gd").live_consumed(p,used):return no("已耗水晶儿重复出现在真实容器，或容器结构异常。")
	return {"ok":true,"totals":totals,"used":used}
static func quote(p:Dictionary,key:String,aux:String,core,packs,policy,deep:=false)->Dictionary:
	var cfg=config()
	if cfg.is_empty() or not cfg.enabled:return no("水晶儿修行本机规则关闭或无效，不消耗。")
	if not Parcel.enabled() or packs==null or packs.crystal_binding=="" or (deep and not packs.fresh(true)) or core==null or core.births==null or core.source!=packs.root or not core.policy().get("enabled",false) or (deep and core.hashes()!=core.fingerprints):return no("原水晶儿或内丹规则未核实。")
	var pets=p.get("pets",{});var main=pets.get(key) if pets is Dictionary else null;var don=pets.get(aux) if pets is Dictionary else null
	if not main is Dictionary or not don is Dictionary or key==aux or R.opening_mode(p)!="adventure" or p.get("fusion_mode")!="guide" or main.get("type_id")==Parcel.SPEC or don.get("type_id")!=Parcel.SPEC:return no("需正式档不同原种主宠和实际普通水晶儿。")
	var a=core.births.inspect(main);var b=core.births.inspect(don)
	if not a.get("ok",false) or not b.get("ok",false) or a.uid==b.uid or Custody.conflict(p,key,a.uid,"roster",key)!="" or Custody.conflict(p,aux,b.uid,"roster",aux)!="":return no("主副宠本人出生或唯一保管归属不符。")
	if preload("res://game/pet_barracks.gd").expedition_busy(p,aux,b.uid):return no("副宠正在秘境中或旧派驻账无效，先完成任务。")
	if not aux.begins_with("hatched_") or not aux.trim_prefix("hatched_").is_valid_int() or don.get("origin")!="local_egg_hatch" or not don.birth6.get("acquired") is Dictionary:return no("不是获准普通包的真实孵化个体。")
	var serial=int(aux.trim_prefix("hatched_"));var prov=don.birth6.acquired;var ticket=Parcel.witness(p,Parcel.EGG,serial)
	if serial<=0 or ticket.length()!=64 or prov.get("ordinary_crystal_receipt")!=ticket or prov.get("egg_item_id")!=Parcel.EGG or not packs.receipt_valid(p,{"id":aux,"pet":don,"fingerprint":prov.get("egg_binding","")}) or packs.ledger(p).is_empty():return no("真实购买→拆蛋→出生的署名未对上。")
	var gate=policy.qualify(p,key,[aux],"",packs.root,b.uid)
	if not gate.ok:return no(gate.message)
	if int(main.level)<30:return no("原任务要求主宠至少30级，本机不会放宽。")
	var audit_=audit(p);var cr=core.view(p,key)
	if not audit_.ok or audit_.used.has(b.uid) or p.get(KEY,[]).size()>=MAX or not cr.get("ok",false) or core.journal_record(p,key,main).is_empty():return no("内丹主宠、修为账、个体行历或消耗次数不可核。")
	var gain=mini(int(cfg.points_per_donor),CAP-int(cr.points));var next_rank=core.rank_for(int(cr.points)+gain)
	if gain<=0 or (next_rank>0 and not core.plans[main.type_id].has(next_rank)):return no("原修为满或下一阶来源未证，未消耗。")
	var fee=Grass.plan(p,packs.root,int(gate.grass_cost),key,gate.day,int(gate.daily_used)+1,core.births)
	if not fee.ok:return no(fee.message)
	var receipt={"owner":Parcel.Rest.owner(p),"main":a.uid,"mtype":main.type_id,"mfp":main.birth6.row_sha256,"donor":b.uid,"serial":serial,"ticket":ticket,"points":gain,"configured":int(cfg.points_per_donor),"day":gate.day,"ordinal":int(gate.daily_used)+1,"egg":Parcel.EGG}
	receipt.seal=hash_fields(receipt)
	return {"ok":true,"key":key,"aux":aux,"main_name":main.name,"donor_name":don.name,"receipt":receipt,"fee":fee,"grass_cost":int(gate.grass_cost),"before":int(cr.points),"after":int(cr.points)+gain,"rank":next_rank,"daily":gate.daily_used,"practice":gate.practice_gain,"binding":packs.crystal_binding}
static func commit(p:Dictionary,q:Dictionary,core,packs,policy,writer:Callable)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid():return no("需要先预览并确认。")
	var actual=quote(p,str(q.get("key","")),str(q.get("aux","")),core,packs,policy,true)
	if actual!=q:return no("个体、原资料、费用或本机修为规则已变，未执行。")
	var n=p.duplicate(true);var main=n.pets[q.key]
	if not n.has(KEY):n[KEY]=[]
	n[KEY].append(q.receipt.duplicate(true));n.pets.erase(q.aux)
	if not main.has(core.KEY):main[core.KEY]=core.record(main)
	main.fusion_daily={"day":q.receipt.day,"used":int(q.receipt.ordinal)};main.fusion_practice=int(main.get("fusion_practice",0))+int(q.practice);Grass.apply(n,q.fee)
	var checked=core.view(n,q.key)
	if not checked.get("ok",false) or int(checked.points)!=int(q.after) or checked.rank!=q.rank:return no("内丹变更无法复核，不消耗。")
	var write=writer.call(n.duplicate(true))
	if not write is Dictionary or not write.get("ok",false):return no("保存失败，没有消耗副宠或草。")
	p.assign(n)
	return {"ok":true,"message":"%s内丹修为 %d → %d；只消耗已确认水晶儿，初值与普通星不变。"%[q.main_name,q.before,q.after]}
