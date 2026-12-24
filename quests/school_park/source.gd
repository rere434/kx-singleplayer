extends RefCounted
## Exact six original back-mountain domains (region names, GameMap files,
## original flag NPCs); distinguish school, park and same-picture holy grounds.
const R=preload("res://game/school_park_rules.gd")
const Row=preload("res://quests/hunt3557/source.gd")
const Batch=preload("res://quests/school_hearts/source.gd")
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Native=preload("res://world/native_gate.gd")
const Labels=preload("res://world/map_labels.gd")
const Travel=preload("res://game/local_travel.gd")
const Decode=preload("res://game/harvest_profession.gd")
const CITY={"map":"1000","id":"928","name":"幻化道真人李乙","cell":[286,224],"flag":"可进行幻兽幻化"}
# School map, three original quests, mentor, guardian original task points
# (may disagree!), actual original flag, original type14 navigation marker,
# park return flag and exact alias sets. Do not put near-cell guesses in a
# source table. The actual former official guide uses OLD coordinate system.
const SCHOOL={
1:{"map":"3000","file":"religion003","dim":140,"quests":["3791","3831","3796"],"mentor":["4376","绝尘",[65,89],"门派传令使绝尘"],"guard":["4370",[106,52],[106,52],[106,52],[109,52]],"exit":["4387","护宠师林斌",[58,91]],"region5":"228","region24":"339","aliases":["10142","10254","10372"]},
2:{"map":"3010","file":"religion004","dim":136,"quests":["3792","3832","3797"],"mentor":["4377","灵生",[80,43],"门派传令使灵生"],"guard":["4371",[27,47],[29,46],[26,45],[32,46]],"exit":["4397","护宠师倩倩",[26,43]],"region5":"226","region24":"337","aliases":["10082","10140","10255"]},
3:{"map":"3020","file":"religion005","dim":144,"quests":["3793","3833","3798"],"mentor":["4378","龙影",[82,113],"门派传令使龙影"],"guard":["4372",[37,76],[37,76],[40,76],[40,76]],"exit":["4407","护宠师朴爷",[85,86]],"region5":"227","region24":"338","aliases":["10081","10141","10256","11223"]},
4:{"map":"3030","file":"religion001","dim":140,"quests":["3794","3834","3799"],"mentor":["4379","释昌",[67,93],"门派传令使释昌"],"guard":["4373",[85,51],[85,51],[85,51],[88,51]],"exit":["4417","护宠师法江",[32,44]],"region5":"230","region24":"341","aliases":["10144","10257"]},
5:{"map":"3040","file":"mooncity","dim":164,"quests":["3795","3835","3800"],"mentor":["4380","穿杨",[88,87],"门派传令使穿杨"],"guard":["4374",[46,90],[46,90],[46,90],[49,90]],"exit":["4427","护宠师兔妈",[39,12]],"region5":"229","region24":"340","aliases":["10143","10258"]},
6:{"map":"3050","file":"russian","dim":216,"quests":["5536","5537","5538"],"mentor":["11081","殷狂",[89,32],"掌门人"],"guard":["11086",[101,103],[101,103],[101,103],[101,102]],"exit":["11597","传送使·碧渺",[35,48]],"region5":"","region24":"3025","aliases":["10517","10528"]}}
var root=""
var extra=""
var active=0
var src
var reader
var flags
var native
var policy={}
var facts={}
var nav={}
var species={}
var terrain={}
var paths={}
var gaps={}
var media={}
var source_ok=false
static func point(s:int,kind:String)->Dictionary:
	if kind=="city":return CITY.duplicate(true)
	if not SCHOOL.has(s):return {}
	var q=SCHOOL[s];var g=q.guard
	if kind=="mentor":return {"map":q.map,"id":q.mentor[0],"name":q.mentor[1],"cell":q.mentor[2].duplicate(),"flag":q.mentor[3]}
	if kind in ["intro_guard","capture_guard","guardian"]:
		return {"map":q.map,"id":g[0],"name":"后山守护使","cell":g[1 if kind=="intro_guard" else (2 if kind=="capture_guard" else 3)].duplicate(),"flag":"后山守护使"}
	if kind=="exit":return {"map":R.PARK[s][1],"id":q.exit[0],"name":q.exit[1],"cell":q.exit[2].duplicate(),"flag":q.exit[1]}
	return {}
