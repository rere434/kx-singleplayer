extends RefCounted
## Original navigation service facts are independent of ordinary shops and quests.
## A navigation record is not a proved NPC model or server-side dialogue.
const P=preload("res://world/shop_proof.gd")
const Reader=preload("res://world/source_reader.gd")
const MapProof=preload("res://game/cargo_loss.gd")
const Raw=preload("res://game/raw_collection.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Role=preload("res://game/role_creation.gd")
const Rest=preload("res://game/local_rest.gd")
const DOMAIN="1000"
const SPECS={
	"7316":{"name":"石大郎","section":"矿石加工","kind":1,"cell":[252,269],"note":"与石大郎对话进行矿石加工"},
	"7317":{"name":"林木森","section":"木材加工","kind":2,"cell":[252,276],"note":"与林木森对话进行木材加工"}
}
var parser=P.new()
var source=""
var physical=""
var facts={}
var why=""
var seals={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
func prepare(root:String)->bool:
	source=root;physical="";facts={};seals={};why=""
	if root.is_empty():why="没有原资源。";return false
	physical=parser.source_map(root)
	var version=parser.reader.locate("version.dat")
	if physical.is_empty() or version.is_empty():why="原仙隐城逻辑域或版本未核。";return false
	var vf=FileAccess.open(version,FileAccess.READ)
	if vf==null or vf.get_length()>128 or vf.get_as_text().strip_edges()!="5670":why="仅允许已核5670原源。";return false
	vf.close()
	var destinations=parser._rows(parser._text(parser._load("MapDestination.ini")))
	var npcs=parser._rows(parser._text(parser._load("NpcID.dat")))
	for id in SPECS:
		var sp=SPECS[id];var n=parser._one(npcs,"sect",id);var d=parser._one(destinations,"sect",sp.section)
		# Two independent named source records. Do not reinterpret historical
		# website coordinates as current positions or duplicate same-name rows.
		if n.get("nickname")!=sp.name or d.get("npcid")!=id or d.get("mapid")!=DOMAIN or d.get("type")!="30" or d.get("mark")!=sp.note or parser._cell(str(d.get("pos","")))!=sp.cell:continue
		var matches=0
		for q in destinations:
			if q.get("npcid")==id and q.get("mapid")==DOMAIN:matches+=1
		if matches!=1:continue
		facts[id]={"id":id,"name":sp.name,"section":sp.section,"kind":sp.kind,"cell":sp.cell.duplicate(),"domain":DOMAIN,"physical":physical}
	for name in ["GameMap.dat","MapDestination.ini","NpcID.dat"]:
		if not parser.clocks.has(name):facts.clear();why="原城市服务表缺失或无法读。";return false
		seals["ini/"+name]=parser.clocks[name].duplicate()
	seals["version.dat"]=[version,FileAccess.get_file_as_bytes(version).size(),FileAccess.get_modified_time(version),FileAccess.get_sha256(version)]
	why=("已核%d个5670原加工师导航与NPC名；当前缺主根城图，不能办理。"%facts.size()) if not parser.installed else "已核原主城加工师导航与NPC名；到正确原逻辑域及格点后办理。"
	return not facts.is_empty()
func fresh(deep:bool=false)->bool:
	if source.is_empty() or seals.size()!=4 or facts.is_empty():return false
	var r=Reader.new();r.open(source)
	for rel in seals:
		var s=seals[rel];var path=r.locate(rel)
		if path.is_empty() or path!=s[0] or FileAccess.get_modified_time(path)!=s[2]:return false
		var f=FileAccess.open(path,FileAccess.READ)
		if f==null or f.get_length()!=s[1]:return false
		f.close()
		if deep and FileAccess.get_sha256(path)!=s[3]:return false
	return true
static func visitor(w)->bool:
	return is_instance_valid(w) and w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""
static func maybe_here(w,s:Dictionary)->bool:
	if not is_instance_valid(w) or visitor(w) or not s.get("external",false) or s.get("tour",false) or s.get("engaged",false) or s.get("jumping",false) or s.get("sword_flying",false) or s.get("steps_left",1)!=0 or s.get("known_travel_domain")!=DOMAIN or not MapProof.coords_ok(s.get("cell")):return false
	var foot=Vector2i(int(s.cell[0]),int(s.cell[1]))
	for v in SPECS.values():
		var gap=(foot-Vector2i(v.cell[0],v.cell[1])).abs()
		if gap.x<=1 and gap.y<=1:return true
	return false
func at(w,root:String,deep:bool=true)->Dictionary:
	if root!=source or not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree():return {}
	var s=w.state()
	if not maybe_here(w,s) or s.get("map")!=physical or s.get("source")!=source or not fresh(deep):return {}
	var foot=Vector2i(int(s.cell[0]),int(s.cell[1]));var match_={}
	for d in facts.values():
		var cell=Vector2i(d.cell[0],d.cell[1]);var gap=(foot-cell).abs()
		if gap.x<=1 and gap.y<=1 and w.is_reachable_cell(cell) and (foot==cell or w._can_step(foot,cell)):
			if not match_.is_empty():return {}
			var poi_id=str(s.get("poi_npc_id",""));var poi_domain=str(s.get("poi_domain",""))
			if poi_id!="" and poi_id!=d.id or poi_domain!="" and poi_domain!=DOMAIN:return {}
			match_=d.duplicate(true)
	if match_.is_empty() or s.get("tile_references",0)<=0 or s.get("tile_references")!=s.get("tile_present"):return {}
	match_.foot=[foot.x,foot.y]
	if deep:
		var proof=MapProof.world_proof(w,root,str(s.get("supplement_root","")))
		if proof.is_empty() or proof.domain!=DOMAIN:return {}
		match_.dmap_sha=proof.map_sha;match_.table_sha=proof.table_sha
	return match_
func mark(root:String,domain:String,id:String,cell:Vector2i,physical_:String)->bool:
	if source!=root or domain!=DOMAIN or not facts.has(id) or physical_!=physical or not fresh(false):return false
	return facts[id].cell==[cell.x,cell.y]
static func amount(raw,p:Dictionary,kind:int)->Dictionary:
	var ledger=raw.ledger(p);var parts={}
	if ledger.is_empty() or kind not in [1,2]:return {}
	for id in ledger.cargo:
		if int(raw.raw[id].kind)==kind:parts[id]=int(ledger.cargo[id])
	return parts
func begin(raw,p:Dictionary,w,root:String,expected:Dictionary)->Dictionary:
	var here=at(w,root,true)
	if here.is_empty() or not Compare.same_data(here,expected):return no("已离开原柜台或地图源改变，未加工。")
	if raw==null or raw.source!=root or not raw.fresh() or Rest.owner(p)=="" or raw.ledger(p).is_empty():return no("原生产资料或本机账未核，不动原料。")
	var parts=amount(raw,p,int(here.kind))
	if parts.is_empty():return no("没有该加工师负责的原料。其它原料保留。")
	var detail=[]
	for id in parts:detail.append(str(raw.raw[id].name)+"×"+str(int(parts[id])))
	return {"ok":true,"here":here,"owner":Rest.owner(p),"before":p.duplicate(true),"raw_source":raw.signature,"raw_policy":raw.settings.duplicate(true),"parts":parts,"ms":ceili(float(raw.settings.process_seconds)*1000.),"message":"待加工 "+ "、".join(detail)+"；其余原料保持车辆原状。"}
func finish(raw,p:Dictionary,w,root:String,job:Dictionary)->Dictionary:
	if not job.get("ok",false) or job.get("owner")!=Rest.owner(p) or not Compare.same_data(job.get("before"),p):return no("人物或货物已改变；未加工。")
	var here=at(w,root,true)
	if here.is_empty() or not Compare.same_data(here,job.get("here")) or raw==null or raw.source!=root or raw.signature!=job.get("raw_source") or not Compare.same_data(raw.settings,job.get("raw_policy")) or not Compare.same_data(amount(raw,p,int(here.kind)),job.get("parts")):return no("原柜台、工作点或资料已变；未加工。")
	return raw.process_cargo(p,Rest.now(),int(here.kind))
