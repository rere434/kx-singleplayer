extends RefCounted
## Independent 5670 Lv45 original admission, not a claim of older story
## completion. 35-sector PUX and unsupported successor trials are read-only.
const Batch=preload("res://quests/cultivation_followup/source.gd")
const Row=preload("res://quests/hunt3557/source.gd")
const Native=preload("res://world/native_gate.gd")
const Reader=preload("res://world/source_reader.gd")
const Catalog="res://quests/tower_entry/catalog.json"
const NAN={"name":"南丰道人","id":"1773","map":"2020","cell":[89,155]}
const GUANG={"name":"广翼真人","id":"4008","map":"2050","cell":[126,116]}
const MONK={"name":"灵通和尚","id":"2948","map":"2050","cell":[56,93]}
const CLOUD={"name":"浮云真人","id":"1778","map":"2060","cell":[116,129]}
const CHEST={"name":"通灵宝箱","id":"1782","map":"2060","cell":[113,130]}
const CHILD={"name":"舍利童子","id":"1783","map":"10080","cell":[36,37]}
const NPC={"1773":NAN,"4008":GUANG,"2948":MONK,"1778":CLOUD,"1782":CHEST,"1783":CHILD}
const FIELDS=["type","name","canaccept","lv_min","lv_max","rank","auto","first","map","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"]
const Names={"2020":"流金海岸","2050":"封灵岛","2060":"金龙塔","10080":"金龙塔顶"}
const LIVE_IDS=["6175","6182","6184"]
const BOX="2006263"
const TOKEN="2011036"
var root=""
var extra=""
var reader
var src
var native
var catalog={}
var quests={}
var items={}
var candidates={}
var maps={}
var gaps=[]
var source_ok=false
func fail(s:String)->bool:gaps.append(s);return false
func point(n:Dictionary)->String:return "[%s %s %s %d %d]"%[n.name,n.id,n.map,n.cell[0],n.cell[1]]
func _tasks()->bool:
	var helper=Batch.new();helper.src=src
	var keys=[]
	for id in catalog.quests:keys.append("[quest_id:"+id+"]")
	var a=helper._sections("ini/Questinfo.dat",keys,8*1024*1024);var b=helper._sections("ini/QuestInfo2.dat",keys,8*1024*1024)
	if not a.ok or not b.ok or a.rows.size()!=catalog.quests.size() or not b.rows.is_empty():return fail("原任务不唯一或副表无法核。")
	for id in catalog.quests:
		var e:Dictionary=catalog.quests[id];var q:Dictionary=a.rows.get("[quest_id:"+id+"]",{})
		var fields=FIELDS.duplicate()
		if e.pre!="":fields.append("prequest")
		if e.use_item!="":fields.append("useitem")
		if q.size()!=fields.size():return fail(id+" 原字段数量改变。")
		for key in fields:
			if not q.has(key) or q[key]=="":return fail(id+" 原字段缺失："+key)
		if q.type!="6" or q.name!=e.name or q.canaccept!=("1" if e.pre=="" else "0") or q.lv_min!=str(int(e.level)) or q.lv_max!="300" or q.rank!="1" or q.auto!="2" or q.first!=str(int(e.first)) or q.get("prequest","")!=e.pre or q.get("useitem","")!=e.use_item or q.map!="0" or q.sex!="0" or q.intentamount!="1":return fail(id+" 原等级/独立领/前置/附加脚本身份改变。")
		if q.beginnpcid!=point(NPC[e.from]) or q.finishnpcid!=point(NPC[e.to]):return fail(id+" 原任务NPC不符。")
		for k in e.hashes:
			if str(q[k]).sha256_text()!=e.hashes[k]:return fail(id+" 原正文/奖项/目标来源已变。")
		quests[id]=e.duplicate(true);quests[id].row=q
	if not quests["6182"].row.intention0=="点击[npc 通灵宝箱 1782 2060 113 130]，获得通灵宝签[chk_item 1 2011036 1]":return fail("原通灵宝签实际点击与数量条件改变。")
	var flags=helper._sections("ini/MapFlagNPC.ini",NPC.keys().map(func(k):return "["+k+"]"),8*1024*1024)
	if not flags.ok or flags.rows.size()!=NPC.size():return fail("原NPC旗标缺失。")
	for id in NPC:
		var n:Dictionary=NPC[id];var f:Dictionary=flags.rows.get("["+id+"]",{})
		if f.size()!=4 or f.get("mapid")!=n.map or f.get("pos")!="%d,%d"%[n.cell[0],n.cell[1]] or f.get("ani")!="material1600" or f.get("tips")!=n.name:return fail(id+" 原NPC/宝箱脚格身份不符。")
	return true