static func target_file(s:int,domain:String)->String:
	if domain==CITY.map:return "centercity03"
	if not SCHOOL.has(s):return ""
	if domain==SCHOOL[s].map:return SCHOOL[s].file
	return R.PARK[s][2] if domain==R.PARK[s][1] else ""
static func exact_guard(s:int)->bool:
	var g=SCHOOL[s].guard;return g[1]==g[3] and g[2]==g[3]
static func fmt(n:Dictionary)->String:return "[%s %s %s %d %d]"%[n.name,n.id,n.map,n.cell[0],n.cell[1]]
static func npc_goal(n:Dictionary)->String:return "[npc %s %s %s %d %d]"%[n.name,n.id,n.map,n.cell[0],n.cell[1]]
static func coordinate(v)->Array:
	if not v is String:return []
	var a=v.split(",",true);if a.size()!=2 or not a[0].is_valid_int() or not a[1].is_valid_int():return []
	return [int(a[0]),int(a[1])]
func failure(k:String,s:String)->bool:gaps[k]=s;return false
func read_tables()->bool:
	src=Row.new();src.contract={"legacy":false};src.root=root;src._files.open(root);src._codec.root_path=root;src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if src._raw("version.dat",128).get_string_from_ascii().strip_edges()!="5670":return failure("source","仅核5670后山原表。")
	var qids=[];var npcs=[CITY.id]
	for s in SCHOOL:
		for q in SCHOOL[s].quests:qids.append("quest_id:"+q)
		for k in ["mentor","guardian","exit"]:npcs.append(point(s,k).id)
	var batch=Batch.new();batch.src=src
	var m=batch.sections("ini/Questinfo.dat",qids);var o=batch.sections("ini/QuestInfo2.dat",qids);var marks=batch.sections("ini/MapFlagNPC.ini",npcs);var nick=batch.sections("ini/NpcID.dat",["11081","928"])
	if not m.ok or not o.ok or not marks.ok or not nick.ok or not o.rows.is_empty() or m.rows.size()!=18:return failure("source","后山原任务、旗标或重行未核。")
	if nick.rows.get("11081",{}).get("nickname")!="殷狂" or nick.rows.get("928",{}).get("nickname")!="李乙":return failure("source","原掌门／李乙别名不同。")
	for s in SCHOOL:
		var q=SCHOOL[s];var a=point(s,"mentor");var b=point(s,"intro_guard");var c=point(s,"capture_guard");var d=point(s,"guardian");var out=point(s,"exit")
		for i in 3:
			var id=q.quests[i];var v=m.rows["quest_id:"+id]
			var want=["type","name","canaccept","lv_min","lv_max","rank","auto","first","map","profession","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"]
			if i>0:want.append("prequest")
			if v.size()!=want.size():return failure("source",id+" 未核原字段。")
			for k in want:
				if not v.has(k) or str(v[k]).is_empty():return failure("source",id+" 原字段缺："+k)
			if v.type!="20" or v.name!=["后山抓宠","幻兽捕手","幻化之道【壹】"][i] or v.canaccept!="1" or v.lv_min!="30" or v.lv_max!="70" or v.rank!="1" or v.auto!=("8" if i==0 and s in [1,6] else "2") or v.first!="1" or v.map!="0" or v.sex!="0" or v.profession!="[%d]"%(s*10+1) or v.intentamount!="1":return failure("source",id+" 原资格、类型或阶段不同。")
			if i>0 and v.prequest!=q.quests[i-1]:return failure("source",id+" 原前序不同。")
			var begin=a if i==0 else c;var finish=b if i==0 else (c if i==1 else CITY)
			if v.beginnpcid!=fmt(begin) or v.finishnpcid!=fmt(finish):return failure("source",id+" 原NPC点已变。")
			var goal=finish.duplicate(true);if i==2 and s in [1,3,6]:goal.name="李乙"
			if v.intention0!="与"+npc_goal(goal)+"对话[chk_quest %s 0 7 1]"%id or v.prize!=("经验:3600" if i<2 else "经验:1500 金币:3000"):return failure("source",id+" 原目标或精确奖项已变。")
			if i==1 and (not v.intentiondesp.contains("一只用于幻化后备的原生宠") or not v.content.contains("捕捉10只原生宠") or not v.content.contains("捕捉15只原生宠") or not v.content.contains("每天只有一次进入后山的机会")):return failure("source",id+" 原后山捕捉规则已变。")
			facts[id]=v
		for n in [a,d,out,CITY]:
			var v=marks.rows.get(n.id,{})
			if v.get("mapid")!=n.map or coordinate(v.get("pos"))!=n.cell or v.get("tips")!=n.flag:return failure("source",n.name+" 原旗标不同。")
		if not exact_guard(s):gaps["tutorial_%d"%s]="原教诲任务守护坐标与5670原旗不同；不代领原奖。可明确本机访问实际旗标，原域另证。"
	var bytes_=src._raw("ini/MapDestination.ini",8*1024*1024);if bytes_.is_empty():return failure("source","缺原守护使导航。")
	var text=src._codec._decode(bytes_,Decode.utf8_all(bytes_)).replace("\r","")
	for portion in text.split("[后山守护使]",false):
		var sec=portion.split("[",true,1)[0];var a={}
		for line in sec.split("\n",false):
			var eq=line.find("=");if eq>0:a[line.left(eq)]=line.substr(eq+1).strip_edges()
		for s in SCHOOL:
			var q=SCHOOL[s]
			if a.get("mapid")!=q.map or a.get("mark")!="去抓"+R.PARK[s][0]+"原生宠":continue
			if nav.has(s) or a.get("type")!="14" or a.get("npcid")!="0" or coordinate(a.get("pos"))!=q.guard[4]:return failure("source","原后山导航类型/标记重行。")
			nav[s]=a
	if nav.size()!=6:return failure("source","原六门守护导航缺项。")
	var reg=src._raw("ini/region.ini",8*1024*1024)
	if reg.is_empty():return failure("source","缺原抓宠区域实名。")
	var lines=src._codec._decode(reg,Decode.utf8_all(reg)).split("\n",false)
	for s in SCHOOL:
		var q=SCHOOL[s];var p=R.PARK[s];var seen5=0;var seen24=0
		for l in lines:
			var a=l.strip_edges().replace("\t"," ").split(" ",false)
			if a.is_empty() or a[0]!=p[1]:continue
			if a.size()!=18 or a[7]!="抓宠-"+p[0]:return failure("source",p[1]+" 同实体非抓宠逻辑域或未知区域记录。")
			if Array(a)==[p[1],q.region24,"24","0","0","3000","3000","抓宠-"+p[0],"NULL","0","0","3","0","0","0","0","0","none"]:seen24+=1
			elif q.region5!="" and Array(a)==[p[1],q.region5,"5","0","0","0","0","抓宠-"+p[0],"NULL","0","0","0","0","0","0","0","0","none"]:seen5+=1
			else:return failure("source",p[1]+" 原抓宠区域明细与旧核对不同。")
		if seen24!=1 or seen5!=(0 if s==6 else 1):return failure("source","原后山 type24(及同实名type5)记录不唯一。")
	var mons=src._raw("ini/monstertype.ini",4*1024*1024);var types=src._raw("ini/EudemonType.ini",4*1024*1024)
	if mons.is_empty() or types.is_empty():return failure("source","原怪物/物种表不可读。")
	var ml=src._codec._decode(mons,Decode.utf8_all(mons)).split("\n",false);var tl=src._codec._decode(types,Decode.utf8_all(types)).split("\n",false)
	for s in SCHOOL:
		var q=R.PARK[s];var matched=[];var native_row=[]
		if str(R.Role.TYPE_BY_SCHOOL[s])!=q[4] or R.Role.NATIVE.get(q[4])!=q[6]:return failure("source","与实际建角原生物种不符。")
		for l in ml:
			var a=l.strip_edges().replace("\t"," ").split(" ",false)
			if a.size()<3 or (a[2]!=q[4] and a[0] not in [q[7],q[8]]):continue
			if Array(a)!=[a[0],q[5],q[4],"0","100","10","30"] or a[0] not in [q[7],q[8]] or a[0] in matched:return failure("source",q[5]+" 原双怪物外键字段改变。")
			matched.append(a[0])
		for l in tl:
			var a=l.trim_suffix("\r").split("\t",true)
			if a.is_empty() or a[0]!=q[4]:continue
			if not native_row.is_empty() or a.size()<81 or a[1]!=q[5] or a[79]!=q[6] or a[80]!=q[6]:return failure("source",q[5]+" 原物种/双外观不核。")
			native_row=Array(a)
		if native_row.is_empty() or matched.size()!=2:return failure("source","原生物种或原怪物外键缺。")
		species[s]={"type":q[4],"name":q[5],"look":q[6],"monster_ids":matched,"local_monster":q[7],"variant":"local_native_ordinary","basis":"two indistinguishable raw MonsterType links; locally select first explicit id; not original red/blue/egg probabilities","source_stamp":JSON.stringify([native_row,matched],"",true).sha256_text()}
	src.data={"source":"six exact native park identities and tutorial"};return src.is_current()
