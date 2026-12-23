extends RefCounted
## Verified native loyalty medicine. Price and local procurement are not source recipes.
const Db=preload("res://runtime/content_db.gd")
const Capture=preload("res://game/capture_system.gd")
const POLICY="res://rules/pet_care.json"
const LOCAL="user://pet_care.local.json"
const IDS=["1100014","1100015","1100016"]
const FACTS={
	"1100014":["三清丸",10,"2010165.dds"],
	"1100015":["三阳丸",20,"2020125.dds"],
	"1100016":["三花玉露丸",30,"2019315.dds"]}
const CAP=999999
var root=""
var path=""
var source_sha=""
var cfg={}
var items={}
var why=""
var pending={}
var serial=0

static func uint(v,hi:int,lo:int=0)->bool:
	return (v is int or v is float) and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func ok(msg:String)->Dictionary:return {"ok":true,"message":msg}
static func rules(override_path:String=LOCAL)->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not d is Dictionary or d.get("schema")!="kx.pet-care/1":return {}
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k=="enabled":d.enabled=patch.enabled
			elif k=="prices" and patch.prices is Dictionary:
				for id in patch.prices:
					if id not in IDS:return {}
					d.prices[id]=patch.prices[id]
			else:return {}
	if not d.get("enabled") is bool or not d.get("prices") is Dictionary or d.prices.size()!=IDS.size():return {}
	for id in IDS:
		if not uint(d.prices.get(id),1000000,1):return {}
	return d
func fault(msg:String)->bool:
	why=msg;items.clear();pending={};return false
func load_source(base:String)->bool:
	root=base;path="";source_sha="";items={};pending={};why="";cfg=rules()
	if cfg.is_empty() or not cfg.enabled:return fault("本机照料规则已关闭或配置不合法。")
	var db=Db.new();db.root_path=base
	path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>64*1024*1024:return fault("未读取本机原物品明文表。")
	var bytes=f.get_buffer(f.get_length())
	if bytes.size()!=f.get_length() or bytes.has(0):return fault("原物品表不完整或非支持明文。")
	var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(bytes);source_sha=hash.finish().hex_encode()
	var lines=bytes.get_string_from_utf8().trim_prefix("\uFEFF").split("\n")
	var h=lines[0].trim_suffix("\r").split("\t");var col={}
	var zeros=["ucRequiredProfession","usRequiredLevel","ucRequiredSex","unReqStatus","uIDAction","ucUseRule","uPrice","uEmoneyPrice"]
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit"]+zeros:
		if h.count(k)!=1:return fault("三种丹药所需的表头不一致："+k)
		col[k]=h.find(k)
	for i in range(1,lines.size()):
		var row=lines[i].trim_suffix("\r")
		if col.uID==0 and row.get_slice("\t",0) not in IDS:continue
		if row.length()>32000:return fault("原物品表行超限。")
		var a=row.split("\t")
		if a.size()<=col.uID or a[col.uID] not in IDS:continue
		var id=a[col.uID];var fact=FACTS[id]
		if items.has(id) or a.size()!=h.size() or a[col.szName]!=fact[0] or a[col.strTypeDesc]!="丹药" or a[col.uAmountLimit]!="1" or not a[col.strDesc].ends_with("作用于幻兽，使用可提高%d点幻兽忠诚度。"%fact[1]):return fault("丹药原名称、类型、作用或者唯一性未核对："+id)
		for k in zeros:
			if a[col[k]]!="0":return fault("原物品含未核对的要求或价格："+id+"/"+k)
		items[id]={"name":fact[0],"amount":fact[1],"description":a[col.strDesc]}
	if items.size()!=IDS.size():return fault("原物品表缺少部分已核忠诚丹。")
	return true
func icon(id:String)->Dictionary:
	# Frame0 only through the real source ANI; never substitute another item's image.
	if not items.has(id):return {"texture":null,"note":"原道具未核"}
	var db=Db.new();db.root_path=root
	var ani=db._safe_file(["ani","ItemMinIcon.Ani"]);var f=FileAccess.open(ani,FileAccess.READ) if ani!="" else null
	if not f or f.get_length()>16*1024*1024:return {"texture":null,"note":"缺原图索引"}
	var target="[Item"+id+"]";var active=false;var count=0;var found=[]
	for line in f.get_buffer(f.get_length()).get_string_from_ascii().split("\n"):
		var s=line.strip_edges()
		if s.begins_with("["):
			active=s==target
			if active:count+=1
		elif active and s.begins_with("Frame0="):found.append(s.substr(7).replace("\\","/"))
	var rel="data/ItemMinIcon/"+str(FACTS[id][2])
	if count!=1 or found.size()!=1 or str(found[0]).to_lower()!=rel.to_lower():return {"texture":null,"note":"原图索引未核"}
	var file=db._safe_file(rel.split("/"))
	if file.is_empty() or FileAccess.get_size(file)>2097152:return {"texture":null,"note":"原道具图缺件："+FACTS[id][2]}
	var data=FileAccess.get_file_as_bytes(file)
	if data.size()<128 or data.slice(0,4).get_string_from_ascii()!="DDS " or data.decode_u32(12)>512 or data.decode_u32(16)>512:return {"texture":null,"note":"原图格式不支持"}
	var im=Image.new()
	if im.load_dds_from_buffer(data)!=OK or (im.is_compressed() and im.decompress()!=OK):return {"texture":null,"note":"原图无法解码"}
	return {"texture":ImageTexture.create_from_image(im),"note":"已读原图"}