func _book_evidence()->bool:
	var raw:PackedByteArray=src._raw("ini/sdb_tsv/ItemType.tsv",32*1024*1024)
	if raw.is_empty() or not src._codec._utf8_probe(raw):return fail("原物品表不可读。")
	var lines=raw.get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false)
	if lines.is_empty():return fail("原物品表空。")
	var hdr=lines[0].trim_suffix("\r").split("\t",true);var h={}
	for k in hdr:
		if h.has(k):return fail("原物品字段重复。")
		h[k]=h.size()
	for k in ["uID","szName","ucRequiredProfession","uPrice","uEmoneyPrice","uGodBillPrice","unContributionPrice","strDesc","strTypeDesc","ucPackNumLimit","uAmountLimit","uIDAction","unMonopoly"]:
		if not h.has(k):return fail("原物品缺字段 "+k)
	var families={}
	for k in catalog.weapon_classes:families[k]=0
	var ids={}
	for i in range(1,lines.size()):
		var l=lines[i].trim_suffix("\r");var a=l.split("\t",true)
		if a.size()<=h.uID:continue
		var id:String=a[h.uID]
		var cls=id.left(3)
		if id.length()==6 and id.is_valid_int() and families.has(cls):
			if ids.has(id) or a.size()!=hdr.size() or a[h.ucRequiredProfession]!=str(int(catalog.weapon_classes[cls].school)):return fail("原同类武器门派字段发生歧义："+id)
			ids[id]=true;families[cls]+=1
		if not catalog.items.has(id):continue
		var c:Dictionary=catalog.items[id]
		if a.size()!=hdr.size() or items.has(id) or l.sha256_text()!=c.row_sha or a[h.ucRequiredProfession]!="0" or a[h.uPrice]!="0" or a[h.uEmoneyPrice]!="0" or a[h.uGodBillPrice]!="0" or a[h.unContributionPrice]!="0" or a[h.szName]!=c.name or a[h.strDesc].sha256_text()!=c.desc_sha or a[h.strTypeDesc]!=c.type_desc or a[h.ucPackNumLimit]!=str(int(c.pack)) or a[h.uAmountLimit]!=str(int(c.amount)) or a[h.uIDAction]!=str(int(c.action)) or a[h.unMonopoly]!=str(int(c.monopoly)):return fail(id+" 原物品身份变更。")
		items[id]=c.duplicate(true)
		items[id].desc=a[h.strDesc]
	if items.size()!=13:return fail("原礼盒/九武器小书/三任务物不全。")
	var names={};var txt:String=src._text("ini/WeaponSkillName.ini",1024*1024)
	for l in txt.split("\n",false):
		var a=l.strip_edges().split(",",true)
		if a.size()!=2 or not families.has(a[0]):continue
		if names.has(a[0]):return fail("原武器熟练类别重名。")
		names[a[0]]=a[1]
	for cls in families:
		var c:Dictionary=catalog.weapon_classes[cls]
		if families[cls]!=int(c.family_rows) or names.get(cls)!=c.name or not items.has(c.book) or items[c.book].get("class")!=cls:return fail("原武器小书/门派消费范围不符："+cls)
		var school=str(int(c.school))
		if not candidates.has(school):candidates[school]=[]
		candidates[school].append(c.book)
	if items[BOX].action!=9200000 or not items[BOX].desc.contains("本门派") or not items[BOX].desc.contains("（小）") or items[TOKEN].name!="通灵宝签" or not items[TOKEN].desc.contains("通灵宝箱"):return fail("原礼盒或签本身条件不符。")
	return true
