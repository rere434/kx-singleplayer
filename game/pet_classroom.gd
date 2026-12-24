extends RefCounted
## Five-quality lessons: original increment table, original GUI tariff, earned currency only.
## Full individual escrow occupies its original roster capacity while classes are in progress.
const Reader=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Journal=preload("res://game/pet_journal.gd")
const Offices=preload("res://game/pet_offices.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const KEY="local_pet_classroom_v1"
const SCHEMA="kx.local-pet-classroom/1"
const CFG="res://rules/local_pet_classroom.json"
const LOCAL="user://local_pet_classroom.local.json"
const FEE=10
const CAP=2400
const DAY_LIMIT=5
const TITLES={"1":"道德","2":"知识","3":"体质","4":"仪态","5":"力量"}
var source=""
var seals={}
var points={}
var facts=""
var error=""
var births
var settings={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!=SCHEMA:return {}
	var d=DirAccess.open("user://")
	if not d or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var x=JSON.parse_string(f.get_as_text())
		if not x is Dictionary:return {}
		for k in x:
			if not b.has(k) or k=="schema":return {}
			b[k]=x[k]
	if not b.get("enabled") is bool or not Role._exact_int(b.get("duration_seconds"),1,2700):return {}
	b.duration_seconds=int(b.duration_seconds);return b
func fail(s:String)->bool:error=s;points={};facts="";return false
func _text(rel:String,cap:int)->PackedByteArray:
	var r=Reader.new();r.open(source);var p=r.locate(rel)
	if p.is_empty() or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>cap:return PackedByteArray()
	var b=FileAccess.get_file_as_bytes(p)
	if b.find(0)>=0:return PackedByteArray()
	seals[rel]={"path":p,"sha":FileAccess.get_sha256(p)};return b
func prepare(root:String,birth_ledger=null)->bool:
	source=root;settings=config();seals={};points={};facts="";error="";births=birth_ledger
	if settings.is_empty():return fail("本机课堂调参错误，不允许新报名。")
	if _text("version.dat",64).get_string_from_ascii().strip_edges()!="5670":return fail("需已核5670原课堂表。")
	var raw=_text("ini/EudemonAttClassPre.ini",1048576)
	if raw.is_empty():return fail("原五维课程增量表缺失。")
	for k in TITLES:points[k]={}
	for l in raw.get_string_from_ascii().split("\n",false):
		var a=l.strip_edges().split(" ",false)
		if a.is_empty():continue
		if a.size()!=3 or not TITLES.has(a[0]) or not a[1].is_valid_int() or a[1]!=str(int(a[1])) or int(a[1])<0 or int(a[1])>2400 or a[2]!="100" or points[a[0]].has(int(a[1])):return fail("原课程行缺失、冲突或超界。")
		points[a[0]][int(a[1])]=100
	for k in points:
		if points[k].size()!=2401:return fail("原五维×2401增量表不全。")
	var gui=_text("ini/skin/default/GUI.ini",16777216)
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var g={};var section=""
	for l in codec._decode(gui,codec._utf8_probe(gui)).split("\n",false):
		var v=l.strip_edges()
		if v.begins_with("[") and v.ends_with("]"):section=v
		elif section in ["[696-5081]","[696-5085]","[696-5086]"] and v.begins_with("Title="):
			if g.has(section):return fail("原学费标题冲突。")
			g[section]=v.trim_prefix("Title=")
	if g!={"[696-5081]":"10点灵石","[696-5085]":"20点功德值","[696-5086]":"10点灵石（赠）"}:return fail("原学费与实际GUI证据不符。")
	if _text("ini/EudemonType.ini",4194304).is_empty():return fail("原物种个体表缺失。")
	if births==null:
		births=Birth.new()
		if not births.open(root).ok:return fail("原个体身份表未核。")
	if births.root_path!=root or births.version!="5670" or births.rows.is_empty():return fail("原个体身份表未核。")
	facts=seals["ini/EudemonAttClassPre.ini"].sha
	return true
func fresh()->bool:
	if facts=="" or config()!=settings:return false
	var r=Reader.new();r.open(source)
	for k in seals:
		var p=r.locate(k)
		if p!=seals[k].path or p.is_empty() or FileAccess.get_sha256(p)!=seals[k].sha:return false
	return true
static func day(t:int)->int:return int((t+28800)/86400)
static func now()->int:return int(Time.get_unix_time_from_system())
static func values()->Dictionary:return {"1":0,"2":0,"3":0,"4":0,"5":0}
static func uid_of(pet)->String:
	return str(pet.get("birth6",{}).get("uid","")) if pet is Dictionary and pet.get("birth6") is Dictionary else ""
func ledger(p:Dictionary)->Dictionary:
	var owner=Wallet.Rest.owner(p)
	if owner=="" or facts=="" or not p.get("pets") is Dictionary:return {}
	var d=p.get(KEY,{"schema":SCHEMA,"owner":owner,"source":facts,"records":{},"active":{}})
	if not d is Dictionary or d.size()!=5 or d.get("schema")!=SCHEMA or d.get("owner")!=owner or d.get("source")!=facts or not d.get("records") is Dictionary or not d.get("active") is Dictionary or d.records.size()>10000 or d.active.size()>24:return {}
	for uid in d.records:
		var a=d.records[uid]
		if not uid is String or uid.is_empty() or uid.length()>160 or not a is Dictionary or a.size()!=6 or not a.get("type") is String or not births.rows.has(a.type) or a.get("row_sha") not in [births.rows[a.type].fingerprint,births.rows[a.type].base_fingerprint] or not a.get("quality") is Dictionary or a.quality.size()!=5 or not Role._exact_int(a.get("day"),0,50000) or not Role._exact_int(a.get("count"),1,5) or not Role._exact_int(a.get("last"),1,Wallet.Rest.MAX_TIME) or int(a.day)!=day(int(a.last)):return {}
		for k in TITLES:
			if not Role._exact_int(a.quality.get(k),0,2400) or int(a.quality[k])%100!=0:return {}
	var used={}
	for k in d.active:
		var a=d.active[k]
		if not k is String or k.is_empty() or not a is Dictionary or a.size()!=8 or a.get("id")!=k or not a.get("pet") is Dictionary or a.pet.get("deployed")!=false or a.pet.get("field_slot","")!="" or a.pet.has("relief_deputy") or a.pet.has("relief_first_echelon") or not TITLES.has(a.get("course")) or not Role._exact_int(a.get("start"),1,Wallet.Rest.MAX_TIME) or not Role._exact_int(a.get("duration"),1,2700) or not Role._exact_int(a.get("end"),int(a.start)+int(a.duration),int(a.start)+int(a.duration)) or a.get("fee")!=FEE or not a.get("payment_uid") is String or a.payment_uid.length()!=64 or not a.payment_uid.is_valid_hex_number():return {}
		var check=births.inspect(a.pet);var uid=uid_of(a.pet)
		if not check.get("ok",false) or check.uid!=uid or uid=="" or used.has(uid) or not d.records.has(uid) or d.records[uid].get("last")!=a.start or d.records[uid].type!=a.pet.type_id or int(d.records[uid].quality[a.course])>=2400:return {}
		used[uid]=true
	return d.duplicate(true)
func preview(p:Dictionary,key:String,course:String,t:int)->Dictionary:
	if not fresh() or not settings.enabled or not Role._exact_int(t,1,Wallet.Rest.MAX_TIME-2700):return no("原课堂源、单机配置或时间异常；不收费。")
	if not TITLES.has(course):return no("未知课程。")
	var d=ledger(p);var w=Wallet.ledger(p)
	if d.is_empty() or w.is_empty() or int(w.balance)<FEE or t<int(w.last):return no("本人档案无效或已赚普通灵石不足10。")
	var pet=p.pets.get(key,{})
	if not pet is Dictionary or pet.is_empty() or d.active.has(key) or p.pets.size()<=1 or pet.get("deployed")!=false or pet.get("field_slot","")!="" or pet.has("relief_deputy") or pet.has("relief_first_echelon"):return no("须选非最后一只、未出征、未登记候补或梯队的储备幻兽。")
	var office=Offices.records(p)
	var b=births.inspect(pet);var uid=uid_of(pet)
	if office.is_empty() or not b.get("ok",false) or uid=="" or b.uid!=uid or Star.effective(pet)<10:return no("需要已核个体、可验证10★（含本机评星）；原任职档异常亦不报名。")
	for a in office.roles.values():
		if a.get("uid")==uid or a.get("key")==key:return no("先解除原官职；本机不自动卸任。")
	var j=Journal.project(p,births)
	if not j.get("intact",false) or not j.individuals.any(func(r):return r.get("verified",false) and r.get("location")=="roster" and r.key==key and r.uid==uid):return no("个体保管/历史核验失败。")
	var probe=p.duplicate(true);probe.pets.erase(key)
	var why=Custody.conflict(probe,key,uid,"class",key)
	if why!="":return no(why)
	var r=d.records.get(uid,{"type":pet.type_id,"row_sha":pet.birth6.row_sha256,"quality":values(),"day":day(t),"count":0,"last":0})
	if r.type!=pet.type_id or r.row_sha!=pet.birth6.row_sha256:return no("旧素质记录与个体来源不符；不覆盖。")
	var n=int(r.count) if int(r.day)==day(t) else 0
	if t<int(r.last) or n>=DAY_LIMIT or int(r.quality[course])>=CAP:return no("本日已报名5堂、此科达到2400，或本机时间倒退。")
	if int(points[course].get(int(r.quality[course]),0))!=100:return no("源课程增量不能核对。")
	return {"ok":true,"key":key,"uid":uid,"course":course,"ledger":d,"record":r,"wallet":w,"pet":pet.duplicate(true),"before":int(r.quality[course]),"count":n,"day":day(t),"duration":settings.duration_seconds,"fee":FEE}
func enroll(p:Dictionary,q:Dictionary,t:int,writer:Callable)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid():return no("报名未确认。")
	if preview(p,str(q.key),str(q.course),t)!=q:return no("报价或个体已改变，不扣费。")
	var paid=Wallet.debit_verified(p,str(q.course),FEE,t)
	if not paid.ok:return paid
	paid.record.purchase.kind="pet_class_fee"
	var x=p.duplicate(true);x[Wallet.KEY]=paid.record
	var d=q.ledger.duplicate(true);var r=q.record.duplicate(true)
	r.day=q.day;r.count=int(q.count)+1;r.last=t;d.records[q.uid]=r
	d.active[q.key]={"id":q.key,"pet":q.pet,"course":q.course,"start":t,"duration":q.duration,"end":t+int(q.duration),"fee":FEE,"payment_uid":paid.record.purchase.uid}
	x.pets.erase(q.key);x[KEY]=d
	if ledger(x).is_empty() or Wallet.ledger(x).is_empty():return no("课堂或灵石账本验证失败。")
	var y=writer.call(x)
	if not y is Dictionary or not y.get("ok",false):return no(str(y.get("message","写档失败。")) if y is Dictionary else "写档失败。")
	p.assign(x);return {"ok":true,"message":"正式报名；同一UID进入课堂托管，未增加能力。"}
func return_pet(p:Dictionary,key:String,withdraw:bool,t:int,writer:Callable)->Dictionary:
	if not writer.is_valid() or not Role._exact_int(t,1,Wallet.Rest.MAX_TIME) or not fresh():return no("源课堂或写档状态已变；保管个体，未删除。")
	var d=ledger(p);var a=d.get("active",{}).get(key,{})
	if a.is_empty() or t<int(a.start) or (not withdraw and t<int(a.end)) or (withdraw and t>=int(a.end)):return no("未有可办理的课堂记录；完成后请领取，而非早退。")
	var pet=a.pet;var uid=uid_of(pet);var why=Custody.conflict(p,key,uid,"class",key)
	if why!="":return no(why)
	var x=p.duplicate(true);d.active.erase(key)
	if not withdraw:
		d.records[uid].quality[a.course]=mini(CAP,int(d.records[uid].quality[a.course])+100)
	x.pets[key]=pet.duplicate(true);x[KEY]=d
	if ledger(x).is_empty():return no("返还记录校验失败；个体仍保留课堂中。")
	var y=writer.call(x)
	if not y is Dictionary or not y.get("ok",false):return no(str(y.get("message","写档失败。")) if y is Dictionary else "写档失败。")
	p.assign(x)
	return {"ok":true,"message":("同一UID原样返还，早退无素质增量、无退款。" if withdraw else "课程完成；同一UID已返还，"+TITLES[a.course]+" +100（单独素质，不冒称原综合星评分）。")}

static func npc_identity(root:String)->bool:
	var r=Reader.new();r.open(root);var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var rows={}
	for rel in ["ini/NpcID.dat","ini/MapFlagNPC.ini","ini/GameMap.dat"]:
		var path=r.locate(rel)
		if path.is_empty() or FileAccess.get_size(path)>8388608:return false
		var b=FileAccess.get_file_as_bytes(path)
		if b.find(0)>=0:return false
		var id="1000" if rel.ends_with("GameMap.dat") else "4882"
		var section=false;var count=0;var vals={}
		for l in codec._decode(b,codec._utf8_probe(b)).split("\n",false):
			var t=l.strip_edges()
			if t.begins_with("[") and t.ends_with("]"):
				section=t=="["+id+"]"
				if section:count+=1
			elif section and t.contains("="):
				var k=t.get_slice("=",0)
				if vals.has(k):return false
				vals[k]=t.substr(t.find("=")+1)
		if count!=1:return false
		rows[rel]=vals
	return rows["ini/NpcID.dat"].get("Nickname")=="五道真人" and rows["ini/MapFlagNPC.ini"].get("mapid")=="1000" and rows["ini/MapFlagNPC.ini"].get("pos")=="266,232" and str(rows["ini/GameMap.dat"].get("File","")).to_lower()=="map/map/centercity03.dmap"
