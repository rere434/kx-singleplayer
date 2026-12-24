extends RefCounted
## Original equipment level routes; high stages accept the shared ordinary stone or guaranteed strengthened stone. Only source-verified wearable edges are playable.
var ordinary=preload("res://game/ordinary_level_forge.gd").new()
const Db=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Armor=preload("res://game/local_armor.gd")
const Robe=preload("res://game/local_robe.gd")
const Quality=preload("res://game/quality_source.gd")
const Addition=preload("res://game/addition_state.gd")
const AddSource=preload("res://game/addition_source.gd")
const Weapon=preload("res://game/weapon_socket_source.gd")
const Iron=preload("res://game/iron_weapon.gd")
const School=preload("res://game/school_weapon.gd")
const Cached=preload("res://game/forge_verified_catalogs.gd")
var admitted={}
var source_book
const Paired=preload("res://game/converted_accessory_levels.gd")
var paired_levels={};var paired_high={}
const BASE="res://rules/equipment_forge_policy.json"
const LOCAL="user://equipment_forge.local.json"
const RELS=[["version.dat"],["ini","EquipmentName.ini"],["ini","sdb_tsv","ItemType.tsv"],["ini","shop.dat"],["ini","EquipImprove.dat"]]
var root=""
var armor=Armor.new()
var robe=Robe.new()
var robe_routes={}
var armor_graded_routes={}
var goods={}
var weapon_source=Weapon.new()
var weapon_routes={}
var weapon_graded_routes={}
var transfer_cache={}
const STONE="8003003"
const STONE_KEY="singleplayer_advanced_forge_stones_v1"
var advanced_routes={}
var routes={} # Existing white-grade paths; do not change existing clients/tests.
var graded_routes={}
var grades=Quality.new()
var source_files=[]
var policy={}
var pending={}
var bound:Dictionary={}
var serial=0
var error=""
static func bad(message:String,code:String="invalid")->Dictionary:return {"ok":false,"code":code,"message":message}
static func uint(v,max_value:int=999999)->bool:return Role._exact_int(v,0,max_value)
static func id_ok(id)->bool:return id is String and id.length()==6 and id.is_valid_int() and str(int(id))==id and id.ends_with("0")
static func read_policy()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.get("schema")!="kx.local-level-forge/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>16384:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","fee_percent","fee_overrides","grade_preserving","advanced_enabled","advanced_stone_silver"]:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not c.get("advanced_enabled") is bool or not Role._exact_int(c.get("advanced_stone_silver"),1,1000000) or not c.get("grade_preserving") is bool or not Role._exact_int(c.get("fee_percent"),1,100) or not c.get("fee_overrides") is Dictionary:return {}
	for k in c.fee_overrides:
		if not (id_ok(k) or (k is String and k.length()==6 and k.is_valid_int() and k.right(1) in ["1","2","3","4"] and (Gear.slot_for(k)!="" or Armor.TYPES.has(k.left(3)) or k.left(3) in ["131","132","133","134","135","136","410","420","431","440","500","560","561","570"]))) or not Role._exact_int(c.fee_overrides[k],1,1000000):return {}
	return c
func refuse(s:String)->Dictionary:
	error=s;paired_levels={};paired_high={};advanced_routes={};routes={};graded_routes={};weapon_routes={};weapon_graded_routes={};transfer_cache={};robe_routes={};armor_graded_routes={};goods={};source_files=[];grades=Quality.new();return bad(s,"source")
