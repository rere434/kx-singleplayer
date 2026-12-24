extends RefCounted
## Original 290 SecretTask rows; local explicit interpretation of unproved units and success formula.
## Real base accounts and exact successful parcels; no pretend old server reward formula.
const Reader=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Eggs=preload("res://game/egg_package.gd")
const StoneLedger=preload("res://game/pet_stone_ledger.gd")
const Barracks=preload("res://game/pet_barracks.gd")
const KEY="local_pet_expedition_v1"
const SCHEMA="kx.local-pet-expedition/1"
const CFG="res://rules/local_pet_expedition.json"
const LOCAL="user://local_pet_expedition.local.json"
const LIMIT=1000000000
const FIELDS={"seconds_per_raw":[1,600],"time_divisor":[1,100000],"max_active":[1,10],"probability_denominator":[1,1000000000],"star_bonus_bp_per_star":[0,100],"base_coins":[1,1000],"base_stone_grade":[0,8],"base_stone_count":[1,100],"abort_gold_divisor":[1,1000000]}
const CATS=["海洋系","野鬼系","人形系","灵兽系"]
var source=""
var camp
var settings={}
var seals={}
var rows={}
var stones={}
var star_effects={}
var items={}
var signature=""
var error=""
static var display_cache
static var display_birth_context
static var display_birth_key=""
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func normalize(p)->Dictionary:
	if not p is Dictionary or p.size()!=FIELDS.size()+2 or p.get("schema")!=SCHEMA or not p.get("enabled") is bool:return {}
	var v=p.duplicate(true)
	for k in FIELDS:
		if not Role._exact_int(p.get(k),FIELDS[k][0],FIELDS[k][1]):return {}
		v[k]=int(p[k])
	return v
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if normalize(b).is_empty():return {}
	var d=DirAccess.open("user://")
	if not d or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if not b.has(k) or k=="schema":return {}
			b[k]=q[k]
	return normalize(b)
static func birth_key(b)->String:
	if b==null:return ""
	var ids=b.rows.keys();ids.sort();var rows_=[]
	for id in ids:
		var r=b.rows[id]
		rows_.append([id,r.get("fingerprint",""),r.get("base_fingerprint","")])
	return JSON.stringify([b.root_path,b.version,b.codex_input,b.policy,rows_],"",true).sha256_text()
static func display_model(root:String,births=null):
	var key=birth_key(births)
	if display_cache!=null and display_cache.source==root and is_same(display_birth_context,births) and key==display_birth_key and display_cache.fresh():return display_cache
	var model=load("res://game/pet_expedition.gd").new()
	var ok=model.prepare(root,births)
	display_cache=model if ok else null;display_birth_context=births;display_birth_key=key
	return model