func prepare(path:String,supplement:String,s:int)->bool:
	root=path;extra=supplement;active=s;facts={};species={};nav={};terrain={};paths={};gaps={};media={};source_ok=false;policy=R.config()
	if not SCHOOL.has(s) or policy.is_empty():return failure("source","正式门派或本机后山参数不核。")
	if not read_tables():return false
	reader=Reader.new();reader.open(root,extra);flags=Labels.new();flags.scan(root);native=Native.new()
	if not flags.fresh() or not native.read_tables(root):return failure("source","原地图/旗标索引不可核。")
	for k in SCHOOL:
		var q=SCHOOL[k];var p=R.PARK[k];var aliases=native.by_file.get(p[2],[]).duplicate();aliases.sort();var expected=q.aliases.duplicate();expected.sort()
		if native.maps.get(q.map)!=q.file or native.by_file.get(q.file,[])!=[q.map] or native.maps.get(p[1])!=p[2] or flags.maps.get(p[1])!=p[2] or aliases!=expected:return failure("source",p[0]+" 原门派/抓宠独立域或同实体别名变化。")
	var ca=native.by_file.get("centercity03",[]).duplicate();ca.sort()
	if ca!=["1000","9000"] or native.maps.get("1000")!="centercity03":return failure("source","真实仙隐1000/9000共图身份改变。")
	source_ok=src.is_current();if not source_ok:return failure("source","原表读取期间改变。")
	var q=SCHOOL[s];var p=R.PARK[s];var a=point(s,"mentor");var g=point(s,"guardian");var out=point(s,"exit")
	check_terrain(q.map,q.dim,[a.cell,g.cell]);check_terrain(p[1],p[3],[out.cell]);check_terrain(CITY.map,476,[CITY.cell]);check_media(s)
	return true
