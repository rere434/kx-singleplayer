extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Original single-player connection. Never infer original spawns, quest scripts, drop rates or rewards.
const Role=preload("res://game/role_creation.gd")
const Native=preload("res://quests/local_routes/catalog.gd")
const Field=preload("res://game/field_encounters.gd")
const KEY="local_southgate_survey"
const VERSION=1
const PATCH="user://fieldlog.local.json"
const ROUTE=["bamboo","southgate"]
const GUARDS=["10107","10108"]
var xp=85
var enabled=false
var issue=""
var src=""
var facts={}
var reader
var field
static func uint_(n,lo:int,hi:int)->bool:
	return (n is int or n is float) and is_finite(float(n)) and n>=lo and n<=hi and n==int(n)
static func eligible(p:Dictionary)->bool:
	var old=p.get("journey");return not Role.get_role(p).is_empty() and old is Dictionary and old.get("route")=="four_seals_v1" and old.get("accepted")==true and old.get("receipts") is Array and old.receipts.size()>=1 and old.receipts[0]=="leaf_letter"
func policy(base,override)->bool:
	enabled=false;issue=""
	if not base is Dictionary or base.size()!=3 or base.get("schema")!="kx.local-fieldlog/1" or not override is Dictionary:issue="单机兽踪簿配置格式有误。";return false
	for k in override:
		if k not in ["enabled","hero_xp"]:issue="配置只允许 enabled 和 hero_xp。";return false
	var cfg=base.duplicate(true);cfg.merge(override,true)
	if not cfg.get("enabled") is bool or not uint_(cfg.get("hero_xp"),1,500):issue="委托经验须为1到500的整数。";return false
	enabled=cfg.enabled;xp=int(cfg.hero_xp)
	if not enabled:issue="已在本机规则关闭本短篇，旧进度仍保留。"
	return enabled
func inspect(path:String)->bool:
	facts.clear();src=path;var over={}
	if FileAccess.file_exists(PATCH):
		var f=FileAccess.open(PATCH,FileAccess.READ)
		if not f or f.get_length()>8192:issue="本地覆盖文件无效。";return false
		over=JSON.parse_string(f.get_as_text())
	if not policy(JSON.parse_string(FileAccess.get_file_as_string("res://quests/fieldlog/policy.json")),over):return false
	if not path.is_absolute_path():issue="没有本机明文资源根。";return false
	reader=Native.new();reader.root=path;reader.reader.open(path)
	reader.codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	reader.maps=reader._sections("GameMap.dat",false);reader.flags=reader._sections("MapFlagNPC.ini",false)
	if reader._map_id({"map":"100"})!="southgate" or reader._map_id({"map":"202"})!="bamboo":issue="本机原图域100/202未能绑定南门及竹林。";return false
	var gr=[]
	for id in GUARDS:
		var flag:Dictionary=reader.flags.get(id,{})
		if flag.has("_bad") or flag.get("mapid")!="100" or flag.get("tips")!="守门天将":issue="缺原守门天将 "+id+" 的唯一地图旗标。";return false
		var pair=str(flag.get("pos","")).split(",",true)
		if pair.size()!=2 or not reader.num(pair[0],0,8191) or not reader.num(pair[1],0,8191):issue="守门天将原坐标不明确。";return false
		gr.append([int(pair[0]),int(pair[1])])
	if gr[0]==gr[1] or not reader._linked("southgate",gr[0],gr[1]):issue="两处原守门天将与南门出生连通区不相通。";return false
	var grid=reader.reader.read_map("southgate")
	if grid.has("error"):issue=str(grid.error);return false
	var all:=0;var found:=0
	for layer in grid.layers:all+=int(layer.total);found+=int(layer.present)
	if found<1:issue="南门表可读，但没有可显示的地图原材。";return false
	field=Field.new();var launch=field.load_local(path)
	if not launch.ok:issue=str(launch.message);return false
	var types=[];var names=[]
	for id in ROUTE:
		var z=field.inspect(id)
		if not z.ok:issue=str(z.message);return false
		types.append(z.types.duplicate());names.append(z.names.duplicate())
	# A pair of identical opponents twice is not this two-terrain comparison. No replacement is invented.
	if types[0][0] in types[1] or types[0][1] in types[1]:issue="两地的普通敌群有重复；本次辨踪需要四个不同原物种（可保留原改配仅玩普通战）。";return false
	facts={"guards":gr,"types":types,"names":names,"found":found,"total":all,"stamp":JSON.stringify([gr,types,reader.signatures.get("map/map/southgate.dmap","")]).sha256_text()}
	reader.geometry.clear();return true
