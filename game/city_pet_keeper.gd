extends RefCounted
## City NPC's public warehouse. A roster pet moves, never a copy or a newly generated animal.
const KEY="local_city_pet_keeper_v1"
const RULE="res://rules/city_pet_keeper.json"
const OVER="user://city_pet_keeper.local.json"
const CAP=30
const Source=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Capture=preload("res://game/capture_system.gd")
const House=preload("res://game/local_home.gd")
const Journal=preload("res://game/pet_journal.gd")
var birth
var source=""
var anchor=false
var onsite=false
var ticket={}
var serial=0
var bound:Dictionary={}
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(RULE))
	if not b is Dictionary or b.get("schema")!="kx.city-pet-keeper/1" or b.get("slots")!=CAP:return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>1024:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["allow_offsite_test_counter","allow_selected_batch"] or not o[k] is bool:return {}
			b[k]=o[k]
	if not b.get("allow_offsite_test_counter") is bool or not b.get("allow_selected_batch") is bool:return {}
	return b
static func section(reader,codec,rel:String,id:String)->Dictionary:
	var where_=reader.locate(rel)
	if where_=="" or FileAccess.get_size(where_)>8388608:return {}
	var bytes=FileAccess.get_file_as_bytes(where_)
	if bytes.is_empty() or bytes.find(0)>=0:return {}
	var selected=false;var n=0;var row={}
	for l in codec._decode(bytes,codec._utf8_probe(bytes)).split("\n",false):
		var t=l.strip_edges()
		if t.begins_with("[") and t.ends_with("]"):
			selected=t=="["+id+"]"
			if selected:n+=1
		elif selected and t.contains("="):
			var k=t.get_slice("=",0);if row.has(k):return {}
			row[k]=t.substr(t.find("=")+1)
	return row if n==1 else {}
static func npc_identity(base:String)->bool:
	if base=="":return false
	var reader=Source.new();reader.open(base);var c=Codec.new();c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var flag=section(reader,c,"ini/MapFlagNPC.ini","1670");var nav=section(reader,c,"ini/MapDestination.ini","幻兽仓库")
	return flag.get("mapid")=="1000" and flag.get("pos")=="301,235" and str(flag.get("Tips","")).contains("宠物仓库") and nav.get("mapid")=="1000" and nav.get("npcid")=="1670" and nav.get("pos")=="303,238" and section(reader,c,"ini/NpcID.dat","1670").get("Nickname")=="白大姐" and str(section(reader,c,"ini/GameMap.dat","1000").get("File","")).to_lower()=="map/map/centercity03.dmap"
static func at_npc(state:Dictionary,can_talk:bool)->bool:
	return can_talk and state.get("map")=="centercity03" and state.get("external")==true and state.get("poi_domain")=="1000" and state.get("poi_npc_id")=="1670" and state.get("poi_cell")==[301,235]
func open(base:String,ledger,world_state:Dictionary={},can_talk:bool=false)->void:
	source=base;birth=ledger;anchor=npc_identity(base);onsite=at_npc(world_state,can_talk);ticket={};bound={}
static func storage(p:Dictionary)->Dictionary:
	var d=p.get(KEY,{"v":1,"pets":{}})
	if not d is Dictionary or d.size()!=2 or d.get("v")!=1 or not d.get("pets") is Dictionary or d.pets.size()>CAP:return no("公共幻兽仓库数据不完整，原存档不动。")
	var seen={}
	for k in d.pets:
		var pet=d.pets[k];var uid=pet.get("birth6",{}).get("uid") if pet is Dictionary and pet.get("birth6") is Dictionary else null
		if not k is String or k=="" or not uid is String or uid=="" or uid.length()>160 or seen.has(uid):return no("公共仓个体号重复或不完整，不转移。")
		seen[uid]=true
	return {"ok":true,"pets":d.pets}
func access(entry:String)->bool:
	var c=config()
	return anchor and not c.is_empty() and ((entry=="npc" and onsite) or (entry=="offsite" and c.allow_offsite_test_counter))
