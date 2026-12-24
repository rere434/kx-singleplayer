extends RefCounted
## Local, explicitly non-authoritative reconstruction of caring for the quest's stray.
## The five source items are escrow states, not normal saleable inventory or a sixth pet.
const Master=preload("res://game/pet_master.gd")
const Role=preload("res://game/role_creation.gd")
const Reader=preload("res://world/source_reader.gd")
const KEY="local_hanyunzi_course_v1"
const OVER="user://pet_master_course.local.json"
const BASE="res://rules/pet_master_course.json"
const CRYSTAL="2020283"
const IDS=["","2012596","2012597","2012598","2012599","2012608",""]
const STEPS=["accept","wash","train","first","second","return"]
const NAMES=["","肮脏的小椰子熊","干净的小椰子熊","精神的小椰子熊","饥饿的小椰子熊","吃饱的小椰子熊",""]
const CLUES=["","先带它去洗个澡","沐浴清洗","调教训练","吃过了圣兽魔晶","吃过了两颗圣兽魔晶",""]
var anchors={};var base="";var path="";var sha="";var source_ok=false;var goal_map=false;var why="";var rows={};var pending={};var serial=0
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func keyed(text_:String,key:String)->Dictionary:
	var out={};var active=false;var count=0
	for raw in text_.split("\n",false):
		var l=raw.strip_edges()
		if l.begins_with("["):active=l==("["+key+"]");count+=1 if active else 0
		elif active and l.contains("="):
			var k=l.get_slice("=",0).to_lower()
			if out.has(k):return {}
			out[k]=l.substr(l.find("=")+1)
	return out if count==1 else {}
func anchor_facts(reader)->Dictionary:
	var db=preload("res://runtime/content_db.gd").new();db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var rows_={};for rel in ["ini/MapDestination.ini","ini/GameMap.dat","ini/NpcID.dat"]:
		var fp=reader.locate(rel);if fp=="" or FileAccess.get_size(fp)>2097152:return {}
		var raw=FileAccess.get_file_as_bytes(fp);if raw.is_empty() or raw.has(0):return {}
		rows_[rel]=db._decode(raw,db._utf8_probe(raw))
	var dest=rows_["ini/MapDestination.ini"];var master=keyed(dest,"寒云子");var pupil=keyed(dest,"道童");var map_=keyed(rows_["ini/GameMap.dat"],"11273");var npc=keyed(rows_["ini/NpcID.dat"],"7762")
	if master.get("mapid")!="11273" or master.get("pos")!="64,50" or master.get("npcid")!="0" or master.get("mark")!="寻找寒云子":return {}
	if pupil.get("mapid")!="11273" or pupil.get("pos")!="27,47" or pupil.get("mark")!="寻找小梅子":return {}
	if str(map_.get("file","")).replace("\\","/").to_lower()!="map/map/petsland.dmap" or npc.get("nickname")!="养宠大仙":return {}
	return {"map":11273,"master":[64,50],"pupil":[27,47],"npc_id":0}
static func read_policy_file(path_:String)->Dictionary:
	var f=FileAccess.open(path_,FileAccess.READ);if f==null or f.get_length()>1024:return {}
	var re=RegEx.new();re.compile('^\\{\\s*"allow_local_course"\\s*:\\s*(true|false)\\s*\\}$')
	var m=re.search(f.get_as_text().strip_edges());return {"allow_local_course":m.get_string(1)=="true"} if m!=null else {}
static func policy()->Dictionary:
	var default_=read_policy_file(BASE);if default_.is_empty():return {}
	var dir=DirAccess.open("user://");if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	return read_policy_file(OVER) if FileAccess.file_exists(OVER) else default_
func setup(root_path:String)->bool:
	base=root_path;source_ok=false;rows.clear();anchors.clear();pending.clear();why="";goal_map=false
	var r=Reader.new();r.open(base);path=r.locate("ini/sdb_tsv/ItemType.tsv")
	if base=="" or path=="" or not Master.source_ok(base):why="未能核对本机原职业与物品来源。";return false
	var f=FileAccess.open(path,FileAccess.READ);if f==null or f.get_length()>67108864:return false
	sha=FileAccess.get_sha256(path);if sha.length()!=64:return false
	var lines=f.get_as_text().trim_prefix("\uFEFF").split("\n",false)
	if lines.is_empty():return false
	var head=lines[0].strip_edges().split("\t");var c={}
	for k in ["uID","szName","strDesc","strTypeDesc","uPrice","uEmoneyPrice"]:
		if head.count(k)!=1:return false
		c[k]=head.find(k)
	if c.uID!=0:return false
	for line_ in lines:
		var id=line_.get_slice("\t",0);if id not in IDS and id!=CRYSTAL:continue
		var i=IDS.find(id);var x=line_.trim_suffix("\r").split("\t")
		if id=="" or x.size()!=head.size() or rows.has(id):why="相关原任务物品重复或行不完整。";return false
		if id==CRYSTAL:
			if x[c.szName]!="1800点圣兽魔晶" or not x[c.strDesc].contains("1800点的能量") or x[c.uPrice]!="0" or x[c.uEmoneyPrice]!="0":return false
		elif x[c.szName]!=NAMES[i] or not x[c.strDesc].contains("寒云子") or not x[c.strDesc].contains(CLUES[i]) or x[c.strTypeDesc]!="任务物品":return false
		rows[id]={"name":x[c.szName],"category":x[c.strTypeDesc]}
	if rows.size()!=6:return false
	anchors=anchor_facts(r)
	goal_map=r.locate("map/map/petsland.DMap")!=""
	source_ok=true;return true
