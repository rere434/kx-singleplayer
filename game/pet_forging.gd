extends RefCounted
## Actual original equipment and denomination rows. Explicitly local drop policy;
## no claim that the missing server forge distribution, equip or addition is restored.
const Reader=preload("res://world/source_reader.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Secret=preload("res://game/pet_expedition.gd")
const Temper=preload("res://game/pet_tempering_receipts.gd")
const KEY="local_pet_forging_v1"
const SCHEMA="kx.local-pet-forging/1"
const CFG="res://rules/local_pet_forging.json"
const LOCAL="user://local_pet_forging.local.json"
const LIMIT=1000000000
const FIELDS={"grade_base_cap":[1,12],"grade_step":[1,11],"next_tier_bp":[0,10000],"result_slots":[1,20],"storage_slots":[1,240]}
const GROUPS=[600,601,610,611,620,621,630,631,640,641]
const TIERS=["锻造台1","锻造台2","锻造台3","锻造台4","锻造台5"]
static var cached={}
var source=""
var settings={}
var seals={}
var rows={}
var prices={}
var equip={}
var ids=[]
var signature=""
var error=""
var secret
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func norm(p)->Dictionary:
	if not p is Dictionary or p.size()!=FIELDS.size()+2 or p.get("schema")!=SCHEMA or not p.get("enabled") is bool:return {}
	var d=p.duplicate(true)
	for k in FIELDS:
		if not Role._exact_int(d.get(k),FIELDS[k][0],FIELDS[k][1]):return {}
		d[k]=int(d[k])
	return d
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary:return {}
	var dir=DirAccess.open("user://")
	if not dir or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k=="schema" or not b.has(k):return {}
			b[k]=o[k]
	return norm(b)
static func num(s:String,lo:int=0,hi:int=LIMIT)->bool:return s.is_valid_int() and s==str(int(s)) and int(s)>=lo and int(s)<=hi
static func digest_uid(uid)->bool:return uid is String and uid.length()==64 and uid.is_valid_hex_number()
func fail(s:String)->bool:error=s;signature="";return false
func prepare(root:String,existing=null)->bool:
	source=root;settings=config();seals={};rows={};prices={};equip={};ids=[];signature="";error=""
	if settings.is_empty():return fail("本机锻造参数不合法。")
	var r=Reader.new();r.open(root)
	for rel in ["ini/PetParadise.dat","ini/sdb_tsv/ItemType.tsv"]:
		var path=r.locate(rel)
		if path.is_empty() or FileAccess.get_size(path)<1 or FileAccess.get_size(path)>67108864:return fail("缺原锻造表："+rel)
		seals[rel]={"path":path,"sha":FileAccess.get_sha256(path)}
	secret=existing
	if secret==null:
		secret=Secret.new()
		if not secret.prepare(root):return fail("原秘境账户源没有通过。")
	elif secret.source!=root or not secret.fresh():return fail("原秘境账户源已改变。")
	if cached.get("seals")==seals:
		rows=cached.rows;prices=cached.prices;equip=cached.equip;ids=cached.ids;signature=cached.signature;return true
	var raw=FileAccess.get_file_as_bytes(seals["ini/PetParadise.dat"].path)
	if raw.find(0)>=0:return fail("原锻造表不是明文。")
	var section="";var blocks={};var build=0
	for l in raw.get_string_from_ascii().split("\n",false):
		var a=l.strip_edges()
		if a.is_empty() or a.begins_with(";"):continue
		if a.begins_with("["):
			section=a;blocks[section]=int(blocks.get(section,0))+1;continue
		var v=a.replace("\t"," ").split(" ",false)
		if section=="[Building]" and v[0]=="5":
			if v!=PackedStringArray(["5","1000000","130","1","20","30","0","0","0"]):return fail("原锻造建筑行与已核条件不符。")
			build+=1
		elif section=="[ForgingPrice]":
			if v.size()!=3 or not num(v[0],1,5) or prices.has(v[0]) or not num(v[1],1,1000000) or not num(v[2],0,1000000):return fail("原锻造价不完整。")
			prices[v[0]]={"coins":int(v[1]),"summon_raw":int(v[2])}
		elif section=="[PET_EQUIP]":
			if v.size()!=5 or not num(v[0],600011,641124) or not num(v[1],0,12):return fail("原幻兽装备行不完整。")
			var typ=int(v[0]);var group=int(typ/1000);var grade=int(typ%1000/10);var quality=typ%10
			if group not in GROUPS or grade<1 or grade>12 or quality<1 or quality>4:return fail("原幻兽装备号段不在已核范围。")
			if not rows.has(v[0]):rows[v[0]]={}
			if rows[v[0]].has(v[1]):return fail("原装备追加重复。")
			var data=[]
			for i in range(2,5):
				if num(v[i]):data.append(int(v[i]))
				elif i==4 and v[i].ends_with(".5") and num(v[i].trim_suffix(".5"),0,LIMIT-1):data.append(float(v[i]))
				else:return fail("原装备追加参数无效。")
			rows[v[0]][v[1]]=data
	if build!=1 or blocks.get("[ForgingPrice]")!=1 or blocks.get("[PET_EQUIP]")!=1 or prices.size()!=5 or rows.size()!=480:return fail("原锻造价/幻兽装备族不足。")
	for typ in rows:
		if rows[typ].size()!=13 or not rows[typ].has("0"):return fail("原装备追加曲线不足。")
	for tier in range(1,6):
		if prices[str(tier)].coins!=10*(1<<(tier-1)) or prices[str(tier)].summon_raw!=(40 if tier==4 else 0):return fail("原锻造价不符合此已核5670样本。")
	var f=FileAccess.open(seals["ini/sdb_tsv/ItemType.tsv"].path,FileAccess.READ)
	if not f:return fail("原物品表不可读。")
	var h=f.get_line().trim_prefix("\uFEFF").split("\t",true)
	var fields=["uID","szName","strDesc"]
	for i in range(8):fields.append("unAttrValueAdd_"+str(i))
	for k in fields:
		if h.count(k)!=1:return fail("原幻兽装备属性列缺损。")
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if l.length()>65536:return fail("原物品行过长。")
		var k=l.get_slice("\t",h.find("uID"))
		if not rows.has(k):continue
		var v=l.split("\t",true)
		if v.size()!=h.size() or equip.has(k):return fail("原装备物品行缺失或重复。")
		var n=v[h.find("szName")]
		if n.is_empty() or not (n.begins_with("战魂·") or n.begins_with("血魄·")):return fail("原装备命名不符合已核样本。")
		var attr=[]
		for i in range(8):
			var z=v[h.find("unAttrValueAdd_"+str(i))]
			if not num(z):return fail("原装备基础属性不是有效整数。")
			attr.append(int(z))
		equip[k]={"id":k,"name":n,"desc":v[h.find("strDesc")],"attrs_raw":attr,"grade":int(int(k)%1000/10),"quality":int(k)%10}
	f.close()
	if equip.size()!=rows.size():return fail("原装备物品表未全部对应。")
	ids=equip.keys();ids.sort()
	signature=(seals["ini/PetParadise.dat"].sha+"|"+JSON.stringify(equip,"",true)).sha256_text()
	cached={"seals":seals.duplicate(true),"rows":rows,"prices":prices,"equip":equip,"ids":ids,"signature":signature}
	return true
func fresh()->bool:
	if signature=="" or config()!=settings or secret==null or not secret.fresh():return false
	var r=Reader.new();r.open(source)
	for rel in seals:
		var path=r.locate(rel)
		if path!=seals[rel].path or path.is_empty() or FileAccess.get_sha256(path)!=seals[rel].sha:return false
	return true
func pool(tier:int,policy:Dictionary)->Array:
	var cap=mini(12,int(policy.grade_base_cap)+(tier-1)*int(policy.grade_step))
	var floor_grade=maxi(1,mini(cap,1+(tier-1)*int(policy.grade_step)/2))
	var out=[]
	for id in ids:
		if int(equip[id].grade)>=floor_grade and int(equip[id].grade)<=cap:out.append(id)
	return out
func outcome(uid:String,tier:int,policy:Dictionary)->Dictionary:
	var choices=pool(tier,policy);var hash=uid.sha256_text()
	if choices.is_empty():return {}
	return {"item":choices[int(hash.left(8).hex_to_int()%choices.size())],"next":tier<5 and int(hash.substr(8,8).hex_to_int()%10000)<int(policy.next_tier_bp)}
func ledger(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p);var money=secret.ledger(p) if secret!=null else {}
	if owner=="" or signature=="" or money.is_empty():return {}
	var d=p.get(KEY,{"schema":SCHEMA,"owner":owner,"source":signature,"receipts":[]})
	if not d is Dictionary or d.size()!=4 or d.get("schema")!=SCHEMA or d.get("owner")!=owner or d.get("source")!=signature or not d.get("receipts") is Array or d.receipts.size()>240:return {}
	var temper=Temper.state(p,owner)
	if temper.is_empty():return {}
	var consumed=temper.gear.duplicate(true);var consumed_rows=[]
	var tickets={};var used={};var spend=0;var pending=[];var held=[];var time=0
	for a in d.receipts:
		if not a is Dictionary or a.size()!=8 or not digest_uid(a.get("uid")) or used.has(a.uid) or not Role._exact_int(a.get("tier"),1,5) or not a.get("picked") is bool or not a.get("next") is bool or not Role._exact_int(a.get("at"),maxi(1,time),Rest.MAX_TIME):return {}
		var tier=int(a.tier);var key=str(tier);var policy=norm(a.get("policy"))
		if policy.is_empty() or not policy.enabled or not Role._exact_int(a.get("cost"),prices[key].coins,prices[key].coins):return {}
		if tier>1:
			if int(tickets.get(key,0))<=0:return {}
			tickets[key]=int(tickets[key])-1
		var expected=outcome(a.uid,tier,policy)
		if expected.get("item")!=a.get("item") or expected.get("next")!=a.next:return {}
		if a.next:tickets[str(tier+1)]=int(tickets.get(str(tier+1),0))+1
		used[a.uid]=true;spend+=int(a.cost);time=int(a.at)
		if consumed.has(a.uid):
			var r=consumed[a.uid]
			if not a.picked or r.forge_source!=signature or r.gear_item!=a.item or int(r.gear_grade)!=int(equip[a.item].grade):return {}
			consumed_rows.append(a);consumed.erase(a.uid)
		elif a.picked:held.append(a)
		else:pending.append(a)
	if not consumed.is_empty():return {}
	# Currently forging is the sole actual coin consumer; future coin consumers
	# must extend this explicit ledger rather than silently spending in parallel.
	if spend!=int(money.spent):return {}
	return {"data":d.duplicate(true),"money":money,"tickets":tickets,"pending":pending.duplicate(true),"held":held.duplicate(true),"consumed":consumed_rows.duplicate(true),"last_time":time,"spent":spend}
func quote(p:Dictionary,tier:int,facility:Callable)->Dictionary:
	if not settings.get("enabled",false) or not fresh() or not facility.is_valid() or not facility.call(p):return no("原乐园锻造入口或本机参数未核；不扣币。")
	var d=ledger(p)
	if d.is_empty() or tier<1 or tier>5:return no("独立秘境/装备账本不合法。")
	if d.pending.size()>=int(settings.result_slots) or d.pending.size()+d.held.size()>=int(settings.storage_slots):return no("先收取装备，或独立装备仓已满；不扣币。")
	if tier>1 and int(d.tickets.get(str(tier),0))<1:return no("未获得这一级锻造机会。")
	var cost=prices[str(tier)].coins
	if int(d.money.coins)<cost:return no("实际已赚乐园币不足。")
	return {"ok":true,"tier":tier,"cost":cost,"balance":int(d.money.coins),"ledger":d,"policy":settings.duplicate(true),"source":signature}
func apply(p:Dictionary,q:Dictionary,facility:Callable,writer:Callable,t:int)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid() or not Role._exact_int(q.get("tier"),1,5) or not Role._exact_int(t,1,Rest.MAX_TIME):return no("需要有效锻造确认。")
	var cur=quote(p,int(q.tier),facility)
	if not cur.ok or cur!=q or t<int(cur.ledger.last_time):return no("原报价/资源/状态已经变化，没有扣币。")
	var uid=Crypto.new().generate_random_bytes(32).hex_encode()
	if not digest_uid(uid):return no("无法创建唯一装备UID。")
	var result=outcome(uid,int(q.tier),q.policy)
	var d=q.ledger.data.duplicate(true);var money=q.ledger.money.duplicate(true)
	var a={"uid":uid,"item":result.item,"next":result.next,"tier":int(q.tier),"cost":int(q.cost),"policy":q.policy.duplicate(true),"at":t,"picked":false}
	d.receipts.append(a);money.spent=int(money.spent)+int(q.cost);money.coins=int(money.coins)-int(q.cost)
	var c=p.duplicate(true);c[KEY]=d;c[Secret.KEY]=money
	if ledger(c).is_empty():return no("实际币与原装备凭证守恒校验失败。")
	var saved=writer.call(c)
	if not saved is Dictionary or not saved.get("ok",false):return no("写档未成功：保留真实币和原仓。")
	p.assign(c);return {"ok":true,"receipt":a,"message":"已锻造一件原表实际装备（本机抽取规则）；可在待拾取仓收取。"}
func collect(p:Dictionary,which:String,facility:Callable,writer:Callable)->Dictionary:
	if not fresh() or not facility.is_valid() or not facility.call(p) or not writer.is_valid():return no("原装备仓入口或来源改变，原库存保留。")
	var d=ledger(p)
	if d.is_empty() or d.pending.is_empty():return no("无待拾取的真实装备。")
	var c=p.duplicate(true);var receipt=d.data.duplicate(true);var count=0
	for a in receipt.receipts:
		if not a.picked and (which=="all" or a.uid==which):
			a.picked=true;count+=1
	if count<=0 or d.held.size()+count>int(settings.storage_slots):return no("装备仓容量不足或已拾取。")
	c[KEY]=receipt
	if ledger(c).is_empty():return no("装备仓守恒不符，未取出。")
	var saved=writer.call(c)
	if not saved is Dictionary or not saved.get("ok",false):return no("写档失败，保留待拾取。")
	p.assign(c);return {"ok":true,"count":count,"message":"已将 "+str(count)+" 件真实装备存入独立幻兽装备仓。"}