func subject(p:Dictionary,key:String)->Dictionary:
	var cap=Capture.new()
	# Same gate/default as the actual deployment screen, never initialize a legacy ledger on read.
	if not cap.attach_profile(p,false).ok or not p.pets.has(key) or not p.get("inventory") is Dictionary:return {}
	var pet:Dictionary=p.pets[key]
	if not pet.get("name") is String or not pet.get("type_id") is String:return {}
	var uid=""
	if pet.has("birth6"):
		var rec=pet.birth6
		if not rec is Dictionary or not rec.get("uid") is String or rec.uid.is_empty() or rec.uid.length()>160 or rec.get("type_id")!=pet.type_id:return {}
		uid=rec.uid
		for other in p.pets:
			if other==key:continue
			var b=p.pets[other].get("birth6",{})
			if b is Dictionary and b.get("uid")==uid:return {}
	return {"pet":pet.duplicate(true),"uid":uid,"name":pet.name,"loyalty":int(pet.get("loyalty",cap.cfg.local.legacy_loyalty)),"deploy_min":int(cap.cfg.guide.loyalty_min)}
func check(p:Dictionary,key:String,id:String,op:String)->Dictionary:
	if why!="" or cfg.is_empty() or not items.has(id):return no(why if why!="" else "原丹药未核。")
	if op not in ["buy","use"]:return no("不支持的照料操作。")
	var who=subject(p,key)
	if who.is_empty():return no("请先选择实际拥有、身份唯一的随身幻兽。")
	var count=p.inventory.get(id,0)
	if not uint(count,CAP) or not uint(p.get("gold"),1000000000):return no("背包数量或银两不合法；未改档。")
	var price=int(cfg.prices[id]);var amount=int(items[id].amount)
	var after=mini(100,who.loyalty+amount)
	if op=="buy" and (int(p.gold)<price or count>=CAP):return no("当前银两不足，或该药存量已达上限。")
	if op=="use":
		if count<1:return no("随身背包没有该药，先补给。")
		if who.loyalty==100:return no("忠诚已满，不浪费丹药。")
	var msg="本机补给「%s」×1，花费%d银两？"%[items[id].name,price] if op=="buy" else "选定 %s：忠诚 %d → %d，消耗「%s」×1？"%[who.name,who.loyalty,after,items[id].name]
	return {"ok":true,"message":msg,"kind":op,"item":id,"key":key,"who":who,"count":int(count),"gold":int(p.gold),"price":price,"after":after}
func _source_current()->bool:
	var db=Db.new();db.root_path=root
	return not path.is_empty() and db._safe_file(["ini","sdb_tsv","ItemType.tsv"])==path and FileAccess.get_size(path)<=64*1024*1024 and FileAccess.get_sha256(path)==source_sha and rules()==cfg
func quote(p:Dictionary,key:String,id:String,op:String)->Dictionary:
	pending={}
	if not _source_current():return no("本机原表或价目已变更，请关闭并重新打开照料。")
	var q=check(p,key,id,op)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial
	return pending.duplicate(true)
func cancel()->void:pending={}
func commit(p:Dictionary,token:int,write:Callable)->Dictionary:
	if pending.is_empty() or pending.get("token")!=token:return no("确认已取消、过期或已经完成。")
	var q=pending.duplicate(true);pending={}
	if not _source_current():return no("本机原表或价目已变更：未成交。")
	var now=check(p,q.key,q.item,q.kind)
	if not now.ok:return now
	for key in ["who","count","gold","price","after"]:
		if q[key]!=now[key]:return no("选宠、库存或余额已经改变，请重新核对。")
	if not write.is_valid():return no("有效存档未接入；不购买或用药。")
	var candidate=p.duplicate(true)
	if q.kind=="buy":
		candidate.gold=q.gold-q.price;candidate.inventory[q.item]=q.count+1
	else:
		candidate.pets[q.key].loyalty=q.after
		if q.count==1:candidate.inventory.erase(q.item)
		else:candidate.inventory[q.item]=q.count-1
	var saved=write.call(candidate)
	if not saved is Dictionary or saved.get("ok")!=true:return no("保存失败：药、银两与忠诚均未变化。")
	p.gold=candidate.gold;p.inventory=candidate.inventory
	if q.kind=="use":p.pets[q.key]=candidate.pets[q.key]
	return ok("获得「%s」×1。"%items[q.item].name if q.kind=="buy" else "%s ：忠诚 %d → %d。"%[q.who.name,q.who.loyalty,q.after])