func check_terrain(d:String,dim:int,targets:Array)->bool:
	var primary=Reader.new();primary.open(root);var file=target_file(active,d);var rel="map/map/"+file+".dmap";var path=primary.locate(rel)
	if path=="" or file not in primary.ids() or reader.locate(rel)!=path:return failure(d,"主根缺原实体图 "+file+".dmap；目标树不能代替原地表。")
	var t=Terrain.new();t.begin(reader,file)
	while t.phase=="checking":t.step(256,100000)
	if t.phase!="ready" or not t.unchanged() or t.raw.cols!=dim or t.raw.rows!=dim:return failure(d,"原DMap/地表尺寸或切片不齐："+t.why)
	var proof={};var cache={};var path_model=Travel.new()
	for a in targets:
		var c=Vector2i(a[0],a[1])
		if not Native.valid_landing(t.raw,c) or not path_model._leg_visible(t.raw,reader,Travel.path(t.raw,t.start,c),cache,proof) or not path_model._leg_visible(t.raw,reader,Travel.path(t.raw,c,t.start),cache,proof):return failure(d,"原NPC脚格/正反可见路径未通过 "+str(c))
	terrain[d]={"check":t,"sha":FileAccess.get_sha256(path)};paths[d]=proof;return true
func check_media(s:int)->bool:
	var p=R.PARK[s];var stem=p[6]+"000000";var dir="c3/monster/"+p[6]+"/";var missing=[];var expected=[stem+".c3",stem+".dds","100.c3","110.c3","120.c3","401.c3","320.c3","330.c3"]
	for n in expected:
		if reader.locate(dir+n)=="":missing.append(dir+n)
	media={"ready":false,"expected":expected,"missing":missing,"look":p[6],"stem":stem,"note":"同stem原多PHY/原动作需要专门逐部件验证，不按文件存在宣称原体成功。"}
	if not missing.is_empty():return failure("media","缺实际原生宠多部件主体及动作；本机后山捕获未开放。")
	var api="res://units/native_starter_models.gd"
	if not ResourceLoader.exists(api):return failure("media","原多部件原动作解析器尚未就绪；严锁捕获。")
	var m=load(api)
	if m==null:return failure("media","原多部件解析器接口未核。")
	var v=m.verify_native(root,p[6])
	if not v is Dictionary or not v.get("ok",false) or not v.get("source_signatures") is Dictionary or v.source_signatures.is_empty() or not m.source_current(root,v.source_signatures):
		media.missing=v.get("missing",missing) if v is Dictionary else missing
		return failure("media",str(v.get("message","原多部件主体、贴图或动作源未核。")) if v is Dictionary else "原模型检查失败。")
	media.ready=true;media.signatures=v.source_signatures;media.binding=JSON.stringify(v.source_signatures,"",true).sha256_text()
	media["facts"]={"actions":v.get("actions",{}),"bones":v.get("bones"),"vertices":v.get("vertices"),"texture_px":v.get("texture_px"),"optional_missing":v.get("optional_missing",[])}
	media.note="严格由统一原多部件模型解析器验证实际主体与原动作。"
	return true
