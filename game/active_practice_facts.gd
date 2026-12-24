extends RefCounted
## Verified original 5670 item, task, and twenty special-attribute identities.
## Source text is parsed only; never execute original action/quest commands.
const Safe=preload("res://runtime/local_path.gd")
const Codec=preload("res://runtime/content_db.gd")
const TYPES=["五官","气质","仪态","根骨","乐感","悟性","定力","勇气","信念","文采","感染力","洞察力","反应","专注","推理","算术","气力","耐力","口才","记性"]
const COOK_IDS=[5,6,11,12,13]
const MATERIALS={
	"earth":{"id":"2011869","name":"乾元珠","price":50,"quest":"7799","quest_name":"地仙历练","type":"任务物品","finish":"[太乙真人 4949 11241 26 31]","intent":"找太乙真人求来乾元珠。[chk_quest 7799 1 7 1]","desc":"太乙真人的乾元珠，乃乾元金光洞镇洞之宝。带着乾元珠找到凌霄殿托塔天王，便可以历练化劫咯。"},
	"heaven":{"id":"2013729","name":"雪魄冰晶","price":70,"quest":"9473","quest_name":"天仙历练","type":"任务物品","finish":"[黄龙真人 9072 10374 26 21]","intent":"找黄龙真人求来雪魄冰晶。[chk_quest 9473 1 7 1]","desc":"黄龙真人秘法炼制而成，可在兵解时护住元神，成功转世顿悟。"},
	"golden":{"id":"2020282","name":"三花金丹","price":70,"quest":"9714","quest_name":"天仙历练","type":"物品说明","finish":"[黄龙真人 9072 10374 26 21]","intent":"找黄龙真人求来三花金丹。[chk_quest 9714 1 7 1]","desc":"渡劫者三花飞散后精、气、神遗落凡尘，黄龙真人搜集之，炼制而成的金丹，可在兵解时护住元神，成功转世顿悟，获得一点潜力点。"}}
const ITEM_COMMON={"uPrice":"0","uEmoneyPrice":"0","unContributionPrice":"0","uGodBillPrice":"0","uIDAction":"0","ucChangeMap":"0","uAmountLimit":"1","ucPackNumLimit":"0","unMonopoly":"87","usRequiredLevel":"0","ucRequiredSex":"0","ucRequiredProfession":"0","unReqStatus":"0"}
const QUEST_COMMON={"Type":"90","CanAccept":"1","Lv_min":"130","Lv_max":"300","Rank":"1","Auto":"0","First":"1","prequest":"1","map":"0","Sex":"0","BeginNpcID":"[哪吒 9061 11242 29 37]","IntentAmount":"1"}
const GROUPS=["2:1","2:2","1:3","1:4","1:5"]
const MAPS=["barrier07","drill01","drill02","drill03","drill04","doa01","doa02","doa03","doa04","doa06","doa07"]
const REL=["version.dat","ini/AttrExtTypeInfo.ini","ini/AttrExtInfo.ini","ini/sdb_tsv/ItemType.tsv","ini/Questinfo.dat","ini/StrRes.ini"]
const BOUNDS=[64,65536,262144,64*1024*1024,32*1024*1024,8*1024*1024]
var stamps=[]
var root=""
var signatures={}
var titles={}
var map_present=[]
var signature=""
static func canonical_signature()->String:
	# Bind exact supported identities and original value boundaries, not
	# unrelated original titles or mutable file timestamps. Deep source hashes
	# separately verified at every payment/consume confirmation.
	return JSON.stringify(["5670",TYPES,COOK_IDS,MATERIALS,ITEM_COMMON,QUEST_COMMON,GROUPS,10,9,50,100,15],"",true).sha256_text()
func _stamp(rel:String,deep:bool)->Array:
	var p=Safe.file(root,rel);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if f==null or f.get_length()<1 or f.get_length()>BOUNDS[REL.find(rel)]:return []
	return [p,f.get_length(),FileAccess.get_modified_time(p),FileAccess.get_sha256(p) if deep else ""]
func _read(i:int)->String:
	var b=FileAccess.get_file_as_bytes(stamps[i][0]);var c=Codec.new();c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));return c._decode(b,c._utf8_probe(b))
