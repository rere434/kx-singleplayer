extends RefCounted
## Status 7, only original item 2001381. No external action execution or invented enemy levels.
const Reader=preload("res://world/source_reader.gd")
const DB=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const ID="2001381"
const KEY="local_avoid_incense"
const CFG="res://rules/avoid_incense.json"
const LOCAL="user://avoid_incense.local.json"
const STATUS="data/interface/statusicon/escapemonsterico.dds"
const BUTTON="data/interface/main/escapemonsterbtnnormal.dds"
const ITEM="data/itemminicon/2010548.dds"
const FIELDS=["uID","szName","strTypeDesc","strDesc","uPrice","uIDAction","uAmountLimit","ucPackNumLimit","ucUseRule","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","unMonopoly","uGodBillPrice","uEmoneyPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice","ucChangeMap","unAttrValueAdd_0","unAttrValueAdd_1"]
var source=""
var settings={}
var signature=""
var facts={}
var why=""
var reader=Reader.new()
var stamps={}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.avoid-incense/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	if not b.get("enabled") is bool or not Role._exact_int(b.get("duration_seconds"),1,86400) or not Role._exact_int(b.get("level_gap"),0,100):return {}
	if not b.get("offline_monster_levels") is Dictionary or b.offline_monster_levels.size()>64:return {}
	for id in b.offline_monster_levels:
		if not id is String or id.length()!=6 or not id.is_valid_int() or str(int(id))!=id or not Role._exact_int(b.offline_monster_levels[id],1,100000):return {}
		b.offline_monster_levels[id]=int(b.offline_monster_levels[id])
	b.duration_seconds=int(b.duration_seconds);b.level_gap=int(b.level_gap);return b
func no(s:String)->bool:why=s;return false
func read(ref:String,cap:int)->PackedByteArray:
	var file=reader.locate(ref)
	var raw=reader._bytes(ref,cap)
	if raw.is_empty() or raw.find(0)>=0 or file=="":return PackedByteArray()
	stamps[file]=FileAccess.get_sha256(file)
	return raw
func prepare(root:String)->bool:
	source=root;reader.open(root);stamps={};signature="";facts={};settings=config()
	if settings.is_empty() or not settings.enabled:return no("避魔香本机规则关闭或无效。")
	var item=reader.locate("ini/sdb_tsv/ItemType.tsv")
	var f=FileAccess.open(item,FileAccess.READ) if item!="" else null
	if f==null or f.get_length()<100 or f.get_length()>64*1024*1024:return no("缺原避魔香物品表。")
	var cols={};var header=f.get_line().trim_prefix("\uFEFF").split("\t",true)
	for k in FIELDS:
		if header.count(k)!=1:return no("原避魔香物品列缺失或重复。")
		cols[k]=header.find(k)
	var row={};var count=0
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32000:return no("物品表行超限。")
		if cols.uID==0 and line.get_slice("\t",0)!=ID:continue
		var a=line.split("\t",true)
		if a.size()<=cols.uID or a[cols.uID]!=ID:continue
		count+=1
		if a.size()!=header.size():return no("原避魔香行列错配。")
		for k in cols:row[k]=a[cols[k]]
	if count!=1 or row.szName!="避魔香" or row.strTypeDesc!="避魔香" or row.uPrice!="5000" or row.uIDAction!="3000300" or row.uAmountLimit!="1" or row.ucPackNumLimit!="5" or not row.strDesc.contains("15分钟") or not row.strDesc.contains("跑商、遇敌大于10级无效果") or not row.strDesc.contains("右键点击使用"):return no("原避魔香身份、用途、时长或叠数不符。")
	for k in FIELDS.slice(8):
		if row[k]!="0":return no("当前原避魔香使用限制或附加用途有变化。")
	stamps[item]=FileAccess.get_sha256(item)
	var data=read("ini/statustype_outside_battle.ini",1048576)
	if data.is_empty():return no("缺原非战状态表。")
	var db=DB.new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var hits=[]
	for line in db._decode(data,db._utf8_probe(data)).split("\n",false):
		var t=line.strip_edges()
		if t.get_slice(" ",0)=="7":hits.append(t)
	if hits.size()!=1 or hits[0].get_slice(" ",1)!="避魔香状态\\b" or not hits[0].contains(" EscapeMonsterIco "):return no("原避魔香状态7映射缺失或冲突。")
	var control=read("ani/Control.Ani",8388608);var minico=read("ani/ItemMinIcon.Ani",8388608)
	if control.is_empty() or minico.is_empty():return no("缺原香状态/按钮或物品图映射。")
	var ani=reader._ani("ani/Control.Ani")
	if ani.get("escapemonsterico")!=STATUS or ani.get("escapemonster")!=BUTTON or reader._ani("ani/ItemMinIcon.Ani").get("item"+ID)!=ITEM:return no("原香UI映射不符。")
	# Icon may be absent in a partial installation. The real original cancellation button is independent.
	facts={"id":ID,"price":5000,"stack":5,"duration":settings.duration_seconds,"status_id":7,"icon":STATUS,"button":BUTTON,"item":ITEM}
	signature=JSON.stringify([row,hits[0],STATUS,BUTTON,ITEM]).sha256_text()
	why="原物品"+ID+"、状态7、原取消按钮已核。"
	return true
