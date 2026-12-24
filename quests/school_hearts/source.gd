extends RefCounted
## Exact native six-school contracts, plus two original NPC trade targets.
## Price columns are MINIMA, not a server's actual price function.
const H=preload("res://game/school_heart_ledger.gd")
const Row=preload("res://quests/hunt3557/source.gd")
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Native=preload("res://world/native_gate.gd")
const Travel=preload("res://game/local_travel.gd")
const Labels=preload("res://world/map_labels.gd")
const Prof=preload("res://game/harvest_profession.gd")
const CFG="res://rules/school_hearts.json"
const OVER="user://school_hearts.local.json"
const CITY={"name":"蛋宠兑换仙君·益悠","tip":"可兑换蛋宠礼包","id":"4705","map":"1000","cell":[258,213]}
# Domain, exact physical name, width, mentor, messenger, second short label.
const BRANCH={1:["3000","religion003",140,"1695","风离子",[40,57],"4376","门派传令使绝尘",[65,89],"绝尘"],2:["3010","religion004",136,"1722","孟婆婆",[39,74],"4377","门派传令使灵生",[80,43],"灵生"],3:["3020","religion005",144,"1710","魂天",[42,68],"4378","门派传令使龙影",[82,113],"龙影"],4:["3030","religion001",140,"1730","北净",[57,39],"4379","门派传令使释昌",[67,93],"释昌"],5:["3040","mooncity",164,"3369","寒光如电",[71,66],"4380","门派传令使穿杨",[88,87],"穿杨"],6:["3050","russian",216,"11080","鬼面罗刹",[151,111],"11087","门派传令使",[119,137],"罗魂儿"]}
const EXCHANGE_QUESTS={"2001235":["4713","4724","4735","4746","4757"],"2001219":["4714","4725","4736","4747","4758"]}
var root=""
var extra=""
var policy={}
var active=0
var src
var reader
var native
var flags
var rows={}
var prices={}
var vouchers={}
var checks={}
var pixels={}
var gaps={}
var source_ok=false
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(CFG));if not d is Dictionary or d.size()!=6 or d.get("schema")!="kx.local-school-hearts/1":return {}
	var ud=DirAccess.open("user://");if ud==null or ud.is_link(OVER.get_file()) or ud.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>4096:return {}
		var t=f.get_as_text();var o=JSON.parse_string(t);if not o is Dictionary or o.is_empty():return {}
		for k in o:
			if k=="schema" or not d.has(k) or t.count('"'+str(k)+'"')!=1:return {}
			d[k]=o[k]
	if not d.get("enabled") is bool or not d.get("local_minimum_exchange") is bool or not H.int_(d.get("hero_xp_divisor"),1,100000) or not H.int_(d.get("bear_hearts"),2,99) or not H.int_(d.get("sheep_hearts"),2,99):return {}
	for k in ["hero_xp_divisor","bear_hearts","sheep_hearts"]:d[k]=int(d[k])
	return d
static func target(s:int,mentor:bool)->Dictionary:
	if not BRANCH.has(s):return {}
	var q=BRANCH[s];var i=3 if mentor else 6
	return {"id":q[i],"name":q[i+1],"map":q[0],"cell":q[i+2].duplicate()}
static func fmt(n:Dictionary)->String:return "[%s %s %s %d %d]"%[n.name,n.id,n.map,n.cell[0],n.cell[1]]
static func physical(d:String)->String:
	if d==CITY.map:return "centercity03"
	for v in BRANCH.values():
		if v[0]==d:return v[1]
	return ""
func fail(k:String,s:String)->bool:gaps[k]=s;return false
# One read/scan per source file. Decode only rows we actually bind; the
# exact same snapshot fingerprint is checked again at confirmation.
func sections(rel:String,wanted:Array)->Dictionary:
	var raw=src._raw(rel,8*1024*1024);if raw.is_empty():return {"ok":false}
	var utf=Prof.utf8_all(raw);var out={};var current="";var at=0
	while at<raw.size():
		var end=raw.find(10,at);if end<0:end=raw.size()
		var start=at;at=end+1
		if start==0 and raw.slice(0,3)==PackedByteArray([239,187,191]):start+=3
		if start>=end:continue
		if raw[start]==91:
			current=""
			if end-start>=64:continue
			var key=raw.slice(start,end).get_string_from_ascii().strip_edges().to_lower().trim_prefix("[").trim_suffix("]")
			if key not in wanted:continue
			if out.has(key):return {"ok":false}
			current=key;out[key]={};continue
		if current=="":continue
		if end-start>8192:return {"ok":false}
		var line=src._codec._decode(raw.slice(start,end),utf).strip_edges();var eq=line.find("=")
		if eq<1:continue
		var k=line.left(eq).to_lower();if out[current].has(k):return {"ok":false}
		out[current][k]=line.substr(eq+1).strip_edges()
	return {"ok":true,"rows":out}