func load_local(path:String,book=null)->Dictionary:
	admitted={};source_book=book;armor=Armor.new()
	root=path;paired_levels={};paired_high={};goods={};advanced_routes={};routes={};graded_routes={};weapon_routes={};weapon_graded_routes={};transfer_cache={};robe_routes={};armor_graded_routes={};weapon_source=Weapon.new();robe=Robe.new();grades=Quality.new();source_files=[];cancel();error="";policy=read_policy()
	if policy.is_empty() or not policy.enabled:return refuse("本机锻造策略关闭或无效；没有改动装备。")
	if path.is_empty() or not path.is_absolute_path():return refuse("缺少本机展开资料。")
	var db=Db.new();db.root_path=root;var limits=[128,2097152,33554432,2097152,2097152]
	for i in RELS.size():
		var fpath=db._safe_file(RELS[i]);var f=FileAccess.open(fpath,FileAccess.READ) if fpath!="" else null
		if f==null or f.get_length()<1 or f.get_length()>limits[i]:return refuse("原表不可读取："+"/".join(RELS[i]))
		source_files.append({"path":fpath,"size":f.get_length(),"mtime":FileAccess.get_modified_time(fpath),"sha":FileAccess.get_sha256(fpath)})
	if FileAccess.get_file_as_string(source_files[0].path).strip_edges()!="5670":return refuse("尚未核该客户端版本的普通装备谱。")
	var r=Gear.read_external(path)
	if r.ok:
		for id in Gear.IDS:
			var row=r.items[id]
			var stat=0 if id.left(3) in ["111","120","150"] else (1 if id.left(3)=="110" else 2)
			goods[id]={"id":id,"name":row.szName,"level":int(row.usRequiredLevel),"price":int(row.uPrice),"slot":Gear.slot_for(id),"kind":"accessory","stat":["hp","mp","atk"][stat],"pct":int(row["unAttrPercentAdd_"+str(stat)]),"fixed":int(row["unAttrValueAdd_"+str(stat)])}
	admitted.armor=book!=null and Cached.armor_rows(armor,book.armor.armor,path)
	if admitted.armor or armor.load_local(path):
		for id in armor.ids:
			var row=armor.rows[id]
			if row.reason=="":
				goods[id]={"id":id,"name":row.name,"level":row.usRequiredLevel,"price":row.uPrice,"slot":row.slot,"kind":"armor","stat":row.stat,"pct":row.pct,"fixed":row.fixed}
	admitted.robe=book!=null and Cached.armor_rows(robe,book.armor.robe,path)
	if admitted.robe or robe.load_local(path):
		for id in robe.ids:
			var r_=robe.rows[id]
			if r_.reason=="":goods[id]={"id":id,"name":r_.name,"level":r_.usRequiredLevel,"price":r_.uPrice,"slot":"robe","kind":"robe","stat":r_.stat,"pct":r_.pct,"fixed":r_.fixed,"school":r_.school,"sex":r_.sex}
	admitted.weapon=book!=null and Cached.weapon(weapon_source,book.socket_source,path)
	if admitted.weapon or weapon_source.load_local(path):
		for id in weapon_source.rows:
			var w=weapon_source.rows[id]
			goods[id]={"id":id,"name":w.name,"level":w.level,"price":w.price,"slot":"right_hand","kind":"weapon","class":w.class,"required_skill":w.required_skill,"stat":"atk","pct":w.pct,"fixed":w.fixed}
	# EquipImprove is a table of numeric rows keyed by equip ID with unlabeled columns.
	# This gate proves membership only; no unsupported meanings (including price) assigned to columns.
	var registered={};var duplicated={}
	for line in FileAccess.get_file_as_bytes(source_files[4].path).get_string_from_ascii().split("\n",false):
		var f=line.strip_edges().replace("\t"," ").split(" ",false)
		if f.is_empty() or not goods.has(f[0]):continue
		var id=f[0]
		if registered.has(id) or duplicated.has(id):registered.erase(id);duplicated[id]=true;continue
		if f.size()!=18:
			duplicated[id]=true;continue
		var valid=true
		for c in f:
			if not c.is_valid_int() or str(int(c))!=c or not uint(int(c),2100000000):valid=false;break
		if valid:registered[id]=true
		else:duplicated[id]=true
	for id in goods:
		if not id_ok(id) or not registered.has(id):continue
		var next=str(int(id)+10)
		if not goods.has(next) or not registered.has(next) or id.left(3)!=next.left(3):continue
		var a=goods[id];var b=goods[next]
		if a.kind!=b.kind or a.slot!=b.slot or a.stat!=b.stat or a.level<1 or b.level<=a.level or b.level>=70 or a.price<1 or b.price<=a.price or a.pct<0 or a.fixed<0 or b.pct<a.pct or b.fixed<a.fixed or (b.pct==a.pct and b.fixed==a.fixed):continue
		if a.kind=="weapon":
			if a.class==b.class and int(b.required_skill)==int(a.required_skill)+1:weapon_routes[id]=next
		elif a.kind=="robe":
			if a.school==b.school and a.sex==b.sex:robe_routes[id]=next
		else:routes[id]=next
	# A separate grade proof never allows an ordinary white endpoint to turn into a graded one.
	# Keeping the old graph independent means missing grade corroboration cannot invent or delete white routes.
	admitted.quality=r.ok and book!=null and Cached.quality(grades,book.quality_source,path)
	if r.ok and (admitted.quality or grades.load_local(path,r.items,true,false)):
		for id in grades.items:
			var row=grades.items[id]
			if row.quality_rank==0:continue
			var stat=0 if id.left(3) in ["111","120","150"] else (1 if id.left(3)=="110" else 2)
			goods[id]={"id":id,"name":row.szName,"level":int(row.usRequiredLevel),"price":int(row.uPrice),"slot":row.slot,"kind":"accessory","stat":["hp","mp","atk"][stat],"pct":int(row["unAttrPercentAdd_"+str(stat)]),"fixed":int(row["unAttrValueAdd_"+str(stat)]),"quality_rank":row.quality_rank}
		if policy.grade_preserving:
			for base in routes:
				if goods[base].kind!="accessory":continue
				for rank in range(1,5):
					var id=str(int(base)+rank);var target=str(int(routes[base])+rank)
					if not goods.has(id) or not goods.has(target):continue
					var a=goods[id];var b=goods[target]
					if a.quality_rank!=rank or b.quality_rank!=rank or a.slot!=b.slot or a.stat!=b.stat or a.level!=goods[base].level or b.level!=goods[routes[base]].level or b.price<=a.price or b.pct<a.pct or b.fixed<a.fixed or (b.pct==a.pct and b.fixed==a.fixed):continue
					graded_routes[id]=target
		for id in grades.advanced_items:
			var row=grades.advanced_items[id]
			var stat=0 if id.left(3) in ["111","120","150"] else (1 if id.left(3)=="110" else 2)
			goods[id]={"id":id,"name":row.szName,"level":int(row.usRequiredLevel),"price":int(row.uPrice),"slot":row.slot,"kind":"accessory","stat":["hp","mp","atk"][stat],"pct":int(row["unAttrPercentAdd_"+str(stat)]),"fixed":int(row["unAttrValueAdd_"+str(stat)]),"quality_rank":row.quality_rank}
		if policy.advanced_enabled and not grades.level_stone.is_empty():
			for id in grades.advanced_levels:
				var dest=grades.advanced_levels[id]
				if goods.has(id) and goods.has(dest) and (id.ends_with("0") or policy.grade_preserving):advanced_routes[id]=dest
		if policy.grade_preserving:
			var result=Paired.build(grades,goods,graded_routes,advanced_routes);paired_levels=result.levels;paired_high=result.advanced
	if grades.armor_grade.current():
		armor.attach_grades(grades.armor_grade);robe.attach_grades(grades.armor_grade)
		var armor_items=grades.armor_grade.all_items()
		for id in armor_items:
			var row=armor_items[id]
			if int(row.quality_rank)==0 and not row.get("advanced",false):continue
			var kind="robe" if row.slot=="robe" else "armor"
			var g={"id":id,"name":row.name,"level":row.usRequiredLevel,"price":row.uPrice,"slot":row.slot,"kind":kind,"stat":row.stat,"pct":row.pct,"fixed":row.fixed,"quality_rank":row.quality_rank}
			if kind=="robe":g.school=row.school;g.sex=row.sex
			goods[id]=g
		if policy.grade_preserving:
			var white=routes.duplicate();white.merge(robe_routes)
			for base in white:
				if goods[base].kind not in ["armor","robe"]:continue
				for rank in range(1,5):
					var src=str(int(base)+rank);var dest=str(int(white[base])+rank)
					if not goods.has(src) or not goods.has(dest):continue
					var a=goods[src];var b=goods[dest]
					if int(a.quality_rank)!=rank or int(b.quality_rank)!=rank or a.slot!=b.slot or a.kind!=b.kind or a.stat!=b.stat or a.level!=goods[base].level or b.level!=goods[white[base]].level or b.price<=a.price or b.pct<a.pct or b.fixed<a.fixed or (b.pct==a.pct and b.fixed==a.fixed):continue
					if a.kind=="robe" and (a.school!=b.school or a.sex!=b.sex):continue
					armor_graded_routes[src]=dest
		if policy.advanced_enabled and not grades.level_stone.is_empty():
			for id in grades.armor_grade.advanced_levels:
				var dest=grades.armor_grade.advanced_levels[id]
				if goods.has(id) and goods.has(dest) and (id.ends_with("0") or policy.grade_preserving):advanced_routes[id]=dest
	if weapon_source.grade_source.current():
		for id in weapon_source.grade_rows:
			var w=weapon_source.grade_rows[id]
			goods[id]={"id":id,"name":w.name,"level":w.level,"price":w.price,"slot":"right_hand","kind":"weapon","class":w.class,"required_skill":w.required_skill,"stat":"atk","pct":w.pct,"fixed":w.fixed,"quality_rank":w.quality_rank}
		if policy.grade_preserving:
			for base in weapon_routes:
				for rank in range(1,5):
					var src=str(int(base)+rank);var dest=str(int(weapon_routes[base])+rank)
					if not goods.has(src) or not goods.has(dest):continue
					var a=goods[src];var b=goods[dest]
					if int(a.quality_rank)==rank and int(b.quality_rank)==rank and a.class==b.class and b.required_skill==a.required_skill+1 and b.level>a.level and b.price>a.price and b.pct>=a.pct and b.fixed>=a.fixed and (b.pct!=a.pct or b.fixed!=a.fixed):weapon_graded_routes[src]=dest
		for id in weapon_source.advanced_rows:
			var w=weapon_source.advanced_rows[id]
			goods[id]={"id":id,"name":w.name,"level":w.level,"price":w.price,"slot":"right_hand","kind":"weapon","class":w.class,"required_skill":w.required_skill,"stat":"atk","pct":w.pct,"fixed":w.fixed,"quality_rank":w.quality_rank}
		if policy.advanced_enabled and not grades.level_stone.is_empty():
			for id in weapon_source.grade_source.advanced_levels:
				var dest=weapon_source.grade_source.advanced_levels[id]
				if goods.has(id) and goods.has(dest) and (id.ends_with("0") or policy.grade_preserving):advanced_routes[id]=dest
	for id in policy.fee_overrides:
		if target(id)=="" or needs_stone(id):return refuse("费用覆盖包含没有核实的金币装备边 "+id)
	if routes.is_empty() or not current(true):return refuse("未找到两个都在原表及既有可穿目录的连续低级阶段。")
	return {"ok":true,"paired_count":paired_levels.size(),"advanced_count":advanced_routes.size(),"count":routes.size(),"graded_count":graded_routes.size(),"weapon_count":weapon_routes.size(),"robe_count":robe_routes.size(),"armor_graded_count":armor_graded_routes.size(),"weapon_graded_count":weapon_graded_routes.size(),"message":"已核实 %d 段白品、%d 段保品饰品、%d 段本派衣服、%d 段保品防具、%d 段白品武器与%d段保品武器原候选等级谱。"%[routes.size(),graded_routes.size(),robe_routes.size(),armor_graded_routes.size(),weapon_routes.size(),weapon_graded_routes.size()]+("；新增 %d 段原高等装备必成石锻造。"%advanced_routes.size() if not advanced_routes.is_empty() else "")}
