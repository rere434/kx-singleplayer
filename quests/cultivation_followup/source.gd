extends RefCounted
## Narrow read-only contract for original 5670 cultivation quests 6133..6142.
## Source proof does not issue rewards, execute client action IDs or prove a
## server encounter/drop roster. Missing real geometry is never made native.
const Row=preload("res://quests/hunt3557/source.gd")
const SQ=preload("res://game/source_quest.gd")
const Native=preload("res://world/native_gate.gd")
const Reader=preload("res://world/source_reader.gd")
const Pool=preload("res://game/source_encounters.gd")
const Armor=preload("res://game/armor_grade_source.gd")
const CatalogPath="res://quests/cultivation_followup/catalog.json"
const SAGE={"name":"灵隐道人","id":"1999","map":"2000","cell":[101,106]}
const PING={"name":"平湖道人","id":"1769","map":"2010","cell":[135,157]}
const QING={"name":"青羊道人","id":"1770","map":"2010","cell":[153,141]}
const ACTORS={"1999":SAGE,"1769":PING,"1770":QING}
const PHYSICAL={"2000":"bailing","2010":"jingxia"}
const DIM={"2000":Vector2i(242,242),"2010":Vector2i(180,180)}
const FIELDS=["type","name","canaccept","lv_min","lv_max","rank","auto","first","prequest","map","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"]
const SLOTS={"180011":"boots","181011":"boots","160011":"belt"}
const REQUIRED=["1.c3","1.dds","100.c3","401.c3","320.c3","330.c3"]
var root=""
var extra=""
var src
var native
var armor
var catalog={}
var quests={}
var items={}
var species={}
var maps={}
var gear={}
var source_ok=false
var gaps=[]
var route={}
func fail(why:String)->bool:
	gaps.append(why);source_ok=false;return false
func _point(a:Dictionary)->String:
	return "[%s %s %s %d %d]"%[a.name,a.id,a.map,a.cell[0],a.cell[1]]
# Decode only the selected sections, but count every occurrence and reject any
# ambiguous header or repeated field. Optional second quest table is checked too.
func _sections(rel:String,keys:Array,cap:int)->Dictionary:
	var path:String=src._files.locate(rel)
	if path=="":
		var origin=src._files.ini_origin(rel)
		if origin.get("status")!="absent":return {"ok":false}
		src.fingerprints[rel]="";return {"ok":true,"rows":{}}
	var raw:PackedByteArray=src._raw(rel,cap)
	if raw.is_empty():return {"ok":false}
	var utf:bool=src._codec._utf8_probe(raw)
	var at=0;var active="";var found={}
	while at<raw.size():
		var end=raw.find(10,at);if end<0:end=raw.size()
		var start=at;at=end+1
		if start==0 and raw.slice(0,3)==PackedByteArray([239,187,191]):start+=3
		while start<end and raw[start] in [9,32]:start+=1
		if start>=end:continue
		if raw[start]==91:
			active=""
			if end-start>128:continue
			var key=raw.slice(start,end).get_string_from_ascii().strip_edges().to_lower()
			if key not in keys:continue
			if found.has(key):return {"ok":false}
			active=key;found[active]={};continue
		if active=="":continue
		if end-start>32768:return {"ok":false}
		var line:String=src._codec._decode(raw.slice(start,end),utf).strip_edges()
		var ix=line.find("=")
		if ix<1:continue
		var field=line.left(ix).strip_edges().to_lower()
		if found[active].has(field):return {"ok":false}
		found[active][field]=line.substr(ix+1).strip_edges()
	return {"ok":true,"rows":found}
func _quests()->bool:
	var keys=[]
	for id in catalog.quests:keys.append("[quest_id:"+id+"]")
	var a=_sections("ini/Questinfo.dat",keys,8*1024*1024)
	var b=_sections("ini/QuestInfo2.dat",keys,8*1024*1024)
	if not a.ok or not b.ok or a.rows.size()!=10 or not b.rows.is_empty():return fail("原任务缺失、重复或第二表不可核。")
	for id in catalog.quests:
		var c:Dictionary=catalog.quests[id];var q:Dictionary=a.rows.get("[quest_id:"+id+"]",{})
		if q.size()!=FIELDS.size():return fail(id+" 未核原字段。")
		for field in FIELDS:
			if not q.has(field) or q[field]=="":return fail(id+" 缺字段 "+field)
		if q.type!="6" or q.name!=c.name or q.canaccept!="0" or q.lv_min!=str(int(c.lv)) or q.lv_max!="300" or q.rank!="1" or q.auto!="2" or q.first!=str(int(id)-6130) or q.prequest!=str(int(id)-1) or q.map!="0" or q.sex!="0" or q.intentamount!="1":return fail(id+" 原前置/等级条件异常。")
		if q.beginnpcid!=_point(ACTORS[c.from]) or q.finishnpcid!=_point(ACTORS[c.to]):return fail(id+" 原NPC身份不同。")
		for field in c.hashes:
			if str(q[field]).sha256_text()!=c.hashes[field]:return fail(id+" 原 "+field+" 改变。")
		# Only this reviewed interpretation is allowed. Keep the actual data in
		# memory for display; no general interpreter for chk_quest/action tags.
		var proof=c.duplicate(true);proof.row=q;proof.predecessor=q.prequest
		quests[id]=proof
	return true