func _map_evidence()->bool:
	reader=Reader.new();reader.open(root,extra);native=Native.new()
	if not native.read_tables(root):return fail("缺原地图及切图三表。")
	for n in native.tables:
		if not src._remember("ini/"+n,native.tables[n]):return fail("原地图表读取过程中变化。")
	var names={}
	for l in src._text("ini/map.dat",2*1024*1024).split("\n",false):
		var a=l.strip_edges().split(" ",false)
		if a.size()<2 or not Names.has(a[0]):continue
		if names.has(a[0]):return fail("原地图名重复。")
		names[a[0]]=a[1]
	if names!=Names:return fail("原任务图域名称改变。")
	var expected={"2020":["2020"],"2050":["2050"],"2060":["2060","6060"],"10080":["10080","2061","6061"]}
	for i in range(10535,10552):expected["10080"].append(str(i))
	for id in expected:expected[id].sort()
	var primary=Reader.new();primary.open(root)
	for id in catalog.maps:
		var m:Dictionary=catalog.maps[id].duplicate(true)
		if native.maps.get(id)!=m.physical:return fail(id+" 原逻辑/物理图外键改变。")
		var aliases=native.by_file.get(m.physical,[]).duplicate();aliases.sort()
		if aliases!=expected[id]:return fail("原同物理图域集合不同："+id)
		for pair in [[m.candidate_pul,m.pul_sha],[m.ani,m.ani_sha]]:
			var path:String=primary.locate(pair[0])
			if path=="" or FileAccess.get_sha256(path)!=pair[1] or not src._remember(pair[0],pair[1]):return fail("原PUL或原ANI不一致 "+pair[0])
		var layer:Dictionary=reader._pul(m.candidate_pul)
		if layer.is_empty() or layer.ani!=m.ani or layer.cols!=int(m.grid[0]) or layer.rows!=int(m.grid[1]) or layer.total!=int(m.refs) or layer.names.size()!=int(m.unique) or "" in layer.names.values():return fail("原PUL格与源图索引不一致："+id)
		var distinct={}
		for path in layer.names.values():distinct[path]=true
		if distinct.size()!=int(m.unique):return fail("实际源索引别名不同："+id)
		var rel="map/map/"+str(m.physical)+".dmap"
		var dmap:String=primary.locate(rel);var stamp=FileAccess.get_sha256(dmap) if dmap!="" else ""
		if stamp!="":src._remember(rel,stamp)
		else:src.fingerprints[rel]=""
		m.domains=aliases;m.digest=stamp;m.file_exists=dmap!="";m.actual_refs=layer.present;m.actual_distinct=layer.files.values().filter(func(x):return x!="").size()
		maps[id]=m
	# No direct reciprocal endpoint or original step between the chapter maps.
	var proof=native.proof
	var f:Dictionary=proof.routes.get("2050-2",{})
	var d:Dictionary=proof.routes.get("2060-0",{})
	var top:Dictionary=proof.routes.get("2060-2",{})
	if f!={"cellx":"62","celly":"76","routeamount":"1","mapid0":"2060","routeindex0":"2"} or d!={"cellx":"189","celly":"175","routeamount":"1","mapid0":"2050","routeindex0":"0"} or top!={"cellx":"121","celly":"124","routeamount":"1","mapid0":"10080","routeindex0":"1"} or proof.routes.has("2050-0") or proof.routes.has("10080-1") or proof.proof("2050-2").ok or proof.proof("2060-0").ok:return fail("原两端缺互签证据发生改变。")
	for center in [["2050",60,75],["2060",192,175]]:
		for x in range(center[1]-1,center[1]+2):
			for y in range(center[2]-1,center[2]+2):
				if proof.steps.get("%s:%d,%d"%[center[0],x,y],0)!=1:return fail("原触发九格不完整。")
	return true
