extends RefCounted
## Per individual, never an original species name/foreign key or importer alias.
const FIELD="local_pet_nickname_v1"
const BASE="res://rules/pet_nickname.json"
const LOCAL="user://pet_nickname.local.json"
const Role=preload("res://game/role_creation.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Journal=preload("res://game/pet_journal.gd")
var pending={};var n=0;var reference={}
static func settings(overlay=null)->Dictionary:
	var cfg=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not cfg is Dictionary or cfg.size()!=4 or cfg.get("schema")!="kx.native-pet-nickname/1":return {}
	cfg.erase("schema")
	if overlay==null:
		overlay={}
		if FileAccess.file_exists(LOCAL):
			var f=FileAccess.open(LOCAL,FileAccess.READ)
			if f==null or f.get_length()>4096:return {}
			overlay=JSON.parse_string(f.get_as_text())
	if not overlay is Dictionary:return {}
	for k in overlay:
		if not cfg.has(k):return {}
		cfg[k]=overlay[k]
	return cfg if cfg.enabled is bool and Role._exact_int(cfg.max_characters,1,32) and Role._exact_int(cfg.ordinary_fee,0,1000000) else {}
static func approved(s:Variant,limit:int)->bool:
	if not s is String or limit<1 or limit>32 or s.length()<1 or s.length()>limit or s.strip_edges()!=s:return false
	var substantive=false
	for i in s.length():
		var c=s.unicode_at(i)
		# Conservative local display alphabet (not a claim about old server encoding).
		if c>=48 and c<=57 or c>=65 and c<=90 or c>=97 and c<=122 or c>=0x3400 and c<=0x9fff or c>=0x20000 and c<=0x2fa1f:substantive=true
		elif c not in [32,45,0xb7]:return false
	return substantive
static func known(pet:Dictionary)->Dictionary:
	var b=pet.get("birth6",{});var detail=pet.get(FIELD,{})
	if not b is Dictionary or not b.get("uid") is String or b.uid.is_empty() or b.uid.length()>160 or not detail is Dictionary:return {}
	if not pet.has(FIELD):return {"seq":0,"text":"","uid":b.uid,"type":pet.get("type_id","")}
	if detail.size()!=7 or detail.get("v")!=1 or detail.get("uid")!=b.uid or detail.get("type")!=pet.get("type_id") or not Role._exact_int(detail.get("seq"),1,1000000) or not Role._exact_int(detail.get("paid"),0,1000000) or not detail.get("text") is String or not detail.get("at") is String or str(detail.at).length()>40 or detail.at=="" or (detail.text!="" and not approved(detail.text,32)):return {}
	return detail.duplicate(true)
static func display(pet:Dictionary,original:String="")->String:
	var q=known(pet);var fallback=original if original!="" else str(pet.get("name",""))
	return str(q.text) if not q.is_empty() and q.text!="" else fallback
static func rejected(s:String)->Dictionary:return {"ok":false,"message":s}
static func subject(p:Dictionary,key:String,ledger)->Dictionary:
	if ledger==null or key=="" or not p.get("pets") is Dictionary or not p.pets.get(key) is Dictionary:return rejected("请选择当前本人随身的真实幻兽。")
	var pet=p.pets[key];var b=ledger.inspect(pet)
	if not b.get("ok",false) or (pet.has("id") and pet.id!=key):return rejected("缺该个体的有效出生号或原物种证明，不能按同名认领。")
	var uid=str(b.uid);var why=Custody.conflict(p,key,uid,"roster",key)
	if why!="":return rejected(why)
	var journal=Journal.project(p,ledger);var seen=false
	for row in journal.get("individuals",[]):
		if row.get("location")=="roster" and row.get("key")==key and row.get("uid")==uid and row.get("verified",false):seen=true
	if not seen or not journal.get("intact",false):return rejected("随身归属未核实；不更名。")
	var prev=known(pet)
	if prev.is_empty():return rejected("已有昵称记录与个体不符，不覆盖。")
	return {"ok":true,"key":key,"uid":uid,"type":str(pet.type_id),"species":str(pet.name),"old":str(prev.text),"seq":int(prev.seq),"name":display(pet)}
func cancel():
	pending={};reference={}
func quote(p:Dictionary,key:String,txt:String,reset:bool,ledger)->Dictionary:
	cancel();var cfg=settings()
	if cfg.is_empty() or not cfg.enabled:return rejected("昵称未开启或配置无效。")
	var who=subject(p,key,ledger)
	if not who.ok:return who
	if not Role._exact_int(p.get("gold"),0,2100000000) or int(p.gold)<int(cfg.ordinary_fee):return rejected("普通币不足或余额记录无效。")
	if reset:
		if who.old!="" and txt=="":pass
		else:return rejected("没有可恢复的昵称。")
	elif not approved(txt,int(cfg.max_characters)):return rejected("本机昵称可用汉字、英文字母、数字，另可用空格、中点、短横；不能空名、含路径或控制字符。")
	elif txt==who.old or txt==who.species:return rejected("没有变更；恢复原名请用专用入口。")
	if int(who.seq)>=1000000:return rejected("本机更名收据数已满。")
	n+=1;reference=p;pending={"n":n,"state":p.duplicate(true),"who":who,"cfg":cfg,"reset":reset,"text":txt}
	return {"ok":true,"token":n,"uid":who.uid,"old":who.name,"new":who.species if reset else txt,"fee":int(cfg.ordinary_fee),"message":"确认%s → %s，实际花费%d普通币？" % [who.name,who.species if reset else txt,int(cfg.ordinary_fee)]}
func commit(p:Dictionary,nonce:int,ledger,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(reference,p) or nonce!=pending.n or not writer.is_valid():return rejected("预览已过期。")
	var t=pending;cancel()
	if t.state!=p or settings()!=t.cfg or subject(p,t.who.key,ledger)!=t.who:return rejected("个体、保管位置、余额或参数已变，未改名。")
	var d=p.duplicate(true);var pet=d.pets[t.who.key];var fee=int(t.cfg.ordinary_fee)
	pet[FIELD]={"v":1,"uid":t.who.uid,"type":t.who.type,"seq":int(t.who.seq)+1,"text":t.text,"paid":fee,"at":Time.get_datetime_string_from_system(true)}
	if fee>0:d.gold=int(d.gold)-fee # A free rename must leave even the JSON-native numeric type intact.
	if known(pet).is_empty() or d.gold<0:return rejected("昵称校验未通过。")
	var saved=writer.call(d)
	if not saved is Dictionary or not saved.get("ok",false):return rejected("保存失败，未改名或扣费。")
	p.assign(d);return {"ok":true,"uid":t.who.uid,"message":"已%s：%s（原物种：%s），实扣%d普通币。" % ["恢复原名" if t.reset else "更名",display(pet),t.who.species,fee]}