func fresh()->bool:return source_ok and sha!="" and FileAccess.get_sha256(path)==sha and Master.source_ok(base)
static func record(p:Dictionary)->Dictionary:
	var owner=Master.owner(p);if owner=="":return {}
	if not p.has(KEY):return {"v":1,"owner":owner,"phase":0,"held":"","paid":0,"uid":""}
	var t=p[KEY];if not t is Dictionary or t.size()!=6 or not Role._exact_int(t.get("v"),1,1) or t.get("owner")!=owner or not Role._exact_int(t.get("phase"),1,6) or not Role._exact_int(t.get("paid"),0,2):return {}
	var k=int(t.phase);if t.get("held")!=IDS[k] or int(t.paid)!=clampi(k-3,0,2) or t.get("uid")!="care-"+owner.sha256_text().left(20):return {}
	return t.duplicate(true)
func data(p:Dictionary)->Dictionary:
	var rec=record(p);if rec.is_empty():return no("照料记录或角色归属不符；原物与已付记录保留。")
	var inventory=p.get("inventory");if not inventory is Dictionary or not Role._exact_int(inventory.get(CRYSTAL,0),0,999999):return no("库存损坏，未动任务物和库存。")
	return {"ok":true,"state":rec,"cfg":policy(),"have_map":goal_map,"source":source_ok,"stock":inventory.get(CRYSTAL,0)}
func preview(p:Dictionary,action:String)->Dictionary:
	var d=data(p);if not d.ok:return d
	if not d.cfg.get("allow_local_course",false):return no("原交接/完成脚本未核。本机照料课程默认关闭。")
	if not source_ok or d.state.phase>=6 or STEPS[int(d.state.phase)]!=action:return no("来源缺失、已交还或步骤不符。")
	if not p.get("inventory") is Dictionary or not Role._exact_int(d.stock,0,999999):return no("库存无法核对。")
	var wants=action in ["first","second"]
	if wants and d.stock<1:return no("需要背包中真实的1800点圣兽魔晶一颗；普通经验球、任务体验装、未加工装备不会代充。")
	var k=int(d.state.phase)+1
	var caption=["接过原任务物品：肮脏的小椰子熊（仅本机照料课程托管，不会变成自己的幻兽）。","给小椰子熊沐浴，检查毛发后换为干净状态。","指导跟随、停步，完成基础调教。","消耗背包1800点圣兽魔晶 ×1；只供任务熊，自己的幻兽不获经验。第一颗后仍饥饿。","再消耗背包1800点圣兽魔晶 ×1；两颗后吃饱。","交还这只吃饱的小椰子熊，结清本机课程。不自动就职、不发成就或经验石。"][k-1]
	return {"ok":true,"phase":k,"held":IDS[k],"cost":1 if wants else 0,"message":caption,"stock":d.stock,"action":action,"who":d.state.owner}
func quote(p:Dictionary,action:String)->Dictionary:
	pending.clear();var q=preview(p,action);if not q.ok:return q
	serial+=1;pending={"before":p.duplicate(true),"q":q.duplicate(true),"serial":serial};return q.merged({"nonce":serial})
func cancel():pending.clear()
func commit(p:Dictionary,nonce:int,writer:Callable)->Dictionary:
	var w=pending;pending={};if w.get("serial",-1)!=nonce or not w.has("before") or p!=w.before or not writer.is_valid():return no("确认已失效，没有改变任务物或魔晶。")
	if not fresh() or preview(p,w.q.action)!=w.q:return no("原资料、库存或本机课程设置已变；重新核对。")
	var n=p.duplicate(true);var t=record(n);var q=w.q
	if q.cost==1:
		if q.stock==1:n.inventory.erase(CRYSTAL)
		else:n.inventory[CRYSTAL]=int(q.stock)-1
		t.paid=int(t.paid)+1
	t.phase=q.phase;t.held=q.held;t.uid="care-"+str(t.owner).sha256_text().left(20);n[KEY]=t
	if record(n).is_empty():return no("课程变更无法核对。")
	var result=writer.call(n)
	if not result is Dictionary or not result.get("ok",false):return no("写档未成功；原任务物及两颗晶的逐次收支不变。")
	p.assign(n);return {"ok":true,"message":q.message}
