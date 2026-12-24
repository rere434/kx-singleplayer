extends RefCounted
## Exact 5670 quest identities and items. No original server composition,
## individual stone drops, stats, or terrain claims are inferred.
const Raw=preload("res://game/disaster_source.gd")
const Pool=preload("res://game/source_encounters.gd")
const Safe=preload("res://runtime/local_path.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Rank=preload("res://game/ascension_authority.gd")
const FACTIONS={
	"green":{"quest":"7893","supervisor":"绿兽监督·小马 6112 11254 48 53","name":"大战妖魂阵【绿兽】","npcs":["神鸡 6113 11255 77 110","牛过 6114 11256 200 159","羊白劳 6115 11256 112 192","白眼狼 6116 11255 76 68","藕兔 6117 11255 117 148","地龙 6118 11257 110 186"],"enemy":[["24200","神鸡","805800","300"],["24201","牛过","806000","301"],["24202","羊白劳","805300","302"],["24203","白眼狼","805900","310"],["24204","藕兔","808300","304"],["24205","地龙","807000","322"],["24206","刺身小丑","224700","147"],["24207","镰刀血蝎","426600","145"],["24208","黄沙饿","225300","153"]]},
	"blue":{"quest":"7894","supervisor":"蓝军监督·大海 6119 11254 52 53","name":"大战妖魂阵【蓝军】","npcs":["白娘娘 6120 11253 40 50","大刀瓜见愁 6121 11251 13 81","蓝面鬼 6122 11253 81 118","鬼道符 6123 11253 96 50","伪陀金刚 6124 11251 100 79","紫玉妖郎 6125 11252 161 49"],"enemy":[["24209","白娘娘","804700","307"],["24210","大刀瓜见愁","806100","309"],["24211","蓝面鬼","808400","611"],["24212","鬼道符","804600","319"],["24213","伪陀金刚","805700","314"],["24214","紫玉妖郎","808500","612"],["24215","骷髅妖僧","300700","451"],["24216","恶神煞","224100","141"],["24217","血煞妖兵","222300","123"]]}
}
const MAPS={"11251":"w-maze01","11252":"w-maze02","11253":"w-maze03","11254":"w-maze04","11255":"w-maze05","11256":"w-maze06","11257":"w-maze02","10300":"barrier-battle","11328":"barrier-battle","11329":"barrier-battle"}
const ITEMS={"2012097":["绿魄石","小马","99","0"],"2012098":["蓝魂石","大海","99","0"],"2012541":["百炼妖魂丹","飞升令·地仙","0","0"],"2012542":["千魂妖莲","飞升令·地仙","0","0"],"2001443":["飞升令·地仙","待渡劫","0","3000361"],"2012547":["二阶师门应劫幡","初级地仙中阶","0","5001375"],"2012548":["三阶师门应劫幡","初级地仙上阶","0","5001376"],"2012549":["四阶师门应劫幡","中级地仙初阶","0","5001377"],"2012550":["五阶师门应劫幡","中级地仙中阶","0","5001378"],"2012551":["六阶师门应劫幡","中级地仙上阶","0","5001379"],"2012552":["七阶师门应劫幡","高级地仙初阶","0","5001380"],"2012553":["八阶师门应劫幡","高级地仙中阶","0","5001381"],"2012554":["九阶师门应劫幡","高级地仙上阶","0","5001382"],"2012684":["妖天灭魂瓶","飞升令·地仙","0","0"],"2012609":["师门应劫幡","第2—9次地仙飞升","0","5001404"]}
var root=""
var signature=""
var pins={}
var candidates={}
var substitutes=[]
var native_pool
var report={}
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
func pin(rel:String)->bool:
	var path=Safe.file(root,rel)
	if path=="" or FileAccess.get_size(path)<1 or FileAccess.get_size(path)>64*1024*1024:return false
	var sha=FileAccess.get_sha256(path)
	if not Rank.valid_sha(sha):return false
	pins[rel]=[path,FileAccess.get_size(path),sha];return true
func model_pin(row:Dictionary)->bool:
	for leaf in Raw.MODEL_FILES:
		if not pin("c3/monster/"+row.look+"/"+leaf):return false
	return true
func current()->bool:
	if signature=="" or pins.is_empty():return false
	for rel in pins:
		var path=Safe.file(root,rel);var prev=pins[rel]
		if path!=prev[0] or FileAccess.get_size(path)!=prev[1] or FileAccess.get_sha256(path)!=prev[2]:return false
	return true
func items()->bool:
	var path=Safe.file(root,"ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>16*1024*1024:return false
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	for k in ["uID","szName","strDesc","ucPackNumLimit","uIDAction"]:
		if h.count(k)!=1:return false
	var found={}
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>65536:return false
		var key=ln.get_slice("\t",0)
		if key not in ITEMS:continue
		var a=ln.split("\t")
		if a.size()!=h.size() or found.has(key):return false
		var q=ITEMS[key]
		if a[h.find("szName")]!=q[0] or not a[h.find("strDesc")].contains(q[1]) or a[h.find("ucPackNumLimit")]!=q[2] or a[h.find("uIDAction")]!=q[3]:return false
		found[key]=true
	return found.size()==ITEMS.size()
func prepare(base:String)->Dictionary:
	root=base;signature="";pins={};candidates={};substitutes=[];native_pool=null;report={"maps":[],"candidates":[],"original_implemented":false}
	if Rank.row_grade(base,11).is_empty():return no("需实际5670原地仙级别来源。")
	for f in ["version.dat","ini/GodLevelType.dat","ini/Questinfo.dat","ini/GameMap.dat","ini/monstertype.ini","ini/EudemonType.ini","ini/sdb_tsv/ItemType.tsv"]:
		if not pin(f):return no("必要原资料缺失或来源歧义："+f)
	if not items():return no("原妖魂兑换道具身份不符。")
	var source=Raw.new();source.root_path=base;source._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var fields=["name","lv_min","beginnpcid","finishnpcid","intentiondesp","intentamount","intention6"]
	for i in 6:fields.append("intention"+str(i))
	var quests=source._rows("ini/Questinfo.dat",["quest_id:7893","quest_id:7894"],fields,4*1024*1024)
	var maps=source._rows("ini/GameMap.dat",MAPS.keys(),["file"],4*1024*1024)
	for id in MAPS:
		var file="map/map/"+MAPS[id]+".dmap"
		if str(maps.get(id,{}).get("file","")).to_lower()!=file:return no("原地图外键不符："+id)
		report.maps.append({"id":id,"dmap":file,"present":Safe.file(base,file)!="","pul":Safe.file(base,"map/puzzle/"+MAPS[id]+".pul")!=""})
	var pool=Pool.new();pool.root_path=base;pool._codec.root_path=base
	pool._codec._cp=source._codec._cp
	var wanted=[];var tids=[]
	for faction in FACTIONS:
		var q=FACTIONS[faction];var row=quests.get("quest_id:"+q.quest,{})
		if row.get("name")!=q.name or row.get("lv_min")!="130" or row.get("beginnpcid")!="["+q.supervisor+"]" or row.get("finishnpcid")!="["+q.supervisor+"]" or row.get("intentamount")!="7" or not str(row.get("intention6","")).contains("[chk_quest "+q.quest+" 1 7 10]"):return no("原妖魂任务行/监督外键不符。")
		for i in 6:
			if not str(row.get("intention"+str(i),"")).contains("[npc "+q.npcs[i]+"][chk_quest "+q.quest+" 1 "+str(i+1)+" 1]"):return no("原妖魂NPC坐标/完成槽不符。")
		for a in q.enemy:wanted.append(a[0]);tids.append(a[2])
	var mons=source._records("ini/monstertype.ini",wanted," ",4*1024*1024)
	var types=source._records("ini/EudemonType.ini",tids,"\t",4*1024*1024)
	for faction in FACTIONS:
		candidates[faction]=[]
		for a in FACTIONS[faction].enemy:
			var m=mons.get(a[0],[]);var t=types.get(a[2],[])
			if m.size()<3 or m[1]!=a[1] or m[2]!=a[2] or t.size()<81 or t[79]!=a[3] or t[80]!=a[3]:return no("原怪物候选/幻兽外形外键不符："+a[1])
			var rec={"monster_id":a[0],"name":a[1],"type_id":a[2],"look":a[3],"avatar":"monster_"+a[3]}
			var valid=pool._check_model(a[3]).ok
			if valid:
				if not model_pin(rec):return no("已验候选模型源变化。")
				candidates[faction].append(rec)
			report.candidates.append({"id":a[0],"name":a[1],"type":a[2],"look":a[3],"model_ok":valid})
	var p=pool.load_local(base);var seen={}
	if p.ok:
		for a in pool.options():
			if seen.has(a.look) or a.second_look!=a.look or a.avatar!="monster_"+a.look:continue
			seen[a.look]=true
			var row={"monster_id":str(a.monster_ids[0]),"name":a.name,"type_id":a.type_id,"look":a.look,"avatar":a.avatar}
			if not model_pin(row):return no("替代原种模型来源已变化。")
			substitutes.append(row)
			if substitutes.size()==6:break
	if substitutes.size()<6:return no("当前本机替代演武至少需要6种完整原模型，本机实际%d。"%substitutes.size())
	native_pool=pool # reuse the real registry already prepared for this exact source
	var keys=pins.keys();keys.sort();var proof=[]
	for k in keys:proof.append(k+":"+pins[k][2])
	signature="\n".join(proof).sha256_text()
	report.substitutes=substitutes.duplicate(true)
	return {"ok":true,"report":report,"message":"原有任务、材料和怪物候选已核；服务器原队伍/掉石/伤害/地形链未证，严格原战不可用，仅开放明确本机替代。"}
func roster(faction:String,count:int,offset:int)->Array:
	if not faction in candidates or count<1 or count>10 or substitutes.size()<6:return []
	var pool=candidates[faction] if candidates[faction].size()>=6 else substitutes
	var q=[]
	for i in count:
		var a=pool[(i+offset)%pool.size()].duplicate(true);a["is_named_candidate"]=pool==candidates[faction];q.append(a)
	return q