func media_current()->bool:
	var api="res://units/native_starter_models.gd"
	if not media.get("ready",false) or not ResourceLoader.exists(api):return false
	var m=load(api)
	return m!=null and m.source_current(root,media.signatures) and media.binding==JSON.stringify(media.signatures,"",true).sha256_text()
func current(d:String="")->bool:
	if not source_ok or policy!=R.config() or not src.is_current() or not flags.fresh():return false
	var n=Native.new();if not n.read_tables(root) or n.tables!=native.tables:return false
	if d=="":return true
	if not terrain.has(d):return false
	var z=terrain[d];var r=Reader.new();r.open(root,extra);var path=r.locate("map/map/"+target_file(active,d)+".dmap")
	if path=="" or FileAccess.get_sha256(path)!=z.sha or not z.check.unchanged():return false
	for file in paths[d]:
		var rel=""
		for base in [r.root,r.extra]:
			if base!="" and str(file).begins_with(base+"/"):rel=str(file).trim_prefix(base+"/");break
		if rel=="" or r.locate(rel)!=file or FileAccess.get_sha256(file)!=paths[d][file]:return false
	return true
func visit_stamp()->String:
	var s=active;var q=SCHOOL.get(s,{});var p=R.PARK.get(s,[])
	if not source_ok or q.is_empty() or p.is_empty() or not terrain.has(q.map) or not terrain.has(p[1]):return ""
	return JSON.stringify([s,q.map,p[1],terrain[q.map].sha,terrain[p[1]].sha,species[s].source_stamp,point(s,"guardian"),point(s,"exit")],"",true).sha256_text()
func tutorial_stamp()->String:
	var s=active;var q=SCHOOL.get(s,{})
	if not source_ok or q.is_empty() or not terrain.has(q.map) or not exact_guard(s):return ""
	return JSON.stringify([s,q.map,terrain[q.map].sha,facts[q.quests[0]],facts[q.quests[1]],facts[q.quests[2]]],"",true).sha256_text()
func review()->Dictionary:
	return {"source_ok":source_ok,"tasks":facts.keys(),"park_domains":species.keys().map(func(s):return R.PARK[s][1]),"native_links":species,"active_school":active,"terrain_ready":terrain.keys(),"media":media,"gaps":gaps,"original_tutorial_available":exact_guard(active) if SCHOOL.has(active) else false,"actual_server_entrance_proof":false}