func fail(s:String)->bool:error=s;rows={};signature="";return false
func num(t:String,lo:int=0,hi:int=LIMIT)->bool:return t.is_valid_int() and t==str(int(t)) and int(t)>=lo and int(t)<=hi
func prepare(root:String,births=null)->bool:
	source=root;settings=config();seals={};rows={};stones={};star_effects={};items={};signature="";error=""
	if settings.is_empty():return fail("本机秘境参数不合法。")
	camp=Barracks.new()
	if not camp.prepare(root,births):return fail("原兵营身份源缺失。")
	var r=Reader.new();r.open(root)
	for rel in ["ini/PetParadise.dat","ini/sdb_tsv/ItemType.tsv"]:
		var p=r.locate(rel)
		if p.is_empty() or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>67108864:return fail("缺原秘境表 "+rel)
		seals[rel]={"path":p,"sha":FileAccess.get_sha256(p)}
	var raw=FileAccess.get_file_as_bytes(seals["ini/PetParadise.dat"].path)
	if raw.find(0)>=0:return fail("原秘境表非明文。")
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var section="";var need={};var build=0
	for line in codec._decode(raw,codec._utf8_probe(raw)).split("\n",false):
		var v=line.strip_edges()
		if v.is_empty() or v.begins_with(";"):continue
		if v.begins_with("[") and v.ends_with("]"):section=v;continue
		var a=v.split("\t",false)
		for i in a.size():a[i]=a[i].strip_edges()
		if section=="[Building]" and a.size()>0 and a[0]=="7":
			if a!=PackedStringArray(["7","1000000","130","1","10","15","1","0","0"]):return fail("原秘境建筑行已变。")
			build+=1
		elif section=="[SecretTask]":
			if a.size()!=35 or not num(a[0],1,10000) or rows.has(a[0]) or a[2].is_empty() or a[3].is_empty():return fail("原任务字段不齐/冲突。")
			for i in range(a.size()):
				if i not in [2,3] and not num(a[i]):return fail("原任务数值异常。")
			if not num(a[1],1,10) or not num(a[7],1,3) or not num(a[8],1,1200) or not num(a[6],1,10000):return fail("原任务类型、时长或派宠上限异常。")
			var chance={};var special={}
			for i in [18,20,22,24,27,29,31,33]:
				var id=a[i];var n=int(a[i+1])
				if (id=="0")!=(n==0):return fail("原奖励道具与数量不匹配。")
				if n>0:
					var q=chance if i<26 else special
					if q.has(id):return fail("原同组物品重复。")
					q[id]=n;need[id]=true
			var bonus={}
			for i in CATS.size():bonus[CATS[i]]=int(a[9+i])
			rows[a[0]]={"id":a[0],"kind":int(a[1]),"name":a[2],"description":a[3],"icon":int(a[4]),"order":int(a[5]),"base_chance_raw":int(a[6]),"max_pets":int(a[7]),"duration_raw":int(a[8]),"family_bonus_raw":bonus,"preferred_type":a[13],"preferred_bonus_raw":int(a[14]),"abort_gold_raw":int(a[15]),"exp_raw":int(a[16]),"chance_coins":int(a[17]),"chance_parcels":chance,"star_coins":int(a[26]),"star_parcels":special}
		elif section=="[FlyGodItem]":
			if a.size()!=3 or not num(a[0],0,8) or stones.has(a[0]) or not num(a[1]) or not num(a[2]):return fail("原飞升石级别表无法核对。")
			stones[a[0]]={"purchase_raw":int(a[1]),"combine_raw":int(a[2])}
		elif section=="[PetStarEffect]":
			if a.size()!=4 or a[0]!="7" or not num(a[1],0,110) or not num(a[2],1001,1010) or not num(a[3]):return fail("原星效表行缺失。")
			var key=a[2]+"/"+a[1]
			if star_effects.has(key):return fail("原星效记录重复。")
			star_effects[key]=int(a[3])
	if build!=1 or rows.size()!=290 or stones.size()!=9 or star_effects.size()!=310 or need.size()!=17:return fail("原任务/石/星效/奖励物品族数量不符合5670已核版本。")
	var f=FileAccess.open(seals["ini/sdb_tsv/ItemType.tsv"].path,FileAccess.READ);var h=f.get_line().trim_prefix("\uFEFF").split("\t",true)
	if h.count("uID")!=1 or h.count("szName")!=1:return fail("原奖励物品表缺字段。")
	var ix=h.find("uID");var ni=h.find("szName")
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if l.length()>65536:return fail("原物品行过大。")
		var id=l.get_slice("\t",ix)
		if not need.has(id):continue
		var a=l.split("\t",true)
		if a.size()!=h.size() or items.has(id) or a[ni].is_empty():return fail("原奖励物品行缺损。")
		items[id]=a[ni]
	f.close()
	if items.size()!=need.size() or items.get("2008987")!="秘境经验包" or items.get("2014856")!="仙兽初阶神石结晶":return fail("真实原秘境奖励物品表不齐。")
	signature=(seals["ini/PetParadise.dat"].sha+"|"+JSON.stringify(items,"",true)).sha256_text()
	return true
func fresh()->bool:
	if signature=="" or config()!=settings or not camp.fresh():return false
	var r=Reader.new();r.open(source)
	for k in seals:
		var p=r.locate(k)
		if p!=seals[k].path or p.is_empty() or FileAccess.get_sha256(p)!=seals[k].sha:return false
	return true