func read_rows()->bool:
	src=Row.new();src.contract={"legacy":false};src.root=root;src._files.open(root);src._codec.root_path=root;src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if src._raw("version.dat",128).get_string_from_ascii().strip_edges()!="5670":return fail("source","仅核5670师门原表。")
	var wanted=["quest_id:3880"];var npc_ids=[CITY.id]
	for s in BRANCH:
		for id in [H.FIRST[s],H.SECOND[s]]:wanted.append("quest_id:"+id)
		for n in [target(s,true),target(s,false)]:npc_ids.append(n.id)
	for ids in EXCHANGE_QUESTS.values():
		for id in ids:wanted.append("quest_id:"+id)
	var main=sections("ini/Questinfo.dat",wanted);var other=sections("ini/QuestInfo2.dat",wanted)
	var marks=sections("ini/MapFlagNPC.ini",npc_ids);var aliases=sections("ini/NpcID.dat",[CITY.id])
	if not main.ok or not other.ok or not marks.ok or not aliases.ok:return fail("source","原任务/旗标一批读取不唯一。")
	for key in main.rows:
		if other.rows.has(key):return fail("source","两原任务表重复 "+key)
	if main.rows.has("quest_id:3880") or other.rows.has("quest_id:3880"):gaps["3780"]="原3880存在但完成机制尚未核，不代作3860。"
	else:gaps["3780"]="原前置3880双原任务表均缺，不代作3860。"
	for s in BRANCH:
		var a=target(s,true);var b=target(s,false);var second_n=b.duplicate(true)
		if s==6:second_n.name="门派传令使罗魂儿"
		for second in [false,true]:
			var id=H.quest_id(s,second);var q=main.rows.get("quest_id:"+id,{})
			if q.is_empty():return fail("source",id+" 原行缺失或重复。")
			var keys=["type","name","canaccept","lv_min","lv_max","rank","auto","first","map","profession","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"]
			if second:keys.append("prequest")
			if q.size()!=keys.size():return fail("source",id+" 未核附加字段。")
			for k in keys:
				if not q.has(k) or str(q[k]).is_empty():return fail("source",id+" 缺字段 "+k)
			if q.type!="20" or q.name!=("蛋宠之心的兑换" if second else "师门的教诲") or q.canaccept!=("0" if second else "1") or q.lv_min!="50" or q.lv_max!="300" or q.rank!="1" or q.auto!="2" or q.first!="1" or q.map!="0" or q.profession!="[%d]"%(s*10+1) or q.sex!="0" or q.intentamount!="1":return fail("source",id+" 原门派/级别/独立任务条件变更。")
			if q.beginnpcid!=fmt(second_n if second else a) or q.finishnpcid!=fmt(second_n if second else b):return fail("source",id+" 原导师/复命NPC变更。")
			if second and q.prequest!=("3880" if s==5 else H.FIRST[s]):return fail("source",id+" 原前置变更，需重新核对。")
			var label=BRANCH[s][9] if second else b.name
			var npc="[npc %s %s %s %d %d]"%[label,b.id,b.map,b.cell[0],b.cell[1]]
			var goal=("使用背包里面的蛋宠之心兑换幻兽后回复"+npc+"。" if second else "与"+npc+"对话")+"[chk_quest %s 0 7 1]"%id
			if q.intention0!=goal or q.prize!="经验:%d\\n[item %s 0 0 0]"%[750 if second else 300,H.PACK]:return fail("source",id+" 原目标或奖励形态变更。")
			rows[id]=q
		for n in [a,b]:
			var f=marks.rows.get(n.id,{})
			if f.get("mapid")!=n.map or f.get("pos")!="%d,%d"%[n.cell[0],n.cell[1]] or f.get("tips")!=n.name:return fail("source",n.name+" 原任务/旗标不匹配。")
	for box in EXCHANGE_QUESTS:
		for quest in EXCHANGE_QUESTS[box]:
			var q=main.rows.get("quest_id:"+quest,{})
			var expected="找[npc 蛋宠兑换仙君·益悠 4705 1000 0258 0213]兑换"+H.BOXES[box].name+"蛋宠礼包"
			var text=str(q.get("intention0",""))
			if q.get("type")!="41" or q.get("name")!="庆贺之礼" or q.get("intentamount")!="3" or q.get("intention2")!="已完成任务数[chk_quest %s 1 5 10]"%quest or text not in [expected+"[chk_item 1 %s 1]"%box,expected+" [chk_item 1 %s 1]"%box]:return fail("source",quest+" 原Type41环任务兑换目标不同。")
	var flag=marks.rows.get(CITY.id,{})
	if flag.get("mapid")!=CITY.map or flag.get("pos")!="258,213" or flag.get("tips")!=CITY.tip or aliases.rows.get(CITY.id,{}).get("nickname")!="益悠":return fail("source","原兑换仙君旗标/名称不同。")
	var raw=src._raw("ini/PetBuyPriceInfo.dat",1024*1024);var text=src._codec._decode(raw,Prof.utf8_all(raw))
	var price_candidates={};var want={"404200":["熊猫笨笨",50,10000000,3]}
	for def in H.BOXES.values():want[def.species]=[def.name,def.minimum,def.minimum_gold,def.grade]
	for l in text.split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false)
		if a.is_empty() or not want.has(a[0]):continue
		var r=want[a[0]]
		if a.size()!=5 or price_candidates.has(a[0]) or Array(a)!=[a[0],r[0],str(r[1]),str(r[2]),str(r[3])]:return fail("source","原最低代币行变更："+a[0])
		price_candidates[a[0]]=r
	if price_candidates.size()!=want.size():return fail("source","缺两种基础蛋或历史熊猫的原最低价行。")
	prices=price_candidates
	var item_path=src._files.locate("ini/sdb_tsv/ItemType.tsv");if item_path=="" or FileAccess.get_size(item_path)<1 or FileAccess.get_size(item_path)>33554432:return fail("source","缺原礼包物品表。")
	var old=FileAccess.get_sha256(item_path);var f=FileAccess.open(item_path,FileAccess.READ);if f==null:return fail("source","原礼包不可读。")
	var cols=f.get_line().trim_prefix("\uFEFF").split("\t",true);var ix={}
	for k in ["uID","szName","strTypeDesc","strDesc","uIDAction","uPrice","uEmoneyPrice","uGodBillPrice","uAmountLimit","ucPackNumLimit","ucUseRule","ucChangeMap","unMonopoly","usRequiredLevel","ucRequiredProfession","ucRequiredSex"]:
		if cols.count(k)!=1:return fail("source","缺唯一物品列 "+k)
		ix[k]=cols.find(k)
	if ix.uID!=0:return fail("source","原物品ID首列变化。")
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.get_slice("\t",0) not in [H.PACK,H.HEART]:continue
		var a=line.split("\t",true);if a.size()<=ix.uID:continue
		var id=a[ix.uID];if id not in [H.PACK,H.HEART]:continue
		if a.size()!=cols.size() or vouchers.has(id):return fail("source","原物品重行："+id)
		var r={};for k in ix:r[k]=a[ix[k]]
		var pack=id==H.PACK
		if r.szName!=("五行蛋宠之心礼包" if pack else "蛋宠之心") or r.strTypeDesc!=("礼包" if pack else "任务物品") or not r.strDesc.contains("内装5个蛋宠之心" if pack else "右键使用进行兑换") or (pack and not r.strDesc.contains("点击右键使用")) or r.uIDAction!=("9200000" if pack else "0") or r.uAmountLimit!="1" or r.ucPackNumLimit!=("0" if pack else "99") or r.unMonopoly!="87":return fail("source","蛋宠之心原物品行动/数量不同。")
		for k in ["uPrice","uEmoneyPrice","uGodBillPrice","ucUseRule","ucChangeMap","usRequiredLevel","ucRequiredProfession","ucRequiredSex"]:
			if r[k]!="0":return fail("source","蛋宠之心存在未核限制："+k)
		vouchers[id]=r
	f.close()
	if vouchers.size()!=2 or FileAccess.get_sha256(item_path)!=old or not src._remember("ini/sdb_tsv/ItemType.tsv",old):return fail("source","原心包/蛋心表发生变化。")
	src.data={"source":"six school heart contracts"};return src.is_current()
