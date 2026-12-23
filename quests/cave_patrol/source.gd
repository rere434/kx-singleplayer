extends "res://quests/hunt3557/source.gd"
## Two explicit contracts, not a general server action/script interpreter.
const PATROLS={
	"3606":{"id":"3606","short":"荧光猫","enemy":"荧光猫","type":"425200","species":"蝴蝶宠","look":"468","template":"23847","previous":"3605"},
	"3607":{"id":"3607","short":"保镖鸡","enemy":"保镖鸡","type":"400200","species":"拔刀鸡","look":"405","template":"23848","previous":"3606"}
}
func load_local(path:String,quest_id:String="3606")->bool:
	root=path;data.clear();error="";face=null;item_icon=null;contract=PATROLS.get(quest_id,{}).duplicate()
	if contract.is_empty():return _fail("不支持的连环委托编号。")
	_files.open(root);_codec.root_path=root
	_codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var q=_section("ini/Questinfo.dat","quest_id:"+quest_id,8*1024*1024)
	for field in SQ.FIELDS:
		if str(q.get(field,"")).is_empty():return _fail("缺少原任务字段："+field)
	var sq=SQ.new();var npc=sq._endpoint(q.beginnpcid)
	if npc.is_empty() or npc!=sq._endpoint(q.finishnpcid) or npc.id!="4176" or npc.map!="10089" or npc.name!="落难强盗":return _fail("受领、交付NPC未能同图同人核实。")
	var tags=sq._tags(q.intention0)
	if q.intentamount!="1" or q.prequest!=contract.previous or tags.size()!=2 or tags[1]!="chk_quest %s 1 1 24"%quest_id or not q.intentiondesp.contains("24只"+str(contract.enemy)) or q.canaccept!="0" or q.auto!="2":return _fail("原前置、计数或目标文本不符，不解释其他条件。")
	var t=str(tags[0]).split(" ",false)
	if t.size()!=5 or t[0]!="map" or t[1]!=contract.enemy or t[2]!=npc.map or not t[3].is_valid_int() or not t[4].is_valid_int():return _fail("目标单位或原地图格不符。")
	var xy=Vector2i(int(t[3]),int(t[4]))
	if xy.x<0 or xy.y<0 or xy.x>8191 or xy.y>8191:return _fail("原目标坐标超出界限。")
	if q.get("lv_min")!="93" or q.get("lv_max")!="300":return _fail("与支持的原等级资格不符。")
	var m=_section("ini/GameMap.dat",npc.map,8*1024*1024)
	if str(m.get("file","")).replace("\\","/").to_lower()!="map/map/5topure05-01.dmap" or _files.locate("map/map/5topure05-01.dmap").is_empty():return _fail("缺无双古洞的实际地图或映射不符。")
	var flag=_section("ini/MapFlagNPC.ini",npc.id,8*1024*1024)
	if flag.get("mapid")!=npc.map or str(flag.get("pos","")).replace(" ","")!="%d,%d"%[int(npc.cell[0]),int(npc.cell[1])] or flag.get("tips")!=npc.name:return _fail("原路标与任务身份、地图或格子未能互证。")
	var identity=_monster_identity()
	if identity.is_empty():return _fail(error)
	if identity.ids!=[contract.template]:return _fail("该怪物名没有唯一对应本段原模板："+str(contract.template))
	var xp=_prize(q.prize)
	if xp.is_empty():return _fail("原奖励缺项；不能发行资金或经验。")
	data={"row":q,"npc":npc,"target":xy,"type":contract.type,"look":contract.look,"template":contract.template,"enemy":contract.enemy,"short":contract.short,"quest_id":quest_id,"needed":24,"physical":"5topure05-01","monster_ids":identity.ids,"presentation":"model" if identity.native else "portrait","hero_xp":xp[0],"yuan_xp":xp[1]}
	return true