func needs_stone(id:String)->bool:return advanced_routes.has(id) or paired_high.has(id)
func target(id:String)->String:
	if paired_levels.has(id):return str(paired_levels[id]) if Paired.ring_permitted(id) else ""
	return str(advanced_routes.get(id,routes.get(id,graded_routes.get(id,weapon_routes.get(id,robe_routes.get(id,armor_graded_routes.get(id,weapon_graded_routes.get(id,""))))))))
func current(deep:bool=false)->bool:
	if source_files.size()!=RELS.size() or read_policy()!=policy:return false
	var db=Db.new();db.root_path=root
	for i in RELS.size():
		var s=source_files[i];var p=db._safe_file(RELS[i]);var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
		if p!=s.path or f==null or f.get_length()!=s.size or FileAccess.get_modified_time(p)!=s.mtime or (deep and FileAccess.get_sha256(p)!=s.sha):return false
	return true
func worn(p:Dictionary,id:String)->String:
	if not goods.has(id):return ""
	var r=goods[id]
	return Iron.hand(p) if r.kind=="weapon" else (Gear.worn(p,r.slot) if r.kind=="accessory" else (robe.worn(p,r.slot) if r.kind=="robe" else armor.worn(p,r.slot)))
func fee(id:String)->int:
	var dest=target(id)
	if dest=="" or needs_stone(id):return 0
	return int(policy.fee_overrides.get(id,maxi(1,ceili(float(goods[dest].price-goods[id].price)*float(policy.fee_percent)/100.0))))
