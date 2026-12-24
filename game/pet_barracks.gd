extends RefCounted
## Actual owned full UID per original species, not one copy per display name.
## Four families are source-reviewed; the original catalogue's "原生宠" is not assigned by number.
const Birth=preload("res://game/pet_birth_stats.gd")
const Reader=preload("res://world/source_reader.gd")
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const Rest=preload("res://game/local_rest.gd")
const Journal=preload("res://game/pet_journal.gd")
const Offices=preload("res://game/pet_offices.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Catalog=preload("res://game/egg_codex_family.gd")
const Evidence=preload("res://game/egg_family_evidence.gd")
const Home=preload("res://game/local_home.gd")
const Capture=preload("res://game/capture_system.gd")
const KEY="local_pet_barracks_v1"
const SCHEMA="kx.local-pet-barracks/1"
const CFG="res://rules/local_pet_barracks.json"
const LOCAL="user://local_pet_barracks.local.json"
const CATS=["海洋系","人形系","野鬼系","灵兽系"]
const SOURCES=["version.dat","ini/PetParadise.dat","ini/PetBuyPriceInfo.dat","ini/EudemonType.ini"]
var source=""
var births
var settings={}
var seals={}
var admitted={}
var catalogue=Catalog.new()
var error=""
var housing=null
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!=SCHEMA or not b.get("enabled") is bool:return {}
	var d=DirAccess.open("user://")
	if not d or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>512:return {}
		var x=JSON.parse_string(f.get_as_text())
		if not x is Dictionary or x.size()!=1 or not x.get("enabled") is bool:return {}
		b.enabled=x.enabled
	return b
func fail(s:String)->bool:error=s;admitted={};return false
func prepare(root:String,birth_ledger=null)->bool:
	source=root;births=birth_ledger;seals={};admitted={};error="";housing=null;settings=config()
	if settings.is_empty():return fail("兵营配置异常。")
	var reader=Reader.new();reader.open(root);var bs={}
	for k in SOURCES:
		var p=reader.locate(k)
		if p.is_empty() or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>8388608:return fail("缺原表 "+k)
		var b=FileAccess.get_file_as_bytes(p)
		if b.find(0)>=0:return fail("原表非明文 "+k)
		bs[k]=b;seals[k]={"path":p,"sha":FileAccess.get_sha256(p)}
	if bs["version.dat"].get_string_from_ascii().strip_edges()!="5670":return fail("未核版本。")
	var inside=false;var hits=0
	for l in bs["ini/PetParadise.dat"].get_string_from_ascii().split("\n",false):
		var a=l.strip_edges()
		if a.begins_with("["):inside=a=="[Building]"
		elif inside and a.split("\t",false)==PackedStringArray(["6","1000000","130","1","0","0","0","0","0"]):hits+=1
	if hits!=1:return fail("原兵营建筑行不完整。")
	if births==null:
		births=Birth.new()
		if not births.open(root).ok:return fail("原个体表缺失。")
	if births.root_path!=root or births.version!="5670":return fail("个体表与当前资源目录不符。")
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var names={};var trade={};var duplicate={}
	for l in codec._decode(bs["ini/PetBuyPriceInfo.dat"],codec._utf8_probe(bs["ini/PetBuyPriceInfo.dat"])).split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not a[0].is_valid_int():continue
		if a.size()!=5 or trade.has(a[0]):duplicate[a[0]]=true;continue
		trade[a[0]]=a[1];names[a[1]]=int(names.get(a[1],0))+1
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(Evidence.Proof))
	if not manifest is Dictionary or manifest.get("schema")!="kx.egg-family-review/1" or manifest.get("client")!="5670" or not manifest.get("rows") is Dictionary:return fail("缺独立已审家族依据。")
	catalogue.read(births.codex_input);var unique={}
	for id in births.rows:
		var b=births.rows[id];var key=b.name+"|"+Evidence.signature(b.local_bounds)
		unique[key]=int(unique.get(key,0))+1
	for id in births.rows:
		var b=births.rows[id];var sig=Evidence.signature(b.local_bounds)
		if duplicate.has(id) or trade.get(id)!=b.name or names.get(b.name)!=1 or sig=="" or int(b.local_bounds.hp[1])<1 or unique.get(b.name+"|"+sig)!=1:continue
		var r=manifest.rows.get(id,{})
		var reviewed=r is Dictionary and r.get("family") in CATS and r.get("name")==b.name and r.get("bounds_proof")==sig
		var cat=catalogue.rows.get(b.name,{})
		var family="";var pid=0
		if catalogue.valid and cat.get("family") in CATS and cat.get("bounds")==b.local_bounds:
			if reviewed and (r.family!=cat.family or int(r.pid)!=int(cat.pid)):continue
			family=cat.family;pid=int(cat.pid)
		elif reviewed and (not catalogue.valid or cat.is_empty()):
			family=r.family;pid=int(r.pid)
		if family=="" or pid<1:continue
		admitted[id]={"type":id,"name":b.name,"family":family,"pid":pid,"proof":sig}
	return true
