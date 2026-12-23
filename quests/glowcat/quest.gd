extends RefCounted
## First actual part of original 3551; delivery remains unavailable until
## the other original map and proper travel admission are implemented.
const Source=preload("res://quests/hunt3557/source.gd")
const SQ=preload("res://game/source_quest.gd")
const Story=preload("res://game/story_contract.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const KEY="native_glowcat_bottle"
const SCHEMA="kx.glowcat-bottle/1"
const CFG="res://rules/glowcat_bottle.json"
const LOCAL="user://glowcat_bottle.local.json"
const PHYSICAL="5topure05-01"
const TYPE="425200"
const LOOK="468"
const MAP="10089"
const NPC="4176"
const CELL=Vector2i(52,46)
const TARGET=Vector2i(52,42)
const ITEM="2011201"
const RANGE={"local_min_level":[1,300],"drop_chance_bp":[1,10000],"hp":[1,1000000],"mp":[0,1000000],"atk":[1,100000],"def":[0,100000],"spd":[1,100000]}
var src=Source.new()
var facts={}
var rules={}
var root_path=""
var error=""
var stamp=""
var icon:Texture2D
var _active
var _attempt=0
func bad(m:String)->bool:error=m;facts.clear();return false
func err(m:String)->Dictionary:return {"ok":false,"message":m}
func policy()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.get("schema")!=SCHEMA or c.size()!=RANGE.size()+2:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k!="enabled" and not RANGE.has(k):return {}
		c.merge(o,true)
	if not c.get("enabled") is bool:return {}
	for k in RANGE:
		if not Role._exact_int(c.get(k),RANGE[k][0],RANGE[k][1]):return {}
		c[k]=int(c[k])
	return c
func load_local(base:String)->bool:
	cancel();facts.clear();error="";root_path=base;stamp="";icon=null;rules=policy()
	if rules.is_empty():return bad("协调任务本机参数无效。")
	src=Source.new();src.root=base;src._files.open(base);src._codec.root_path=base
	src._codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));src.contract={"id":"3551","legacy":false,"item":ITEM,"item_name":"萤火瓶","enemy":"荧光猫","type":TYPE,"species":"蝴蝶宠","look":LOOK,"template":"23847","face_rel":"data/eudemonface/00468.dds","face_amount":4}
	var q=src._section("ini/Questinfo.dat","quest_id:3551",8*1024*1024)
	var prev=src._section("ini/Questinfo.dat","quest_id:3550",8*1024*1024)
	var field=src._section("ini/Questinfo.dat","quest_id:3556",8*1024*1024)
	var next=src._section("ini/Questinfo.dat","quest_id:3552",8*1024*1024)
	for id in ["3550","3551","3552","3556"]:
		if not src.unique_in_other(id):return bad("原任务编号不唯一。")
	for row in [q,prev,field,next]:
		for k in SQ.FIELDS:
			if str(row.get(k,"")).is_empty():return bad("原任务关键字段缺失。")
		if row.get("type")!="31":return bad("原修真任务类别改变。")
	var sq=SQ.new();var a=sq._endpoint(q.beginnpcid);var b=sq._endpoint(q.finishnpcid)
	if a!={"name":"落难强盗","id":NPC,"map":MAP,"cell":[52,46]} or b!={"name":"金镶玉","id":"4086","map":"2080","cell":[75,66]} or sq._endpoint(prev.finishnpcid)!=a or q.prequest!="3550" or prev.prequest!="3549" or q.lv_min!="87" or q.lv_max!="300" or q.intentamount!="1" or q.intention0!="将萤火瓶带给[npc 金镶玉 4086 2080 75 66][chk_item 1 2011201 1]" or not q.content.contains("荧光猫随身带的萤火瓶"):return bad("原瓶的来路、任务前置或两位原NPC不符。")
	if next.prequest!="3551" or next.beginnpcid!=q.finishnpcid or next.intention0!="将金缕玉衣带给[npc 花花 4175 10089 41 28][chk_item 1 2011202 1]":return bad("原后续任务交接不符。")
	if field.intention0!="收集[map 荧光结晶 10089 52 42][chk_item 1 2011205 5]" or not field.intentiondesp.contains("荧光猫"):return bad("现有原猫任务猎场证据不同。")
	if src._item()!="萤火瓶":return bad("原瓶物品号/名称不唯一。")
	var item_path=src._files.locate("ini/sdb_tsv/ItemType.tsv");var f=FileAccess.open(item_path,FileAccess.READ)
	if not f:return bad("物品表不可读。")
	var h=f.get_line().trim_prefix("\uFEFF").split("\t");var ci=h.find("uID");var ct=h.find("strTypeDesc")
	if ci<0 or ct<0 or h.count("strTypeDesc")!=1:return bad("原物品类别列不唯一。")
	var valid=false
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if ci==0 and not l.begins_with(ITEM+"\t"):continue
		var c=l.split("\t")
		if c.size()<=maxi(ci,ct) or c[ci]!=ITEM:continue
		if valid or c[ct].strip_edges()!="任务物品":return bad("原瓶不是唯一任务物品。")
		valid=true
	f.close()
	if not valid:return bad("原瓶物品类别不能核验。")
	var native=src._monster_identity()
	if native.is_empty():return bad(src.error)
	for n in [a,b]:
		var flag=src._section("ini/MapFlagNPC.ini",n.id,8*1024*1024)
		if flag.get("mapid")!=n.map or flag.get("tips")!=n.name or str(flag.get("pos","")).replace(" ","")!="%d,%d"%n.cell:return bad("原任务NPC标记身份或坐标不符。")
	var inmap=src._section("ini/GameMap.dat",MAP,8*1024*1024);var outmap=src._section("ini/GameMap.dat","2080",8*1024*1024)
	if str(inmap.get("file","")).to_lower()!="map/map/5topure05-01.dmap" or str(outmap.get("file","")).to_lower()!="map/map/newdesert.dmap":return bad("原地图域映射改变。")
	var rel="map/map/5topure05-01.dmap";var p=src._files.locate(rel)
	if p=="" or not src._remember(rel,FileAccess.get_sha256(p)):return bad("原猎场DMAP缺失。")
	var ani=src._section("ani/ItemMinIcon.Ani","Item"+ITEM,8*1024*1024)
	var ir=str(ani.get("frame0","")).replace("\\","/").to_lower()
	if ir=="data/itemminicon/2010175.dds":
		var ip=src._files.locate(ir)
		if ip!="":
			var ih=FileAccess.get_sha256(ip);icon=src._files.texture(ip)
			if icon!=null and not src._remember(ir,ih):return bad("瓶图标发生变化。")
	var prize=src._prize(q.prize)
	if prize.is_empty():return bad("原人物及元婴奖励无法分开读取。")
	facts={"row":q,"start":a,"end":b,"native":bool(native.native),"next":next.name,"hero":prize[0],"yuan":prize[1],"target":TARGET}
	src.data={"identity":"3551"}
	stamp=JSON.stringify([q.name,q.prequest,q.beginnpcid,q.finishnpcid,q.intention0,q.content,q.prize,field.intention0,TYPE,LOOK,ITEM]).sha256_text()
	return src.is_current() or bad("核对时原文件变化。")