func label(id:String)->String:
	if id==ordinary.MATERIAL:return "斑斓石"
	if id==STONE:return "强化斑斓石"
	if not goods.has(id):return id
	var r=goods[id]
	return "%s · Lv.%d%s"%[r.name,r.level," · 品质"+str(r.quality_rank) if r.has("quality_rank") else ""]
func stats(id:String)->String:
	if not goods.has(id):return ""
	var r=goods[id]
	return "%s +%d%% / +%d"%[{"hp":"生命","mp":"法力","atk":"攻击","def":"防御","spd":"敏捷"}[r.stat],r.pct,r.fixed]
## Separate receipt from existing marked equipment: one stone is one actual inventory unit.
## Ordinary profile saves lacking the new ledger remain valid only if no such item is held.
func stone_stock(p:Dictionary)->int:
	var bag=p.get("inventory")
	if not bag is Dictionary:return -1
	var qty=bag.get(STONE,0);var receipt=p.get(STONE_KEY,0)
	return int(qty) if uint(qty,999999) and uint(receipt,999999) and qty==receipt else -1
func stone_ready(deep:=false)->bool:
	return not advanced_routes.is_empty() and policy.get("advanced_enabled",false) and grades.level_stone.get("id")==STONE and grades.current(deep)
func preview_stone(p:Dictionary)->Dictionary:
	if not current() or not stone_ready():return bad("缺可核原高等谱或强化斑斓石，未开放购买。","source")
	if Role.get_role(p).is_empty() or not uint(p.get("gold"),1000000000) or stone_stock(p)<0:return bad("须有效正式本机人物、余额和强化石库存。","profile")
	var qty=stone_stock(p);var cost=int(policy.advanced_stone_silver)
	if qty>=999999 or int(p.gold)<cost:return bad("银两不足或强化石库存已满。","funds")
	return {"ok":true,"op":"buy_stone","id":STONE,"fee":cost,"stone_count":qty,"gold":int(p.gold),"message":"单机采购强化斑斓石一枚，%d银两（非原灵石商城价）。"%cost}
