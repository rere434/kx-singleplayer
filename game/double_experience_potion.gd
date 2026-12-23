extends RefCounted
## Original small bottle, source status 1. No merchant, gift, unknown-duration refill or action execution.
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const ID="2002264"
const LARGE_ID="2010015"
const IDS=[ID,LARGE_ID]
const LARGE_ITEM="data/itemminicon/2010015.dds"
var item_id=ID
var item_name="小瓶双倍经验药水"
var duration=900
const KEY="local_double_experience_potion"
const CFG="res://rules/double_experience_potion.json"
const LOCAL="user://double_experience_potion.local.json"
const STATUS="data/interface/statusicon/doubleexpico.dds"
const BUTTON="data/interface/statusicon/doubleexpbtnnormal.dds"
const ITEM="data/itemminicon/2019467.dds"
const FIELDS=["uID","szName","strTypeDesc","strDesc","uIDAction","uAmountLimit","ucPackNumLimit","unMonopoly","ucUseRule","uPrice","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","uGodBillPrice","uEmoneyPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice","ucChangeMap","unAttrValueAdd_0","unAttrValueAdd_1"]
static var cached_model
var root=""
var reader=Reader.new()
var settings={}
var facts={}
var signature=""
var stamps={}
var why=""
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.double-experience-potion/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	for k in ["enabled","apply_pet","apply_breeder","apply_yuan"]:
		if not b.get(k) is bool:return {}
	if not Role._exact_int(b.get("duration_seconds"),1,86400) or not Role._exact_int(b.get("large_duration_seconds"),1,86400) or not Role._exact_int(b.get("bonus_pct"),0,400):return {}
	b.large_duration_seconds=int(b.large_duration_seconds)
	b.duration_seconds=int(b.duration_seconds);b.bonus_pct=int(b.bonus_pct);return b
func no(s:String)->bool:why=s;return false
func bytes(rel:String,cap:int)->PackedByteArray:
	var f=reader.locate(rel);var b=reader._bytes(rel,cap)
	if f=="" or b.is_empty() or b.find(0)>=0:return PackedByteArray()
	stamps[f]=FileAccess.get_sha256(f);return b
func prepare(source:String,id:String=ID)->bool:
	item_id=id;item_name="双倍经验药水" if id==LARGE_ID else "小瓶双倍经验药水"
	root=source;reader.open(root);facts={};signature="";stamps={};settings=config()
	if settings.is_empty() or not settings.enabled or not id in IDS:return no("双倍药规则关闭或无效。")
	duration=int(settings.large_duration_seconds if id==LARGE_ID else settings.duration_seconds)
	var path=reader.locate("ini/sdb_tsv/ItemType.tsv")
	var fd=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if fd==null or fd.get_length()<100 or fd.get_length()>64*1024*1024:return no("缺原药水物品表。")
	var cols={};var hd=fd.get_line().trim_prefix("\uFEFF").split("\t",true)
	for k in FIELDS:
		if hd.count(k)!=1:return no("原药水物品列不完整。")
		cols[k]=hd.find(k)
	var row={};var count=0
	while fd.get_position()<fd.get_length():
		var line=fd.get_line()
		if line.length()>32000:return no("原物品表行超限。")
		if cols.uID==0 and line.get_slice("\t",0)!=id:continue
		var a=line.split("\t",true)
		if a.size()<=cols.uID or a[cols.uID]!=id:continue
		count+=1
		if a.size()!=hd.size():return no("原药水行列不完整。")
		for k in cols:row[k]=a[cols[k]]
	var large=id==LARGE_ID
	if count!=1 or row.szName!=item_name or row.strTypeDesc!=("双倍经验药水" if large else "物品说明") or row.uIDAction!=("8000657" if large else "9200000") or row.uAmountLimit!="1" or row.ucPackNumLimit!="99" or row.unMonopoly!=("0" if large else "87") or row.ucUseRule!=("4" if large else "0") or not row.strDesc.contains("1个小时的双倍经验时间" if large else "15分钟的双倍经验时间") or not row.strDesc.contains("队员也可以享受") or not row.strDesc.contains("右键点击使用"):return no("原药水身份、时长、绑定或用途未核。")
	for k in FIELDS.slice(8):
		var want="12" if large and k=="uGodBillPrice" else ("29" if large and k=="uEmoneyPrice" else ("4" if large and k=="ucUseRule" else "0"))
		if row[k]!=want:return no("原药水其它货币、用途或门槛未核。")
	stamps[path]=FileAccess.get_sha256(path)
	var state=bytes("ini/statustype_outside_battle.ini",1048576)
	if state.is_empty():return no("缺原双倍状态表。")
	var codec=DB.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var hits=[]
	for ln in codec._decode(state,codec._utf8_probe(state)).split("\n",false):
		var s=ln.strip_edges()
		if s.get_slice(" ",0)=="1":hits.append(s)
	if hits.size()!=1 or not hits[0].contains("双倍经验\\b double_exp") or not hits[0].contains("获得双倍经验"):return no("原状态1未核。")
	if bytes("ani/Control.Ani",8388608).is_empty() or bytes("ani/ItemMinIcon.Ani",8388608).is_empty():return no("缺源图映射。")
	var v=reader._ani("ani/Control.Ani")
	var icon=LARGE_ITEM if large else ITEM
	if v.get("double_exp")!=BUTTON or v.get("statusicon_doubleexpico")!=STATUS or reader._ani("ani/ItemMinIcon.Ani").get("item"+id)!=icon:return no("原双倍状态/药水映射不符。")
	signature=JSON.stringify([row,hits[0],STATUS,BUTTON,icon]).sha256_text()
	facts={"id":id,"duration":duration,"bonus_pct":settings.bonus_pct,"stack":99,"status":1,"bound":int(row.unMonopoly)}
	why="原%s%s、状态1及时长映射已核。"%[item_name,id]
	return true
