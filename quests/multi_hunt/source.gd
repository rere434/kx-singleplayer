extends RefCounted
## Separate source proof of original hunt targets and original receiving NPC.
## Missing receiving map never invalidates the target census, nor opens a task.
const Source=preload("res://quests/hunt3557/source.gd")
const SQ=preload("res://game/source_quest.gd")
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Travel=preload("res://game/local_travel.gd")
const TARGETS={
	"3558":[{"template":"23847","enemy":"荧光猫","type":"425200","species":"蝴蝶宠","look":"468"},{"template":"23848","enemy":"保镖鸡","type":"400200","species":"拔刀鸡","look":"405"}],
	"3559":[{"template":"23849","enemy":"鲶鱼精","type":"101000","species":"鲶鱼卫","look":"478"}]
}
const NPC={"id":"4160","name":"洞外仙","map":"2080","cell":[103,166]}
const CAVE="10089"
const POINT=Vector2i(51,61)
const DESERT="newdesert"
const FIELD="5topure05-01"
const KEYS=["type","name","canaccept","lv_min","lv_max","rank","auto","first","prequest","map","sex","beginnpcid","finishnpcid","prize","intentiondesp","intentamount","intention0","intention1","content","synopsis"]
var source=Source.new()
var root_path=""
var extra_path=""
var data={}
var targets=[]
var readers=[]
var terrains={}
var issues=[]
var target_issues=[]
var entry_issues=[]
var admitted={}
var stamp=""
func _fail(m:String)->bool:issues.append(m);return false
func _read_identity(r,rel:String,dest:Array)->bool:
	var path=r.locate(rel);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>256*1024*1024:dest.append("缺原实体图 "+rel);return false
	f.close()
	if not source._remember(rel,FileAccess.get_sha256(path)):dest.append("无法核对原地图源SHA");return false
	return true
func _terrain(reader,physical:String,cell:Vector2i,problems:Array)->bool:
	var rel="map/map/"+physical+".dmap"
	if not _read_identity(reader,rel,problems):source.fingerprints[rel]="";return false
	var t=Terrain.new();t.begin(reader,physical)
	while t.phase=="checking":t.step(256,100000)
	if t.phase!="ready" or not t.unchanged():problems.append("原图 "+physical+"："+t.why);return false
	terrains[physical]=t
	if Travel.path(t.raw,t.start,cell).is_empty():problems.append("原目标格不可达："+physical+" "+str(cell));return false
	return true