func prepare(r:String,e:String,s:int)->bool:
	root=r;extra=e;active=s;policy=config();rows={};prices={};vouchers={};checks={};pixels={};gaps={};source_ok=false
	if not BRANCH.has(s) or policy.is_empty() or not policy.enabled:return fail("source","该功能未启用或本机参数/门派无效。")
	if not read_rows():return false
	reader=Reader.new();reader.open(root,extra);native=Native.new();flags=Labels.new();flags.scan(root)
	if not native.read_tables(root) or not flags.fresh():return fail("source","原图域索引或旗标不可读。")
	for q in BRANCH.values():
		if native.maps.get(q[0])!=q[1] or flags.maps.get(q[0])!=q[1] or native.by_file.get(q[1],[])!=[q[0]]:return fail("source",q[0]+" 不再是唯一原门派实体图。")
	var city_alias=native.by_file.get("centercity03",[]).duplicate();city_alias.sort()
	if native.maps.get("1000")!="centercity03" or flags.maps.get("1000")!="centercity03" or city_alias!=["1000","9000"]:return fail("source","原仙隐1000/9000共图身份变更。")
	source_ok=src.is_current();if not source_ok:return fail("source","原表读取中变化。")
	var a=target(s,true);var b=target(s,false)
	terrain(a.map,BRANCH[s][2],[a.cell,b.cell]);terrain(CITY.map,476,[CITY.cell])
	return true