func prepare(base:String)->bool:
	root=base;stamps=[];signatures={};titles={};signature="";map_present=[]
	for rel in REL:
		var a=_stamp(rel,true)
		if a.is_empty():return false
		stamps.append(a)
	if _read(0).strip_edges()!="5670":return false
	var found={}
	for l in _read(1).split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=4 or not a[0].is_valid_int():return false
		var i=int(a[0])
		if not i in range(20) or a[0]!=str(i) or found.has(i) or a[1]!=TYPES[i] or a[2]!="0" or a[3]!="10":return false
		found[i]=true
	if found.size()!=20:return false
	for l in _read(2).split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false,4)
		if a.size()!=5 or not a[0].is_valid_int() or not a[3].is_valid_int():return false
		var i=int(a[0]);var step=int(a[3]);var group=a[1]+":"+a[2];var key="%d:%s:%d"%[i,group,step]
		if not i in range(20) or not step in range(10) or group not in GROUPS or titles.has(key) or a[4].is_empty():return false
		titles[key]=a[4]
	if titles.size()!=1000:return false
	var fields=ITEM_COMMON.keys()+["uID","szName","strTypeDesc","strDesc"];var f=FileAccess.open(stamps[3][0],FileAccess.READ);var cols=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for k in fields:
		if cols.count(k)!=1:return false
		ix[k]=cols.find(k)
	var byid={}
	for k in MATERIALS:byid[MATERIALS[k].id]=k
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if l.length()>32768:return false
		var id=l.get_slice("\t",ix.uID)
		if not byid.has(id):continue
		var tier=byid[id];var m=MATERIALS[tier];var row={};var a=l.split("\t",true)
		if a.size()!=cols.size() or signatures.has(tier):return false
		for k in fields:row[k]=a[ix[k]]
		if not ITEM_COMMON.keys().all(func(k):return row[k]==ITEM_COMMON[k]) or row.szName!=m.name or row.strTypeDesc!=m.type or row.strDesc!=m.desc:return false
		signatures[tier]=JSON.stringify(row,"",true).sha256_text()
	if signatures.size()!=3:return false
	var byquest={}
	for k in MATERIALS:byquest[MATERIALS[k].quest]=k
	var quests={};var cur=""
	for l in _read(4).split("\n",false):
		var row=l.strip_edges()
		if row.begins_with("[") and row.ends_with("]"):
			cur=row.trim_prefix("[quest_id:").trim_suffix("]")
			if byquest.has(cur):
				if quests.has(cur):return false
				quests[cur]={}
		elif byquest.has(cur) and row.contains("="):
			var i=row.find("=");var k=row.substr(0,i)
			if quests[cur].has(k):return false
			quests[cur][k]=row.substr(i+1)
	for id in byquest:
		var q=quests.get(id,{});var m=MATERIALS[byquest[id]]
		if not QUEST_COMMON.keys().all(func(k):return q.get(k)==QUEST_COMMON[k]) or q.get("Name")!=m.quest_name or q.get("FinishNpcID")!=m.finish or q.get("Prize")!=m.name+"[item "+m.id+" 0 0 0]" or q.get("Intention0")!=m.intent:return false
	# The only supported special-attribute effect has actual client wording.
	var text=_read(5)
	if not text.contains("256457=人物特殊属性对烹饪的分数有加成：") or not text.contains("每增加以上属性点1点分配点数可以增加烹饪分数1分。") or not text.contains("202329=金仙潜力点：%u"):return false
	for name_ in MAPS:
		if Safe.file(base,"map/map/"+name_+".dmap")!="":map_present.append(name_)
	signature=canonical_signature()
	return current(true)
func current(deep:bool=true)->bool:
	if signature!=canonical_signature() or stamps.size()!=REL.size() or signatures.size()!=3:return false
	for i in REL.size():
		var a=_stamp(REL[i],deep)
		if a.is_empty() or a.slice(0,3)!=stamps[i].slice(0,3) or (deep and a[3]!=stamps[i][3]):return false
	return true
static func item_signature(tier:String)->String:
	if not MATERIALS.has(tier):return ""
	var m=MATERIALS[tier];var row=ITEM_COMMON.duplicate(true);row.merge({"uID":m.id,"szName":m.name,"strTypeDesc":m.type,"strDesc":m.desc},true)
	return JSON.stringify(row,"",true).sha256_text()