func usable()->bool:return settings.get("enabled",false) and camp!=null and camp.settings.get("enabled",false) and not camp.admitted.is_empty()
func ready()->bool:return usable() and fresh()
static func duration(r:Dictionary,p:Dictionary)->int:return maxi(1,ceili(float(r.duration_raw)*float(p.seconds_per_raw)/float(p.time_divisor)))
static func chance(r:Dictionary,party:Array,p:Dictionary)->int:
	var raw=int(r.base_chance_raw);var stars=0
	for a in party:
		raw+=int(r.family_bonus_raw.get(a.family,0))
		if a.type==r.preferred_type:raw+=int(r.preferred_bonus_raw)
		stars+=int(a.stars)
	return clampi(floori(float(raw)*10000./float(p.probability_denominator))+stars*int(p.star_bonus_bp_per_star),0,10000)
static func roll_for(uid:String)->int:return int(uid.sha256_text().left(8).hex_to_int()%10000)
func ledger(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p);var held=camp.ledger(p) if camp!=null else {}
	if owner=="" or signature=="" or held.is_empty() or not Role._exact_int(p.get("gold"),0,LIMIT):return {}
	var d=p.get(KEY,{"schema":SCHEMA,"owner":owner,"source":signature,"active":{},"earned":0,"spent":0,"coins":0,"stones":{},"parcels":{},"completed":0,"aborted":0,"last":{}})
	if not d is Dictionary or d.size()!=12+int(d.has("parcel_history"))+int(d.has("stone_history")) or d.get("schema")!=SCHEMA or d.get("owner")!=owner or d.get("source")!=signature or not d.get("active") is Dictionary or d.active.size()>10 or not d.get("stones") is Dictionary or not d.get("parcels") is Dictionary or not d.get("last") is Dictionary:return {}
	for k in ["earned","spent","coins","completed","aborted"]:
		if not Role._exact_int(d.get(k),0,LIMIT):return {}
	if int(d.coins)!=int(d.earned)-int(d.spent):return {}
	for k in d.stones:
		if not stones.has(k) or not Role._exact_int(d.stones[k],1,LIMIT):return {}
	for k in d.parcels:
		if not items.has(k) or not Role._exact_int(d.parcels[k],1,LIMIT):return {}
	var stone_check=StoneLedger.validate(p,d,owner)
	if stone_check.is_empty():return {}
	if d.has("parcel_history"):
		var ph=d.parcel_history
		if not ph is Dictionary or ph.size()!=2 or not ph.get("received") is Dictionary or not ph.get("opened") is Dictionary:return {}
		for k in ph.received:
			if not items.has(k) or not Role._exact_int(ph.received[k],1,LIMIT):return {}
			if not Role._exact_int(ph.opened.get(k,0),0,int(ph.received[k])) or int(d.parcels.get(k,0))!=int(ph.received[k])-int(ph.opened.get(k,0)):return {}
		for k in d.parcels:
			if not ph.received.has(k):return {}
		for k in ph.opened:
			if (not Eggs.SECRET_ROUTES.has(k) and not StoneLedger.CRYSTALS.has(k)) or not ph.received.has(k) or not Role._exact_int(ph.opened[k],1,int(ph.received[k])):return {}
		var redemption=p.get(Eggs.SECRET_KEY,{})
		if not redemption is Dictionary or not redemption.get("receipts",{}) is Dictionary:return {}
		var count={}
		for a in redemption.get("receipts",{}).values():
			if not a is Dictionary or not Eggs.SECRET_ROUTES.has(a.get("parcel")):return {}
			count[a.parcel]=int(count.get(a.parcel,0))+1
		for k in stone_check.opened:
			if count.has(k):return {}
			count[k]=stone_check.opened[k]
		if count.size()!=ph.opened.size():return {}
		for k in ph.opened:
			if int(count.get(k,0))!=int(ph.opened[k]):return {}
	elif p.has(Eggs.SECRET_KEY) or not stone_check.opened.is_empty():return {}
	var used={};var tasks={}
	for id in d.active:
		var a=d.active[id]
		if not id is String or id.length()!=64 or not id.is_valid_hex_number() or not a is Dictionary or a.size()!=8 or not rows.has(a.get("task")) or tasks.has(a.task) or not a.get("party") is Array or a.party.is_empty() or a.party.size()>rows[a.task].max_pets or not Role._exact_int(a.get("start"),1,Rest.MAX_TIME) or not Role._exact_int(a.get("end"),1,Rest.MAX_TIME):return {}
		var rule=normalize(a.get("policy"))
		if rule.is_empty() or a.get("uid")!=id or int(a.end)!=int(a.start)+duration(rows[a.task],rule) or not Role._exact_int(a.get("roll"),roll_for(id),roll_for(id)):return {}
		for q in a.party:
			if not q is Dictionary or q.size()!=5 or not q.get("id") is String or not held.stationed.has(q.id) or used.has(q.id):return {}
			var pet=held.stationed[q.id]
			if q.get("uid")!=Barracks.uid(pet.pet) or q.get("type")!=pet.pet.type_id or q.get("family")!=pet.family or not Role._exact_int(q.get("stars"),Star.effective(pet.pet),Star.effective(pet.pet)):return {}
			used[q.id]=true
		if not Role._exact_int(a.get("chance"),chance(rows[a.task],a.party,rule),chance(rows[a.task],a.party,rule)):return {}
		tasks[a.task]=true
	if not d.last.is_empty():
		var q=d.last
		if q.size()!=7 or not q.get("uid") is String or q.uid.length()!=64 or not q.uid.is_valid_hex_number() or d.active.has(q.uid) or not rows.has(q.get("task")) or q.get("result") not in ["success","base","aborted"] or not Role._exact_int(q.get("coins"),0,LIMIT) or not q.get("stones") is Dictionary or not q.get("parcels") is Dictionary or not Role._exact_int(q.get("at"),1,Rest.MAX_TIME):return {}
		for k in q.stones:
			if not stones.has(k) or not Role._exact_int(q.stones[k],1,LIMIT):return {}
		for k in q.parcels:
			if not items.has(k) or not Role._exact_int(q.parcels[k],1,LIMIT):return {}
	return d.duplicate(true)
