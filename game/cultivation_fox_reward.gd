extends RefCounted
## 6133 explicitly promises a 10-star original fox. Exact UID is issued only
## in the same atomic genuine quest transaction; initial six are source bounds,
## combat base/level/loyalty independent configurable local choices.
const ID="402100"
const BODY="monster_401"
const NAME="秘色狐"
const ORIGIN="original_quest_6133"
const KEY="native_cultivation_followup_v1"
const Role=preload("res://game/role_creation.gd")
const Owner=preload("res://game/local_rest.gd")
const Pool=preload("res://game/source_encounters.gd")
const Space=preload("res://game/pet_roster_space.gd")
const Journal=preload("res://game/pet_journal.gd")
const Bounds={"hp":[7,252],"mp":[5,100],"atk":[3,100],"def":[1,50],"agi":[2,112],"luck":[0,100]}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func hex(s)->bool:return s is String and s.length()==64 and s.is_valid_hex_number() and s==s.to_lower()
static func evidence(p:Dictionary)->Dictionary:
	var d=p.get(KEY,{});var owner=Owner.owner(p)
	if owner=="" or Role.opening_mode(p)!="adventure" or not d is Dictionary or d.get("v")!=1 or d.get("owner")!=owner or not hex(d.get("uid")) or not hex(d.get("pre_uid")) or not d.get("paid") is Dictionary or not Role._exact_int(d.get("done"),1,8) or d.get("stamp")!=FileAccess.get_file_as_string("res://quests/cultivation_followup/catalog.json").sha256_text():return {}
	# Deployment keeps an already earned native individual independent of
	# currently missing map files, but never accepts an unrelated owner/old
	# no-reward tour as its previous paid quest chain.
	var old=p.get("native_cultivation_story_v1",{})
	if not old is Dictionary or old.get("owner")!=owner or old.get("uid")!=d.pre_uid or old.get("phase")!=5 or not old.get("paid") is Dictionary or not old.paid.has("6131") or not old.paid.has("6132") or not hex(old.get("stamp")):return {}
	var a=d.paid.get("6133",{})
	if not a is Dictionary or a.get("id")!="6133" or a.get("original_xp")!=5000 or a.get("original_gold")!=3000 or not a.get("materials") is Array or a.materials.size()!=2 or not a.get("issued") is Array or a.issued.size()!=2:return {}
	for i in 2:
		var item=["181011","180011"][i];var r=a.issued[i]
		if not r is Dictionary or r.size()!=3 or r.get("id")!=item or r.get("count")!=1 or r.get("uid")!=JSON.stringify([d.uid,"6133",item,1],"",true).sha256_text():return {}
	var mats=[]
	for m in a.materials:
		if not m is Dictionary or m.get("item")!="2010952" or m.get("kind")!="battle" or m.get("template")!="10003" or m.get("body")!=BODY or not hex(m.get("uid")) or not m.get("ticket") is String or not str(m.ticket).begins_with("cultivation-6133-") or m.get("enemy") not in ["enemy1","enemy2"]:return {}
		if m.uid!=JSON.stringify([d.uid,"6133",m.ticket,m.enemy,"2010952"],"",true).sha256_text() or m.uid in mats:return {}
		mats.append(m.uid)
	var token=JSON.stringify([owner,d.uid,d.pre_uid,"6133",mats],"",true).sha256_text()
	return {"uid":"cult-fox-"+token,"receipt":"cultivation-6133:"+token,"key":"cult_fox_"+token}
static func actual_species(ledger,root:String)->Dictionary:
	if ledger==null or ledger.root_path!=root or ledger.version!="5670":return {}
	var row:Dictionary=ledger.rows.get(ID,{})
	if row.get("name")!=NAME or row.get("local_bounds")!=Bounds or not hex(row.get("fingerprint")):return {}
	var pool=Pool.new();pool._codec.root_path=root
	return row if pool._check_model("401").ok else {}
