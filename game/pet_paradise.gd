extends RefCounted
## Original PetParadise.dat [Building] and independently earned offline ascension.
## This does not assert that an online server unlock/currency ledger is recovered.
const Reader=preload("res://world/source_reader.gd")
const Role=preload("res://game/role_creation.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Expedition=preload("res://game/pet_expedition.gd")
const StoneWorkshop=preload("res://game/pet_stone_workshop.gd")
const Forging=preload("res://game/pet_forging.gd")
const Barracks=preload("res://game/pet_barracks.gd")
const Classroom=preload("res://game/pet_classroom.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const KEY="local_pet_paradise_v1"
const SCHEMA="kx.local-pet-paradise/1"
const CFG="res://rules/local_pet_paradise.json"
const LOCAL="user://local_pet_paradise.local.json"
const SOURCE="ini/PetParadise.dat"
const MONEY_CAP=1000000000
const NAMES={"1":"远程幻化","2":"远程上课","3":"幻兽飞升台","5":"锻造台","6":"兵营","7":"秘境","8":"品质进阶"}
const UNAVAILABLE={"8":"原按钮和原表存在，品质进阶实际语义未全部核实。"}
var root_path=""
var rules={}
var rows={}
var rank_row={}
var class_source=null
var camp_source=null
var secret_source=null
var forge_source=null
var stone_source=null
var source_path=""
var source_sha=""
var signature=""
var error=""
static var hub_cache
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!=SCHEMA:return {}
	var dd=DirAccess.open("user://")
	if not dd or dd.is_link(LOCAL.get_file()) or dd.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	if not b.get("enabled") is bool or not Role._exact_int(b.get("gold_divisor"),1,1000000):return {}
	b.gold_divisor=int(b.gold_divisor);return b
static func shared(root:String):
	# A source model only, no role or transaction in cache; every menu entry
	# rechecks original building/rank SHA, every child rechecks its own source.
	if hub_cache!=null and hub_cache.root_path==root and hub_cache.fresh():return hub_cache
	var model=load("res://game/pet_paradise.gd").new()
	hub_cache=model if model.prepare(root) else null
	return model
func _bad(s:String)->bool:error=s;rows={};signature="";return false
func prepare(root:String)->bool:
	root_path=root;rows={};source_sha="";signature="";rank_row={};error="";class_source=null;camp_source=null;secret_source=null;forge_source=null;stone_source=null
	rules=config()
	if rules.is_empty() or not rules.enabled:return _bad("本机乐园调参无效或关闭。")
	var reader=Reader.new();reader.open(root);source_path=reader.locate(SOURCE)
	if source_path.is_empty() or FileAccess.get_size(source_path)<1 or FileAccess.get_size(source_path)>16777216:return _bad("缺可读的原 PetParadise.dat。")
	var b=FileAccess.get_file_as_bytes(source_path)
	if b.find(0)>=0:return _bad("原建筑表非明文。")
	var text=b.get_string_from_ascii();var inside=false;var sections=0
	for l in text.split("\n",false):
		var s=l.strip_edges()
		if s.is_empty() or s.begins_with(";"):continue
		if s.begins_with("["):
			inside=s=="[Building]"
			if inside:sections+=1
			continue
		if not inside:continue
		var a=s.replace("\t"," ").split(" ",false)
		if a.size()!=9 or not NAMES.has(a[0]) or rows.has(a[0]):return _bad("原建筑栏不齐或存在未知/重复记录。")
		var raw=[]
		for i in range(1,9):
			if not a[i].is_valid_int() or a[i]!=str(int(a[i])) or int(a[i])<0 or int(a[i])>1000000000:return _bad("原建筑价格或条件不是有效整数。")
			raw.append(int(a[i]))
		if raw[0]!=1000000 or raw[1]!=130 or raw[2]!=1:return _bad("原建筑通用门槛与5670已核版本不符。")
		rows[a[0]]={"id":a[0],"raw":raw}
	if sections!=1 or rows.size()!=NAMES.size() or rows.get("1",{}).get("raw",[])!=[1000000,130,1,0,0,0,0,0]:return _bad("原建筑数不足或幻化门槛不符合已核行。")
	rank_row=Rank.row11(root)
	# A missing rank source does not erase the known building table or hide all prices.
	source_sha=FileAccess.get_sha256(source_path)
	signature=JSON.stringify(rows,"",true).sha256_text()
	return true
func fresh()->bool:
	var r=Reader.new();r.open(root_path)
	var current=r.locate(SOURCE)
	return not signature.is_empty() and config()==rules and current==source_path and not current.is_empty() and FileAccess.get_sha256(current)==source_sha and Rank.row11(root_path)==rank_row
func fee(id:String)->int:
	return maxi(1,ceili(float(rows[id].raw[0])/float(rules.gold_divisor))) if rows.has(id) else 0
func authority(p:Dictionary)->Dictionary:
	var a=Rank.status(p)
	if not a.ok:return a
	if rank_row.is_empty() or a.get("phase")!="ascended" or int(a.get("rank",0))!=11:return no("需先完成可验证的本机飞升（初级地仙下阶）。")
	if not Role._exact_int(p.get("level"),130,100000) or str(a.record.source_sha)!=str(rank_row.sha):return no("原飞升来源或人物130级门槛不符。")
	return {"ok":true,"rank":11,"mode":a.record.mode,"source_sha":a.record.source_sha,"finished_at":int(a.record.finished_at)}
func ledger(p:Dictionary)->Dictionary:
	var owner=Yuan.owner(p)
	if owner.is_empty() or signature.is_empty() or not Role._exact_int(p.get("gold"),0,MONEY_CAP):return {}
	var d=p.get(KEY,{"schema":SCHEMA,"owner":owner,"source":signature,"buildings":{}})
	if not d is Dictionary or d.size()!=4 or d.get("schema")!=SCHEMA or not Yuan.owner_matches(d.get("owner"),owner) or d.get("source")!=signature or not d.get("buildings") is Dictionary:return {}
	var used={}
	for id in d.buildings:
		var q=d.buildings[id]
		if id not in ["1","2","3","5","6","7"] or not rows.has(id) or not q is Dictionary or q.size()!=7 or not Rank.valid_sha(q.get("uid")) or used.has(q.get("uid")) or q.get("raw_gold")!=rows[id].raw[0] or not Role._exact_int(q.get("silver"),1,MONEY_CAP) or not Role._exact_int(q.get("divisor"),1,1000000) or int(q.silver)!=maxi(1,ceili(float(q.raw_gold)/float(q.divisor))) or not Rank.valid_sha(q.get("rank_sha")) or not Role._exact_int(q.get("rank_finished_at"),1,99999999999) or not Role._exact_int(q.get("time"),int(q.rank_finished_at),99999999999):return {}
		used[q.uid]=true
	return d.duplicate(true)
func classroom_ready()->bool:
	if class_source==null or not class_source.fresh():
		class_source=Classroom.new()
		if not class_source.prepare(root_path):return false
	return class_source.settings.enabled
func barracks_ready()->bool:
	if camp_source==null or not camp_source.fresh():
		camp_source=Barracks.new()
		if not camp_source.prepare(root_path):return false
	return camp_source.ready()
func expedition_ready()->bool:
	if secret_source!=null and secret_source.fresh():return secret_source.usable()
	secret_source=Expedition.new()
	if not secret_source.prepare(root_path):return false
	return secret_source.ready()
func forging_ready()->bool:
	# Existing receipts can be collected even with new forging disabled.
	if forge_source!=null and is_same(forge_source.secret,secret_source) and forge_source.fresh():return true
	if secret_source==null or not secret_source.fresh():
		secret_source=Expedition.new()
		if not secret_source.prepare(root_path):return false
	if forge_source==null or not forge_source.fresh():
		forge_source=Forging.new()
		if not forge_source.prepare(root_path,secret_source):return false
	return true
func stone_ready()->bool:
	if stone_source!=null and is_same(stone_source.secret,secret_source) and stone_source.fresh():return true
	if secret_source==null or not secret_source.fresh():
		secret_source=Expedition.new()
		if not secret_source.prepare(root_path):return false
	stone_source=StoneWorkshop.new()
	return stone_source.prepare(root_path,secret_source)
func expedition_coins(p:Dictionary)->String:
	if not p.has(Expedition.KEY):return "0"
	if secret_source==null or not secret_source.fresh():
		secret_source=Expedition.new()
		if not secret_source.prepare(root_path):return "待核"
	var d=secret_source.ledger(p)
	return str(int(d.coins)) if not d.is_empty() else "待核"
func can_open(p:Dictionary,id:String)->Dictionary:
	if not fresh():return no("原建筑表、飞升来源或本机配置已改变；请重开乐园。")
	var d=ledger(p)
	if d.is_empty():return no("乐园记录/本人资金状态异常；保留原档。")
	if id not in ["1","2","3","5","6","7"]:return no(UNAVAILABLE.get(id,"尚未核实此设施。"))
	if id=="2":
		if not classroom_ready():return no("原五维课堂源或本机配置未通过；不能收费开通。")
	if id=="6" and not barracks_ready():return no("原兵营分系资料或本机配置未通过；不能收费开通。")
	if id=="7":
		if not d.buildings.has("6"):return no("先建真实兵营并办理驻扎；本机不提前收费开通不可用秘境。")
		if not expedition_ready():return no("原秘境任务/物品/石来源或本机参数未通过；不收费。")
	if id=="5":
		if not d.buildings.has("7"):return no("先建真实秘境取得乐园币；本机不提前收费。")
		if not forging_ready():return no("原锻造价、480实际装备或真实币源未通过；不收费。")
	if id=="3" and not stone_ready():return no("原飞升石、晶石及合成界面源未通过；不收费。")
	var a=authority(p)
	if not a.ok:return a
	var q=d.buildings.get(id,{})
	if q.is_empty():return no("须先建造该远程设施。")
	if q.rank_sha!=a.source_sha or int(q.rank_finished_at)!=int(a.finished_at):return no("已建记录与当前飞升证明不符；不覆盖。")
	return {"ok":true,"receipt":q.duplicate(true)}
func quote(p:Dictionary,id:String)->Dictionary:
	if not fresh():return no("原建筑表、飞升来源或本机配置已改变；请重开乐园。")
	var d=ledger(p)
	if d.is_empty():return no("乐园记录/本人资金状态异常；保留原档。")
	if id not in ["1","2","3","5","6","7"]:return no(UNAVAILABLE.get(id,"尚未核实此设施。"))
	if id=="2":
		if not classroom_ready():return no("原五维课堂源或本机配置未通过；不能收费开通。")
	if id=="6" and not barracks_ready():return no("原兵营分系资料或本机配置未通过；不能收费开通。")
	if id=="7":
		if not d.buildings.has("6"):return no("先建真实兵营并办理驻扎；本机不提前收费开通不可用秘境。")
		if not expedition_ready():return no("原秘境任务/物品/石来源或本机参数未通过；不收费。")
	if id=="5":
		if not d.buildings.has("7"):return no("先建真实秘境取得乐园币；本机不提前收费。")
		if not forging_ready():return no("原锻造价、480实际装备或真实币源未通过；不收费。")
	if id=="3" and not stone_ready():return no("原飞升石、晶石及合成界面源未通过；不收费。")
	if id=="5" and not forge_source.settings.enabled:return no("本机关闭新锻造；不能收费建造。")
	if id=="3" and not stone_source.settings.enabled:return no("本机关闭新提炼/合成；不能收费建造。")
	if d.buildings.has(id):return no("此远程设施已建，不重复扣费。")
	var a=authority(p)
	if not a.ok:return a
	var cost=fee(id)
	if int(p.gold)<cost:return no("本机银两不足。")
	return {"ok":true,"id":id,"ledger":d,"authority":a,"balance":int(p.gold),"raw_gold":rows[id].raw[0],"divisor":rules.gold_divisor,"silver":cost,"source_sha":source_sha}
func apply(p:Dictionary,q:Dictionary,writer:Callable)->Dictionary:
	if not q.get("ok",false) or q.get("id") not in ["1","2","3","5","6","7"] or not writer.is_valid():return no("需要本人有效确认和本机写档。")
	var current=quote(p,str(q.id))
	if current!=q or not current.ok:return no("报价已变化，没有扣费。")
	var now=int(Time.get_unix_time_from_system())
	if now<int(q.authority.finished_at):return no("本机时间早于已完成飞升；不扣费。")
	var candidate=p.duplicate(true);var d:Dictionary=q.ledger.duplicate(true)
	var uid=Crypto.new().generate_random_bytes(32).hex_encode()
	if not Rank.valid_sha(uid):return no("无法生成唯一建造凭证；不扣费。")
	d.buildings[q.id]={"uid":uid,"raw_gold":q.raw_gold,"silver":q.silver,"divisor":q.divisor,"rank_sha":q.authority.source_sha,"rank_finished_at":q.authority.finished_at,"time":now}
	candidate.gold=int(candidate.gold)-int(q.silver);candidate[KEY]=d
	if ledger(candidate).is_empty():return no("建造凭证校验失败。")
	var result=writer.call(candidate)
	if not result is Dictionary or not result.get("ok",false):return no(str(result.get("message","写档失败。")) if result is Dictionary else "写档失败。")
	p.assign(candidate)
	return {"ok":true,"message":NAMES[q.id]+"已建；没有进行实际课程、幻化或秘境奖励。","silver":q.silver,"balance":int(p.gold),"uid":uid}
