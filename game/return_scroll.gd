extends RefCounted
## An original teleport item to a uniquely verified original city domain, never an arbitrary map.
const Reader=preload("res://world/source_reader.gd")
const Db=preload("res://runtime/content_db.gd")
const Gate=preload("res://world/native_gate.gd")
const Maps=preload("res://world/map_labels.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Travel=preload("res://game/local_travel.gd")
const Role=preload("res://game/role_creation.gd")
const Cargo=preload("res://game/cargo_movement.gd")
const SHOP_ID="2010014"
const IDS=["2010014","2001149"]
const ACT={"2010014":"8000331","2001149":"3000226"}
const DOMAIN="1000"
const CFG="res://rules/return_scroll.json"
const LOCAL="user://return_scroll.local.json"
var source=""
var reader=Reader.new()
var city=""
var why=""
var phase="new"
var settings={}
var rows={}
var stamps={}
var terrain
var landing:=Vector2i(-1,-1)
var digest=""
var pixels={}
func no(s:String)->bool:why=s;phase="failed";return false
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.return-scroll/1":return {}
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
	if not b.get("enabled") is bool or not Role._exact_int(b.get("shop_stack"),1,99) or not b.get("landing_cell") is Array or b.landing_cell.size()!=2:return {}
	var cell=b.landing_cell
	if not Role._exact_int(cell[0],-1,8191) or not Role._exact_int(cell[1],-1,8191) or ((cell[0]<0)!=(cell[1]<0)):return {}
	b.landing_cell=[int(cell[0]),int(cell[1])];b.shop_stack=int(b.shop_stack);return b
func data(ref:String,cap:int)->PackedByteArray:
	var b=reader._bytes(ref,cap)
	if not b.is_empty() and b.find(0)<0:stamps[ref]=FileAccess.get_sha256(reader.locate(ref));return b
	return PackedByteArray()
func discover(root:String,extra:String="")->bool:
	source=root;reader.open(root,extra);settings=config();rows={};stamps={};pixels={};city="";phase="new";terrain=null;landing=Vector2i(-1,-1)
	if settings.is_empty() or not settings.enabled:return no("本机回城卷参数无效或关闭。")
	# Parse only the two known items, never their untrusted action scripts.
	var item=data("ini/sdb_tsv/ItemType.tsv",64*1024*1024)
	if item.is_empty():return no("缺原回城卷物品表。")
	var cols={};var visited={}
	for raw in item.get_string_from_utf8().trim_prefix("\uFEFF").split("\n",false):
		var a=raw.trim_suffix("\r").split("\t",true)
		if cols.is_empty():
			for k in ["uID","szName","strTypeDesc","strDesc","uPrice","ucChangeMap","uIDAction","ucPackNumLimit","uAmountLimit","ucUseRule","ucRequiredProfession","usRequiredLevel","ucRequiredSex","unMonopoly","unReqStatus","uGodBillPrice","uEmoneyPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice"]:
				if a.count(k)!=1:return no("物品原列缺少或冲突。")
				cols[k]=a.find(k)
			continue
		if a.size()<=cols.uID or not a[cols.uID] in IDS:continue
		var id=a[cols.uID]
		if visited.has(id):return no("原回城卷同号重复。")
		visited[id]=true
		var d={}
		for k in cols:
			if cols[k]>=a.size():return no("原回城卷字段不完整。")
			d[k]=a[cols[k]]
		if d.szName!="回城卷" or d.strTypeDesc!="回城卷" or d.strDesc!="使用后可以回到仙隐城。" or d.ucChangeMap!="1" or d.uIDAction!=ACT[id] or d.uPrice!="1000" or d.uAmountLimit!="1" or d.ucUseRule!="0" or d.ucPackNumLimit!=("0" if id==SHOP_ID else "99"):continue
		var ok=true
		for key in ["ucRequiredProfession","usRequiredLevel","ucRequiredSex","unMonopoly","unReqStatus","uGodBillPrice","uEmoneyPrice","unMedalPrice","unArenaTLPrice","unContributionPrice","uIntegralPrice","unExploitPrice"]:
			if d[key]!="0":ok=false
		if ok:rows[id]={"id":id,"name":d.szName,"price":int(d.uPrice),"stack":settings.shop_stack if id==SHOP_ID else 99}
	if rows.is_empty():return no("未通过原回城卷身份、价格及目标说明。")
	var db=Db.new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var names=data("ini/map.dat",16*1024*1024)
	if names.is_empty():return no("缺原地图名字表。")
	var hits=[]
	for line in db._decode(names,db._utf8_probe(names)).split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()>1 and a[1]=="仙隐城":hits.append(a[0])
	if hits!=[DOMAIN]:return no("原名表中仙隐城并非唯一域1000。")
	# Keep the logical destination explicit even when 9000 and others share the physical DMAP.
	var index=Maps.new();index.scan(root)
	if not index.fresh() or not index.maps.has(DOMAIN):return no("原GameMap/旗标表不能核到仙隐城1000。")
	city=str(index.maps[DOMAIN])
	stamps.merge(index.index.signatures,true)
	var primary=Reader.new();primary.open(root)
	if primary.locate("map/map/"+city+".dmap")=="":
		return no("缺仙隐城实体 "+city+".dmap（域1000），不售不扣回城卷。")
	terrain=Terrain.new();terrain.begin(reader,city)
	if terrain.phase=="failed":return no(terrain.why)
	phase="checking";why="正在正式解码仙隐城1000实体图。";return true
func finish_check()->bool:
	if phase!="checking":return phase=="ready"
	while terrain.phase=="checking":terrain.step(512,100000)
	if terrain.phase!="ready" or not terrain.unchanged():return no(terrain.why)
	var g:Dictionary=terrain.raw
	var start:Vector2i=terrain.start
	var index=Maps.new();index.scan(source)
	var gate=Gate.new()
	if not index.fresh() or not gate.read_tables(source) or gate.maps.get(DOMAIN)!=city:return no("地图原锚资料已变。")
	for file in gate.tables:stamps["ini/"+file]=gate.tables[file]
	var avoid=[]
	for f in index.flags.get(DOMAIN,[]):avoid.append(f.cell)
	for k in gate.proof.steps:
		if k.get_slice(":",0)==DOMAIN:
			var a=k.get_slice(":",1).split(",");avoid.append(Vector2i(int(a[0]),int(a[1])))
	for k in gate.proof.route_cells:
		if k.get_slice(":",0)==DOMAIN:
			var a=k.get_slice(":",1).split(",");avoid.append(Vector2i(int(a[0]),int(a[1])))
	for p in g.get("props",[]):avoid.append(p.get("at",Vector2i(-1,-1)))
	var candidates:Array[Vector2i]=[]
	var cfg=Vector2i(settings.landing_cell[0],settings.landing_cell[1])
	if cfg.x>=0:candidates.append(cfg)
	else:
		for radius in range(0,13):
			for y in range(-radius,radius+1):
				for x in range(-radius,radius+1):
					if maxi(absi(x),absi(y))==radius:candidates.append(start+Vector2i(x,y))
	var local=Travel.new();var chosen={}
	for pt in candidates:
		if not Gate.valid_landing(g,pt) or avoid.any(func(a):return Travel.nearby(pt,a,1)):continue
		var path=Travel.path(g,start,pt)
		if path.is_empty():continue
		var proof={};var cache={}
		if not local._leg_visible(g,reader,path,cache,proof):continue
		var neighbor=false
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if Travel.on_mask(g,pt+d) and local._leg_visible(g,reader,[pt,pt+d],cache,proof):neighbor=true;break
		if not neighbor:continue
		landing=pt;chosen=proof;break
	if landing.x<0:return no("选定仙隐城落点不安全、不可见、与出生连通不足或邻近原锚。")
	# Retain the pixel files used by the exact chosen walk and landing proof.
	for file in chosen:pixels[file]=chosen[file]
	digest=FileAccess.get_sha256(reader.locate("map/map/"+city+".dmap"))
	if digest=="":return no("缺目标DMAP摘要。")
	phase="ready";why="原仙隐城域1000已实解，本机安全落点 (%d,%d)，非原服精确落点。"%[landing.x,landing.y]
	return true
func fresh()->bool:
	if phase!="ready" or config()!=settings or not terrain.unchanged():return false
	if FileAccess.get_sha256(reader.locate("map/map/"+city+".dmap"))!=digest:return false
	for k in stamps:
		var f=reader.locate(k)
		if f=="" or FileAccess.get_sha256(f)!=stamps[k]:return false
	for file in pixels:
		if FileAccess.get_sha256(file)!=pixels[file]:return false
	return true
func candidate(p:Dictionary,id:String)->Dictionary:
	var cargo_block=Cargo.reason(p)
	if cargo_block!="":return {"ok":false,"message":cargo_block}
	if not fresh() or Role.get_role(p).is_empty() or not rows.has(id) or not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(id),1,999999):return {"ok":false,"message":"原卷、角色、数量或目的仙隐城资料无效。"}
	var n=p.duplicate(true);n.inventory[id]-=1
	if n.inventory[id]==0:n.inventory.erase(id)
	return {"ok":true,"profile":n}
func dispatch(w,p:Dictionary,id:String,writer:Callable)->bool:
	if Cargo.reason(p)!="":return false
	if phase!="ready" or not writer.is_valid() or not w.state().external or w.state().tour or w.state().engaged or w.state().steps_left!=0 or w._root!=source or not w._available.has(city) or not w._travel_allowed(city):return false
	if w.state().map==city and w.state().known_travel_domain in ["",DOMAIN]:return false
	var from=reader.locate("map/map/"+w.state().map+".dmap")
	if from=="" or FileAccess.get_sha256(from)!=w._loaded_dmap:return false
	var q=candidate(p,id)
	if not q.ok:return false
	var destination={"map":city,"cell":[landing.x,landing.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":DOMAIN}
	return w._install_map(city,landing,DOMAIN,terrain.raw,writer.bind(q.profile,destination),reader,digest,false)
