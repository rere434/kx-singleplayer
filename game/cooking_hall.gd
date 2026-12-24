extends RefCounted
## Official guide identifies a service, local Questinfo identifies its versioned anchor.
## Server teleport script and exact hall landing are absent: destination transaction is explicitly offline.
const Reader=preload("res://world/source_reader.gd")
const Sites=preload("res://game/wild_drill_sites.gd")
const Audit=preload("res://world/map_terrain_check.gd")
const Gate=preload("res://world/native_gate.gd")
const Db=preload("res://runtime/content_db.gd")
var src=""
var extra=""
var city=""
var hall=""
var city_domain=""
var hall_domain=""
var city_domains=[]
var npc=""
var anchor:=Vector2i(-1,-1)
var city_cell:=Vector2i(-1,-1)
var hall_cell:=Vector2i(-1,-1)
var stamps={}
var maps_hash={}
var reader=Reader.new()
var codec=Db.new()
var left
var right
var phase="new"
var why=""
func no(t:String)->bool:why=t;phase="failed";return false
func _text(name:String)->String:
	var p=reader.locate("ini/"+name)
	if p=="" or FileAccess.get_size(p)<1 or FileAccess.get_size(p)>16*1024*1024:return ""
	var b=FileAccess.get_file_as_bytes(p)
	if b.find(0)>=0:return ""
	stamps[name]=FileAccess.get_sha256(p)
	return codec._decode(b,codec._utf8_probe(b)).trim_prefix("\uFEFF")
func discover(root:String,supplement:String="")->bool:
	src=root;extra=supplement;reader.open(root,supplement);codec.root_path=root;codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var roles={};var text=_text("map.dat")
	for line in text.split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<2 or not a[0].is_valid_int() or int(a[0])<=0 or a[0]!=str(int(a[0])) or a[1] not in ["仙隐城","厨师大厅"]:continue
		if roles.has(a[1]):return no("原地图名称对应多个域；不任选城或厅。")
		roles[a[1]]=a[0]
	if not roles.has("仙隐城") or not roles.has("厨师大厅"):return no("原地图名表没有唯一仙隐城/厨师大厅。")
	city_domain=roles["仙隐城"];hall_domain=roles["厨师大厅"]
	var seen={};var by={}
	for s in Sites.new()._sections(_text("GameMap.dat")):
		var id=s.name
		if not id.is_valid_int() or str(int(id))!=id:continue
		if seen.has(id):by.erase(id);continue
		seen[id]=true
		if s.invalid:continue
		var rel=str(s.get("file","")).replace("\\","/").to_lower()
		if not rel.begins_with("map/map/") or not rel.ends_with(".dmap") or rel.count("/")!=2:continue
		var stem=rel.get_file().get_basename()
		if reader.valid_stem(stem):by[id]=stem
	if not by.has(city_domain) or not by.has(hall_domain) or by[city_domain]==by[hall_domain]:return no("原域和实体地图没有唯一关联。")
	city=by[city_domain];hall=by[hall_domain];city_domains=[]
	var hd=[]
	for id in by:
		if by[id]==city:city_domains.append(id)
		if by[id]==hall:hd.append(id)
	if hd.size()!=1:return no("原厨师大厅存在共享图域歧义；暂不传送。")
	var re_=RegEx.create_from_string("^\\s*(BeginNpcID|FinishNpcID)=\\[食禄仙子\\s+(\\d+)\\s+(\\d+)\\s+(\\d+)\\s+(\\d+)\\]\\s*$")
	var found={}
	for line in _text("Questinfo.dat").split("\n",false):
		var match_=re_.search(line)
		if not match_ or str(int(match_.get_string(3)))!=city_domain:continue
		var n=str(int(match_.get_string(2)));var pt=Vector2i(int(match_.get_string(4)),int(match_.get_string(5)))
		if int(n)<1 or pt.x<0 or pt.y<0 or pt.x>8191 or pt.y>8191:return no("原食禄仙子位置记录异常。")
		found[n+"/"+str(pt)]={"npc":n,"cell":pt}
	if found.size()!=1:return no("原任务表中食禄仙子实例与位置不能唯一核对。")
	npc=found.values()[0].npc;anchor=found.values()[0].cell
	var main=Reader.new();main.open(root)
	var missing=[]
	for id in [city,hall]:
		if main.locate("map/map/"+id+".dmap")=="":missing.append(id+".dmap")
	if not missing.is_empty():return no("当前素材缺实体原图："+ "、".join(missing)+"。不会拿别图冒充厨师大厅。")
	phase="discovered";why="原域/原任务锚点已核，实际双图尚待逐块校验。";return true