func fresh()->bool:
	if signature=="" or settings!=config():return false
	for file in stamps:
		if FileAccess.get_sha256(file)!=stamps[file]:return false
	return true
static func fail(s:String)->Dictionary:return {"ok":false,"message":s}
func status(p:Dictionary,t:int)->Dictionary:
	if signature=="" or Rest.owner(p)=="" or not Role._exact_int(t,1,Rest.MAX_TIME-86400):return fail("原药水、人物或时间未核。")
	if not p.has(KEY):return {"ok":true,"remain":0}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=(12 if item_id==LARGE_ID else 11) or d.get("item",ID)!=item_id or d.get("schema")!=1 or d.get("owner")!=Rest.owner(p) or d.get("source")!=signature or not d.get("nonce") is String or d.nonce.length()!=64 or not d.nonce.is_valid_hex_number():return fail("药水状态收据或人物不匹配。")
	if not Role._exact_int(d.get("bonus"),0,400):return fail("药水经验倍率收据无效。")
	for k in ["pet","breeder","yuan"]:
		if not d.get(k) is bool:return fail("药水经验分流收据无效。")
	for k in ["start","end","last"]:
		if not Role._exact_int(d.get(k),1,Rest.MAX_TIME):return fail("药水时间记录无效。")
	if d.end<=d.start or d.end-d.start>86400 or d.last<d.start or t<d.last:return fail("本机时钟回拨或药水收据不符。")
	return {"ok":true,"remain":maxi(0,int(d.end)-t),"record":d.duplicate(true)}
func use(p:Dictionary,t:int)->Dictionary:
	if not fresh():return fail("原药水或本机规则改变。")
	if not load("res://game/blessing_experience.gd").permit_potion(p,root,t):return fail("已有祝福每日双倍状态1或收据不可核；不消耗药水。")
	var other_id=str(p.get(KEY,{}).get("item",ID)) if p.get(KEY,{}) is Dictionary else ""
	var s=status(p,t)
	if p.has(KEY) and other_id!=item_id:
		var other=load("res://game/double_experience_potion.gd").new()
		if not other.prepare(root,other_id):return fail("原药水状态不匹配。")
		s=other.status(p,t)
	if not s.ok:return s
	if s.remain>0:return fail("已有有效双倍药；原叠时/暂停规则未核，不消耗第二瓶。")
	if not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(item_id),1,999999):return fail("没有原药水。")
	var n=p.duplicate(true);n.inventory[item_id]-=1
	if n.inventory[item_id]==0:n.inventory.erase(item_id)
	n[KEY]={"schema":1,"owner":Rest.owner(p),"source":signature,"nonce":Crypto.new().generate_random_bytes(32).hex_encode(),"start":t,"end":t+duration,"last":t,"bonus":settings.bonus_pct,"pet":settings.apply_pet,"breeder":settings.apply_breeder,"yuan":settings.apply_yuan}
	if item_id==LARGE_ID:n[KEY].item=item_id
	return {"ok":true,"profile":n,"remain":duration}
## Only verified ordinary reward settlement on the genuine first victory receipt.
static func stage(p:Dictionary,root:String,ordinary:bool,finished_at:int=-1)->Dictionary:
	var out={"hero_pct":0,"pet_pct":0,"breeder":false,"yuan":false}
	if not ordinary or not p.has(KEY) or root=="" or Rest.owner(p)=="":return out
	if not p[KEY] is Dictionary:return out
	var id=str(p[KEY].get("item",ID))
	if not id in IDS:return out
	if cached_model==null or cached_model.root!=root or cached_model.item_id!=id or not cached_model.fresh():
		cached_model=load("res://game/double_experience_potion.gd").new()
		if not cached_model.prepare(root,id):return out
	var m=cached_model
	var wall=Rest.now();var t=wall if finished_at==-1 else finished_at
	var a=m.status(p,t)
	if not a.ok or t>wall:return out
	var record=a.record;record.last=t;p[KEY]=record
	if a.remain<=0:return out
	return {"hero_pct":int(record.bonus),"pet_pct":int(record.bonus) if record.pet else 0,"breeder":record.breeder,"yuan":record.yuan}