func load_local(path:String,extra:String,id:String,a:Dictionary)->bool:
	root_path=path;extra_path=extra;admitted=a.duplicate(true);data.clear();targets.clear();readers.clear();terrains.clear();issues.clear();target_issues.clear();entry_issues.clear();stamp=""
	if not TARGETS.has(id):return _fail("不支持的原多目标任务编号。")
	source=Source.new();source.contract={"id":id,"legacy":false};source.root=path;source._files.open(path);source._codec.root_path=path;source._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var q=source._section("ini/Questinfo.dat","quest_id:"+id,8*1024*1024)
	for k in SQ.FIELDS:
		if str(q.get(k,"")).is_empty():return _fail("原任务缺字段："+k)
	if not source.unique_in_other(id):return _fail(source.error)
	for k in q:
		if k not in KEYS:return _fail("未知原任务字段："+k)
	var sq=SQ.new();var t=TARGETS[id]
	if q.get("type")!="31" or q.get("canaccept")!="0" or q.get("rank")!="1" or q.get("auto")!="2" or q.get("first")!="1" or q.prequest!="3546" or q.get("map")!="0" or q.get("sex")!="0" or q.lv_min!="90" or q.lv_max!="300" or q.intentamount!=str(t.size()) or sq._endpoint(q.beginnpcid)!=NPC or sq._endpoint(q.finishnpcid)!=NPC or (q.has("intention1")!=(t.size()==2)):return _fail("原等级、起终NPC、目标数和前置不符。")
	if id=="3558" and (not q.intentiondesp.contains("荧光猫和保镖鸡各20只")):return _fail("原双目标数量正文不符。")
	if id=="3559" and not q.intentiondesp.contains("20只鲶鱼卫"):return _fail("鲶鱼精原任务物种交叉指向缺失。")
	for i in t.size():
		var d:Dictionary=t[i].duplicate()
		if q.get("intention"+str(i))!="战胜[map %s 10089 51 61][chk_quest %s 1 %d 20]"%[d.enemy,id,i+1]:return _fail("原第%d目标、模板名、数量或字面条件不符。"%(i+1))
		var ss=Source.new();d.merge({"legacy":false,"face_amount":4,"face_rel":"data/eudemonface/%05d.dds"%int(d.look)})
		ss.contract=d;ss.root=path;ss._files.open(path);ss._codec.root_path=path;ss._codec._cp=source._codec._cp
		var native=ss._monster_identity()
		if native.is_empty():target_issues.append(d.enemy+"："+ss.error);continue
		ss.data={"identity":d.template}
		if not ss.is_current():target_issues.append(d.enemy+"：原目标源发生变化");continue
		d["needed"]=20;d["presentation"]="model" if native.native else "portrait";d["face"]=ss.face
		targets.append(d);readers.append(ss)
	var prize=source._prize(q.prize)
	if prize.is_empty():return _fail("原人数/元婴经验不能严格拆分。")
	var r=Reader.new();r.open(path,extra)
	var flag=source._section("ini/MapFlagNPC.ini","4160",8*1024*1024)
	if flag.get("mapid")!=NPC.map or flag.get("tips")!=NPC.name or str(flag.get("pos","")).replace(" ","")!="103,166":entry_issues.append("原洞外仙旗标或格点不符。")
	var c=source._section("ini/GameMap.dat",CAVE,8*1024*1024);var e=source._section("ini/GameMap.dat",NPC.map,8*1024*1024)
	if str(c.get("file","")).replace("\\","/").to_lower()!="map/map/"+FIELD+".dmap":target_issues.append("古洞原逻辑域映射不同。")
	else:_terrain(r,FIELD,POINT,target_issues)
	if str(e.get("file","")).replace("\\","/").to_lower()!="map/map/"+DESERT+".dmap":entry_issues.append("沙漠原逻辑域映射不同。")
	else:_terrain(r,DESERT,Vector2i(103,166),entry_issues)
	if a.get(CAVE)!=FIELD or a.get(NPC.map)!=DESERT:entry_issues.append("目标或受领图尚未取得正常本机入口。")
	data={"id":id,"row":q,"hero_xp":prize[0],"yuan_xp":prize[1],"physical":FIELD,"entry":DESERT,"target":POINT}
	stamp=JSON.stringify([id,q.content,q.intention0,q.get("intention1",""),q.intentiondesp,q.beginnpcid,q.finishnpcid,q.prequest,q.prize,q.lv_min,q.lv_max,t,source.fingerprints.get("map/map/"+FIELD+".dmap",""),source.fingerprints.get("map/map/"+DESERT+".dmap","")],"",true).sha256_text()
	source.data={"identity":id}
	if not source.is_current():issues.append("原表或原地图在核对期间变化。")
	return issues.is_empty() and target_issues.is_empty() and entry_issues.is_empty() and targets.size()==t.size()
func readiness()->Dictionary:
	var n=TARGETS.get(data.get("id",""),[]).size()
	return {"targets_ready":not data.is_empty() and issues.is_empty() and target_issues.is_empty() and targets.size()==n,"entry_ready":not data.is_empty() and issues.is_empty() and entry_issues.is_empty(),"target_issues":target_issues.duplicate(),"entry_issues":entry_issues.duplicate(),"issues":issues.duplicate()}
func fresh()->bool:
	var s=readiness()
	if not s.targets_ready or not s.entry_ready or not source.is_current():return false
	for q in readers:
		if not q.is_current():return false
	for terrain in terrains.values():
		if not terrain.unchanged():return false
	return true
func match_domain(w:Dictionary,logical:String,physical:String)->bool:
	var arrive=str(w.get("known_travel_domain",""))
	return w.get("external",false) and not w.get("tour",false) and not w.get("engaged",false) and w.get("steps_left",-1)==0 and w.get("source","")==root_path and str(w.get("supplement_root","")).replace("\\","/").trim_suffix("/")==extra_path.replace("\\","/").trim_suffix("/") and w.get("map","")==physical and (arrive==logical or (arrive=="" and admitted.values().count(physical)==1))