func fresh()->bool:
	if settings.is_empty() or config()!=settings or not catalogue.current(true) or seals.size()!=SOURCES.size():return false
	var r=Reader.new();r.open(source)
	for k in seals:
		var path=r.locate(k)
		if path!=seals[k].path or path.is_empty() or FileAccess.get_sha256(path)!=seals[k].sha:return false
	return true
func ready()->bool:return not admitted.is_empty() and settings.get("enabled",false) and fresh()
static func uid(pet)->String:
	return str(pet.get("birth6",{}).get("uid","")) if pet is Dictionary and pet.get("birth6") is Dictionary else ""
func ledger(p:Dictionary)->Dictionary:
	var owner=Rest.owner(p)
	if owner=="" or births==null or not p.get("pets") is Dictionary:return {}
	var d=p.get(KEY,{"schema":SCHEMA,"owner":owner,"stationed":{}})
	if not d is Dictionary or d.size()!=3 or d.get("schema")!=SCHEMA or d.get("owner")!=owner or not d.get("stationed") is Dictionary or d.stationed.size()>512:return {}
	var seen_types={};var seen_uids={}
	for key in d.stationed:
		var a=d.stationed[key]
		if not key is String or key=="" or not a is Dictionary or a.size()!=6 or a.get("id")!=key or a.get("from") not in ["roster","home"] or a.get("family") not in CATS or not a.get("pet") is Dictionary or a.pet.get("deployed")!=false or a.pet.get("field_slot","")!="" or a.pet.has("relief_deputy") or a.pet.has("relief_first_echelon") or not a.get("proof") is String or a.proof.length()!=64 or not Role._exact_int(a.get("time"),1,Rest.MAX_TIME):return {}
		var check=births.inspect(a.pet);var type=a.pet.get("type_id");var own=uid(a.pet)
		if not check.get("ok",false) or own=="" or check.uid!=own or seen_types.has(type) or seen_uids.has(own):return {}
		seen_types[type]=true;seen_uids[own]=true
	return d.duplicate(true)
func _home(p:Dictionary)->Dictionary:
	if not p.has("singleplayer_home"):return {}
	if housing==null or not housing.fresh():
		housing=Home.new()
		if not housing.prepare(source):return {}
	return housing.ledger(p)
func _locations(p:Dictionary)->Dictionary:
	var h=_home(p)
	return {"roster":p.pets,"home":h.get("pets",{})}
func station_quote(p:Dictionary,where_:String,key:String)->Dictionary:
	if not ready() or where_ not in ["roster","home"] or Role.opening_mode(p)!="adventure":return no("原兵营/分系源或本机配置未核。")
	var d=ledger(p);var office=Offices.records(p);var locations=_locations(p)
	if d.is_empty() or office.is_empty():return no("人物保管或任职记录异常。")
	var pet=locations[where_].get(key,{})
	if not pet is Dictionary or pet.is_empty() or d.stationed.has(key) or key in ["starter","feed1","pet1","pet2"] or pet.get("origin")=="local_native_starter" or pet.get("deployed")!=false or pet.get("field_slot","")!="" or pet.has("relief_deputy") or pet.has("relief_first_echelon") or (where_=="roster" and p.pets.size()<=1):return no("需本人普通储备、非最后一只随身宠；不能自动卸任或退梯队。")
	var b=births.inspect(pet);var own=uid(pet);var family=admitted.get(pet.get("type_id"),{})
	if not b.get("ok",false) or own=="" or family.is_empty():return no("个体记录或原四系身份未核。原生/未分类宠不强分。")
	for a in office.roles.values():
		if a.get("uid")==own or a.get("key")==key:return no("先由本人解除官职，不偷偷卸任。")
		var k=str(a.get("key",""));var n=int(locations.roster.has(k))+int(locations.home.has(k))
		if n!=1 or uid(locations.roster.get(k,locations.home.get(k)))!=str(a.get("uid","")):return no("已有官职与原保管个体不一致；不修改。")
	var j=Journal.project(p,births)
	if not j.get("intact",false) or not j.individuals.any(func(r):return r.get("verified",false) and r.get("location")==where_ and r.uid==own and r.key==key):return no("本人原保管或出生身份无法核对。")
	for a in d.stationed.values():
		if a.pet.type_id==pet.type_id:return no("兵营该物种已驻一只；先取回原个体。")
	var check=p.duplicate(true)
	if where_=="roster":check.pets.erase(key)
	else:
		var h=_home(p)
		if h.is_empty():return no("原宠仓档案不可读。")
		check.singleplayer_home.pets.erase(key)
	var why=Custody.conflict(check,key,own,"barracks",key)
	if why!="":return no(why)
	return {"ok":true,"from":where_,"key":key,"pet":pet.duplicate(true),"ledger":d,"family":family.duplicate(true),"home":_home(p) if where_=="home" else {}}