func fresh()->bool:
	if signature=="" or config()!=settings:return false
	for file in stamps:
		if FileAccess.get_sha256(file)!=stamps[file]:return false
	return true
static func fail(msg:String)->Dictionary:return {"ok":false,"message":msg}
func status(p:Dictionary,t:int)->Dictionary:
	if signature=="" or Rest.owner(p)=="" or not Role._exact_int(p.get("level"),1,100000):return fail("原香或人物资料无效。")
	if t<=0 or t>Rest.MAX_TIME-86400:return fail("本机时钟无效。")
	if not p.has(KEY):return {"ok":true,"remain":0,"record":{}}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=7 or not Role._exact_int(d.get("schema"),1,1) or d.get("owner")!=Rest.owner(p) or d.get("source")!=signature or not d.get("token") is String or d.token.length()!=64 or not d.token.is_valid_hex_number():return fail("避魔香存档身份不吻合。")
	for k in ["started","expires","extinguished"]:
		if not Role._exact_int(d.get(k),0,Rest.MAX_TIME):return fail("避魔香时间记录无效。")
	if d.started<=0 or d.expires<=d.started or d.expires-d.started>86400 or (d.extinguished!=0 and (d.extinguished<d.started or d.extinguished>=d.expires)) or t<d.started or t<d.extinguished:return fail("本机时钟回拨或香记录不吻合。")
	return {"ok":true,"remain":maxi(0,int(d.expires)-t) if d.extinguished==0 else 0,"record":d.duplicate(true)}
func use(p:Dictionary,t:int)->Dictionary:
	if not fresh():return fail("原香或本机参数变化。")
	var s=status(p,t)
	if not s.ok:return s
	if s.remain>0:return fail("已有有效避魔香；原叠时规则未证，不重复消耗。")
	if not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(ID),1,999999):return fail("没有此原香。")
	var n=p.duplicate(true);n.inventory[ID]-=1
	if n.inventory[ID]==0:n.inventory.erase(ID)
	n[KEY]={"schema":1,"owner":Rest.owner(p),"source":signature,"token":Crypto.new().generate_random_bytes(32).hex_encode(),"started":t,"expires":t+int(settings.duration_seconds),"extinguished":0}
	return {"ok":true,"profile":n,"remain":settings.duration_seconds}
func extinguish(p:Dictionary,t:int)->Dictionary:
	if not fresh():return fail("原香或本机参数变化。")
	var s=status(p,t)
	if not s.ok:return s
	if s.remain==0:return fail("没有有效香。")
	var n=p.duplicate(true);n[KEY].extinguished=t
	return {"ok":true,"profile":n}
## Unknown original levels are explicit, not guessed. Local opt-in override may describe the current offline encounters.
func rule(p:Dictionary,types:Array,t:int)->Dictionary:
	var s=status(p,t)
	if not s.ok:return {"blocked":p.has(KEY),"message":s.message,"kind":"unknown"}
	if s.remain<=0:return {"blocked":false,"message":"","kind":"off"}
	var unknown=false
	for id in types:
		if not settings.offline_monster_levels.has(id):unknown=true;continue
		if int(settings.offline_monster_levels[id])-int(p.level)>settings.level_gap:return {"blocked":false,"kind":"high","message":"已设本机敌级高于本人%d级；避魔香不阻拦自动遇敌。"%settings.level_gap}
	if unknown or types.is_empty():return {"blocked":true,"kind":"unknown","message":"避魔香有效，原敌等级未证；保守暂停本机自动遇敌，可手动挑战。"}
	return {"blocked":true,"kind":"protected","message":"避魔香有效：当前本机已设敌级不超过本人%d级，暂停自动遇敌。"%settings.level_gap}
static func guard(p:Dictionary,root:String,types:Array)->Dictionary:
	if not p.has(KEY):return {"blocked":false,"message":"","kind":"off"}
	var cfg=config()
	if not cfg.is_empty() and not cfg.enabled:return {"blocked":false,"message":"","kind":"off"}
	var m=load("res://game/avoid_incense.gd").new()
	if not m.prepare(root):
		return {"blocked":true,"message":"原香状态暂不能核实，请手动挑战；未额外消耗。","kind":"unknown"}
	return m.rule(p,types,Rest.now())
