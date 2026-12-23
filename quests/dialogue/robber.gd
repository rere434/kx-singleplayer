extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## One source-bound paid dialogue. Both halves use visible F/NPC confirmation.
## The opaque server flag is a string comparison only, never executed or written.
const Reader=preload("res://quests/hunt3557/source.gd")
const Images=preload("res://world/source_reader.gd")
const SQ=preload("res://game/source_quest.gd")
const IDS=["3603"]
const ITEM=""
const KEY="native_dialogue_3603"
const PHYSICAL="5topure05-01"
const MAP="10089"
const BASE="res://rules/robber_dialogue.json"
const LOCAL="user://robber_dialogue.local.json"
var src=Reader.new()
var rules:Dictionary={}
var rows:Dictionary={}
var item_name=""
var why=""
var level_step=100
var _stamp=""
var _policy_path=LOCAL
func _num(n,lo:int,hi:int)->bool:return (n is int or n is float) and is_finite(float(n)) and n==floor(n) and n>=lo and n<=hi
func _bad(msg:String)->bool:why=msg;rows.clear();src.data.clear();return false
func _err(msg:String)->Dictionary:return {"ok":false,"message":msg}
func _rules(path:String)->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not b is Dictionary or b.get("schema")!="kx.local-robber-dialogue/1":return {}
	if path!="" and FileAccess.file_exists(path):
		var f=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return {}
		for k in j.data:
			if k not in ["entry_policy","hero_xp_divisor"]:return {}
			b[k]=j.data[k]
	if b.get("entry_policy") not in ["local_entry","require_original_level","require_original_level_and_3546"] or not _num(b.get("hero_xp_divisor"),1,100000):return {}
	b.local_min_level=1 if b.entry_policy=="local_entry" else 90
	return b
func load_local(base:String,xp_step:int=100,override_path:String=LOCAL)->bool:
	src=Reader.new();src.contract={"id":"3603","legacy":false};src.root=base;src._files.open(base)
	src._codec.root_path=base;src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	rows.clear();why="";_stamp="";level_step=xp_step;_policy_path=override_path;rules=_rules(override_path)
	if rules.is_empty() or not _num(xp_step,1,1000000):return _bad("单机对话规则或升级曲线无效。")
	var r=src._section("ini/Questinfo.dat","quest_id:3603",8*1024*1024)
	for field in SQ.FIELDS:
		if str(r.get(field,"")).is_empty():return _bad("缺少3603原任务字段 "+field)
	if not src.unique_in_other("3603"):return _bad(src.error)
	if r.get("type")!="31" or r.name!="啰嗦的落难强盗" or r.get("lv_min")!="90" or r.get("lv_max")!="300" or r.prequest!="3546" or r.intentamount!="1" or r.get("canaccept")!="0" or r.get("auto")!="2" or r.get("first")!="1" or r.get("rank")!="1" or r.get("sex")!="0" or r.get("map")!="0":return _bad("该版本的原身份、等级、前置或标志不同。")
	var sq=SQ.new();var npc=sq._endpoint(r.beginnpcid)
	if npc!={"name":"落难强盗","id":"4176","map":MAP,"cell":[52,46]} or npc!=sq._endpoint(r.finishnpcid):return _bad("起终NPC与实际原强盗身份不符。")
	if r.intention0!="与[npc 落难强盗 4176 10089 52 46]对话[chk_quest 4979 0 1 1]":return _bad("不解释未知、变化或附加的原服条件。")
	var maprow=src._section("ini/GameMap.dat",MAP,8*1024*1024)
	var rel="map/map/"+PHYSICAL+".dmap";var path=src._files.locate(rel)
	if str(maprow.get("file","")).replace("\\","/").to_lower()!=rel or path.is_empty() or not src._remember(rel,FileAccess.get_sha256(path)):return _bad("原图资料缺失或映射不同。")
	var flag=src._section("ini/MapFlagNPC.ini","4176",8*1024*1024)
	if flag.get("mapid")!=MAP or str(flag.get("pos","")).replace(" ","")!="52,46" or flag.get("tips")!="落难强盗":return _bad("未能核对原强盗旗标。")
	var prize=src._prize(r.prize)
	if prize.is_empty():return _bad("原人物/元婴经验无法分离。")
	r.id="3603";r.start=npc;r.end=npc.duplicate(true);r.orig_xp=prize[0];r.orig_yuan=prize[1];r.actual_xp=floori(float(prize[0])/int(rules.hero_xp_divisor))
	_stamp=JSON.stringify([r.id,r.name,r.beginnpcid,r.finishnpcid,r.intention0,r.intentiondesp,r.content,r.prequest,r.lv_min,r.lv_max,r.prize,rel,src.fingerprints[rel],flag.get("pos")]).sha256_text()
	src.data={"identity":"3603"}
	if not src.is_current():return _bad("原资料在读取期间变化。")
	rows["3603"]=r;return true