func advanced_proof(id:String,dest:String,deep:=false)->bool:
	return (weapon_source.item_current(id,deep) and weapon_source.item_current(dest,deep)) if goods.get(id,{}).get("kind")=="weapon" else (grades.entry_current(id,deep) and grades.entry_current(dest,deep))
func preview(p:Dictionary,id:String,regular:=false)->Dictionary:
	if preload("res://game/second_weapon_guard.gd").held(p,id):return bad("需先解除该件第二武器位才可锻造。","worn")
	if regular and (not needs_stone(id) or not ordinary.ready()):return bad("普通斑斓石仅用于已核高等装备与真实原材料。","source")
	if id==STONE:return preview_stone(p)
	var dest=target(id)
	if dest=="":
		return bad("该物品不是已核实的同品次装备。","route")
	if needs_stone(id) and (not stone_ready() or not advanced_proof(id,dest)):return bad("高等装备或强化斑斓石原资料不可核。","source")
	if (graded_routes.has(id) or paired_levels.has(id)) and not grades.current():return bad("品质来源已改变；无法保品升级。","source")
	if armor_graded_routes.has(id) and not grades.armor_grade.current():return bad("防具品质来源已变；不能保品升级。","source")
	Cached.transfer_facts(source_book,root,p,id,dest,transfer_cache,Addition)
	var issue=AddSource.check_transfer(p,id,dest,root,transfer_cache)
	if issue!="":return bad(issue,"addition")
	if not current():return bad("原表或本机费用已改变，请退出重新打开。","source")
	if Role.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not uint(p.get("gold"),1000000000) or not Role._exact_int(p.get("level"),1,100000):return bad("须正式人物及有效余额、背包。","profile")
	var a=goods[id];var b=goods[dest];var have=p.inventory.get(id,0);var owns_dest=p.inventory.get(dest,0)
	if a.kind=="robe":
		var gate=robe.role_issue(p,id)
		if gate=="":gate=robe.role_issue(p,dest)
		if gate!="":return bad(gate,"role")
	if a.kind=="weapon":
		var gate=weapon_source.upgrade_issue(p,id,dest)
		if gate!="":return bad(gate,"weapon")
	if not Role._exact_int(have,1,999999) or not uint(owns_dest,999998):return bad("需要实际持有源装备，或目标库存异常。","stock")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var rec=p[k]
			if not ((rec is Dictionary or rec is Array) and rec.is_empty()):return bad("存在未核实的已绑定或锁定记录，不能消耗。","lock")
	var raw_slot=p.get("equipment_slots",{}) if a.kind=="accessory" else p.get(Armor.KEY,{})
	if a.kind!="weapon" and not raw_slot is Dictionary:return bad("当前部位记录异常，未改档。","slot")
	var old=Iron.hand(p) if a.kind=="weapon" else (p.get("equipped","") if a.kind=="accessory" and a.slot=="charm" else raw_slot.get(a.slot,""))
	# Do not silently replace or remove an inconsistent existing worn reference.
	if not old is String or (old!="" and (worn(p,id)!=old or not Gear.owned(p,old))):return bad("当前佩戴记录未核实，需修复后再锻造。","slot")
	if old==dest and not Addition.record(p,id).is_empty():return bad("目标ID已有普通副本正在佩戴；先卸下，不能暗换为另一件标记装备。","slot")
	if int(p.level)<int(b.level):return bad("需人物 Lv.%d（当前%d）。本机不提前锻造成无法穿的装备。"%[b.level,int(p.level)],"level")
	var advanced=needs_stone(id);var qty=(ordinary.stock(p) if regular else stone_stock(p)) if advanced else 0
	var xp={};var durability={}
	if regular:
		if qty<1:return bad("普通斑斓石不足或采购账本不符。可到千锤百炼·附灵采购。","stone")
		durability=ordinary.failure_terms(p,id)
		if not durability.ok:return bad(durability.message,"durability")
		xp=ordinary.compensation(p)
		if not xp.ok:return bad(xp.message,"xp")
	if advanced and qty<1:return bad("本段需一枚已有采购凭据的强化斑斓石，100%必成。","stone")
	var cost=fee(id)
	if int(p.gold)<cost:return bad("银两不足：需%d，当前%d。"%[cost,int(p.gold)],"funds")
	var out={"ok":true,"op":"forge","advanced":advanced,"stone_count":qty,"id":id,"dest":dest,"fee":cost,"old_count":int(have),"dest_count":int(owns_dest),"gold":int(p.gold),"level":int(p.level),"worn":old,"wear_replaced":old==id,"marker":Addition.record(p,id).duplicate(true),"message":"必成等级锻造 · %s扣 %d 单机银两，消耗1件原装备，变为1件目标。"%["保持品质"+str(a.quality_rank)+"；" if a.has("quality_rank") else "",cost]+("消耗强化斑斓石一枚（100%），无额外金币费。" if advanced else "")+Addition.display(p,id)}
	if regular:
		out.regular=true;out.chance_bp=ordinary.chance(a.kind);out.fail_xp=xp;out.fail_durability=durability
		out.message="普通斑斓石 ×1，成功率 %.2f%%。失败：扣石一枚，原装备保留，耐久%.1f→%.1f；本体获%d经验（折算%d，封顶舍弃%d）。不是发经验球。"%[float(out.chance_bp)/100.0,durability.before/10.0,durability.after/10.0,xp.accepted,xp.requested,xp.discarded]
	return out