func fresh_guards()->bool:
	if facts.is_empty():return false
	var probe=reader.reader.get_script().new();probe.open(src)
	for rel in ["ini/GameMap.dat","ini/MapFlagNPC.ini","map/map/southgate.dmap"]:
		var p=probe.locate(rel)
		if p=="" or FileAccess.get_sha256(p)!=reader.signatures.get(rel,""):return false
	return true
static func phase(p:Dictionary)->int:
	if not p.has(KEY):return 0
	var s=p[KEY]
	if not s is Dictionary or s.get("v")!=VERSION or not uint_(s.get("stage"),1,5) or not s.get("stamp") is String or s.stamp.length()!=64 or not uint_(s.get("xp"),1,500) or not s.get("types") is Array or s.types.size()!=2 or not s.get("wins") is Array:return -1
	for pair in s.types:
		if not pair is Array or pair.size()!=2 or pair[0] not in Field.CANON or pair[1] not in Field.CANON or pair[0]==pair[1]:return -1
	var expected=0 if s.stage==1 else (1 if s.stage<4 else 2)
	if s.wins.size()!=expected:return -1
	for id in s.wins:
		if not id is String or id.is_empty() or id.length()>200 or id not in p.get("claimed",[]) or s.wins.count(id)!=1:return -1
	if (s.get("first_guard") if s.stage>=3 else not s.has("first_guard"))!=("10107" if s.stage>=3 else true):return -1
	if (s.get("last_guard") if s.stage>=5 else not s.has("last_guard"))!=("10108" if s.stage>=5 else true):return -1
	return int(s.stage)
func same_route(p:Dictionary)->bool:
	var s=phase(p);return s>=0 and not facts.is_empty() and (s==0 or p[KEY].stamp==facts.stamp and p[KEY].types==facts.types)
# Only consulted for an unfinished and otherwise matching ordinary battle.
static func permitted_now()->bool:
	if not FileAccess.file_exists(PATCH):return true
	var f=FileAccess.open(PATCH,FileAccess.READ)
	if not f or f.get_length()>8192:return false
	var d=JSON.parse_string(f.get_as_text());if not d is Dictionary:return false
	for k in d:
		if k not in ["hero_xp","enabled"]:return false
	return d.get("enabled",true) is bool and d.get("enabled",true)==true and uint_(d.get("hero_xp",85),1,500)
# A catch removes the slot from BattleSim alive. Read the one committed catch/cage tuple;
# this is observation, never a fabricated death and never another payment.
static func same_caged_witness(p:Dictionary,map:String,id:String,slot:String,type:String)->bool:
	var receipt="ordinary:%s:%s:%s:%s"%[map,id,slot,type]
	var last=p.get("ordinary_catch_receipt");var cap=p.get("capture")
	if not last is Dictionary or last.get("v")!=1 or last.get("receipt")!=receipt or last.get("at_win")!=p.get("wins") or not last.get("individual") is String or not cap is Dictionary or not cap.get("cages") is Dictionary:return false
	var row=cap.cages.get(last.individual)
	if not row is Dictionary or row.get("battle_id")!=receipt or not row.get("pet") is Dictionary:return false
	var pet=row.pet;var birth=pet.get("birth6")
	if pet.get("type_id")!=type or pet.get("origin")!="ordinary_local" or not birth is Dictionary or not birth.get("acquired") is Dictionary:return false
	var a=birth.acquired
	return a.get("route")=="ordinary_local" and a.get("type_id")==type and a.get("receipt")==receipt and a.get("avatar")==pet.get("avatar") and str(a.get("avatar","")).begins_with("monster_")