func prepare(path:String,supplement:String="")->bool:
	root=path;extra=supplement;source_ok=false;gaps.clear();quests.clear();items.clear();candidates.clear();maps.clear()
	catalog=JSON.parse_string(FileAccess.get_file_as_string(Catalog))
	if not catalog is Dictionary or catalog.get("schema")!="kx.tower-entry-source/1":return fail("原剧情证据清单不合法。")
	src=Row.new();src.contract={"legacy":false};src.root=root;src._files.open(root);src._codec.root_path=root;src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if src._raw("version.dat",128).get_string_from_ascii().strip_edges()!="5670":return fail("仅核原5670。")
	if not _tasks() or not _book_evidence() or not _map_evidence():return false
	src.data={"quests":quests.keys()};source_ok=true
	if not fresh():source_ok=false;return fail("原表或真正原PUL/ANI在读期间改变。")
	gaps.append("35级6160/6161仅原审计：2020头内PUX另有格式/实际资源问题，禁止同名PUL替代；礼盒未知消费不执行。")
	for id in maps:
		if not maps[id].file_exists:gaps.append("缺原DMAP："+maps[id].physical)
		if maps[id].actual_refs!=int(maps[id].refs):gaps.append("原基准PUL首帧未齐："+maps[id].physical+" %d/%d"%[maps[id].actual_refs,int(maps[id].refs)])
	gaps.append("6184只能明确本机NPC送真实10080域；6185试炼失败/潜力机制缺证，严格锁。")
	return true
func fresh()->bool:
	if not source_ok or not src.is_current():return false
	if src.fingerprints.get("ini/QuestInfo2.dat","?")=="":
		var r=Reader.new();r.open(root)
		if r.ini_origin("ini/QuestInfo2.dat").get("status")!="absent":return false
	return true
func receipt_stamp()->String:
	if not source_ok or not maps.get("2050",{}).get("file_exists",false) or not maps.get("2060",{}).get("file_exists",false):return ""
	# Stable, source-scoped first-two receipt stamp. Future admitted tower
	# tasks or strict-mode options must not invalidate an already paid entry.
	var a=[]
	for id in ["6175","6182"]:
		var q=quests[id]
		a.append([id,q.row.beginnpcid,q.row.finishnpcid,q.row.intention0,q.row.prize,q.hashes])
	a.append([TOKEN,items[TOKEN].row_sha])
	for id in ["2050","2060"]:
		var m=maps[id];a.append([id,m.physical,m.digest,m.pul_sha,m.ani_sha])
	return JSON.stringify(a,"",true).sha256_text()
func terrain(id:String)->Dictionary:
	if id not in ["2050","2060","10080"] or not fresh() or not maps[id].file_exists:return {"ok":false,"message":"缺真实可核原封灵岛/金龙塔/金龙塔顶；不开放PUX候选。"}
	var m:Dictionary=maps[id];var n=MONK if id=="2050" else (CLOUD if id=="2060" else CHILD)
	var t:Dictionary=native.terrain(root,extra,m.physical,Vector2i(n.cell[0],n.cell[1]))
	if not t.ok:return {"ok":false,"message":str(t.reason)}
	var last:Dictionary=t.raw.layers[-1]
	if t.target_digest!=m.digest or last.source!=m.declared_base or last.ani!=m.ani or Vector2i(t.raw.cols,t.raw.rows)!=Vector2i(int(m.dim[0]),int(m.dim[1])) or last.total!=int(m.refs) or last.present!=int(m.refs):return {"ok":false,"message":"真实原DMAP与已核标准PUL层绑定不符。"}
	if id=="2060" and not Native.valid_landing(t.raw,Vector2i(CHEST.cell[0],CHEST.cell[1])):return {"ok":false,"message":"原通灵箱脚格不可通行。"}
	return t