func preview(p:Dictionary,id:String,keys:Array,t:int)->Dictionary:
	# Empty UI selection cannot authorize any dispatch, so do not run a full
	# source/portrait/table recheck simply to display "pick a pet".
	if keys.is_empty():return no("请先选择真实驻营幻兽。")
	if not ready() or not rows.has(id) or not Role._exact_int(t,1,Rest.MAX_TIME-720000):return no("秘境新派驻关闭、原资料异常或时间不符。")
	var d=ledger(p);var h=camp.ledger(p);var r=rows[id]
	if d.is_empty() or h.is_empty() or d.active.size()>=int(settings.max_active) or keys.is_empty() or keys.size()>int(r.max_pets):return no("需要有效兵营/秘境账本及原允许宠数；当前任务数量不可再增。")
	var busy={}
	for a in d.active.values():
		if a.task==id:return no("同一原任务正在进行。")
		for q in a.party:busy[q.id]=true
	var list=[]
	for k in keys:
		if not k is String or busy.has(k) or not h.stationed.has(k):return no("请选择本人兵营中未派任务、不同UID的幻兽。")
		var a=h.stationed[k];var pet=a.pet;var f=camp.admitted.get(pet.type_id,{})
		if f.is_empty() or f.family!=a.family or f.proof!=a.proof or Star.effective(pet)<0:return no("原分系与个体星级不能复核。")
		list.append({"id":k,"uid":Barracks.uid(pet),"type":pet.type_id,"family":a.family,"stars":Star.effective(pet)});busy[k]=true
	var rule=settings.duplicate(true)
	return {"ok":true,"task":id,"party":list,"ledger":d,"policy":rule,"duration":duration(r,rule),"chance":chance(r,list,rule)}
func dispatch(p:Dictionary,q:Dictionary,t:int,writer:Callable)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid():return no("未确认派驻。")
	var keys=[]
	for a in q.party:keys.append(a.id)
	if preview(p,q.task,keys,t)!=q:return no("任务、规则或宠物已变化；未派驻。")
	var uid=Crypto.new().generate_random_bytes(32).hex_encode()
	if uid.length()!=64 or q.ledger.active.has(uid):return no("独立任务编号生成失败。")
	var x=p.duplicate(true);var d=q.ledger.duplicate(true)
	d.active[uid]={"uid":uid,"task":q.task,"party":q.party,"policy":q.policy,"start":t,"end":t+int(q.duration),"chance":q.chance,"roll":roll_for(uid)}
	x[KEY]=d
	if ledger(x).is_empty():return no("新秘境凭据无法校验。")
	var r=writer.call(x)
	if not r is Dictionary or not r.get("ok",false):return no(str(r.get("message","写档失败。")) if r is Dictionary else "写档失败。")
	p.assign(x);return {"ok":true,"uid":uid,"message":"已派真实驻营个体；计时完成后领取。未扣其他费用。"}