func current()->bool:return not facts.is_empty() and src.is_current() and policy()==rules
func predecessor(p:Dictionary)->bool:
	var part=p.get(Story.KEY,{})
	if not part is Dictionary or part.get("version")!=1 or part.get("stage")!=6 or not part.get("bag") is Dictionary or not part.bag.is_empty() or not part.get("receipts") is Array or part.receipts.size()!=3:return false
	for i in 3:
		var r=part.receipts[i]
		if not r is Dictionary or r.get("id")!=Story.IDS[i] or not Role._exact_int(r.get("xp"),0,99999999) or r.get("yuanying")!=0:return false
	return true
func state(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"phase":0,"wins":0,"bag":{}}
	var s=p[KEY]
	if not s is Dictionary or s.size()!=6 or s.get("schema")!=SCHEMA or s.get("stamp")!=stamp or not Yuan.owner_matches(s.get("owner"),Yuan.owner(p)) or not Role._exact_int(s.get("phase"),1,3) or not Role._exact_int(s.get("wins"),0,1000000) or not s.get("bag") is Dictionary:return {}
	if s.phase==1 and not s.bag.is_empty():return {}
	if s.phase==2 and (s.bag.size()!=1 or s.bag.get(ITEM)!=1 or s.wins<1):return {}
	if s.phase==3 and (not s.bag.is_empty() or s.wins<1 or not p.get("native_glowcat_followup") is Dictionary):return {}
	return s
func status(p:Dictionary)->Dictionary:
	if facts.is_empty():return err(error if error!="" else "原资料尚未核对。")
	if not rules.enabled or Role.opening_mode(p)!="adventure" or Yuan.owner(p).is_empty():return err("仅正式角色可办；任务未启用或人物不符。")
	var s=state(p)
	if s.is_empty():return err("任务签名或唯一瓶账本异常，保留原档。")
	var out={"ok":true,"phase":int(s.phase),"wins":int(s.wins),"bag":s.bag.duplicate(),"blocked":""}
	if not predecessor(p):out.blocked="先真正结算3548–3550耳环三段；无奖走访不算。"
	elif not Role._exact_int(p.get("level"),rules.local_min_level,300):out.blocked="未达本机等级门槛。"
	elif out.phase>=2:out.blocked="进入原3551后续现场办理；未核地图之前不发奖、不送衣。"
	return out
func world_ok(w:Dictionary)->bool:
	return w.get("external",false) and not w.get("tour",false) and not w.get("engaged",false) and w.get("source","")==root_path and w.get("map","")==PHYSICAL and w.get("known_travel_domain","") in ["",MAP] and w.get("steps_left",-1)==0