func begin(root:String,supplement:String="")->bool:
	if not discover(root,supplement):return false
	left=Audit.new();left.begin(reader,city)
	if left.phase=="failed":return no(left.why)
	right=Audit.new();right.begin(reader,hall)
	if right.phase=="failed":return no(right.why)
	phase="terrain";return true
func step():
	if phase!="terrain":return
	if left.phase=="checking":left.step(5,4000);if_failed(left);return
	if right.phase=="checking":right.step(5,4000);if_failed(right);return
	if left.phase!="ready" or right.phase!="ready":no("原城市或原厅地面没准备好。");return
	# A recorded NPC anchor may be blocked by the actor; prefer its exact cell, then adjacent walkable cells only.
	for d in [Vector2i.ZERO,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
		var p=anchor+d
		if Gate.valid_landing(left.raw,p):city_cell=p;break
	hall_cell=right.start
	if city_cell.x<0 or not Gate.valid_landing(right.raw,hall_cell):no("找不到真实仙子邻格或大厅安全落点。");return
	for id in [city,hall]:maps_hash[id]=FileAccess.get_sha256(reader.locate("map/map/"+id+".dmap"))
	phase="ready";why="双图所有底图已实解。原厅落点用本机安全地面，不是原服务器落点。"
func if_failed(a):
	if a.phase=="failed":no(a.why)
func fresh()->bool:
	if phase!="ready" or not left.unchanged() or not right.unchanged():return false
	for id in maps_hash:
		var f=reader.locate("map/map/"+id+".dmap")
		if f=="" or FileAccess.get_sha256(f)!=maps_hash[id]:return false
	for k in stamps:
		var f=reader.locate("ini/"+k)
		if f=="" or FileAccess.get_sha256(f)!=stamps[k]:return false
	return true
func domain_ok(w,affirm:bool)->bool:
	var arrived=str(w.state().known_travel_domain)
	if w.state().map==city:
		# A direct physical map picker is not a proven original arrival; user may explicitly choose
		# the city domain in that case. Existing native 9000 arrival can never masquerade as 1000.
		return arrived==city_domain if arrived!="" else (city_domains==[city_domain] or affirm)
	if w.state().map==hall:return arrived in ["",hall_domain]
	return false
func source_point(w)->Vector2i:return city_cell if w.state().map==city else hall_cell
func dispatch(w,affirm:bool)->bool:
	var cargo=w.auxiliary_move_reason("local_cooking_hall") if w.has_method("auxiliary_move_reason") else ""
	if cargo!="":return no(cargo)
	if not fresh() or not domain_ok(w,affirm) or w.state().tour or w.state().engaged or w.state().steps_left!=0 or not w._travel_persist.is_valid():return no("原图、资料、域或角色状态已变，未移动。")
	var in_city=w.state().map==city
	var from=city_cell if in_city else hall_cell
	if w.state().cell!=[from.x,from.y] or not w.is_reachable_cell(from):return no("还未到达真实入厅/返程站位。")
	var origin=city if in_city else hall
	var path=reader.locate("map/map/"+origin+".dmap")
	if path=="" or FileAccess.get_sha256(path)!=w._loaded_dmap:return no("当前显示地图与原资料已不一致。")
	var target=hall if in_city else city
	var pt=hall_cell if in_city else city_cell
	var target_domain=hall_domain if in_city else city_domain
	var audit=right if in_city else left
	if not w._available.has(target) or not w._travel_allowed(target):return no("目的图未展开或人物进度不允许。")
	var next={"map":target,"cell":[pt.x,pt.y],"leader":w._avatar_index,"zoom":1.1,"logical_arrival":target_domain}
	var digest=FileAccess.get_sha256(reader.locate("map/map/"+target+".dmap"))
	if not w._install_map(target,pt,target_domain,audit.raw,w._travel_persist.bind(next),reader,digest,false):return false
	w.notice.emit("已保存本机转场："+("厨师大厅" if in_city else "仙隐城")+"，非原服过图脚本。")
	return true
