extends RefCounted
## Complete 3551 receipt, then 3552 and 3553. A local link is permitted
## only with actual fully decoded original physical maps and onsite contacts.
const Q=preload("res://quests/glowcat/quest.gd")
const SQ=preload("res://game/source_quest.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const XP=preload("res://game/experience_progression.gd")
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Travel=preload("res://game/local_travel.gd")
const Native=preload("res://world/native_gate.gd")
const Maps=preload("res://world/map_labels.gd")
const KEY="native_glowcat_followup"
const SCHEMA="kx.glowcat-followup/1"
const CFG="res://rules/glowcat_followup.json"
const LOCAL="user://glowcat_followup.local.json"
const D="2080"
const C="10089"
const DESERT="newdesert"
const CLOTH="2011202"
const IDS=["3551","3552","3553"]
const RADIUS=[1,12]
var q
var rules={}
var proof={}
var maps={}
var gate
var reader
var records={}
var item_icon:Texture2D
var fingerprint=""
var extra=""
var readiness:="idle"
var why=""
var pending=[]
var _contact={}
var level_step=100
func bad(m:String)->bool:readiness="failed";why=m;return false
func err(m:String)->Dictionary:return {"ok":false,"message":m}
func settings()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!=SCHEMA or b.size()!=4:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var d=JSON.parse_string(f.get_as_text())
		if not d is Dictionary:return {}
		for k in d:
			if k not in ["enabled","hero_xp_divisor","local_link_radius"]:return {}
		b.merge(d,true)
	if not b.get("enabled") is bool or not Role._exact_int(b.get("hero_xp_divisor"),1,100000) or not Role._exact_int(b.get("local_link_radius"),RADIUS[0],RADIUS[1]):return {}
	b.hero_xp_divisor=int(b.hero_xp_divisor);b.local_link_radius=int(b.local_link_radius)
	return b
func start(original,extra_root:String,xp_step:int)->bool:
	q=original;extra=extra_root;level_step=xp_step;proof.clear();records.clear();maps.clear();pending.clear();_contact.clear();fingerprint="";why="";readiness="idle";rules=settings();item_icon=null
	if q==null or not q.current() or rules.is_empty() or not rules.enabled:return bad("原前序、本机续段参数或原资料不可核实。")
	var src=q.src;var row=q.facts.row
	var second=src._section("ini/Questinfo.dat","quest_id:3552",8*1024*1024)
	var third=src._section("ini/Questinfo.dat","quest_id:3553",8*1024*1024)
	for r in [row,second,third]:
		for k in SQ.FIELDS:
			if str(r.get(k,"")).is_empty():return bad("原后续任务字段缺失。")
		if r.get("type")!="31" or r.get("canaccept")!="0" or r.get("auto")!="2" or r.get("rank")!="1" or r.get("first")!="1" or r.get("sex")!="0" or r.get("map")!="0" or r.intentamount!="1" or r.lv_min!="87" or r.lv_max!="300":return bad("原后续任务类型或附加条件发生变化。")
	var sq=SQ.new()
	var h=sq._endpoint(second.finishnpcid)
	if h!={"name":"花花","id":"4175","map":C,"cell":[41,28]} or second.prequest!="3551" or second.beginnpcid!=row.finishnpcid or second.intention0!="将金缕玉衣带给[npc 花花 4175 10089 41 28][chk_item 1 2011202 1]" or not second.intentiondesp.contains("从金镶玉那里拿到金缕玉衣"):return bad("原金缕玉衣取得和交付条件不同。")
	if third.prequest!="3552" or third.beginnpcid!=second.finishnpcid or third.finishnpcid!=row.beginnpcid or third.intention0!="与[npc 落难强盗 4176 10089 52 46]对话[chk_quest 4979 0 1 1]" or not src.unique_in_other("3553"):return bad("原后续口信目标或前置不同。")
	var flag=src._section("ini/MapFlagNPC.ini","4175",8*1024*1024)
	if flag.get("mapid")!=C or flag.get("tips")!="花花" or str(flag.get("pos","")).replace(" ","")!="41,28":return bad("原花花路标坐标不同。")
	# Preserve the preceding Source instance's original contract while using its
	# strict item reader with the next actual item's ID.
	var saved=src.contract.duplicate(true);src.contract.item=CLOTH;var n=src._item();src.contract=saved
	if n!="金缕玉衣":return bad("原衣物品号或名称不唯一。")
	var f=FileAccess.open(src._files.locate("ini/sdb_tsv/ItemType.tsv"),FileAccess.READ)
	if not f:return bad("原任务物品表不可读。")
	var hdr=f.get_line().trim_prefix("\uFEFF").split("\t");var i=hdr.find("uID");var ct=hdr.find("strTypeDesc")
	if i<0 or ct<0 or hdr.count("strTypeDesc")!=1:return bad("原衣类别不能核验。")
	var found=false
	while f.get_position()<f.get_length():
		var l=f.get_line();if i==0 and not l.begins_with(CLOTH+"\t"):continue
		var a=l.split("\t")
		if a.size()<=maxi(i,ct) or a[i]!=CLOTH:continue
		if found or a[ct].strip_edges()!="任务物品":return bad("原金缕玉衣非唯一任务物品。")
		found=true
	f.close()
	if not found:return bad("原衣类别缺失。")
	var icon=src._section("ani/ItemMinIcon.Ani","Item"+CLOTH,8*1024*1024)
	var ir=str(icon.get("frame0","")).to_lower()
	if ir=="data/itemminicon/131150.dds":
		var path=src._files.locate(ir)
		if path!="":item_icon=src._files.texture(path)
	for r in [row,second,third]:
		var pre=src._prize(r.prize)
		if pre.is_empty():return bad("原续段经验数值字段不兼容。")
		records[IDS[records.size()]]={"name":r.name,"orig_xp":pre[0],"orig_yuan":pre[1],"prize":floori(float(pre[0])/rules.hero_xp_divisor),"from":sq._endpoint(r.beginnpcid),"to":sq._endpoint(r.finishnpcid),"objective":r.intention0}
	fingerprint=JSON.stringify([q.stamp,second,third,CLOTH]).sha256_text()
	reader=Reader.new();reader.open(q.root_path,extra)
	if src._files.locate("map/map/newdesert.dmap")=="" or not reader.ids().has(DESERT):return bad("缺原2080沙漠newdesert.DMap；持瓶保留，未交付。")
	gate=Native.new()
	if not gate.read_tables(q.root_path) or gate.maps.get(C)!=Q.PHYSICAL or gate.maps.get(D)!=DESERT or gate.by_file.get(Q.PHYSICAL,[])!=[C] or D not in gate.by_file.get(DESERT,[]):return bad("原地图域不唯一或与现有原任务映射不同。")
	# Original records suggest domain adjacency, but reciprocal route indices
	# do not agree. This is a consciously named local link, not a native door.
	var s=gate.proof.routes.get("10089-0",{});var d=gate.proof.routes.get("2080-5",{})
	if s!={"cellx":"34","celly":"11","routeamount":"1","mapid0":"2080","routeindex0":"0"} or d!={"cellx":"184","celly":"126","routeamount":"1","mapid0":"10089","routeindex0":"5"}:return bad("原双向域线索发生变化，不擅自另找转场。")
	var idx=Maps.new();idx.scan(q.root_path);if not idx.fresh():return bad("原路标索引不可核对。")
	for pair in [[C,Q.PHYSICAL,Vector2i(34,11),[Vector2i(41,28),Q.CELL,Q.TARGET]],[D,DESERT,Vector2i(184,126),[Vector2i(75,66)]]]:
		var t=Terrain.new();t.begin(reader,pair[1])
		if t.phase=="failed":return bad(t.why)
		var avoid=[]
		for r in idx.flags.get(pair[0],[]):avoid.append(r.cell)
		for r in t.raw.get("props",[]):avoid.append(r.get("at",Vector2i(-1,-1)))
		for k in gate.proof.route_cells:
			if k.get_slice(":",0)==pair[0]:
				var xy=k.get_slice(":",1).split(",");avoid.append(Vector2i(int(xy[0]),int(xy[1])))
		for k in gate.proof.steps:
			if k.get_slice(":",0)==pair[0]:
				var xy=k.get_slice(":",1).split(",");avoid.append(Vector2i(int(xy[0]),int(xy[1])))
		maps[pair[0]]={"id":pair[1],"terrain":t,"anchor":pair[2],"npcs":pair[3],"avoid":avoid}
		pending.append(pair[0])
	readiness="checking";why="正在实际解码原洞窟和原沙漠图块。";return true
func step(budget:int=9)->void:
	if readiness!="checking":return
	if pending.is_empty():readiness="ready";why="两原图完整地表、NPC路线与本机站位已核，非原服务器门。";return
	var domain=pending[0];var m=maps[domain];var t=m.terrain
	t.step(budget,5000)
	if t.phase=="checking":return
	if t.phase!="ready" or not t.unchanged():bad(t.why);return
	if not station(domain,m):bad("原图 "+m.id+" 缺可见且连通原NPC的安全本机路线站。");return
	pending.pop_front()
func station(domain:String,m:Dictionary)->bool:
	var raw:Dictionary=m.terrain.raw;var nav=Travel.new();var cache={}
	# The local waiting place must not sit on an actual original portal or NPC,
	# even though we use nearby recorded directional anchors to choose it.
	for radius in range(1,int(rules.local_link_radius)+1):
		for dy in range(-radius,radius+1):
			for dx in range(-radius,radius+1):
				if maxi(absi(dx),absi(dy))!=radius:continue
				var pt:Vector2i=m.anchor+Vector2i(dx,dy)
				if not Native.valid_landing(raw,pt) or m.avoid.any(func(a):return Travel.nearby(pt,a,1)):continue
				var stamps={};var safe=true
				for n in m.npcs:
					var path=Travel.path(raw,pt,n)
					if path.is_empty() or not nav._leg_visible(raw,reader,path,cache,stamps):safe=false;break
				if not safe:continue
				var path=Travel.path(raw,pt,m.terrain.start)
				if path.is_empty() or not nav._leg_visible(raw,reader,path,cache,stamps):continue
				var file=reader.locate("map/map/"+m.id+".dmap");var sha=FileAccess.get_sha256(file) if file!="" else ""
				if sha=="":return false
				proof[domain]={"station":pt,"digest":sha,"pixels":stamps}
				return true
	return false
func fresh()->bool:
	if readiness!="ready" or q==null or not q.current() or settings()!=rules or proof.size()!=2:return false
	var n=Native.new()
	if not n.read_tables(q.root_path) or n.tables!=gate.tables:return false
	for domain in maps:
		var m=maps[domain];var p=proof[domain]
		if not m.terrain.unchanged() or FileAccess.get_sha256(reader.locate("map/map/"+m.id+".dmap"))!=p.digest:return false
		for file in p.pixels:
			if FileAccess.get_sha256(file)!=p.pixels[file]:return false
	return true
func ledger(p:Dictionary)->Dictionary:
	var old=q.state(p)
	if old.is_empty():return {}
	if not p.has(KEY):
		return {"phase":0,"bag":{Q.ITEM:1},"receipts":[]} if int(old.phase)==2 else {}
	var t=p[KEY]
	if old.phase!=3 or not t is Dictionary or t.size()!=6 or t.get("schema")!=SCHEMA or t.get("stamp")!=fingerprint or not Yuan.owner_matches(t.get("owner"),Yuan.owner(p)) or not Role._exact_int(t.get("phase"),1,5) or not t.get("bag") is Dictionary or not t.get("receipts") is Array:return {}
	var phase=int(t.phase);var count=floori((phase+1)*.5)
	if t.receipts.size()!=count:return {}
	for i in count:
		if not t.receipts[i] is Dictionary or t.receipts[i].get("id")!=IDS[i] or not Role._exact_int(t.receipts[i].get("xp"),0,1000000000):return {}
	if phase==2:
		if t.bag.size()!=1 or t.bag.get(CLOTH)!=1:return {}
	elif not t.bag.is_empty():return {}
	return t
func status(p:Dictionary)->Dictionary:
	if q==null or not q.predecessor(p) or Role.opening_mode(p)!="adventure" or not q.status(p).get("ok",false):return err("原真实前序或正式角色不符。")
	var l=ledger(p)
	if l.is_empty():return err("原任务瓶、领取收据或材料签名异常。")
	var phase=int(l.phase)
	var out={"ok":true,"phase":phase,"done":phase==5,"bag":l.bag.duplicate(),"receipts":l.receipts.duplicate(true),"blocked":"","destination":{}}
	if phase<5:
		# Phase 0 deliver bottle to Jin; 1 accept garment at same NPC;
		# 2 deliver garment to Hua; 3 accept oral message; 4 report to robber.
		if not records.is_empty():
			out.destination=[records["3551"].to,records["3552"].from,records["3552"].to,records["3553"].from,records["3553"].to][phase]
		if readiness!="ready":out.blocked=why
		elif not Role._exact_int(p.get("level"),q.rules.local_min_level,300):out.blocked="未达本机等级条件。"
	return out
func _domain(w:Dictionary)->String:
	if w.get("map","")==Q.PHYSICAL and w.get("known_travel_domain","") in ["",C]:return C
	if w.get("map","")==DESERT and w.get("known_travel_domain","")==D:return D
	return ""
func _world(w:Dictionary)->bool:return w.get("external",false) and not w.get("tour",false) and not w.get("engaged",false) and w.get("source","")==q.root_path and w.get("steps_left",-1)==0 and _domain(w)!=""
func _here(w:Dictionary,n:Dictionary)->bool:
	if not _world(w) or _domain(w)!=n.map or w.get("poi_domain","")!=n.map or w.get("poi_npc_id","")!=n.id or w.get("poi_cell",[])!=n.cell:return false
	var c=w.get("cell",[])
	return c is Array and c.size()==2 and maxi(absi(int(c[0])-int(n.cell[0])),absi(int(c[1])-int(n.cell[1])))<=1
func route(w,p:Dictionary)->bool:
	_contact.clear();var s=status(p)
	if not s.ok or s.done or s.blocked!="" or not _world(w.state()) or not fresh():return false
	var from=_domain(w.state());var n=s.destination
	if from==n.map:return w.navigate_source_quest(n.map,n.id,Vector2i(n.cell[0],n.cell[1]))
	var pt:Vector2i=proof[from].station
	if not w.is_reachable_cell(pt) or not w.move_to_cell(pt):return false
	w._apply_poi(from,pt,"◇ 本机剧情行旅（非原门）","")
	return true
func at_station(w,p:Dictionary)->bool:
	var s=status(p);var state:Dictionary=w.state()
	if not s.ok or s.done or s.blocked!="" or not _world(state) or proof.is_empty():return false
	var from=_domain(state);var pt:Vector2i=proof[from].station
	return from!=s.destination.map and state.cell==[pt.x,pt.y] and state.poi_cell==[pt.x,pt.y] and state.poi_npc_id=="" and state.poi_domain==from
func transfer(w,p:Dictionary)->bool:
	var cargo=preload("res://game/cargo_movement.gd").reason(p)
	if cargo!="":w.notice.emit(cargo);return false
	if not at_station(w,p) or not fresh() or not w._travel_persist.is_valid():return false
	var from=_domain(w.state());var destination=status(p).destination.map;var m=maps[destination];var pt:Vector2i=proof[destination].station
	if w._loaded_dmap!=proof[from].digest or not w._available.has(m.id) or not w._travel_allowed(m.id):return false
	var record={"map":m.id,"cell":[pt.x,pt.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":destination}
	return w._install_map(m.id,pt,destination,m.terrain.raw,w._travel_persist.bind(record),reader,proof[destination].digest,false)
func contact(w,p:Dictionary,logical:String,npc:String,cell:Vector2i)->bool:
	_contact.clear();var s=status(p)
	if not s.ok or s.done or s.blocked!="" or not fresh() or not w.can_talk_source_quest() or not _here(w.state(),s.destination):return false
	var n=s.destination
	if logical!=n.map or npc!=n.id or [cell.x,cell.y]!=n.cell:return false
	_contact={"phase":s.phase,"world":w.get_instance_id()};return true
func commit(w,p:Dictionary,writer:Callable)->Dictionary:
	var s=status(p)
	if not s.ok or s.done or s.blocked!="" or _contact.get("phase",-1)!=s.phase or _contact.get("world",0)!=w.get_instance_id() or not _here(w.state(),s.destination) or not w.can_talk_source_quest() or not fresh() or not writer.is_valid():return err("须亲自到对应原NPC、当面F并确认。")
	var c=p.duplicate(true);var phase=s.phase+1;var receipts=s.receipts.duplicate(true);var bag={};var paid=0
	if phase==2:bag[CLOTH]=1
	if phase in [1,3,5]:
		var id=IDS[floori((phase-1)*.5)];var amount=int(records[id].prize)
		var r=XP.apply_hero(c,amount,level_step,250)
		if not r.ok:return r
		paid=r.accepted;receipts.append({"id":id,"xp":paid})
	if phase==1:c[Q.KEY].phase=3;c[Q.KEY].bag={}
	c[KEY]={"schema":SCHEMA,"stamp":fingerprint,"owner":Yuan.owner(p),"phase":phase,"bag":bag,"receipts":receipts}
	var result=writer.call(c)
	if not result is Dictionary or result.get("ok")!=true:return err("写档失败；任务物、原经验和收据保留。")
	p[KEY]=c[KEY].duplicate(true);p[Q.KEY]=c[Q.KEY].duplicate(true);p.level=c.level;p.xp=c.xp;_contact.clear()
	return {"ok":true,"phase":phase,"xp":paid,"message":("人物经验 +%d，原元婴奖励不发。"%paid if phase in [1,3,5] else ("从原金镶玉取得金缕玉衣×1。" if phase==2 else "已从花花接到原口信。"))}