static func pet_quote(p:Dictionary,ledger,root:String,c:Dictionary)->Dictionary:
	var row=actual_species(ledger,root)
	if row.is_empty() or p.get("pet_individual_schema")!=ledger.SCHEMA:return no("须本机实际原402100六维及401主体/贴图/动作；缺件不发宠。")
	if not p.get("pets") is Dictionary or not Journal.valid(p.get(Journal.KEY,Journal.fresh())):return no("真实幻兽名册或行历无效。")
	var cp=JSON.parse_string(FileAccess.get_file_as_string("res://rules/capture_policy.json"))
	if not cp is Dictionary or not cp.get("local") is Dictionary or not Role._exact_int(cp.local.get("pet_capacity"),1,1000000):return no("随身容量源不合法。")
	var space=Space.room(p,int(cp.local.pet_capacity))
	if not space.ok:return space
	for k in ["hp","atk","def","spd","base_mp"]:
		if not Role._exact_int(c.get(k),1,5000):return no("本机狐战斗基础无效。")
	if not Role._exact_int(c.get("loyalty"),60,100) or not Role._exact_int(c.get("level"),1,20):return no("本机狐等级/忠诚无效。")
	return {"ok":true,"source":row.fingerprint,"room":space.limit,"config":c.duplicate(true)}
static func issue(p:Dictionary,ledger,root:String,c:Dictionary)->Dictionary:
	var e=evidence(p);var q=pet_quote(p,ledger,root,c)
	if e.is_empty() or not q.ok:return no("缺已结的真实6133两原怪唯一物或狐原体。")
	var state=p[KEY];var paid:Dictionary=state.paid["6133"]
	if paid.get("fox_uid")!=e.uid or paid.get("fox_birth_source")!=q.source or paid.get("fox_mp")!=c.base_mp or p.pets.has(e.key) or p.get(Journal.KEY,Journal.fresh()).individuals.has(e.uid):return no("同任务狐签发已存在或不一致，未重复领取。")
	var rng=RandomNumberGenerator.new();rng.seed=str(e.uid).sha256_text().left(15).hex_to_int()
	var attrs={}
	for k in ["hp","atk","def","spd"]:attrs[k]=int(c[k])
	var pet={"id":e.key,"name":NAME,"type_id":ID,"avatar":BODY,"origin":ORIGIN,"level":int(c.level),"xp":0,"total_stars":10,"loyalty":int(c.loyalty),"attrs":attrs,"reward_base_mp":int(c.base_mp),"deployed":false}
	if not ledger.assign_new(pet,e.key,rng,e.uid):return no("未能建立本人真实原狐出生个体。")
	pet.birth6.acquired={"route":ORIGIN,"type_id":ID,"avatar":BODY,"receipt":e.receipt}
	if pet.birth6.row_sha256!=q.source or not ledger.inspect(pet).ok or Journal.proof(pet).is_empty():return no("实际狐出生/行历身份不符。")
	p.pets[e.key]=pet;Journal.released(p,e.key,ledger)
	if not p.get(Journal.KEY,{}).get("individuals",{}).has(e.uid) or combat_pet(p,pet,ledger).is_empty():return no("狐实际行历/出战源无法完全校验。")
	return {"ok":true,"uid":e.uid,"key":e.key}
static func combat_pet(p:Dictionary,pet:Dictionary,ledger)->Dictionary:
	var e=evidence(p)
	if e.is_empty() or ledger==null or not p.get("pets") is Dictionary:return {}
	var b=pet.get("birth6",{});var paid=p[KEY].paid["6133"]
	if not b is Dictionary or b.get("uid")!=e.uid or b.get("row_sha256")!=paid.get("fox_birth_source") or not Role._exact_int(paid.get("fox_mp"),1,5000) or pet.get("reward_base_mp")!=paid.fox_mp or pet.get("type_id")!=ID or pet.get("avatar")!=BODY or pet.get("origin")!=ORIGIN or not Role._exact_int(pet.get("total_stars"),10,1000000):return {}
	var actual=p.pets.get(e.key,{})
	if actual.is_empty() or actual.get("birth6")!=b or str(pet.get("id",e.key))!=e.key:return {}
	var count=0
	for k in p.pets:
		if p.pets[k] is Dictionary and p.pets[k].get("birth6",{}).get("uid")==e.uid:count+=1
	var a=Journal.proof(pet)
	if count!=1 or a.get("route")!=ORIGIN or a.get("receipt")!=e.receipt or not ledger.inspect(pet).ok or actual_species(ledger,ledger.root_path).is_empty():return {}
	return {"source_appearance":BODY,"skills":[],"mp":int(paid.fox_mp),"auto_template":"cultivation_fox"}
