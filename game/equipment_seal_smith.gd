extends RefCounted
## One physical equipment mark owns one complete, non-deployed pet record.
const Source=preload("res://game/equipment_seal_source.gd")
const State=preload("res://game/addition_state.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Role=preload("res://game/role_creation.gd")
const Journal=preload("res://game/pet_journal.gd")
const STAT_NAME={"atk":"攻击","spd":"敏捷","hp":"生命","def":"防御"}
var facts=Source.new()
var addition
var births
var cfg={}
var serial=0
var pending={}
var bound={}
static func no(s:String,code:="invalid")->Dictionary:return {"ok":false,"message":s,"code":code}
func setup(path:String,book,ledger)->bool:
	cancel();cfg=Credit.config();births=ledger;addition=book.addition_source
	facts=book.seal_source if book.seal_source.root==path and book.seal_source.current() else Source.new()
	if not facts.current():facts.load_local(path)
	return facts.current() and not cfg.is_empty() and cfg.enabled and births!=null and births.root_path==path and addition.root==path
func cancel():
	pending={};bound={}
static func known_individual(ledger,pet:Dictionary)->bool:
	return ledger!=null and not ledger.rows.is_empty() and ledger.inspect(pet).get("ok",false)
func fee(op:String)->int:
	return ceili(float(facts.fees.get("MoveSealInMoney" if op=="seal" else "MoveSealOutMoney",0))/float(cfg.get("gold_per_local_silver",1)))
func required(op:String)->int:return int(facts.fees.get("MoveSealInShiMen" if op=="seal" else "MoveSealOutShiMen",0))
func preview(p:Dictionary,op:String,id:String,petkey:="")->Dictionary:
	if not facts.current() or cfg.is_empty() or cfg!=Credit.config() or not addition.current():return no("本机原封印资料或配置尚未就绪。","source")
	if Role.get_role(p).is_empty() or not State.number(p.get("gold"),0,1000000000) or not p.get("pets") is Dictionary:return no("需正式有效角色。","role")
	var account=Credit.ledger(p);var a=State.inspect(p);var item=addition.row(id)
	if account.is_empty() or not State.valid_material(p,a) or not State.valid_socket_material(p,a) or not State.valid_repair_material(p,a):return no("现有装备或本机师门贡献账本无效，不重置。","ledger")
	if not addition.has(id) or not State.number(p.get("inventory",{}).get(id),1,999999) or Source.slot(id)=="":return no("请选择真实持有的已核装备。","item")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if p.has(k):
			var r=p[k]
			if not ((r is Dictionary or r is Array) and r.is_empty()):return no("存在未核绑定或锁定状态，不转移物件。","lock")
	var old=a.pieces.get(id,{"uid":a.next,"rank":0,"points":0})
	if op not in ["seal","release"]:return no("未知封印操作。")
	var money=fee(op);var points=required(op)
	if money<1 or points<1 or p.gold<money or Credit.balance(account)<points:return no("需%d本机银两与%d本机师门贡献；当前贡献%d。"%[money if money>0 else 0,points,Credit.balance(account)],"cost")
	if op=="seal":
		if not cfg.enabled:return no("本机封印已停用；已有封印可以释魂。","disabled")
		if old.has("seal"):return no("同件装备已占用封印位置；先释魂。","occupied")
		if int(p.get("level",0))<int(item.level) or addition.role_issue(p,id)!="" or not State.usable(p,id,item):return no("装备当前无法由本人使用或耐久耗尽。","equipment")
		if not a.pieces.has(id) and a.next>=1000000000:return no("独立装备编号已满。","uid")
		var pet=p.pets.get(petkey,{})
		if not pet is Dictionary or not known_individual(births,pet):return no("需在随身名册持有可核出生记录的幻兽，不生成或借来物种。","pet")
		if pet.get("deployed")!=false or pet.get("field_slot","")!="" or pet.has("relief_deputy") or pet.has("relief_first_echelon"):return no("先停止出征、候补及第一梯队登记。","active")
		if p.pets.size()<=1:return no("不得封入最后一只随身幻兽。","last")
		var city_issue=preload("res://game/mature_egg_custody.gd").city_conflict(p,petkey,str(pet.birth6.uid))
		if city_issue!="":return no(city_issue,"duplicate")
		var check=p.duplicate(true);check.pets.erase(petkey)
		if State.pet_uid_present(check,pet.birth6.uid):return no("同一出生UID出现在别处，未移动幻兽。","duplicate")
		for v in a.pieces.values():
			if v.has("seal") and v.seal.pet.birth6.uid==pet.birth6.uid:return no("此幻兽已封入别件装备。","duplicate")
		var stars=Star.effective(pet);var effect=facts.effect(str(pet.type_id),stars,id)
		if effect.is_empty():return no("该物种、30–150星或装备部位不在原封印已核范围。","source_pet")
		var sealed={"schema":1,"key":petkey,"pet":pet.duplicate(true),"stars":stars,"stat":effect.stat,"value":effect.value,"row_sha":effect.row_sha}
		if not State.seal_record_valid(sealed):return no("原记录不能完整保存。","record")
		return {"ok":true,"op":op,"id":id,"marked_uid":int(old.uid),"seal":sealed,"silver":money,"credit":points,"return_key":"","message":"封入标记装备#%d：%s %d★，佩戴该件增%s%d。此幻兽将离开随身名册，原个体完整保留于装备；扣%d单机银、%d本机师门贡献。确认后办理。"%[old.uid,pet.name,stars,STAT_NAME[effect.stat],effect.value,money,points]}
	if not old.has("seal") or not facts.piece_ok(id,old.seal) or not known_individual(births,old.seal.pet) or Star.effective(old.seal.pet)!=int(old.seal.stars):return no("此装备没有当前已核原封印幻兽。","record")
	var cap=preload("res://game/capture_system.gd").new()
	var room_=cap.carry_room(p)
	if not room_.ok:return no(str(room_.message)+" 原封印保留，不丢宠。","full")
	var key=str(old.seal.key)
	var city_issue=preload("res://game/mature_egg_custody.gd").city_conflict(p,key,str(old.seal.pet.birth6.uid))
	if city_issue!="":return no(city_issue,"duplicate")
	if p.pets.has(key):
		key="seal_return_"+str(old.uid)
		var n=0
		while p.pets.has(key) and n<100:
			n+=1;key="seal_return_"+str(old.uid)+"_"+str(n)
		if p.pets.has(key):return no("无法安全分配返还位置。","full")
	return {"ok":true,"op":op,"id":id,"marked_uid":int(old.uid),"seal":old.seal.duplicate(true),"silver":money,"credit":points,"return_key":key,"message":"从标记件#%d释魂，返还同一只%s（%d★、原出生UID不变），取消该件%s%d；扣%d单机银、%d本机师门贡献。既有追加、孔位及品质不变。"%[old.uid,old.seal.pet.name,old.seal.stars,STAT_NAME[old.seal.stat],old.seal.value,money,points]}
func quote(p:Dictionary,op:String,id:String,petkey:="")->Dictionary:
	cancel();var x=preview(p,op,id,petkey)
	if not x.ok:return x
	serial+=1;bound=p;pending={"q":x.duplicate(true),"snap":p.duplicate(true),"token":serial,"key":petkey};x.token=serial;return x
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(p,bound) or token!=pending.token or not writer.is_valid():return no("封印确认已作废。","stale")
	var q=pending.q;var old=pending.snap;var petkey=pending.key;cancel()
	if p!=old or not facts.current(true) or not addition.item_current(q.id,true):return no("本机档或原谱发生变化，未扣除。","stale")
	var again=preview(p,q.op,q.id,petkey)
	if not again.ok or again!=q:return no("条件已改变，未扣除。","changed")
	var x=p.duplicate(true);var a=State.inspect(x);var credit=Credit.ledger(x)
	x.gold=int(x.gold)-int(q.silver);credit.spent=int(credit.spent)+int(q.credit);x[Credit.KEY]=credit
	if q.op=="seal":
		var piece=a.pieces.get(q.id,{"uid":a.next,"rank":0,"points":0})
		if not a.pieces.has(q.id):a.next=int(a.next)+1
		piece.seal=q.seal.duplicate(true);a.pieces[q.id]=piece
		x.pets.erase(petkey)
	else:
		var piece=a.pieces[q.id];piece.erase("seal")
		# Preserve the same equipment UID even if seal was its first enhancement.
		if int(piece.rank)==0 and int(piece.points)==0 and not piece.has("socket") and not piece.has("wear") and not piece.has("nimbus") and not piece.has("binding") and not piece.has("refine") and not piece.has("dragon") and not piece.has("soul") and not piece.has("soul_offer"):piece.wear=0
		x.pets[q.return_key]=q.seal.pet.duplicate(true)
		# No new birth or acquisition; only update the historical key if necessary.
		var j=Journal.copy_for_write(x,births)
		if not j.is_empty() and not j.individuals.get(q.seal.pet.birth6.uid,{}).is_empty():
			if Journal.put(j,x.pets[q.return_key],q.return_key,births,true).is_empty():return no("旧个体历史不符，没有释魂。","journal")
			x[Journal.KEY]=j
	x[State.KEY]=a
	var valid=State.inspect(x)
	if valid.is_empty() or not State.valid_material(x,valid) or not State.valid_socket_material(x,valid) or not State.valid_repair_material(x,valid):return no("独立物件/幻兽账本未通过，无扣款。","ledger")
	var saved=writer.call(x.duplicate(true))
	if not saved is Dictionary or not saved.get("ok",false):return no("存档未完成，装备、幻兽与费用未改变。","save")
	p.clear();p.merge(x,true)
	return {"ok":true,"message":"封印／释魂及同一出生UID已保存。","id":q.id,"uid":q.seal.pet.birth6.uid}
static func equipped_items(p:Dictionary,book,actual_hand:=true)->Array:
	var out=[]
	for slot in Gear.SLOTS:
		var id=Gear.worn(p,slot)
		if id!="":out.append([id,book.catalog.items.get(id,{})])
	for slot in book.armor.LABEL:
		var id=book.armor.worn(p,slot)
		if id!="":out.append([id,book.armor.rows.get(id,{})])
	var hand=Iron.hand(p)
	if hand not in ["","invalid"] and (not actual_hand or Iron.mode(p,book.iron_weapon_facts)==hand):
		var row=book.wear_source.row(hand) if not actual_hand else book.iron_weapon_facts
		out.append([hand,row])
	return out
static func battle_issue(p:Dictionary,book,ledger)->String:
	var a=State.inspect(p)
	if a.is_empty():return "装备或封印账本异常。"
	for pair in equipped_items(p,book,false):
		var info=a.pieces.get(pair[0],{})
		if not info.has("seal"):continue
		var s=info.seal
		if pair[1].is_empty() or not book.seal_source.current(true) or not book.seal_source.piece_ok(pair[0],s) or not known_individual(ledger,s.pet) or Star.effective(s.pet)!=int(s.stars):return "已佩戴的封印个体缺本人出生或原封印谱，未开战；原档不变。"
	return ""
static func active_bonus(p:Dictionary,book)->Dictionary:
	var out={"hp":0,"atk":0,"def":0,"spd":0}
	var a=State.inspect(p)
	if a.is_empty():return out
	# Source is loaded by the rule book and checked before a real battle starts.
	# No disk I/O per action, no other character/companion borrowing this bonus.
	for pair in equipped_items(p,book):
		var id=pair[0];var row=pair[1];var s=a.pieces.get(id,{}).get("seal",{})
		if s.is_empty() or row.is_empty() or book.egg_catalog==null or not known_individual(book.egg_catalog.ledger,s.pet) or Star.effective(s.pet)!=int(s.stars) or not State.usable(p,id,row) or not State.number(p.inventory.get(id),1,999999) or int(p.level)<int(row.get("level",row.get("usRequiredLevel",100000))) or not book.seal_source.piece_ok(id,s):continue
		out[s.stat]+=int(s.value)
	return out