func _items()->bool:
	var rel="ini/sdb_tsv/ItemType.tsv"
	var raw:PackedByteArray=src._raw(rel,32*1024*1024)
	if raw.is_empty() or not src._codec._utf8_probe(raw):return fail("原物品明文表无法核验。")
	var text=raw.get_string_from_utf8().trim_prefix("\uFEFF")
	# Header names and full selected row bytes provide unambiguous field identity.
	var lines=text.split("\n",false)
	if lines.is_empty():return fail("原物品表无列。")
	var header=lines[0].trim_suffix("\r").split("\t",true)
	var h={}
	for i in header.size():
		if h.has(header[i]):return fail("原物品列名重复。")
		h[header[i]]=i
	var fields=["uID","szName","strDesc","strTypeDesc","uPrice","uEmoneyPrice","uGodBillPrice","unContributionPrice","uAmountLimit","ucPackNumLimit","unMonopoly","uIDAction","usRequiredLevel","ucRequiredProfession","ucRequiredSex","ucUseRule","ucChangeMap"]
	for k in fields:
		if not h.has(k):return fail("原物品缺列 "+k)
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r")
		var a=line.split("\t",true)
		if a.size()<=h.uID or not catalog.items.has(a[h.uID]):continue
		var id:String=a[h.uID];var c:Dictionary=catalog.items[id]
		if items.has(id) or a.size()!=header.size() or line.sha256_text()!=c.row_sha:return fail(id+" 物品原行重复或不同。")
		if a[h.szName]!=c.name or a[h.strDesc].sha256_text()!=c.desc_sha or a[h.uEmoneyPrice]!="0" or a[h.uGodBillPrice]!="0" or a[h.unContributionPrice]!="0" or a[h.ucRequiredProfession]!="0" or a[h.ucRequiredSex]!="0" or a[h.ucUseRule]!="0" or a[h.ucChangeMap]!="0":return fail(id+" 未核物品条件。")
		for pair in [["uPrice","price"],["usRequiredLevel","level"],["uAmountLimit","amount_limit"],["ucPackNumLimit","pack_limit"],["unMonopoly","monopoly"],["uIDAction","action"]]:
			if a[h[pair[0]]]!=str(int(c[pair[1]])):return fail(id+" 字段不符。")
		if id.begins_with("201095") and (a[h.strTypeDesc]!="任务物品" or int(c.price)!=0 or int(c.monopoly)!=87):return fail(id+" 任务专用物品不符。")
		items[id]=c.duplicate(true)
		items[id].description=a[h.strDesc]
	if items.size()!=12:return fail("原任务九物/三装备不全。")
	armor=Armor.new()
	if not armor.load_local(root):return fail("原奖励防具体系无法核对。")
	for id in SLOTS:
		var r:Dictionary=armor.row(id)
		if r.is_empty() or r.get("slot")!=SLOTS[id] or r.get("name")!=items[id].name or int(r.get("usRequiredLevel",-1))!=int(items[id].level) or int(r.get("uPrice",-1))!=int(items[id].price) or int(r.get("uAmountLimit",-1))!=int(items[id].amount_limit):return fail(id+" 原防具消费体系身份不一致。")
		gear[id]=r.duplicate(true)
	return true
