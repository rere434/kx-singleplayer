extends RefCounted
## The original 110 production tool variants are separate from worn combat
## gear. Official published effects/capacity cross-check the 5670 item rows.
## The fee for low-level strengthening is explicit local policy.
const Reader=preload("res://world/source_reader.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Mark=preload("res://game/addition_state.gd")
const KEY="local_production_tools_v1"
const SCHEMA="kx.production-tool-ledger/1"
const BASE="res://rules/production_tools.json"
const LOCAL="user://production_tools.local.json"
const STONE="8003013"
const FAMILIES={"811":10,"812":10,"840":2}
const BASE_IDS={"811":"811010","812":"812010","840":"840010"}
# Shop0 positions 12–15 only. This is NOT the local workshop's starter/upgrade provenance.
const SHOP0={"811010":["铁镐",500,1,100,22500,12],"811020":["沉铁镐",1000,2,115,27000,13],"812010":["铁斧",500,1,100,22500,14],"812020":["沉铁斧",1000,2,115,27000,15]}
const QUALITY=["白品","良品","上品","精品","仙品"]
const EFFECT=[[100,105,110,130,169],[115,121,127,150,195],[130,137,143,169,220],[145,153,160,189,246],[160,168,176,200,271],[180,189,198,234,305],[200,210,220,260,338],[225,237,248,293,381],[250,263,275,320,423],[400,420,440,520,676]]
const CAPACITY=[[10000,12000,14000,16000,20000],[12500,15000,17500,20000,25000]]
const LIMIT=20
const SEQ=[1000,500,200,50,0]
var source=""
var settings={}
var rows={}
var seals={}
var signature=""
var error=""
static var cache={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var q=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not q is Dictionary or q.size()!=3 or q.get("schema")!="kx.production-tools/1":return {}
	var d=DirAccess.open("user://")
	if not d or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var a=JSON.parse_string(f.get_as_text());f.close()
		if not a is Dictionary:return {}
		for k in a:
			if k not in ["enabled","level_fee_pct"]:return {}
			q[k]=a[k]
	if not q.get("enabled") is bool or not Role._exact_int(q.get("level_fee_pct"),1,100):return {}
	q.level_fee_pct=int(q.level_fee_pct);return q
static func id_for(kind:String,lv:int,grade:int)->String:return kind+"%02d%d"%[lv,grade]
static func family(id)->String:return str(id).left(3)
static func all_ids()->Array:
	var a=[]
	for k in FAMILIES:
		for l in range(1,FAMILIES[k]+1):
			for q in range(5):a.append(id_for(k,l,q))
	return a
static func uint(s,lo:int,hi:int)->bool:return s is String and s.is_valid_int() and str(int(s))==s and int(s)>=lo and int(s)<=hi
static func digest(s)->bool:return s is String and s.length()==64 and s.is_valid_hex_number()
func bad(s:String)->bool:error=s;rows={};signature="";return false
func prepare(root:String)->bool:
	source=root;settings=config();rows={};seals={};signature="";error=""
	if settings.is_empty():return bad("生产工具本机配置不合法。")
	var rd=Reader.new();rd.open(source)
	for rel in ["version.dat","ini/sdb_tsv/ItemType.tsv","ini/EquipImprove.dat"]:
		var p=rd.locate(rel)
		if p=="" or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>67108864:return bad("缺原生产工具表："+rel)
		seals[rel]={"path":p,"sha":FileAccess.get_sha256(p)}
	if FileAccess.get_file_as_string(seals["version.dat"].path).strip_edges()!="5670":return bad("尚未核本机原版本生产工具谱。")
	if not cache.is_empty() and cache.seals==seals:
		rows=cache.rows;signature=cache.signature;return true
	var wanted={}
	for id in all_ids():wanted[id]=true
	var reg={}
	for line in FileAccess.get_file_as_bytes(seals["ini/EquipImprove.dat"].path).get_string_from_ascii().split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not wanted.has(a[0]):continue
		if reg.has(a[0]) or a.size()!=18:return bad("原工具改良登记重复或缺列。")
		for n in a:
			if not uint(n,0,2100000000):return bad("原工具改良登记数字异常。")
		if int(a[9])!=SEQ[int(a[0].right(1))]:return bad("原工具品级相邻登记不吻合。")
		reg[a[0]]=a
	if reg.size()!=110:return bad("原工具110件改良登记不齐。")
	var f=FileAccess.open(seals["ini/sdb_tsv/ItemType.tsv"].path,FileAccess.READ)
	if not f:return bad("原物品表不可读。")
	var header=f.get_line().trim_prefix("\uFEFF").split("\t",true);var cols={}
	for k in ["uID","szName","uPrice","usRequiredLevel","unAttrValueAdd_5","strDesc","strTypeDesc","uEmoneyPrice","uIDAction"]:
		if header.count(k)!=1:return bad("原工具必要物品列缺失。")
		cols[k]=header.find(k)
	var stone=false
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>65536:return bad("原生产工具表行异常。")
		var id=line.get_slice("\t",cols.uID)
		if id!=STONE and not wanted.has(id):continue
		var a=line.split("\t",true)
		if a.size()!=header.size():return bad("原生产工具物品行缺列。")
		var data={}
		for k in cols:data[k]=a[cols[k]]
		if id==STONE:
			if stone or data.szName!="白碧石" or not data.strDesc.contains("用于提升装备品质"):return bad("原白碧石用途不符。")
			stone=true;continue
		if rows.has(id) or data.szName=="" or data.strTypeDesc!="物品说明" or data.uEmoneyPrice!="0" or data.uIDAction!="0" or not uint(data.uPrice,1,1000000000) or not uint(data.usRequiredLevel,0,200) or not uint(data.unAttrValueAdd_5,0,10000000):return bad("原采集工具物品重复或字段异常。")
		var kind=family(id);var lv=int(id.substr(3,2));var grade=int(id.right(1))
		var expected=0 if kind=="840" else EFFECT[lv-1][grade]
		var req=0 if kind=="840" else lv
		if int(data.unAttrValueAdd_5)!=expected or int(data.usRequiredLevel)!=req:return bad("原工具属性与官方历史全谱不吻合："+id)
		rows[id]={"id":id,"name":data.szName,"level":lv,"quality":grade,"req":req,"price":int(data.uPrice),"effect":expected,"capacity":CAPACITY[lv-1][grade] if kind=="840" else 0,
			"proof":JSON.stringify([data,Array(reg[id]),CAPACITY[lv-1][grade] if kind=="840" else 0],"",true).sha256_text()}
	f.close()
	if rows.size()!=110 or not stone:return bad("原工具或白碧石完整谱未通过。")
	for k in FAMILIES:
		for l in range(1,FAMILIES[k]+1):
			var white=id_for(k,l,0)
			for q in range(5):
				var id=id_for(k,l,q);var a=reg[id];var b=reg[white]
				if rows[id].name!=rows[white].name:return bad("原同级工具品名变化。")
				for j in range(18):
					if j not in [0,9] and a[j]!=b[j]:return bad("原同级工具改良关系变化。")
				if q>0 and rows[id].price<rows[id_for(k,l,q-1)].price:return bad("原品级价格异常。")
				if l>1 and rows[id].price<=rows[id_for(k,l-1,q)].price:return bad("原等级价格异常。")
	var record={}
	for k in seals:record[k]=seals[k].sha
	signature=JSON.stringify(record,"",true).sha256_text()
	cache={"seals":seals.duplicate(true),"rows":rows,"signature":signature}
	return true
func fresh()->bool:
	if signature=="" or settings!=config():return false
	var rd=Reader.new();rd.open(source)
	for k in seals:
		var p=rd.locate(k)
		if p!=seals[k].path or FileAccess.get_sha256(p)!=seals[k].sha:return false
	return true
static func hold(p:Dictionary,kind:String)->String:
	var inv=p.get("inventory",{})
	if not inv is Dictionary:return "!"
	var found=""
	for id in all_ids():
		if family(id)!=kind:continue
		var n=inv.get(id,0)
		if not Role._exact_int(n,0,1):return "!"
		if int(n)==1:
			if found!="":return "!"
			found=id
	return found
static func fee(from:int,to:int,pct:int,div:int)->int:
	@warning_ignore("integer_division")
	return maxi(1,((to-from)*pct+100*div-1)/(100*div))
func edge(id:String,op:String)->String:
	if not rows.has(id):return ""
	var r=rows[id];var target=id_for(family(id),r.level+(1 if op=="level" else 0),r.quality+(1 if op=="quality" else 0))
	return target if op in ["level","quality"] and rows.has(target) else ""
func seal(a:Dictionary)->String:
	return JSON.stringify([a.uid,a.op,a.from,a.to,int(a.fee),int(a.stone),int(a.pct),int(a.div),int(a.at),a.proof]).sha256_text()
func proof(src:String,dst:String,op:String)->String:
	return JSON.stringify([signature,rows[src].proof if src!="" else "",rows[dst].proof,op]).sha256_text()
func state(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="" or not p.get("inventory") is Dictionary:return {}
	var d=p.get(KEY,{"schema":SCHEMA,"owner":owner,"source":signature,"families":{}})
	if not d is Dictionary or d.size()!=4 or d.get("schema")!=SCHEMA or d.get("owner")!=owner or d.get("source")!=signature or not d.get("families") is Dictionary or d.families.size()>3:return {}
	var seen={}
	for kind in FAMILIES:
		var held=hold(p,kind)
		if held=="!":return {}
		if not d.families.has(kind):
			if held!="" and held!=BASE_IDS[kind]:return {}
			continue
		var a=d.families[kind]
		if not a is Dictionary or a.size()!=4 or not digest(a.get("uid")) or seen.has(a.uid) or a.get("origin") not in ["legacy_base","actual_purchase","shop0"] or a.get("current")!=held or not a.get("steps") is Array or a.steps.is_empty() or a.steps.size()>LIMIT:return {}
		var at=0;var from=BASE_IDS[kind] if a.origin=="legacy_base" else ""
		for i in a.steps.size():
			var q=a.steps[i]
			if not q is Dictionary or q.size()!=11 or q.get("uid")!=a.uid or q.get("from")!=from or q.get("op") not in ["shop0","base","level","quality"] or not rows.has(q.get("to")) or family(q.to)!=kind or not Role._exact_int(q.get("at"),maxi(1,at),Rest.MAX_TIME) or not Role._exact_int(q.get("pct"),1,100) or not Role._exact_int(q.get("div"),1,10000):return {}
			var target=""
			if q.op=="shop0" and i==0 and a.origin=="shop0" and SHOP0.has(q.to) and int(q.pct)==100:
				target=q.to
			elif q.op=="base" and i==0 and a.origin=="actual_purchase":target=BASE_IDS[kind]
			elif q.op in ["quality","level"] and rows.has(from):target=edge(from,q.op)
			if target=="" or q.to!=target:return {}
			var cost=ceili(float(rows[target].price)/float(q.div)) if q.op in ["base","shop0"] else (fee(rows[from].price,rows[target].price,int(q.pct),int(q.div)) if q.op=="level" else 0)
			if not Role._exact_int(q.get("fee"),cost,cost) or not Role._exact_int(q.get("stone"),int(q.op=="quality"),int(q.op=="quality")) or q.get("proof")!=proof(from,target,q.op) or q.get("seal")!=seal(q):return {}
			from=target;at=int(q.at)
		if a.current!=from or not rows.has(from):return {}
		seen[a.uid]=true
	for k in d.families:
		if not FAMILIES.has(k):return {}
	return d.duplicate(true)
func blocked(p:Dictionary,id:String)->bool:
	var m=Mark.inspect(p)
	if p.has(Mark.KEY) and m.is_empty():return true
	# Production tools are currently kept outside all actual combat equipment
	# marks, binding/seal states and player physical warehouse routes.
	if not Mark.record(p,id).is_empty():return true
	for key in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(key) and ((not p[key] is Dictionary and not p[key] is Array) or not p[key].is_empty()):return true
	return false
func make_step(uid:String,from:String,to:String,op:String,cost:int,pct:int,div:int,now:int)->Dictionary:
	var a={"uid":uid,"op":op,"from":from,"to":to,"fee":cost,"stone":int(op=="quality"),"pct":pct,"div":div,"at":now,"proof":proof(from,to,op)}
	a.seal=seal(a);return a
func note_purchase(before:Dictionary,after:Dictionary,id:String,cost:int,div:int,now:int)->bool:
	var d=state(before);var kind=family(id)
	if d.is_empty() or not BASE_IDS.has(kind) or BASE_IDS[kind]!=id or d.families.has(kind) or hold(before,kind)!="" or hold(after,kind)!=id or not rows.has(id) or cost!=ceili(float(rows[id].price)/div) or not fresh():return false
	var uid=Crypto.new().generate_random_bytes(32).hex_encode()
	d.families[kind]={"uid":uid,"origin":"actual_purchase","current":id,"steps":[make_step(uid,"",id,"base",cost,settings.level_fee_pct,div,now)]}
	after[KEY]=d;return not state(after).is_empty()
func can_receive_shop0(p:Dictionary,id:String)->bool:
	if not SHOP0.has(id) or not rows.has(id) or not settings.get("enabled",false):return false
	var f=SHOP0[id];var r=rows[id];var k=family(id);var d=state(p)
	return not d.is_empty() and not d.families.has(k) and hold(p,k)=="" and r.name==f[0] and int(r.price)==f[1] and int(r.req)==f[2] and int(r.effect)==f[3]
func buy_shop0(p:Dictionary,id:String,div:int,now:int)->Dictionary:
	if not Role._exact_int(div,1,10000) or not Role._exact_int(now,1,Rest.MAX_TIME) or not fresh() or not can_receive_shop0(p,id):return no("原生产谱/持有状态发生变化；不替换旧件。")
	var cost=ceili(float(rows[id].price)/div)
	if not Role._exact_int(p.get("gold"),cost,1000000000):return no("余额不足。")
	var x=p.duplicate(true);x.gold=int(x.gold)-cost;x.inventory[id]=1
	var d=state(p);var uid=Crypto.new().generate_random_bytes(32).hex_encode()
	d.families[family(id)]={"uid":uid,"origin":"shop0","current":id,"steps":[make_step(uid,"",id,"shop0",cost,100,div,now)]}
	x[KEY]=d;return {"ok":true,"profile":x,"fee":cost} if not state(x).is_empty() else no("原货位签收失败。")
func quote(p:Dictionary,kind:String,op:String,div:int,cargo:int)->Dictionary:
	var d=state(p)
	if d.is_empty() or not FAMILIES.has(kind) or not Role._exact_int(div,1,10000) or not Role._exact_int(cargo,0,25000) or not settings.enabled or config()!=settings:return no("原工具谱/保管/配置未核定。")
	var id=hold(p,kind);var dest=edge(id,op)
	if dest=="" or not rows.has(id):return no("当前没有可用工具或已达原上限。")
	if blocked(p,id) or blocked(p,dest):return no("原物件绑定／装备标记未核，不改。")
	if cargo>0:return no("先加工当前车载矿木，避免同时改变工具/装载。")
	if not Role._exact_int(p.get("gold"),0,1000000000) or not Role._exact_int(p.get("level"),1,100000) or int(p.level)<rows[dest].req or not Role._exact_int(p.inventory.get(STONE,0),0,999999):return no("材料/人物等级或背包状态未核。")
	var cost=fee(rows[id].price,rows[dest].price,settings.level_fee_pct,div) if op=="level" else 0
	if int(p.gold)<cost or (op=="quality" and int(p.inventory.get(STONE,0))<1):return no("需要实际银两或白碧石。")
	var old=d.families.get(kind,{})
	return {"ok":true,"kind":kind,"op":op,"from":id,"to":dest,"fee":cost,"stone":int(op=="quality"),"gold":int(p.gold),"gems":int(p.inventory.get(STONE,0)),"root":signature,
		"state":d,"old":old,"div":div,"pct":int(settings.level_fee_pct),"source_tool":rows[id],"target_tool":rows[dest]}
func apply(p:Dictionary,q:Dictionary,cargo:int,now:int)->Dictionary:
	if not q.get("ok",false) or not fresh() or not Role._exact_int(now,1,Rest.MAX_TIME):return no("确认或原表已变，未改工具。")
	var t=quote(p,str(q.get("kind","")),str(q.get("op","")),int(q.get("div",0)),cargo)
	if not t.ok or q!=t:return no("背包、材料、工具、原谱或费用已变化，不交易。")
	var d=t.state.duplicate(true);var n=p.duplicate(true);var r=t.old.duplicate(true)
	if r.is_empty():
		r={"uid":Crypto.new().generate_random_bytes(32).hex_encode(),"origin":"legacy_base","current":t.from,"steps":[]}
	if not r.steps.is_empty() and now<int(r.steps.back().at):return no("本机时间异常，旧工具保留。")
	if r.steps.size()>=LIMIT:return no("工具培养记录已满。")
	r.steps.append(make_step(r.uid,t.from,t.to,t.op,t.fee,t.pct,t.div,now));r.current=t.to;d.families[t.kind]=r
	n.inventory.erase(t.from);n.inventory[t.to]=1;n.gold=int(n.gold)-t.fee
	if t.stone==1:
		var left=int(n.inventory[STONE])-1
		if left==0:n.inventory.erase(STONE)
		else:n.inventory[STONE]=left
	n[KEY]=d
	if state(n).is_empty():return no("同一工具UID与材料守恒未通过；不提交。")
	return {"ok":true,"profile":n,"message":"原生产工具已转为 %s Lv%d %s；原同UID仍一件。"%[rows[t.to].name,rows[t.to].level,QUALITY[rows[t.to].quality]]}
