extends RefCounted
## Actual personal storage, not the silver balance, pet keeper, VIP warehouse, or a second inventory.
const KEY="local_personal_item_depot_v1"
const Gear=preload("res://game/accessory_catalog.gd")
const Add=preload("res://game/addition_state.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Role=preload("res://game/role_creation.gd")
const Source=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const DEEP=["version.dat","ini/Helptxt.ini","ini/MapFlagNPC.ini","ini/MapDestination.ini","ini/NpcID.dat","ini/GameMap.dat","ini/EquipmentName.ini","ini/sdb_tsv/ItemType.tsv"]
const Armor=preload("res://game/local_armor.gd")
const Robe=preload("res://game/local_robe.gd")
const WEAR_TYPES=["131","132","133","134","135","136","160","161","180","181"]
const Expand=preload("res://game/personal_depot_expansion.gd")
const Tabs=preload("res://game/personal_depot_tabs.gd")
const Wpn=preload("res://game/personal_depot_weapon.gd")
const Native=preload("res://game/personal_depot_native_grade.gd")
const OPTION_FILES=["ini/shop.dat","ini/skin/default/GUI.ini","ani/Control.Ani","ini/WeaponSkillName.ini"]
# Single-root cache of verified table facts only; no transactions, player inventory,
# live world, pending tickets or texture objects cross between windows.
static var last_catalog={}
static var last_native=null
var native=null
var native_attempted=false
var cache_hit=false
const BASE_SLOTS=40
const BASE="res://rules/personal_item_depot.json"
const LOCAL="user://personal_item_depot.local.json"
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.get("schema")!="kx.personal-item-depot/1":return {}
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>2048:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["allow_deposit","admission_limit"]:return {}
			c[k]=o[k]
	if not c.get("allow_deposit") is bool or not Add.number(c.get("admission_limit"),1,BASE_SLOTS):return {}
	return c
var root=""
var source=Source.new()
var records={}
var names={}
var max_wear={}
var art={}
var wear_sources=[]
var wear_notice=""
var weapon_files={}
var last_error=""
var pending={}
var who:Dictionary={}
var serial=0
static func no(text:String)->Dictionary:return {"ok":false,"message":text}
static func block(text:String,id:String)->String:
	var selected=false;var hits=0;var lines=PackedStringArray()
	for l in text.split("\n",false):
		var t=l.strip_edges()
		if t.begins_with("[") and t.ends_with("]"):
			selected=t=="["+id+"]"
			if selected:hits+=1
		elif selected:lines.append(t)
	return "\n".join(lines) if hits==1 else ""
static func kv(s:String,key:String)->String:
	var hits=0;var value=""
	for l in s.split("\n",false):
		if l.begins_with(key+"="):hits+=1;value=l.substr(key.length()+1)
	return value if hits==1 else ""
func stop_(s:String)->bool:last_error=s;records={};names={};return false
func _catalog_stamp(reader)->Dictionary:
	var snapshot={}
	for rel in DEEP+OPTION_FILES:
		var path=reader.locate(rel)
		if path=="":
			if rel in DEEP:return {}
			snapshot[rel]=[];continue
		var n=FileAccess.get_size(path)
		var limit=33554432 if rel.ends_with(".tsv") else (4194304 if rel.ends_with(".Ani") else 8388608)
		if n<1 or n>limit:return {}
		var digest=FileAccess.get_sha256(path)
		if digest.length()!=64:return {}
		snapshot[rel]=[path,n,FileAccess.get_modified_time(path),digest]
	return snapshot
func open(base:String)->bool:
	root=base;source.open(base);last_error="";records={};names={};max_wear={};art={};wear_sources=[];wear_notice="";weapon_files={};cancel()
	cache_hit=false;native=null;native_attempted=false
	var sig=_catalog_stamp(source)
	if not sig.is_empty() and last_catalog.get("root") == root and last_catalog.get("stamp")==sig:
		records=last_catalog.records.duplicate(true);names=last_catalog.names.duplicate();max_wear=last_catalog.max_wear.duplicate();art=last_catalog.art.duplicate();wear_sources=last_catalog.wear_sources.duplicate(true);wear_notice=last_catalog.wear_notice;weapon_files=last_catalog.weapon_files.duplicate(true)
		if art.get("gui",false):art.bg_present=source.locate(art.bg_path)!=""
		cache_hit=true;return true
	last_catalog={}
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"));var rows={}
	for rel in DEEP:
		var path=source.locate(rel);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not f or f.get_length()<1 or f.get_length()>(33554432 if rel.ends_with(".tsv") else 8388608):return stop_("原物仓资料缺失或超限："+rel)
		var bytes=f.get_buffer(f.get_length());f.close();records[rel]=[path,bytes.size(),FileAccess.get_modified_time(path),FileAccess.get_sha256(path)]
		if rel in ["ini/Helptxt.ini","ini/MapFlagNPC.ini","ini/MapDestination.ini","ini/NpcID.dat","ini/GameMap.dat"]:rows[rel]=codec._decode(bytes,codec._utf8_probe(bytes))
		elif rel=="version.dat" and bytes.get_string_from_ascii().strip_edges()!="5670":return stop_("物仓资料版本不是本阶段已核的5670。")
	var h=block(rows["ini/Helptxt.ini"],"18")
	for phrase in ["40格物品","最多可扩展至90格","仓库老板","装备或道具","从背包拖放到仓库","单击想要取回的物品"]:
		if not h.contains(phrase):return stop_("5670仓库容量或存取条款有变。")
	var flag=block(rows["ini/MapFlagNPC.ini"],"914");var nav=block(rows["ini/MapDestination.ini"],"仓库");var gm=block(rows["ini/GameMap.dat"],"1000")
	if kv(flag,"mapid")!="1000" or kv(flag,"pos")!="301,266" or kv(flag,"Tips")!="可存取物品和金钱" or kv(flag,"ani")!="NPCIco_DepotIco" or kv(nav,"npcid")!="0914" or kv(nav,"mapid")!="1000" or kv(nav,"pos")!="304,266" or kv(block(rows["ini/NpcID.dat"],"914"),"Nickname")!="秦老板" or kv(gm,"File").replace("\\","/").to_lower()!="map/map/centercity03.dmap":return stop_("秦老板的NPC身份、图域或两份独立坐标不同，未启用。")
	var g=Gear.read_external(base)
	if not g.ok:return stop_(g.message)
	for id in g.items:
		names[id]=str(g.items[id].szName);max_wear[id]=Add.wear_cap(g.items[id])
	# Do not require an optional merchant file in order to recover an old jewelry-only depot.
	var optional=source.locate("ini/shop.dat")
	if optional!="":
		for merch in [Armor.new(),Robe.new()]:
			if not merch.load_local(base):
				wear_notice+=" "+str(merch.merchant()[2])+"未核。";continue
			var ids_ok=merch.ids.size()==(24 if merch is Robe else 16)
			for id in merch.ids:
				if not wearable_id(id) or not str(id).left(3) in merch.categories():ids_ok=false
			if not ids_ok:wear_notice+=" 原普通货位不一致。";continue
			wear_sources.append(merch.sources[0].duplicate(true))
			for id in merch.ids:
				var row=merch.rows[id]
				if row.reason=="" and Add.wear_cap(row)>0:
					names[id]=row.name;max_wear[id]=Add.wear_cap(row)
	else:wear_notice=" 本机缺原普通服装/防具店表。"
	if not sig.is_empty() and not sig.get("ini/shop.dat",[]).is_empty() and not sig.get("ini/WeaponSkillName.ini",[]).is_empty():
		var wpns=Wpn.validate(source,codec)
		if wpns.size()==56:
			for id in wpns:names[id]=wpns[id][0];max_wear[id]=wpns[id][1]
			for rel in ["ini/shop.dat","ini/WeaponSkillName.ini"]:weapon_files[rel]=sig[rel].duplicate()
	var gp=source.locate("ini/skin/default/GUI.ini");var ap=source.locate("ani/Control.Ani")
	if gp!="" and ap!="" and FileAccess.get_size(gp)<=8388608 and FileAccess.get_size(ap)<=4194304:
		var gb=FileAccess.get_file_as_bytes(gp);var ab=FileAccess.get_file_as_bytes(ap);var gui=codec._decode(gb,codec._utf8_probe(gb));var ani=codec._decode(ab,codec._utf8_probe(ab));var bg=block(gui,"0-161");var cells=block(gui,"161-1625")
		if kv(bg,"AniSection")=="Depot_DialogDepotBG" and kv(bg,"w")=="250" and kv(bg,"h")=="371" and kv(cells,"x")=="21" and kv(cells,"y")=="145" and kv(cells,"w")=="206" and kv(cells,"h")=="171" and kv(block(gui,"161-1667"),"Helpid")=="18":
			var path=kv(block(ani,"Depot_DialogDepotBG"),"Frame0").replace("\\","/").to_lower()
			if path=="data/interface/depot/dialogdepot.dds":art={"gui":true,"bg_path":path,"bg_present":source.locate(path)!=""}
	# Only cache stable sources. A second fresh reader also re-resolves clear-directory
	# precedence/case/link changes made while the first parse was running.
	if not sig.is_empty():
		var fresh=Source.new();fresh.open(base)
		if _catalog_stamp(fresh)!=sig:return stop_("存放资料在读取时发生变化，请重开。")
		last_catalog={"root":root,"stamp":sig,"records":records.duplicate(true),"names":names.duplicate(),"max_wear":max_wear.duplicate(),"art":art.duplicate(),"wear_sources":wear_sources.duplicate(true),"wear_notice":wear_notice,"weapon_files":weapon_files.duplicate(true)}
	return true
func current(deep:bool)->bool:
	if profiles_invalid():return false
	var resolver=Codec.new();resolver.root_path=root
	# Only the extra shop source must be rechecked here: shared item/category tables are already in DEEP.
	if not wear_sources.is_empty():
		var e=wear_sources[0];var file=resolver._safe_file(e[4]) if deep else source.locate("ini/shop.dat")
		if file!=e[0] or FileAccess.get_size(file)!=int(e[2]) or FileAccess.get_modified_time(file)!=int(e[1]) or deep and FileAccess.get_sha256(file)!=str(e[3]):return false
	for rel in weapon_files:
		if rel=="ini/shop.dat" and not wear_sources.is_empty():continue # checked above
		var e=weapon_files[rel];var file=resolver._safe_file(Array(rel.split("/"))) if deep else source.locate(rel)
		if file!=e[0] or FileAccess.get_size(file)!=int(e[1]) or FileAccess.get_modified_time(file)!=int(e[2]) or deep and FileAccess.get_sha256(file)!=str(e[3]):return false
	for rel in records:
		var e=records[rel];var file=resolver._safe_file(Array(rel.split("/"))) if deep else source.locate(rel)
		if file!=e[0] or FileAccess.get_size(file)!=int(e[1]) or FileAccess.get_modified_time(file)!=int(e[2]) or deep and FileAccess.get_sha256(file)!=str(e[3]):return false
	return true
func profiles_invalid()->bool:return names.size()<17 or records.size()!=DEEP.size()
static func onsite(w:Dictionary,can_talk:bool)->bool:
	var feet=w.get("cell")
	return can_talk and w.get("map")=="centercity03" and w.get("known_travel_domain")=="1000" and w.get("external")==true and w.get("tour",true)==false and w.get("engaged",true)==false and w.get("steps_left",-1)==0 and w.get("poi_domain")=="1000" and w.get("poi_npc_id")=="914" and w.get("poi_cell")==[301,266] and feet is Array and feet.size()==2 and Add.number(feet[0],300,302) and Add.number(feet[1],265,267)
static func owner(p:Dictionary)->Array:
	var r=Role.get_role(p)
	return [str(r.name),str(int(r.school_id)),str(int(r.leader)),str(r.starter_type)] if not r.is_empty() else []
static func wearable_id(id)->bool:
	return id is String and id.length()==6 and id.left(3) in WEAR_TYPES and id.right(3) in ["000","010","020","030"]
static func is_worn(p:Dictionary,id:String)->bool:
	if preload("res://game/second_weapon_guard.gd").held(p,id):return true
	# A later/corrupt reserve registration must not allow the same high
	# weapon to cross into the warehouse even though current Alt+X is narrow.
	if Wpn.custody_candidate(id) and p.has("singleplayer_second_weapon_slot_v1"):
		var reserve=p["singleplayer_second_weapon_slot_v1"]
		if not reserve is Dictionary or reserve.get("item")==id:return true
	for key in ["equipment_slots",Armor.KEY]:
		var slots=p.get(key,{})
		if not slots is Dictionary or id in slots.values():return true
		for k in slots:
			if not slots[k] is String:return true
	if not p.get("singleplayer_right_hand","") is String or p.get("singleplayer_right_hand","")==id:return true
	return not p.get("equipped","") is String or p.get("equipped","")==id
static func plain_mark(m)->bool:
	if not m is Dictionary or m.size()!=4 or not Add.number(m.get("uid"),1,999999999) or not Add.number(m.get("rank"),0,0) or not Add.number(m.get("points"),0,0) or not Add.number(m.get("wear"),0,100000):return false
	return true
static func state(p:Dictionary)->Dictionary:
	var o=owner(p);var a=Add.inspect(p);var paired=Pair.inspect(p)
	if o.is_empty() or a.is_empty() or paired.is_empty() or not p.get("inventory") is Dictionary:return {}
	var capacity=Expand.cap(p);if capacity<40:return {}
	var st=p.get(KEY,{"schema":1,"owner":o,"rev":0,"slots":{}})
	if not st is Dictionary or st.size()!=4 or st.get("schema")!=1 or st.get("owner")!=o or not Add.number(st.get("rev"),0,2147483647) or not st.get("slots") is Dictionary or st.slots.size()>capacity:return {}
	var occupied={};var weapons={}
	for m in a.pieces.values():
		if occupied.has(int(m.uid)):return {}
		occupied[int(m.uid)]=true
		var donor=m.get("advanced_add",{}).get("promotion",{}).get("donor_uid",0)
		if int(donor)>0:
			if occupied.has(int(donor)):return {}
			occupied[int(donor)]=true
	for j in paired.pieces.values():
		if occupied.has(int(j.uid)):return {}
		occupied[int(j.uid)]=true
		var donor=j.get("mark",{}).get("advanced_add",{}).get("promotion",{}).get("donor_uid",0)
		if int(donor)>0:
			if occupied.has(int(donor)):return {}
			occupied[int(donor)]=true
	for idx in st.slots:
		var item=st.slots[idx]
		if not idx is String or not idx.is_valid_int() or idx!=str(int(idx)) or not Add.number(int(idx),1,capacity) or not item is Dictionary or item.size()!=2 or not Native.candidate(item.get("id")) or (not plain_mark(item.get("mark")) and not Native.shape(p,item.id,item.mark)):return {}
		if Wpn.custody_candidate(item.id):
			if weapons.has(item.id) or not Wpn.custody_issued(p,item.id,int(item.mark.uid)) or not Add.number(p.inventory.get(item.id,0),0,0):return {}
			weapons[item.id]=true
		var uid=int(item.mark.uid)
		if uid>=int(a.next) or occupied.has(uid):return {}
		occupied[uid]=true
		var donor=int(item.mark.get("advanced_add",{}).get("promotion",{}).get("donor_uid",0))
		if donor>0:
			if occupied.has(donor) or donor>=int(a.next):return {}
			occupied[donor]=true
	return st
static func blocked(p:Dictionary)->bool:
	for key in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(key) and not ((p[key] is Dictionary or p[key] is Array) and p[key].is_empty()):return true
	return false
func cancel():pending={};who={}
func ensure_native(p:Dictionary,extra:String="")->void:
	# Retain the fast common path: an ordinary character with no enhanced or
	# higher-grade inventory/warehouse never loads the full secondary catalog.
	var ids={};var a=Add.inspect(p);var bank=p.get(KEY,{})
	if a.is_empty() or not p.get("inventory") is Dictionary or not bank is Dictionary or not bank.get("slots",{}) is Dictionary:return
	for id in p.inventory:
		if id is String and Native.candidate(id) and (not names.has(id) or (a.get("pieces",{}).has(id) and not plain_mark(a.pieces[id]) and (native==null or not native.rows.has(id)))):ids[id]=true
	for item in bank.get("slots",{}).values():
		if item is Dictionary and Native.candidate(item.get("id")) and (not names.has(item.id) or (not plain_mark(item.get("mark")) and (native==null or not native.rows.has(item.id)))):ids[item.id]=true
	if extra!="" and Native.candidate(extra) and not names.has(extra):ids[extra]=true
	if ids.is_empty():return
	if native==null:
		if native_attempted:return # missing/partial source does not retry on hover
		native_attempted=true
		if last_native!=null and last_native.root==root and last_native.reusable():
			# Share only already verified immutable rows, never an old window's
			# per-transaction child proof after its source might have changed.
			native=Native.new();native.root=root;native.proof=last_native.proof;native.rows=last_native.rows.duplicate(true)
		else:
			var n=Native.new()
			if not n.load_source(root):return
			native=n
			if n.reusable():
				last_native=Native.new();last_native.root=root;last_native.proof=n.proof;last_native.rows=n.rows.duplicate(true)
	for id in ids:
		if native.row_current(id,false):
			var row=native.rows[id]
			names[id]=str(row.get("szName",row.get("name",id)));max_wear[id]=Add.wear_cap(row)
func options(p:Dictionary)->Array:
	var st=state(p);var opts=[]
	if not st.is_empty():ensure_native(p)
	if st.is_empty():return opts
	for id in names:
		if not Add.number(p.inventory.get(id),1,999999):continue
		if not Wpn.custody_candidate(id) or Wpn.custody_issued(p,id,int(Add.record(p,id).get("uid",0))):opts.append(id)
	return opts
func prepare(p:Dictionary,op:String,id:String,idx:int)->Dictionary:
	if not current(false):return no("原资料变化，未存取。")
	var st=state(p);var a=Add.inspect(p);var c=p.duplicate(true);var cfg=config()
	if cfg.is_empty():return no("物仓调参无效，请先恢复设置。")
	if st.is_empty() or st.rev>=2147483647 or blocked(p):return no("人物、背包、物仓、锁定或UID记录异常，不转移。")
	if not Add.number(idx,1,Expand.cap(p)):return no("仓位不得超过实际已开的容量。")
	ensure_native(p,id)
	if Wpn.custody_candidate(id):
		var signing=Add.record(p,id) if op=="deposit" else st.slots.get(str(idx),{}).get("mark",{})
		if not Wpn.custody_issued(p,id,int(signing.get("uid",0))) or not Add.number(p.inventory.get(id,0),1 if op=="deposit" else 0,1 if op=="deposit" else 0):return no("本门普通武器须已有唯一签发记录和相符的实物数量，不能覆盖、重购或进错仓。")
		if op=="deposit":
			for item in st.slots.values():
				if item.id==id:return no("此唯一武器已在仓内。")
	var key=str(idx);var y=st.duplicate(true);var m={};var after=a.duplicate(true)
	if op=="deposit":
		var secondary=Tabs.herbs(p)
		var cooking=Tabs.foods(p)
		if secondary.is_empty() or cooking.is_empty():return no("分类仓登记异常，暂停新增仓位；已存常规装备仍可取。")
		if not cfg.allow_deposit or st.slots.size()+secondary.slots.size()+cooking.slots.size()>=Expand.admitted(p,cfg):return no("本机暂停新存入，或已达本机接收上限；已存物品仍可取。")
		if not names.has(id) or not Add.number(p.inventory.get(id),1,999999) or y.slots.has(key):return no("所选本机可核装备未持有，或目标格已占。")
		if is_worn(p,id):return no("请先卸下该ID的实际佩戴件。")
		var mark=a.pieces.get(id,{})
		if not mark.is_empty():
			if int(mark.get("wear",0))>int(max_wear.get(id,0)):return no("本件磨损超出原物品耐久。")
			m=mark.duplicate(true);after.pieces.erase(id)
		else:
			if int(a.next)>=1000000000:return no("实物编号已满。")
			m={"uid":int(a.next),"rank":0,"points":0,"wear":0};after.next=int(a.next)+1
		if (not mark.is_empty() and not plain_mark(mark)) or (not id in Gear.IDS and not wearable_id(id) and not Wpn.candidate(id)):
			if native==null:return no("本件增强或非旧普通货位，需当前原品级来源。")
			var issue=native.issue(p,id,mark)
			if issue!="":return no(issue)
		y.slots[key]={"id":id,"mark":m}
		c.inventory[id]=int(p.inventory[id])-1
		if c.inventory[id]==0:c.inventory.erase(id)
	elif op=="withdraw":
		if not y.slots.has(key) or y.slots[key].id!=id or not names.has(id) or not Add.number(p.inventory.get(id,0),0,999998):return no("所选仓位或背包状态已变，不能取出。")
		if a.pieces.has(id) or is_worn(p,id):return no("背包中同ID已有独立标记件或已佩戴；先处理该件，不能覆盖或暗换。")
		m=y.slots[key].mark.duplicate(true)
		if int(m.get("wear",0))>int(max_wear.get(id,0)):return no("仓中磨损超出这件原装备耐久。")
		if not plain_mark(m) or (not id in Gear.IDS and not wearable_id(id) and not Wpn.candidate(id)):
			if native==null:return no("已存原增强装备保留，需恢复当前原资料后领取。")
			var issue=native.issue(p,id,m)
			if issue!="":return no(issue)
		y.slots.erase(key);after.pieces[id]=m
		c.inventory[id]=int(p.inventory.get(id,0))+1
	else:return no("未知操作。")
	c[Add.KEY]=after;y.rev=int(y.rev)+1;c[KEY]=y
	if state(c).is_empty():return no("个体账不平，未移动。")
	return {"ok":true,"candidate":c,"uid":int(m.uid),"wear":int(m.get("wear",0)),"rev":int(st.rev),"message":"%s %s（UID %d，磨损 %d），第%d格。" % [("存入" if op=="deposit" else "取回"),names[id],int(m.uid),int(m.get("wear",0)),idx]}
func quote(p:Dictionary,op:String,id:String,idx:int,here:Callable)->Dictionary:
	cancel()
	if not here.is_valid() or not here.call():return no("须在实际秦老板柜台。")
	var v=prepare(p,op,id,idx)
	if not v.ok:return v
	serial+=1;who=p;pending={"token":serial,"op":op,"id":id,"idx":idx,"rev":v.rev,"uid":v.uid,"policy":config(),"snapshot":p.duplicate(true)}
	return {"ok":true,"token":serial,"message":v.message,"uid":v.uid}
func commit(p:Dictionary,ticket:int,here:Callable,write:Callable)->Dictionary:
	if not is_same(p,who) or pending.get("token")!=ticket or not here.is_valid() or not write.is_valid():return no("确认已失效。")
	var t=pending;cancel()
	if not here.call() or not current(true) or p!=t.snapshot or config()!=t.policy:return no("柜台、原资料或存档已变，未移动。")
	var v=prepare(p,t.op,t.id,t.idx)
	if not v.ok or t.rev!=v.rev or t.uid!=v.uid:return no("实际物品已变，未移动。")
	var saved=write.call(v.candidate.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("写入失败；装备仍留原处。")
	p.clear();p.merge(v.candidate,true);return {"ok":true,"message":"已保存："+v.message,"uid":v.uid,"wear":v.wear}