func current()->bool:return not _stamp.is_empty() and src.is_current() and _rules(_policy_path)==rules
func _state(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"v":1,"id":"3603","phase":0,"xp":0,"source_stamp":_stamp}
	var a=p[KEY]
	if not a is Dictionary or a.get("v")!=1 or a.get("id")!="3603" or a.get("source_stamp")!=_stamp or not _num(a.get("phase"),1,2) or not _num(a.get("xp"),0,99999999) or (a.phase==1 and a.xp!=0):return {}
	return a
func status(p:Dictionary)->Dictionary:
	if rows.is_empty():return _err(why if why!="" else "原3603对话资料尚未核验。")
	var a=_state(p)
	if a.is_empty() or not _num(p.get("level"),1,9999999) or not _num(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),level_step)-1):return _err("原源签名、等级或委托收据异常；保留旧进度。")
	var phase=int(a.phase);var r=rows["3603"]
	var result={"ok":true,"stage":phase,"total":2,"bag":{},"receipts":[{"id":"3603","xp":int(a.xp),"yuanying":0}] if phase==2 else [],"done":phase==2,"row":r,"accept":phase==0,"destination":r.start}
	if phase<2:
		if rules.entry_policy=="require_original_level_and_3546":result.blocked="原前置3546及4979服务端标志无可证记录；严格模式不开放。"
		elif rules.entry_policy=="require_original_level" and (p.level<90 or p.level>300):result.blocked="本机要求原人物等级90～300。"
	return result
func at_npc(w:Dictionary)->bool:
	if rows.is_empty() or not w.get("external",false) or w.get("tour",false) or w.get("engaged",false) or w.get("source","")!=src.root or w.get("map","")!=PHYSICAL or w.get("known_travel_domain","") not in ["",MAP] or w.get("steps_left",-1)!=0 or w.get("poi_domain","")!=MAP or w.get("poi_npc_id","")!="4176" or w.get("poi_cell",[])!=[52,46]:return false
	var here=w.get("cell",[])
	return here is Array and here.size()==2 and _num(here[0],0,8191) and _num(here[1],0,8191) and maxi(absi(int(here[0])-52),absi(int(here[1])-46))<=1
func advance(p:Dictionary,w:Dictionary,map_id:String,npc:String,cell:Vector2i,expected:int,persist:Callable)->Dictionary:
	var s=status(p)
	if not s.ok:return s
	if not current():return _err("原资料或本机规则发生变化；请重新核验，未改变旧收据。")
	if s.done or s.has("blocked") or s.stage!=expected or not persist.is_valid() or map_id!=MAP or npc!="4176" or cell!=Vector2i(52,46) or not at_npc(w):return _err("须本人站在原强盗身边，对话并按当前步骤确认；不重复结算。")
	var c=p.duplicate(true);var a=_state(c).duplicate(true);var xp=int(s.row.actual_xp) if expected==1 else 0
	if c.has(XPProgress.KEY):
		var acc=XPProgress.apply_hero(c,xp,level_step,250)
		if not acc.ok:return _err(acc.message)
		xp=acc.accepted
	else:
		var total=int(c.xp)+xp;c.level=int(c.level)+floori(float(total)/level_step);c.xp=total%level_step
	if c.level>9999999:return _err("人物等级超出存档范围。")
	a.phase=expected+1;a.xp=xp;c[KEY]=a
	var result=persist.call(c)
	if not result is Dictionary or result.get("ok")!=true:return _err("写档失败；未受领或领经验，可再次确认。")
	p[KEY]=a.duplicate(true);p.level=c.level;p.xp=c.xp
	return {"ok":true,"stage":a.phase,"message":"已听取落难强盗的原委托。关闭本页，再次当面按F继续对话。" if expected==0 else "本机当面对话完成，人物经验 +%d；原服前置/旗标和元婴未写入。"%xp}