func settlement_quote(p:Dictionary,uid:String,abort:bool,t:int)->Dictionary:
	if not fresh() or not Role._exact_int(t,1,Rest.MAX_TIME):return no("源或时间已改变；原派驻记录保留。")
	var d=ledger(p);var a=d.get("active",{}).get(uid,{})
	if a.is_empty() or t<int(a.start) or (abort and t>=int(a.end)) or (not abort and t<int(a.end)):return no("无可办理任务；未到期不能领取，到期不能按中途放弃。")
	var r=rows[a.task];var rule=normalize(a.policy);var fee=maxi(1,ceili(float(r.abort_gold_raw)/float(rule.abort_gold_divisor))) if abort and int(r.abort_gold_raw)>0 else 0
	if int(p.gold)<fee:return no("原放弃费折算本机银两不足；继续保留。")
	var success=not abort and int(a.roll)<int(a.chance)
	var coins=0 if abort else int(rule.base_coins)+(int(r.chance_coins) if success else 0)
	var gain_stones={} if abort else {str(rule.base_stone_grade):rule.base_stone_count}
	var gain_items=r.chance_parcels.duplicate(true) if success else {}
	if int(d.earned)+coins>LIMIT:return no("乐园币账户达到容量；暂不丢奖。")
	for k in gain_stones:
		if int(d.stones.get(k,0))+int(gain_stones[k])>LIMIT:return no("飞升石账户已满。")
	for k in gain_items:
		if int(d.parcels.get(k,0))+int(gain_items[k])>LIMIT:return no("原秘境奖励仓已满。")
	return {"ok":true,"uid":uid,"abort":abort,"task":a.task,"record":a,"ledger":d,"gold":int(p.gold),"fee":fee,"result":"aborted" if abort else ("success" if success else "base"),"coins":coins,"stones":gain_stones,"parcels":gain_items}
func settle(p:Dictionary,q:Dictionary,t:int,writer:Callable)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid() or settlement_quote(p,str(q.uid),bool(q.abort),t)!=q:return no("任务领取或放弃条件已变化。")
	var d=q.ledger.duplicate(true);d.active.erase(q.uid)
	var x=p.duplicate(true);x.gold=int(x.gold)-int(q.fee)
	d.earned=int(d.earned)+int(q.coins);d.coins=int(d.coins)+int(q.coins)
	for k in q.stones:
		d.stones[k]=int(d.stones.get(k,0))+int(q.stones[k])
		if d.has("stone_history"):
			if int(d.stone_history.received.get(k,0))+int(q.stones[k])>LIMIT:return no("石累计实得账户达到容量；原任务保留。")
			StoneLedger.add(d.stone_history.received,k,int(q.stones[k]))
	# The real prior unopened account is the only admissible migration baseline.
	if not d.has("parcel_history"):d.parcel_history={"received":d.parcels.duplicate(true),"opened":{}}
	for k in q.parcels:
		if int(d.parcel_history.received.get(k,0))+int(q.parcels[k])>LIMIT:return no("原包累计账户达到容量；暂保留任务。")
		d.parcels[k]=int(d.parcels.get(k,0))+int(q.parcels[k])
		d.parcel_history.received[k]=int(d.parcel_history.received.get(k,0))+int(q.parcels[k])
	if q.abort:d.aborted=int(d.aborted)+1
	else:d.completed=int(d.completed)+1
	d.last={"uid":q.uid,"task":q.task,"result":q.result,"coins":q.coins,"stones":q.stones,"parcels":q.parcels,"at":t};x[KEY]=d
	if ledger(x).is_empty():return no("秘境账户不平衡；保留任务不丢奖。")
	var r=writer.call(x)
	if not r is Dictionary or not r.get("ok",false):return no(str(r.get("message","写档失败。")) if r is Dictionary else "写档失败。")
	p.assign(x);return {"ok":true,"message":"已按原放弃费终止；无奖励。" if q.abort else ("探索成功：基础币/石以及原成功额外奖励已记入本人仓。" if q.result=="success" else "探索完成：未取得额外奖励，真实基础币/石已记入仓。")}