func _species()->bool:
	var pet_text:String=src._text("ini/EudemonType.ini",3*1024*1024)
	var monster_text:String=src._text("ini/monstertype.ini",4*1024*1024)
	if pet_text=="" or monster_text=="":return fail("原物种或怪模板不可读。")
	var p={};var counts={};var same={}
	for line in pet_text.split("\n",false):
		var a=line.strip_edges().split("\t",true)
		if a.size()<81 or not a[0].is_valid_int():continue
		counts[a[0]]=1+int(counts.get(a[0],0))
		if catalog.species.has(a[0]):p[a[0]]=a
		for id in catalog.species:
			if a[1]==catalog.species[id].name and a[0]!=id:
				if not same.has(id):same[id]=[]
				same[id].append(a[0])
	var all_mons={};var by_type={}
	for line in monster_text.split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<3 or not a[0].is_valid_int():continue
		if not all_mons.has(a[0]):all_mons[a[0]]=[]
		all_mons[a[0]].append(a)
		if not by_type.has(a[2]):by_type[a[2]]=[]
		by_type[a[2]].append(a[0])
	var pool=Pool.new();pool._codec=src._codec;pool.root_path=root
	for id in catalog.species:
		var c:Dictionary=catalog.species[id];var a=p.get(id,PackedStringArray())
		if a.is_empty() or counts.get(id)!=1 or a[1]!=c.name or a[77]!=c.art or a[79]!=c.look or a[80]!=c.look or same.get(id,[])!=c.same_name_other_types:return fail(id+" 原本体/同名排除证据不同。")
		for pair in [["hp",2],["mp",5],["atk",8],["def",11],["luck",14],["agi",17]]:
			if a[pair[1]]!=str(int(c.ranges[pair[0]][0])) or a[pair[1]+1]!=str(int(c.ranges[pair[0]][1])):return fail(id+" 原六维与已核宝典初始上下限不一致。")
		if by_type.get(id,[])!=c.templates:return fail(id+" 原模板集合已变。")
		for mon in c.templates:
			if all_mons[mon].size()!=1:return fail(mon+" 原模板ID重复。")
		var selected=all_mons.get(c.template,[])
		if selected.size()!=1 or selected[0][1]!=c.name or selected[0][2]!=id or " ".join(selected[0]).sha256_text()!=c.template_sha:return fail(id+" 预约本机原目标身份不符。")
		var s=c.duplicate(true)
		var folder="c3/monster/"+str(c.look)+"/"
		var refs={}
		for n in REQUIRED+["110.c3","120.c3","520.c3"]:
			var rel=folder+n;var file:String=src._files.locate(rel)
			refs[rel]=FileAccess.get_sha256(file) if file!="" else ""
		var art:Dictionary=pool._check_model(c.look)
		for rel in refs:
			var f:String=src._files.locate(rel);var digest=FileAccess.get_sha256(f) if f!="" else ""
			if digest!=refs[rel]:return fail(id+" 原身体读取期间变化。")
			if digest!="":src._remember(rel,digest)
			else:src.fingerprints[rel]=""
		s.model=art;s.body_missing=[]
		for n in REQUIRED:
			if refs[folder+n]=="":s.body_missing.append(n)
		if art.ok and not s.body_missing.is_empty():return fail(id+" 原身体虽可读但必需证据未完整锁定。")
		species[id]=s
	return true
func _maps()->bool:
	native=Native.new()
	if not native.read_tables(root):return fail("原图域和转场三表不全。")
	for n in native.tables:
		if not src._remember("ini/"+n,native.tables[n]):return fail("原地图表读取期间变化。")
	if native.maps.get("2000")!="bailing" or native.by_file.get("bailing")!=["2000"] or native.maps.get("2010")!="jingxia" or native.maps.get("6010")!="jingxia":return fail("原地图物理图/图域不同。")
	var domains=native.by_file.get("jingxia",[]).duplicate();domains.sort()
	if domains!=["2010","6010"]:return fail("晶霞洞多图域改变，不能用物理图猜。")
	var flags=_sections("ini/MapFlagNPC.ini",["[1999]","[1769]","[1770]"],8*1024*1024)
	if not flags.ok or flags.rows.size()!=3:return fail("原NPC旗标缺失。")
	for id in ACTORS:
		var a:Dictionary=ACTORS[id];var f:Dictionary=flags.rows.get("["+id+"]",{})
		if f.size()!=4 or f.get("mapid")!=a.map or f.get("pos")!="%d,%d"%[a.cell[0],a.cell[1]] or f.get("ani")!="material1600" or f.get("tips")!=a.name:return fail(id+" 原交接NPC/脚格不符。")
	var map_text:String=src._text("ini/map.dat",2*1024*1024)
	var original={}
	for line in map_text.split("\n",false):
		var a=line.strip_edges().split(" ",false)
		if a.is_empty() or a[0] not in ["2000","2010"]:continue
		if original.has(a[0]):return fail("原地图名重复。")
		original[a[0]]=Array(a)
	if original.get("2000")!=["2000","百灵山","[百灵山]","0"] or original.get("2010")!=["2010","晶霞洞","[晶霞洞]","1"]:return fail("原地图名不符。")
	# The true source rows are not reciprocal. Keep only this evidence, never
	# sell these anchors as an original door.
	var a:Dictionary=native.proof.routes.get("2000-3",{})
	var b:Dictionary=native.proof.routes.get("2010-3",{})
	if a!={"cellx":"136","celly":"201","routeamount":"1","mapid0":"2010","routeindex0":"4"} or b!={"cellx":"101","celly":"130","routeamount":"1","mapid0":"2000","routeindex0":"3"} or native.proof.routes.has("2010-4") or native.proof.proof("2000-3").ok or native.proof.proof("2010-3").ok:return fail("原转场证据发生变化，需重新人工校对。")
	for center in [["2000",134,200],["2010",97,130]]:
		for x in range(center[1]-1,center[1]+2):
			for y in range(center[2]-1,center[2]+2):
				if native.proof.steps.get("%s:%d,%d"%[center[0],x,y],0)!=1:return fail("原切图区域缺九格。")
	route={"native_link":false,"source_record":"2000-3","missing_destination":"2010-4","return_record":"2010-3","source_anchor":[136,201],"return_anchor":[101,130],"trigger_centers":[[134,200],[97,130]],"opaque_change_fields":true}
	var primary=Reader.new();primary.open(root)
	for id in PHYSICAL:
		var rel="map/map/"+PHYSICAL[id]+".dmap";var path:String=primary.locate(rel)
		var digest=FileAccess.get_sha256(path) if path!="" else ""
		if digest!="":src._remember(rel,digest)
		else:src.fingerprints[rel]=""
		maps[id]={"physical":PHYSICAL[id],"name":original[id][1],"domains":native.by_file[PHYSICAL[id]].duplicate(),"file_exists":path!="","dimensions":DIM[id],"digest":digest}
	return true
