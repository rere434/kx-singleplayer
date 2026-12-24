extends RefCounted
## Narrow original type6 story source. No execution of raw client scripts,
## unknown chk_quest tokens, generic item grants or unproven route indices.
const Row=preload("res://quests/hunt3557/source.gd")
const Reader=preload("res://world/source_reader.gd")
const Native=preload("res://world/native_gate.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const MapLabels=preload("res://world/map_labels.gd")
const Travel=preload("res://game/local_travel.gd")
const Station=preload("res://quests/local_routes/desert_story_link.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Quality=preload("res://game/quality_source.gd")
const Role=preload("res://game/role_creation.gd")
const Prof=preload("res://game/harvest_profession.gd")
const C="1000"
const B="2000"
const PHYSICAL={C:"centercity03",B:"bailing"}
const DIM={C:Vector2i(476,476),B:Vector2i(242,242)}
const CITY={"name":"引路仙子","id":"1744","map":C,"cell":[373,245]}
const SAGE={"name":"灵隐道人","id":"1999","map":B,"cell":[101,106]}
const SPRING={"name":"灵泉","id":"","map":B,"cell":[117,114]}
const EMPTY="2010950"
const FILLED="2010951"
const GEAR={"110011":"水纹佩符","111011":"火纹佩符","120011":"回风护腕","121011":"天雷护腕"}
const NAMES={"6131":"修真之路（15级）","6132":"收集灵气"}
const ITEMS={"6131":["110011","111011"],"6132":["120011","121011"]}
const XP={"6131":1000,"6132":5000}
const GOLD=3000
const BODY_SHA={"6131":"7fb30d824a455226140e47ddab73771a2074b185c953fedd096a9acf98953683","6132":"056f750f39af7b149b1d6914aafe1f463f7d0eaebdc3c2a541139a7cff0484fa"}
const SYNOPSIS_SHA="4ef0dc0db3cbe6a04d631dd970cc6dee50a31ced354a4e1a99c75e72cbedf68a"
const CFG="res://rules/cultivation_story.json"
const LOCAL="user://cultivation_story.local.json"
var root=""
var extra=""
var src
var native
var flags
var reader
var grades
var policy={}
var facts={}
var gear_rows={}
var bottle={}
var checks={}
var goal_pixels={}
var stations={}
var native_keys={}
var route_mode=""
var source_ok=false
var terrain_ok=false
var route_ok=false
var gaps=[]
var stamps={}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.size()!=6 or b.get("schema")!="kx.local-cultivation-story/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>4096:return {}
		var text=f.get_as_text();var o=JSON.parse_string(text)
		if not o is Dictionary or o.is_empty():return {}
		for k in o:
			if k=="schema" or not b.has(k) or text.count('"'+str(k)+'"')!=1:return {}
			b[k]=o[k]
	if not b.get("enabled") is bool or not b.get("local_link_enabled") is bool or not Role._exact_int(b.get("hero_xp_divisor"),1,100000) or not Role._exact_int(b.get("silver_divisor"),1,100000) or not Role._exact_int(b.get("station_radius"),1,20):return {}
	for k in ["hero_xp_divisor","silver_divisor","station_radius"]:b[k]=int(b[k])
	return b
func fail(s:String)->bool:gaps.append(s);return false
static func point(n:Dictionary)->String:return "[%s %s %s %d %d]"%[n.name,n.id,n.map,n.cell[0],n.cell[1]]
func rows()->bool:
	src=Row.new();src.contract={"legacy":false};src.root=root;src._files.open(root);src._codec.root_path=root
	src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if src._raw("version.dat",128).get_string_from_ascii().strip_edges()!="5670":return fail("仅核5670原修真主线。")
	for id in NAMES:
		var q=src._section("ini/Questinfo.dat","quest_id:"+id,8*1024*1024)
		if q.is_empty() or not src.unique_in_other(id):return fail(id+" 原任务记录不唯一。")
		var first=id=="6131";var fields=["type","name","canaccept","lv_min","lv_max","rank","auto","first","map","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","content","synopsis"]
		if not first:fields.append_array(["prequest","useitem"])
		if q.size()!=fields.size():return fail(id+" 原附加字段数量改变。")
		for k in fields:
			if not q.has(k) or str(q[k]).is_empty():return fail(id+" 未核字段 "+k)
		if q.type!="6" or q.name!=NAMES[id] or q.canaccept!=("1" if first else "0") or q.lv_min!="15" or q.lv_max!="300" or q.rank!="1" or q.auto!="2" or q.first!=("1" if first else "2") or q.map!="0" or q.sex!="0" or q.intentamount!="1":return fail(id+" 原类型/等级/独立前置不符。")
		if q.beginnpcid!=point(CITY if first else SAGE) or q.finishnpcid!=point(SAGE) or (not first and (q.prequest!="6131" or q.useitem!=EMPTY)):return fail(id+" 原起终NPC或前置/空瓶不同。")
		var goal="与[npc 灵隐道人 1999 2000 101 106]对话[chk_quest 4979 0 1 1]" if first else "在[map 灵泉 2000 117 114]使用聚灵宝瓶[chk_item 1 2010951 1]"
		var reward="经验:%d 金币:3000\\n[item %s 0 0 0][item %s 0 0 0]"%[XP[id],ITEMS[id][0],ITEMS[id][1]]
		if q.intention0!=goal or q.prize!=reward or q.content.sha256_text()!=BODY_SHA[id] or q.synopsis.sha256_text()!=SYNOPSIS_SHA:return fail(id+" 原正文、条件、奖项改变。")
		facts[id]=q
	for n in [CITY,SAGE]:
		var f=src._section("ini/MapFlagNPC.ini",n.id,8*1024*1024)
		if f.get("mapid")!=n.map or f.get("pos")!="%d,%d"%[n.cell[0],n.cell[1]] or f.get("tips")!=n.name:return fail("原任务与NPC旗标不吻合："+n.name)
	# NpcX Look indices are a different namespace. The original map flag
	# + exact task endpoint witness is sufficient for contact, not body art.
	var aliases=src._section("ini/NpcID.dat","1744",8*1024*1024)
	if aliases.get("nickname")!="天孙":return fail("原引路仙子NPC别名变更。")
	var item_path=src._files.locate("ini/sdb_tsv/ItemType.tsv")
	if item_path=="" or FileAccess.get_size(item_path)<1 or FileAccess.get_size(item_path)>33554432:return fail("缺原任务物品/奖饰品表。")
	var old=FileAccess.get_sha256(item_path);var f=FileAccess.open(item_path,FileAccess.READ)
	if not f:return fail("无法读原任务物品。")
	var cols=f.get_line().trim_prefix("\uFEFF").split("\t",true)
	var needed=["uID","szName","strTypeDesc","strDesc","uIDAction","uPrice","uAmountLimit","ucPackNumLimit","ucUseRule","ucChangeMap","unMonopoly","usRequiredLevel","ucRequiredProfession","ucRequiredSex"]
	var ix={}
	for k in needed:
		if cols.count(k)!=1:return fail("原物品缺唯一字段 "+k)
		ix[k]=cols.find(k)
	var wanted=GEAR.duplicate();wanted[EMPTY]="空的聚灵宝瓶";wanted[FILLED]="满的聚灵宝瓶"
	while f.get_position()<f.get_length():
		var l=f.get_line();if l.length()>32768:return fail("物品行越限。")
		var cells=l.split("\t",true);if cells.size()<=ix.uID:continue
		var id=cells[ix.uID];if not wanted.has(id):continue
		if cells.size()!=cols.size() or gear_rows.has(id) or bottle.has(id):return fail("原物品重号或列异常。")
		var d={}
		for k in ix:d[k]=cells[ix[k]]
		if d.szName!=wanted[id] or d.ucRequiredSex!="0" or d.ucRequiredProfession!="0" or d.ucChangeMap!="0" or d.ucUseRule!="0":return fail("原任务实物身份不符："+id)
		if id in [EMPTY,FILLED]:
			if d.strTypeDesc!="任务物品" or d.uIDAction!=("9200000" if id==EMPTY else "0") or d.uPrice!="0" or d.uAmountLimit!="1" or d.ucPackNumLimit!="0" or d.unMonopoly!="87" or d.usRequiredLevel!="0" or (id==EMPTY and not d.strDesc.contains("点击右键使用")) or (id==FILLED and not d.strDesc.contains("交给灵隐道人")):return fail("原聚灵瓶动作、单份任务物品或目标说明不符。")
			bottle[id]=d
		else:
			if Gear.slot_for(id)!=("charm" if id in ITEMS["6131"] else "wrist") or d.uIDAction!="0" or d.unMonopoly!="0" or d.ucPackNumLimit!="0" or d.usRequiredLevel!=("13" if id in ITEMS["6131"] else "15"):return fail("原饰品槽/等级不同："+id)
			gear_rows[id]=d
	f.close()
	if bottle.size()!=2 or gear_rows.size()!=4 or old!=FileAccess.get_sha256(item_path) or not src._remember("ini/sdb_tsv/ItemType.tsv",old):return fail("原6物品缺失或读取中变更。")
	var g=Gear.read_external(root);grades=Quality.new()
	if not g.ok or not grades.load_local(root,g.items,false,false):return fail("实际原饰品品级谱未核；不发不能辨识的装备。")
	for id in GEAR:
		if not grades.items.has(id) or str(grades.items[id].get("szName",""))!=GEAR[id]:return fail("原饰品良品变体不可用："+id)
	src.data={"story":"6131/6132"}
	source_ok=src.is_current() and grades.current(true)
	return source_ok or fail("原任务/奖品来源在核对期间改变。")
func domain_sources()->bool:
	reader=Reader.new();reader.open(root,extra);native=Native.new();flags=MapLabels.new();flags.scan(root)
	if not native.read_tables(root) or not flags.fresh():return fail("原图域/路线/旗标不可读。")
	for d in PHYSICAL:
		var a=native.by_file.get(PHYSICAL[d],[]).duplicate();a.sort()
		if native.maps.get(d)!=PHYSICAL[d] or flags.maps.get(d)!=PHYSICAL[d] or a!=([C,"9000"] if d==C else [B]):return fail("原任务逻辑域或共实体别名变化。")
	var candidates=[]
	for k in native.proof.routes:
		if k.get_slice("-",0)!=C:continue
		var q=native.proof.proof(k)
		if q.ok and q.dest_domain==B:candidates.append(q)
	if candidates.size()>1:return fail("原门有多组互签，未明确哪一组修真路径。")
	if candidates.size()==1:
		var q=candidates[0]
		if not native.proof.proof(q.destination_record).ok:return fail("原门回程未同一证据。")
		native_keys={C:q.record,B:q.destination_record};route_mode="native"
		return true
	# The existing original tables point to the opposite DOMAINS, but the
	# indices and exact walkable gate anchors do not reciprocate. Keep local
	# fallback only for this reviewed source shape. Never override NativeGate.
	if native.proof.routes.get("1000-5",{})!={"cellx":"399","celly":"249","routeamount":"1","mapid0":B,"routeindex0":"8"} or native.proof.routes.get("2000-2",{})!={"cellx":"62","celly":"83","routeamount":"1","mapid0":C,"routeindex0":"3"} or native.proof.proof("1000-5").ok or native.proof.proof("2000-2").ok:return fail("原城山方向字段改变；未核新版真实R门。")
	for pair in [[C,Vector2i(402,249)],[B,Vector2i(58,83)]]:
		for y in range(-1,2):
			for x in range(-1,2):
				if native.proof.steps.get("%s:%d,%d"%[pair[0],pair[1].x+x,pair[1].y+y],0)!=1:return fail("当前原切图3×3触发簇不再吻合。")
	var b=src._raw("ini/MapDestination.ini",8*1024*1024)
	if b.is_empty():return fail("缺原主城百灵山导航。")
	var text=src._codec._decode(b,Prof.utf8_all(b)).replace("\r","")
	if text.count("[百灵山]\nmapid=1000\ntype=23\npos=405,249\n")!=1:return fail("原百灵山主城导航坐标或类别不符。")
	route_mode="local"
	return true
func _terrain()->bool:
	var primary=Reader.new();primary.open(root)
	var missing=[]
	for d in PHYSICAL:
		var id=PHYSICAL[d]
		if primary.locate("map/map/"+id+".dmap")=="" or id not in primary.ids():missing.append(id+".dmap")
	if not missing.is_empty():return fail("缺主根真实原地图："+ "、".join(missing)+"；目标树不是实图。")
	var required={C:[Vector2i(373,245)],B:[Vector2i(101,106),Vector2i(117,114)]}
	for d in PHYSICAL:
		var t=Terrain.new();t.begin(reader,PHYSICAL[d])
		while t.phase=="checking":t.step(256,100000)
		if t.phase!="ready" or not t.unchanged() or Vector2i(t.raw.cols,t.raw.rows)!=DIM[d]:return fail("原地表/原网格不全或尺寸改变："+PHYSICAL[d]+" "+t.why)
		var pixels={};var cache={};var nav=Travel.new()
		for g in required[d]:
			if not Native.valid_landing(t.raw,g):return fail("实际原NPC／灵泉脚格不可达："+str(g))
			var trail=Travel.path(t.raw,t.start,g)
			var back=Travel.path(t.raw,g,t.start)
			if not nav._leg_visible(t.raw,reader,trail,cache,pixels) or not nav._leg_visible(t.raw,reader,back,cache,pixels):return fail("原任务地表目标格正反路径或可见像素未通过："+str(g))
		goal_pixels[d]=pixels
		var rel="map/map/"+PHYSICAL[d]+".dmap"
		if not src._remember(rel,FileAccess.get_sha256(primary.locate(rel))):return fail("原DMAP指纹不可读取。")
		checks[d]=t
	terrain_ok=true
	if route_mode=="native":
		for d in native_keys:
			var q=native.proof.proof(native_keys[d])
			if not Native.valid_landing(checks[d].raw,q.source_cell) or Travel.path(checks[d].raw,checks[d].start,q.source_cell).is_empty():return fail("原真实互签门当前脚格不可达。")
		route_ok=true;return true
	if not policy.local_link_enabled:return fail("原R门不互签；本机修真行旅默认关闭。若需要继续，明确启用本机补路。")
	var helper=Station.new();helper.policy={"enabled":true,"radius":policy.station_radius};helper.reader=reader
	for d in PHYSICAL:
		var t=checks[d];var avoid=[]
		for alias in native.by_file[PHYSICAL[d]]:
			for f in flags.flags.get(alias,[]):avoid.append(f.cell)
			for collection in [native.proof.route_cells,native.proof.steps]:
				for k in collection:
					if k.get_slice(":",0)!=alias:continue
					var xy=k.get_slice(":",1).split(",");avoid.append(Vector2i(int(xy[0]),int(xy[1])))
		for prop in t.raw.get("props",[]):avoid.append(prop.get("at",Vector2i(-1,-1)))
		var m={"id":PHYSICAL[d],"terrain":t,"anchor":Vector2i(402,249) if d==C else Vector2i(58,83),"avoid":avoid,"goals":required[d]}
		if not helper.station(d,m):return fail("原触发簇附近没有兼顾原NPC及实际可见步行的安全本机站。")
	stations=helper.proof;route_ok=true;return true
func prepare(source:String,supplement:String="")->bool:
	root=source;extra=supplement;policy=config();facts={};gear_rows={};bottle={};checks={};goal_pixels={};stations={};native_keys={};route_mode="";source_ok=false;terrain_ok=false;route_ok=false;gaps=[];stamps={}
	if policy.is_empty() or not policy.enabled:return fail("本机修真主线已关闭或参数无效。")
	if not rows() or not domain_sources():return false
	if not src.is_current():return fail("原资料在核对间改变。")
	return _terrain()
func fresh(require_route:bool=true)->bool:
	if not source_ok or not terrain_ok or policy!=config() or (require_route and not route_ok) or not src.is_current() or not grades.current(true) or not flags.fresh():return false
	var n=Native.new();if not n.read_tables(root) or n.tables!=native.tables:return false
	var fresh_reader=Reader.new();fresh_reader.open(root,extra)
	for d in PHYSICAL:
		if not checks[d].unchanged():return false
		var pixels=goal_pixels.get(d,{}).duplicate()
		if stations.has(d):pixels.merge(stations[d].pixels,true)
		for path in pixels:
			var rel=""
			for base in [fresh_reader.root,fresh_reader.extra]:
				if base!="" and str(path).begins_with(base+"/"):rel=str(path).trim_prefix(base+"/");break
			if rel=="" or fresh_reader.locate(rel)!=path or FileAccess.get_sha256(path)!=pixels[path]:return false
	return true
func receipt_stamp()->String:
	# Do not invalidate existing paid history merely because the local
	# difficulty/currency defaults change; raw identities remain fixed.
	if not source_ok or not terrain_ok:return ""
	var d=[]
	for id in NAMES:d.append([id,facts[id].beginnpcid,facts[id].finishnpcid,facts[id].intention0,facts[id].prize,BODY_SHA[id]])
	for id in [C,B]:d.append([id,PHYSICAL[id],src.fingerprints.get("map/map/"+PHYSICAL[id]+".dmap","")])
	return JSON.stringify(d).sha256_text()
func review()->Dictionary:
	return {"source_ok":source_ok,"terrain_ok":terrain_ok,"route_ok":route_ok,"route_mode":route_mode,"gaps":gaps.duplicate(),"quest_ids":facts.keys(),"reward_items":gear_rows.keys(),"task_items":bottle.keys(),"local_default":policy.get("local_link_enabled",false)}