func station(p:Dictionary,q:Dictionary,t:int,writer:Callable)->Dictionary:
	if not writer.is_valid() or not q.get("ok",false) or not Role._exact_int(t,1,Rest.MAX_TIME) or station_quote(p,str(q.get("from","")),str(q.get("key","")))!=q:return no("驻扎确认、原个体或源已变化。")
	var x=p.duplicate(true);var d:Dictionary=q.ledger.duplicate(true)
	if q.from=="roster":x.pets.erase(q.key)
	else:
		var h=q.home.duplicate(true)
		if t<int(h.last):return no("本机时钟倒退，保留原仓库。")
		h.pets.erase(q.key);h.last=t;x.singleplayer_home=h
	d.stationed[q.key]={"id":q.key,"pet":q.pet,"from":q.from,"family":q.family.family,"proof":q.family.proof,"time":t}
	x[KEY]=d
	if ledger(x).is_empty():return no("兵营凭证无法复核。")
	var r=writer.call(x)
	if not r is Dictionary or not r.get("ok",false):return no(str(r.get("message","写档失败。")) if r is Dictionary else "写档失败。")
	p.assign(x);return {"ok":true,"message":"同一完整个体已派驻；没有产出秘境奖励。"}
static func expedition_busy(p:Dictionary,key:String,own:String)->bool:
	var d=p.get("local_pet_expedition_v1",{})
	if not d is Dictionary or (p.has("local_pet_expedition_v1") and not d.get("active") is Dictionary):return true
	for a in d.get("active",{}).values():
		if not a is Dictionary or not a.get("party") is Array:return true
		for q in a.party:
			if not q is Dictionary:return true
			if q.get("id")==key or q.get("uid")==own:return true
	return false
func return_quote(p:Dictionary,key:String)->Dictionary:
	if not fresh():return no("原兵营源已变化，原个体保留。")
	var d=ledger(p);var a=d.get("stationed",{}).get(key,{})
	if a.is_empty():return no("没有此派驻记录。")
	if expedition_busy(p,key,uid(a.pet)):return no("此个体正在秘境任务中；先完成领取或终止。")
	var why=Custody.conflict(p,key,uid(a.pet),"barracks",key)
	if why!="":return no(why)
	var h={}
	if a.from=="roster":
		var cap=Capture.new()
		var room=cap.carry_room(p)
		if not room.ok:return no(str(room.message)+"；原个体继续留营。")
	else:
		var pact=preload("res://game/pet_soul_pact.gd").protection(p,a.pet)
		if pact!="":return no(pact)
		h=_home(p)
		if h.is_empty() or int(h.buildings.get("400",0))<1 or h.pets.size()>=Home.PET_SLOTS[int(h.buildings["400"])]:return no("原房屋宠仓已满或不可读；此幻兽继续留营。")
	return {"ok":true,"key":key,"ledger":d,"item":a,"home":h}
func return_pet(p:Dictionary,q:Dictionary,t:int,writer:Callable)->Dictionary:
	if not q.get("ok",false) or not writer.is_valid() or not Role._exact_int(t,1,Rest.MAX_TIME) or return_quote(p,str(q.get("key","")))!=q:return no("取出条件已变化，保留派驻。")
	var d=q.ledger.duplicate(true);d.stationed.erase(q.key);var x=p.duplicate(true)
	if q.item.from=="roster":x.pets[q.key]=q.item.pet.duplicate(true)
	else:
		var h=q.home.duplicate(true)
		if t<int(h.last):return no("本机时间倒退，保留派驻。")
		h.pets[q.key]=q.item.pet.duplicate(true);h.last=t;x.singleplayer_home=h
	x[KEY]=d
	if ledger(x).is_empty():return no("返还凭据无法复核。")
	var r=writer.call(x)
	if not r is Dictionary or not r.get("ok",false):return no(str(r.get("message","写档失败。")) if r is Dictionary else "写档失败。")
	p.assign(x);return {"ok":true,"message":"同一UID完整取回原保管处；没有新费用。"}
