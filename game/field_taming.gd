extends RefCounted
## A voluntary OFFLINE event on certified physical ground, never a general encounter reward.
const Acq=preload("res://game/pet_acquisition.gd")
const Cap=preload("res://game/capture_system.gd")
const Pool=preload("res://game/source_encounters.gd")
const Role=preload("res://game/role_creation.gd")
const Policy="res://rules/field_taming.json"
const Patch="user://field_taming.local.json"
const Cell=Vector2i(25,22)
const Animal=Vector2i(26,22)
const Key="bamboo_field_taming"
const Event="kx-field:202:10022:v1"
const Kind="bamboo_field_contract"
var path="";var spec={};var cfg={};var reason="";var issuer=Acq.new()
var active=false;var pacified=0;var attempts=0;var rng=RandomNumberGenerator.new()
var source_ready=false
func out(ok:bool,code:String,msg:String)->Dictionary:return {"ok":ok,"code":code,"message":msg}
func _init():rng.randomize()
func _integer(v,lo:int,hi:int)->bool:return (v is float or v is int) and is_finite(float(v)) and float(v)==floorf(float(v)) and v>=lo and v<=hi
func configure(patch=null)->bool:
	cfg={};var base=JSON.parse_string(FileAccess.get_file_as_string(Policy))
	if not base is Dictionary:return false
	if patch!=null:
		if not patch is Dictionary or patch.is_empty():return false
		for k in patch:
			if k not in ["enabled","chance_bp","pacify_bonus_bp","max_pacify"]:return false
			base[k]=patch[k]
	if base.size()!=5 or base.get("schema")!="kx.bamboo-field/1" or not base.get("enabled") is bool or not _integer(base.get("chance_bp"),1,10000) or not _integer(base.get("pacify_bonus_bp"),0,10000) or not _integer(base.get("max_pacify"),0,8):return false
	cfg=base;return true
func cancel():active=false;pacified=0;attempts=0
static func fields(src:String,section:String)->Dictionary:
	var hits=0;var seen=false;var result={}
	for raw in src.split("\n",false):
		var l=raw.strip_edges()
		if l.begins_with("["):
			seen=l=="["+section+"]"
			if seen:hits+=1
		elif seen and l.contains("="):
			var delim=l.find("=");var key=l.left(delim).strip_edges().to_lower()
			if result.has(key):return {}
			result[key]=l.substr(delim+1).strip_edges()
	return result if hits==1 else {}
static func domain_proof(s:String)->bool:
	# A missing, repeated or conflicting domain or shared DMAP is not suited to this event.
	var actual=fields(s,"202");if str(actual.get("file","")).replace("\\","/").to_lower()!="map/map/bamboo.dmap":return false
	var physical=s.replace("\\","/").to_lower();var matches=0
	for line in physical.split("\n",false):
		var l=line.strip_edges()
		if l.contains("=") and l.get_slice("=",0).strip_edges()=="file" and l.substr(l.find("=")+1).strip_edges()=="map/map/bamboo.dmap":matches+=1
	return matches==1
func setup(root_path:String,births)->bool:
	cancel();path=root_path;source_ready=false;reason="";spec={}
	var patch=null
	if FileAccess.file_exists(Patch):
		var f=FileAccess.open(Patch,FileAccess.READ)
		if f==null or f.get_length()>16384:reason="野外驯宠规则不可读。";return false
		patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:reason="野外驯宠规则不是有效对象。";return false
	if not configure(patch):reason="野外驯宠规则无效，未启用。";return false
	if not cfg.enabled:reason="本机已关闭野外驯宠。";return false
	if not issuer.setup(root_path,births) or not issuer.verified.has("200110"):reason="未能核对5670怪物10022、物种200110、原外观101。";return false
	var pool=Pool.new();pool.root_path=path;pool._codec.root_path=path;pool._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var maps=pool._read("ini/GameMap.dat",8*1024*1024);var egg=fields(pool._read("ini/MapDestination.ini",4*1024*1024),"火云老道蛋宠乐园")
	var cls=pool._read("ini/MapDesType.ini",256*1024).replace("\r","").split("\n").count("13=抓蛋宠区域")
	if not domain_proof(maps) or egg.get("mapid")!="2060" or egg.get("type")!="13" or egg.get("pos")!="119,123" or cls!=1 or not str(egg.get("mark","")).contains("火云老道蛋宠") or str(fields(maps,"2060").get("file","")).to_lower()!="map/map/dragon.dmap":reason="原种蛋宠导航或本机竹林逻辑图不吻合；不按同名/共用地图推断。";return false
	var art=pool._check_model("101")
	if not art.ok or not art.actions.has("walk") or not art.actions.has("idle"):reason="原模型、动作或贴图不完整。";return false
	spec=Cap.new().cfg.get("local",{}).get("pet",{}).duplicate(true)
	if spec.get("name")!="火云老道" or spec.get("type_id")!="200110" or spec.get("avatar")!="monster_101":reason="个体模板和原种不符。";return false
	source_ready=true;return true