static func bind_win(before:Dictionary,next:Dictionary,map:String,snap:Dictionary,plain:bool)->bool:
	if not plain or snap.get("result")!="win" or not eligible(before):return false
	var step=phase(before)
	if step not in [1,3] or next.get(KEY)!=before[KEY] or map!=ROUTE[0 if step==1 else 1]:return false
	if not permitted_now():return false
	var id=snap.get("battle_id");var prior=before.get("claimed");var after=next.get("claimed")
	if not id is String or id.is_empty() or id.length()>200 or not prior is Array or not after is Array or id in prior or after!=prior+[id] or id in before[KEY].wins:return false
	var pair=[];var ids=[];var units=snap.get("units")
	if not units is Array:return false
	for u in units:
		if not u is Dictionary:return false
		if u.get("side")!="enemy":continue
		if u.get("id") not in ["enemy1","enemy2"] or u.get("id") in ids or u.get("hp")!=0 or not str(u.get("source_appearance","")).begins_with("monster_"):return false
		ids.append(u.id);pair.append(u.get("source_type",""))
	var wanted:Array=before[KEY].types[0 if step==1 else 1].duplicate()
	if ids.size()==1:
		var missing="enemy2" if ids[0]=="enemy1" else "enemy1"
		var missing_type:String=wanted[1 if missing=="enemy2" else 0]
		if not same_caged_witness(before,map,id,missing,missing_type):return false
		pair.append(missing_type)
	pair.sort();wanted.sort()
	if pair!=wanted:return false
	next[KEY].wins.append(id);next[KEY].stage=step+1;return true
func at(p:Dictionary,w:Dictionary,which:int)->bool:
	if which not in [0,1] or facts.is_empty() or not same_route(p):return false
	var cell=facts.guards[which]
	return w.get("external")==true and w.get("engaged")==false and w.get("tour")==false and w.get("source")==src and w.get("map")=="southgate" and w.get("known_travel_domain","") in ["","100"] and w.get("steps_left")==0 and w.get("cell")==cell and w.get("poi_domain")=="100" and w.get("poi_npc_id")==GUARDS[which] and w.get("poi_cell")==cell
func save_step(p:Dictionary,step:int,live:Dictionary,writer:Callable,level_xp:int)->Dictionary:
	if not enabled or not permitted_now() or not eligible(p) or not same_route(p) or phase(p)!=step or not writer.is_valid():return {"ok":false,"message":"当前人物、收据、来源或步骤未通过检查。"}
	var q=p.duplicate(true);var msg=""
	match step:
		0:
			if not fresh_guards() or live.get("map")!="bamboo" or live.get("source")!=src or live.get("tour",true) or not live.get("external",false) or live.get("engaged",true) or live.get("steps_left")!=0:return {"ok":false,"message":"先回到竹林正常探索，再决定是否接下。"}
			q[KEY]={"v":VERSION,"stage":1,"wins":[],"types":facts.types.duplicate(true),"stamp":facts.stamp,"xp":xp};msg="你收下空白兽踪簿。先在竹林打一场普通遭遇。"
		2:
			if not at(p,live,0) or not fresh_guards():return {"ok":false,"message":"未到第一位原守门天将的原格，或本机地图旗标已变。"}
			q[KEY].first_guard=GUARDS[0];q[KEY].stage=3;msg="天将勾出了竹林目击。你的下一个目标是南门的普通双敌。"
		4:
			if not at(p,live,1) or not fresh_guards():return {"ok":false,"message":"未到第二位原守门天将的原格，或本机地图旗标已变。"}
			if not uint_(level_xp,1,1000000) or not uint_(q.get("xp"),0,XPProgress.threshold(q,"hero",int(q.level),level_xp)-1) or not uint_(q.get("level"),1,1000000):return {"ok":false,"message":"人物经验档或成长基线无效，未发奖。"}
			if q.has(XPProgress.KEY):
				var acc=XPProgress.apply_hero(q,int(q[KEY].xp),level_xp,250)
				if not acc.ok:return acc
				q[KEY].xp=acc.accepted
			else:
				var total=int(q.xp)+int(q[KEY].xp);q.level=int(q.level)+int(total/level_xp);q.xp=total%level_xp
			q[KEY].stage=5;q[KEY].last_guard=GUARDS[1];msg="两地兽踪簿已交回：单机委托人物经验 +%d。"%int(q[KEY].xp)
		_:return {"ok":false,"message":"无需再次交接。"}
	var saved=writer.call(q)
	if not saved is Dictionary or not saved.get("ok",false):return {"ok":false,"message":"保存失败，没有登记或发经验。"}
	p[KEY]=q[KEY]
	if step==4:p.xp=q.xp;p.level=q.level
	return {"ok":true,"message":msg}