func terrain(d:String,dim:int,points:Array)->bool:
	var primary=Reader.new();primary.open(root);var id=physical(d);var rel="map/map/"+id+".dmap"
	var path=primary.locate(rel)
	if path=="" or id not in primary.ids() or reader.locate(rel)!=path:return fail(d,"主根缺真实原图 "+id+".dmap；目标树不是地面。")
	var t=Terrain.new();t.begin(reader,id)
	while t.phase=="checking":t.step(256,100000)
	if t.phase!="ready" or not t.unchanged() or t.raw.cols!=dim or t.raw.rows!=dim:return fail(d,"原地图/完整地表尚未通过。");
	var proof={};var cache={};var nav=Travel.new()
	for cell in points:
		var g=Vector2i(cell[0],cell[1])
		if not Native.valid_landing(t.raw,g) or not nav._leg_visible(t.raw,reader,Travel.path(t.raw,t.start,g),cache,proof) or not nav._leg_visible(t.raw,reader,Travel.path(t.raw,g,t.start),cache,proof):return fail(d,"真实NPC脚格或正反可见路径不通："+str(g))
	checks[d]={"terrain":t,"dmap":FileAccess.get_sha256(path)};pixels[d]=proof;return true
func fresh(domain:String="")->bool:
	if not source_ok or policy!=config() or not src.is_current() or not flags.fresh():return false
	var n=Native.new();if not n.read_tables(root) or n.tables!=native.tables:return false
	if domain=="":return true
	if not checks.has(domain):return false
	var rec=checks[domain];var fresh_reader=Reader.new();fresh_reader.open(root,extra)
	var rel="map/map/"+physical(domain)+".dmap";var path=fresh_reader.locate(rel)
	if path=="" or FileAccess.get_sha256(path)!=rec.dmap or not rec.terrain.unchanged():return false
	for file in pixels[domain]:
		var relative=""
		for base in [fresh_reader.root,fresh_reader.extra]:
			if base!="" and str(file).begins_with(base+"/"):relative=str(file).trim_prefix(base+"/");break
		if relative=="" or fresh_reader.locate(relative)!=file or FileAccess.get_sha256(file)!=pixels[domain][file]:return false
	return true
func stamp()->String:
	if not source_ok or not BRANCH.has(active):return ""
	var d=BRANCH[active][0];if not checks.has(d):return ""
	var q=rows[H.FIRST[active]];var q2=rows[H.SECOND[active]]
	return JSON.stringify([d,physical(d),checks[d].dmap,q,q2],"",true).sha256_text()
func review()->Dictionary:return {"source_ok":source_ok,"quest_ids":rows.keys(),"second_locked":"3780 原前置3880，非3860","active_school":active,"checked_domains":checks.keys(),"gaps":gaps,"prices_are_minima":prices,"exchange_evidence_type":41,"exchange_goal_count":10,"ring_rewards_connected":false}