func quote(p:Dictionary,id:String,regular:=false)->Dictionary:
	cancel();var q=preview(p,id,regular)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial;bound=p
	return pending.duplicate(true)
func cancel()->void:pending={};bound={}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or token!=int(pending.token) or not writer.is_valid():return bad("升级确认已过期或不可写。","stale")
	var q=pending.duplicate(true);cancel()
	if not current(true) or ((q.op=="buy_stone" or needs_stone(q.id)) and not stone_ready(true)) or (needs_stone(q.id) and not advanced_proof(q.id,q.dest,true)) or ((graded_routes.has(q.id) or paired_levels.has(q.id)) and not grades.current(true)) or (armor_graded_routes.has(q.id) and not grades.armor_grade.current(true)) or (weapon_graded_routes.has(q.id) and not weapon_source.grade_source.current(true)):return bad("来源、政策或价格已改变，未支付。","source")
	if q.get("regular",false) and (not ordinary.ready(true) or ordinary.failure_terms(p,q.id,true)!=q.fail_durability):return bad("普通斑斓石、原耐久/锻造规则或实物已变。","source")
	var fresh=preview(p,q.id,q.get("regular",false));var original=q.duplicate(true);original.erase("token")
	if not fresh.ok or fresh!=original:return bad("等级、钱包、库存或穿戴改变，请重新核对。","changed")
	var candidate=p.duplicate(true);candidate.gold=int(candidate.gold)-q.fee
	if q.op=="buy_stone":
		candidate.inventory[STONE]=q.stone_count+1;candidate[STONE_KEY]=q.stone_count+1
		var saved=writer.call(candidate.duplicate(true))
		if not saved is Dictionary or saved.get("ok")!=true:return bad("本机存档失败：未支付，也未采购强化斑斓石。","disk")
		p.clear();p.merge(candidate,true)
		return {"ok":true,"code":"stone_bought","fee":q.fee,"dest":STONE,"message":"已采购强化斑斓石1枚。"}
	if q.get("regular",false):
		if not ordinary.take(candidate):return bad("普通斑斓石账本已变。","ledger")
		if not ordinary.rolled(int(q.chance_bp)):
			if not ordinary.mark_failure(candidate,q.id,q.fail_durability):return bad("原装备个体不能损耗；不扣石。","durability")
			candidate.level=q.fail_xp.level;candidate.xp=q.fail_xp.xp
			var persisted=writer.call(candidate.duplicate(true))
			if not persisted is Dictionary or persisted.get("ok")!=true:return bad("存档失败：未扣普通石，经验及原装备不变。","disk")
			p.clear();p.merge(candidate,true)
			return {"ok":true,"code":"forge_failed","dest":q.id,"accepted_xp":q.fail_xp.accepted,"message":"锻造失败，已扣1枚普通斑斓石。装备#%d保留，耐久%.1f→%.1f，本体获得%d经验。"%[q.fail_durability.uid,q.fail_durability.before/10.0,q.fail_durability.after/10.0,q.fail_xp.accepted]}
	elif q.advanced:
		if q.stone_count==1:candidate.inventory.erase(STONE)
		else:candidate.inventory[STONE]=q.stone_count-1
		candidate[STONE_KEY]=q.stone_count-1
	var moved=stage_equipment_transition(candidate,q)
	if not moved.ok:return moved
	var saved=writer.call(candidate.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return bad("本机存档失败：银两、源装备、穿戴全部保留。","disk")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"code":"upgraded","dest":q.dest,"fee":q.fee,"message":label(q.id)+" → "+label(q.dest)+"；已保存，"+("原佩戴槽同步升级。" if q.wear_replaced else "新件在背包，尚未穿戴。")}