func make(p:Dictionary,entry:String,op:String,keys_:Array)->Dictionary:
	var cfg=config()
	if not access(entry) or birth==null or Role.get_role(p).is_empty() or not p.get("pets") is Dictionary:return no("未取得原柜台权限或原个体来源；未移动幻兽。")
	if op not in ["deposit","withdraw"] or keys_.is_empty() or keys_.size()>CAP or (keys_.size()>1 and not cfg.allow_selected_batch):return no("没有有效单只或明确多选，未转移任何个体。")
	var store=storage(p);if not store.ok:return store
	var inward=op=="deposit";var bank=store.pets if not inward else p.pets
	if inward and store.pets.size()+keys_.size()>CAP:return no("公共仓最多30只；所选不能全部存下，整笔未动。")
	if inward and p.pets.size()<=keys_.size():return no("保护最后一只随身幻兽，不整队存空。")
	var n=p.duplicate(true);var target={"v":1,"pets":store.pets.duplicate(true)};n[KEY]=target;var seen={};var rows=[]
	for k in keys_:
		if not k is String or k=="" or seen.has(k) or not bank.has(k):return no("选到重复或已移动的个体，整笔未动。")
		seen[k]=true;var pet=bank[k]
		if not pet is Dictionary or pet.get("deployed")!=false or pet.has("field_slot") or pet.has("relief_deputy") or pet.has("relief_first_echelon") or k in ["feed1","starter","pet1","pet2"] or pet.get("origin")=="local_native_starter":return no("请先召回/撤下梯队；开局原生、教学个体和出战位不能寄存。")
		var v=birth.inspect(pet)
		if not v.ok or Journal.proof(pet).is_empty():return no("出生或本机获得收据未核，原个体不动。")
		var office=House.office_move_reason(p,k,inward)
		if office!="":return no(office)
		# Explicit forward-compatible guard; this worker does not own barracks transfer code.
		var camp=p.get("local_pet_barracks_v1",{})
		if not camp is Dictionary or (p.has("local_pet_barracks_v1") and not camp.get("stationed") is Dictionary):return no(Custody.BAD)
		for camp_key in camp.get("stationed",{}):
			var stay=camp.stationed[camp_key]
			if not stay is Dictionary or not stay.get("pet") is Dictionary:return no(Custody.BAD)
			var why_camp=Custody.match_pet(camp_key,stay.pet,k,v.uid,"幻兽兵营")
			if why_camp!="":return no(why_camp)
		var why=Custody.conflict(p,k,v.uid,"roster" if inward else "city",k)
		if why!="":return no(why)
		if not inward:
			var room_=Capture.new().carry_room(n)
			if not room_.ok:return no(str(room_.message)+" 留在原公共仓；整笔未动。")
			n.pets[k]=pet.duplicate(true);target.pets.erase(k)
		else:
			target.pets[k]=pet.duplicate(true);n.pets.erase(k)
		rows.append({"key":k,"uid":v.uid,"name":str(pet.get("name",""))})
	return {"ok":true,"draft":n,"rows":rows,"message":("存入" if inward else "取出")+"下列%d只完整个体：%s？不改变出生、培养、星级和货币。"%[rows.size(),"、".join(rows.map(func(x):return x.name))]}
func quote(p:Dictionary,entry:String,op:String,keys_:Array)->Dictionary:
	cancel();var q=make(p,entry,op,keys_)
	if not q.ok:return q
	serial+=1;bound=p;ticket={"token":serial,"entry":entry,"op":op,"keys":keys_.duplicate(),"rows":q.rows.duplicate(true),"before":p.duplicate(true)}
	return {"ok":true,"token":serial,"message":q.message,"count":q.rows.size()}
func cancel():ticket={};bound={}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if ticket.is_empty() or ticket.token!=token or not is_same(p,bound) or not writer.is_valid():return no("确认已作废，没有转移。")
	var t=ticket;cancel()
	if p!=t.before or not npc_identity(source):return no("档案或柜台原资料已变化，未覆盖。")
	var q=make(p,t.entry,t.op,t["keys"])
	if not q.ok or q.rows!=t.rows:return no("个体/容量/保管条件已改变，未转移。")
	var out=writer.call(q.draft)
	if not out is Dictionary or not out.get("ok",false):return no("保存未成功，全部个体仍在原处。")
	p.assign(q.draft)
	return {"ok":true,"message":"已"+("存入" if t.op=="deposit" else "取出")+" %d 只；公共仓 %d/30。"%[q.rows.size(),p[KEY].pets.size()]}