# Read-only visual admission for all actual unopened parcels with one
# deep source model and one ledger verification. The click and final CAS
# still use independent full egg_quote/egg_open; no display proof authorizes spending.
func egg_availability(p:Dictionary)->Dictionary:
	var d=ledger(p);var out={}
	if d.is_empty() or not d.parcels.keys().any(func(k):return Eggs.SECRET_ROUTES.has(k)) or not fresh():return out
	var model=Eggs.source(source,camp.births,true)
	if model.ledger(p).is_empty():return out
	var red=model.secret_supply(p,p.get(Eggs.KEY,{}).get("receipts",{}))
	if red.is_empty() or red.count>=100000:return out
	for parcel in d.parcels:
		var binding=model.secret_bindings.get(parcel,{})
		if not binding.is_empty() and Eggs.SECRET_ROUTES.has(parcel) and int(d.parcels[parcel])>=1 and int(p.inventory.get(binding.egg,0))<Eggs.STOCK_CAP:out[parcel]=true
	return out

func egg_quote(p:Dictionary,parcel:String=Eggs.SECRET_PARCEL)->Dictionary:
	if not fresh():return no("本机原资料已变化；原礼包保留。")
	if not Eggs.SECRET_ROUTES.has(parcel):return no("尚未有此原奖励包的明确审阅对应；保留原实物。")
	var d=ledger(p)
	if d.is_empty() or int(d.parcels.get(parcel,0))<1:return no("没有实际已获得的该原秘境礼包。")
	var m=Eggs.source(source,camp.births,true);var bind_=m.secret_bindings.get(parcel,{})
	if bind_.is_empty() or m.ledger(p).is_empty():return no("原礼包同说明、旧明确映射、原蛋和出生源或旧持蛋账未通过；不拆包。")
	var egg=str(bind_.egg);var stock=int(p.inventory.get(egg,0))
	if stock>=Eggs.STOCK_CAP:return no("真实持蛋库存已满；保留原礼包。")
	var red=m.secret_supply(p,p.get(Eggs.KEY,{}).get("receipts",{}))
	if red.is_empty() or red.count>=100000:return no("独立秘境供给收据不全，保留。")
	return {"ok":true,"parcel":parcel,"egg":egg,"ledger":d,"proof":bind_.proof,"stock":stock,"redemption":red.record}
func egg_open(p:Dictionary,q:Dictionary,t:int,writer:Callable)->Dictionary:
	if not writer.is_valid() or not q.get("ok",false) or not Role._exact_int(t,1,Rest.MAX_TIME) or egg_quote(p,str(q.get("parcel","")))!=q:return no("礼包确认或原供给源发生变化；不拆包。")
	var x=p.duplicate(true);var d=q.ledger.duplicate(true);var parcel=q.parcel;var egg=q.egg
	if not d.has("parcel_history"):d.parcel_history={"received":d.parcels.duplicate(true),"opened":{}}
	var left=int(d.parcels[parcel])-1
	if left==0:d.parcels.erase(parcel)
	else:d.parcels[parcel]=left
	d.parcel_history.opened[parcel]=int(d.parcel_history.opened.get(parcel,0))+1
	var r=q.redemption.duplicate(true);var nonce=Crypto.new().generate_random_bytes(32).hex_encode()
	if nonce.length()!=64 or r.receipts.has(nonce):return no("独立领取号生成失败。")
	r.receipts[nonce]={"parcel":parcel,"egg":egg,"proof":q.proof,"time":t,"hatch_serial":0,"hatch_uid":""}
	x[KEY]=d;x[Eggs.SECRET_KEY]=r;x.inventory[egg]=int(q.stock)+1
	var m=Eggs.source(source,camp.births,true)
	if ledger(x).is_empty() or m.ledger(x).is_empty():return no("秘境与持蛋守恒不符，原礼包未消耗。")
	var result=writer.call(x)
	if not result is Dictionary or not result.get("ok",false):return no(str(result.get("message","保存失败。")) if result is Dictionary else "保存失败。")
	p.assign(x);return {"ok":true,"message":"已开启一枚真实"+items[parcel]+"，取得原"+egg+"蛋×1；无灵石费用，到原孵化位放入。","receipt":nonce}