func map_ok(w:Dictionary)->bool:
	return source_ready and not cfg.is_empty() and cfg.enabled and w.get("source")==path and w.get("external")==true and w.get("map")=="bamboo" and w.get("known_travel_domain","") in ["","202"] and w.get("tour")==false and w.get("engaged")==false and int(w.get("tile_present",0))>0
func at_place(w:Dictionary)->bool:
	return map_ok(w) and w.get("cell")==[Cell.x,Cell.y] and w.get("steps_left")==0
func eligible(p:Dictionary)->bool:
	return not p.has(Key) and p.get("pet_individual_schema")==issuer.ledger.SCHEMA and not Role.get_role(p).is_empty() if issuer.ledger!=null else false
func begin(w:Dictionary,p:Dictionary,subject:String)->Dictionary:
	if not at_place(w):return out(false,"place","须本人停在竹林(25,22)，不能远程捕捉。")
	if subject!="10022":return out(false,"species","只对委托中的火云老道生效。")
	if not eligible(p):return out(false,"profile","旧档或本档委托已结束，未发放。")
	if active:return out(false,"active","正在相遇。")
	active=true;pacified=0;attempts=0;return out(true,"start","火云老道正在观察你。可先安抚，也可直接捕捉。")
func chance()->int:return mini(10000,int(cfg.chance_bp)+pacified*int(cfg.pacify_bonus_bp)) if not cfg.is_empty() else 0
func turn(w:Dictionary,p:Dictionary,action:String,save_candidate:Callable)->Dictionary:
	if not at_place(w) or not active or not eligible(p):cancel();return out(false,"place","已离开事件或本档不符合条件。")
	if action=="leave":cancel();return out(true,"leave","离开，未获得或消耗任何物品。")
	if action=="pacify":
		if pacified>=int(cfg.max_pacify):return out(false,"max","已充分安抚。")
		pacified+=1;return out(true,"pacify","它安静了一些。")
	if action!="catch" or not save_candidate.is_valid():return out(false,"command","未选择合法捕获，或无法保存。")
	var next=p.duplicate(true);var cap=Cap.new()
	if not cap.attach_profile(next).ok:return out(false,"save","本地牢笼记录无效。")
	if next.capture.cages.size()>=int(cap.cfg.local.cage_capacity):return out(false,"full","牢笼已满；先腾出位置。")
	var prior=rng.state;var r=rng.randi_range(0,9999)
	if r>=chance():attempts+=1;return out(true,"miss","它挣脱了。没有扣银两、物品或笼位，可继续安抚。")
	var n=int(next.capture.serial);var key:String
	while true:
		n+=1;key="captured_%d"%n
		if not next.pets.has(key) and not next.capture.cages.has(key):break
	var pet=spec.duplicate(true);pet.origin=Kind
	if not issuer.issue(next,pet,key,Kind,Event):rng.state=prior;return out(false,"source","无法生成有据的个体；未写档。")
	next.capture.serial=n;next.capture.cages[key]={"pet":pet,"battle_id":Event}
	next[Key]={"v":1,"event":Event,"pet_id":key}
	var disk=save_candidate.call(next.duplicate(true))
	if not disk is Dictionary or disk.get("ok")!=true:rng.state=prior;return out(false,"disk","保存失败，没有发宠或消耗；可以重试。")
	p.clear();p.merge(next,true);cancel();var res=out(true,"caught","火云老道已进入牢笼。六项出生值已保存，本档不能再领取这次委托。");res.pet_id=key;return res