func at_npc(w:Dictionary)->bool:
	var c=w.get("cell",[])
	return world_ok(w) and w.get("poi_domain","")==MAP and w.get("poi_npc_id","")==NPC and w.get("poi_cell",[])==[CELL.x,CELL.y] and c is Array and c.size()==2 and maxi(absi(int(c[0])-CELL.x),absi(int(c[1])-CELL.y))<=1
func at_target(w:Dictionary)->bool:
	return world_ok(w) and w.get("poi_domain","")==MAP and w.get("poi_npc_id","")=="" and w.get("cell",[])==[TARGET.x,TARGET.y] and w.get("poi_cell",[])==[TARGET.x,TARGET.y]
func route(world,p:Dictionary)->bool:
	var s=status(p)
	if not s.ok or s.blocked!="" or s.phase>=2 or not is_instance_valid(world) or not world_ok(world.state()) or not current():return false
	if s.phase==0:return world.navigate_source_quest(MAP,NPC,CELL)
	if not world.is_reachable_cell(TARGET) or not world.move_to_cell(TARGET):return false
	world._apply_poi(MAP,TARGET,"原猫猎场 · 萤火瓶","");return true
func _write(p:Dictionary,phase:int,wins:int,writer:Callable)->Dictionary:
	if not writer.is_valid():return err("无正式存档写入器。")
	var candidate=p.duplicate(true);candidate[KEY]={"schema":SCHEMA,"stamp":stamp,"owner":Yuan.owner(p),"phase":phase,"wins":wins,"bag":{ITEM:1} if phase==2 else {}}
	var r=writer.call(candidate)
	if not r is Dictionary or r.get("ok")!=true:return err("写档失败；保留旧阶段和任务袋。")
	p[KEY]=candidate[KEY].duplicate(true)
	return {"ok":true,"phase":phase,"wins":wins}
func accept(p:Dictionary,w:Dictionary,writer:Callable)->Dictionary:
	var s=status(p)
	if not s.ok or s.blocked!="" or s.phase!=0 or not at_npc(w) or not current():return err("须完成真实前序并与原强盗当面确认。")
	var r=_write(p,1,0,writer)
	if r.ok:r.message="已受领3551。随身袋为空；前往已知原荧光猫猎场战斗取瓶。"
	return r
func begin(book,p:Dictionary,w:Dictionary,seed_value:int)->Dictionary:
	var s=status(p)
	if not s.ok or s.blocked!="" or s.phase!=1 or _active!=null or not at_target(w) or not current() or s.wins>=1000000:return err("须受领后到原猫猎场停稳，不能重复开战。")
	var c=Book.new();book.snapshot_for_battle(c)
	if c.encounter.units.size()!=6:return err("出战编队不适用。")
	for i in [4,5]:
		var en:Dictionary=c.encounter.units[i]
		for k in ["hp","mp","atk","def","spd"]:en[k]=rules[k]
		en.name="荧光猫";en.source_type=TYPE;en.source_appearance=("monster_" if facts.native else "face_")+LOOK;en.skills=[]
		c.encounter.enemy_auto[en.id]=["attack"]
	if not c._validate_encounter(c.encounter,c.catalog).is_empty():return err("任务编队校验失败。")
	var sim=Sim.new().setup(c);sim.start(p.duplicate(true),seed_value);sim.battle_id=""
	_active=sim;_attempt=s.wins
	var ids={};for id in sim.units:ids[id]=sim.units[id].source_appearance
	return {"ok":true,"sim":sim,"avatars":ids,"portrait":src.face if not facts.native else null,"message":"3551 · 击败原荧光猫，有本机可配概率取得唯一萤火瓶。"}
func settle(p:Dictionary,sim,writer:Callable)->Dictionary:
	var s=status(p)
	if not s.ok or s.blocked!="" or s.phase!=1 or _active==null or sim!=_active or s.wins!=_attempt or not current():return err("非本次未结任务战，或源／规则已变化。")
	if sim.result=="lose":cancel();return {"ok":true,"message":"此战败退，无瓶；任务可继续。"}
	if sim.result!="win" or sim.battle_id!="":return err("尚无真实任务胜利。")
	var defeated=0
	for u in sim.units.values():
		if u.side=="enemy":
			if u.source_type!=TYPE or u.hp!=0:return err("非目标原猫已击败。")
			defeated+=1
	if defeated!=2:return err("任务双敌数不同。")
	var n=s.wins+1
	var h=JSON.stringify([Yuan.owner(p),stamp,n]).sha256_text()
	var got=h.substr(0,8).hex_to_int()%10000<int(rules.drop_chance_bp)
	var r=_write(p,2 if got else 1,n,writer)
	if r.ok:
		cancel();r.message="真正获得萤火瓶×1。任务袋保存，原沙漠交付尚未开放。" if got else "本场未取得萤火瓶；可继续原猫猎场。"
	return r
func cancel()->void:_active=null;_attempt=0