## The caller mutates a detached candidate only; no live inventory writes.
## Both directions share the same UID, receipt, appearance and worn-slot commit.
func stage_equipment_transition(candidate:Dictionary,q:Dictionary)->Dictionary:
	if not Addition.transfer_marker(candidate,q.id,q.dest):return bad("追加个体冲突，未保存。","addition")
	if q.old_count==1:candidate.inventory.erase(q.id)
	else:candidate.inventory[q.id]=q.old_count-1
	candidate.inventory[q.dest]=q.dest_count+1
	if q.wear_replaced:
		var row=goods[q.id]
		if row.kind=="accessory":
			if not Gear.change(candidate,row.slot,q.dest):return bad("部位不符，原物品不变。")
		elif row.kind=="weapon":
			var receipt_key=School.RECEIPTS if School.eligible(candidate) else Iron.RECEIPTS
			var premium=preload("res://game/premium_weapon_title.gd").transition(candidate,q.id,q.dest)
			if premium<0:return bad("商城武器UID来源迁移失败；物品与费用不动。","weapon")
			if premium==0:
				var receipts=candidate.get(receipt_key,{}).duplicate(true);receipts.erase(q.id);receipts[q.dest]=1;candidate[receipt_key]=receipts
			candidate[Iron.KEY]=q.dest
			if not weapon_source.equipped(candidate,q.dest,true):return bad("目标本人主手原身份/熟练/外形策略未核，未保存。","weapon")
		else:
			var slots=candidate.get(Armor.KEY,{}).duplicate();slots[row.slot]=q.dest;candidate[Armor.KEY]=slots
	if q.wear_replaced and worn(candidate,q.dest)!=q.dest:return bad("目标未通过已有装备有效性校验，未保存。")
	if candidate.has(Addition.KEY) and Addition.inspect(candidate).is_empty():return bad("追加个体账本无效，未保存。","addition")
	return {"ok":true}