func prepare(path:String,supplement:String="")->bool:
	root=path;extra=supplement;source_ok=false;gaps.clear();quests.clear();items.clear();species.clear();maps.clear();gear.clear();route.clear()
	catalog=JSON.parse_string(FileAccess.get_file_as_string(CatalogPath))
	if not catalog is Dictionary or catalog.get("schema")!="kx.cultivation-followup-evidence/1":return fail("内置证据清单无效。")
	src=Row.new();src.contract={"legacy":false};src.root=root;src._files.open(root);src._codec.root_path=root
	src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if src._raw("version.dat",128).get_string_from_ascii().strip_edges()!="5670":return fail("只核原5670限定剧情。")
	if not _quests() or not _items() or not _species() or not _maps():return false
	src.data={"quests":quests.keys()}
	source_ok=true
	if not fresh():return fail("原记录在读取期间改变。")
	for id in maps:
		if not maps[id].file_exists:gaps.append("缺原地图："+maps[id].physical)
	for id in species:
		if not species[id].model.ok:gaps.append(species[id].name+" 原主体/动作不可用："+species[id].model.message)
	gaps.append("6141正文小龙女、2010959物品说明酋长冲突，严格锁；6142不得跳过前置。")
	return true
func fresh()->bool:
	if not source_ok or src==null or not src.is_current() or armor==null or not armor.current(true):return false
	# Absent means genuinely absent, not a newly introduced ambiguous/lower
	# priority override that the resolver correctly refuses to choose.
	if src.fingerprints.get("ini/QuestInfo2.dat","?")=="":
		var r=Reader.new();r.open(root)
		if r.ini_origin("ini/QuestInfo2.dat").get("status")!="absent":return false
	return true
# Deliberately separate from shallow file existence. Use at actual scene entry
# and at explicit transaction, no per-frame decode.
func terrain(id:String)->Dictionary:
	if not fresh() or not maps.has(id):return {"ok":false,"reason":"原来源无效。"}
	var a=Vector2i(101,106) if id=="2000" else Vector2i(135,157)
	var p:Dictionary=native.terrain(root,extra,PHYSICAL[id],a)
	if not p.ok:return p
	if Vector2i(p.raw.cols,p.raw.rows)!=DIM[id] or p.target_digest!=maps[id].digest:return {"ok":false,"reason":"原地表尺寸/源版本变化。"}
	var cells=[Vector2i(176,154)] if id=="2000" else [Vector2i(79,87),Vector2i(153,141)]
	for cell in cells:
		if not Native.valid_landing(p.raw,cell):return {"ok":false,"reason":"原任务标记格尚未证可通行。"}
	return p
func readiness(id:String)->Dictionary:
	if not source_ok or not quests.has(id):return {"ready":false,"reason":"未核原任务。"}
	var q:Dictionary=quests[id]
	if q.kind=="conflict":return {"ready":false,"reason":"原6141敌人说明冲突。"}
	if id=="6142":return {"ready":false,"reason":"严格未开放6141，不跳前置。"}
	for n in [ACTORS[q.from],ACTORS[q.to]]:
		if not maps[n.map].file_exists:return {"ready":false,"reason":"缺原物理地图 "+maps[n.map].physical}
	if q.kind=="transfer":return {"ready":false,"reason":"两端原索引不互指，待显式独立本机行旅合同。"}
	if q.species!="" and not species[q.species].model.ok:return {"ready":false,"reason":"缺本阶已核原敌本体/动作。"}
	# This audit never claims an active live task or an existing source spawn.
	return {"ready":false,"candidate":true,"reason":"源与必要实体候选齐；须实际地图、真实前置与明确本机战斗/搬运合同。"}
