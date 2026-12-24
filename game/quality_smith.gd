extends RefCounted
const Facts = preload("res://game/quality_source.gd")
const Role = preload("res://game/role_creation.gd")
const Gear = preload("res://game/accessory_catalog.gd")
const Addition=preload("res://game/addition_state.gd")
const AddSource=preload("res://game/addition_source.gd")
const Armor=preload("res://game/local_armor.gd")
const Loadout=preload("res://game/local_loadout.gd")
const Weapon=preload("res://game/weapon_socket_source.gd")
const Iron=preload("res://game/iron_weapon.gd")
const School=preload("res://game/school_weapon.gd")
const BASE="res://rules/quality_policy.json"
const LOCAL="user://equipment_quality.local.json"
const BloodLedger=preload("res://game/equipment_attach_smith.gd")
const XP=preload("res://game/experience_progression.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Yuan=preload("res://game/yuan_ying.gd")
var book
var socket_proof
var rng=RandomNumberGenerator.new()
func _init():rng.randomize()
func blood_source(deep:=false)->bool:
	return socket_proof!=null and facts!=null and socket_proof.root==facts.source and socket_proof.materials.get(Addition.BLOOD,{}).get("quality_forge")==true and socket_proof.material_current(Addition.BLOOD,deep)
func blood_stock(p:Dictionary)->int:return BloodLedger.material_qty(p,Addition.inspect(p),Addition.BLOOD)
func blood_success(bp:int)->bool:return rng.randi_range(1,10000)<=bp
var facts
var armor=Loadout.new()
var weapon=Weapon.new()
var transfer_cache={}
var policy:Dictionary={}
var serial:=0
var pending:Dictionary={}
var bound:Dictionary={}
static func no(why:String,msg:String)->Dictionary:return {"ok":false,"code":why,"message":msg}
static func read_policy()->Dictionary:
	var config=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not config is Dictionary or config.get("schema")!="kx.local-accessory-quality/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","stone_silver","blood_enabled","blood_success_bp","blood_failure_xp"]:return {}
			config[k]=o[k]
	if not config.get("enabled") is bool or not config.get("blood_enabled") is bool or not Role._exact_int(config.get("blood_success_bp"),1,9999) or not Role._exact_int(config.get("blood_failure_xp"),0,100000) or not Role._exact_int(config.get("stone_silver"),1,1000000):return {}
	return config
func setup(f,shared_socket=null,live_book=null):
	book=live_book;socket_proof=shared_socket
	facts=f;policy=read_policy();cancel();armor=Loadout.new();weapon=Weapon.new();transfer_cache={}
	if facts!=null and facts.armor_grade.current():armor.load_local(facts.source,facts.armor_grade)
	if facts!=null and facts.weapon_grade.current():weapon.load_local(facts.source,true,facts.weapon_grade)
	return self
func fail_experience(p:Dictionary)->Dictionary:
	if book==null or policy.is_empty() or policy!=read_policy():return XP.fail("本体成长来源或当前设置未核。")
	var breeder=Breeder.state(p)
	if breeder.is_empty() or breeder.active or not Yuan.status(p).ok:return XP.fail("请先退出育宠修行或核对元婴记录；血脂石没有消耗。")
	if not XP.source_matches(p,book.experience_source):return XP.fail("存档的经验曲线与本地来源不一致，未消耗血脂石。")
	# Independent local amount: Help[9] confirms compensation, not any specific number.
	return XP.hero_preview(p,int(policy.blood_failure_xp),int(book.values.level_xp))
func cancel()->void:pending={};bound={}
func preview(p:Dictionary,op:String,id:String="")->Dictionary:
	if preload("res://game/second_weapon_guard.gd").held(p,id):return no("worn","需先解除该件第二武器位才可改良。")
	if facts==null or facts.edges.is_empty() or not facts.current():return no("source","未核实原装备、白碧石与改良表，不能操作。")
	if policy.is_empty() or policy!=read_policy() or not policy.enabled:return no("policy","改良配置无效、已关闭或已变更；请重开。")
	if Role.get_role(p).is_empty() or not p.get("inventory") is Dictionary or not Role._exact_int(p.get("gold"),0,1000000000) or not Role._exact_int(p.get("level"),1,100000):return no("profile","需要正式人物、有效的背包和银两。")
	var gems=p.inventory.get(Facts.STONE,0)
	if not Role._exact_int(gems,0,999999):return no("stock","白碧石数量异常。")
	if op=="buy":
		if gems>=999999 or p.gold<policy.stone_silver:return no("funds","银两不足，或白碧石数量已满。")
		return {"ok":true,"op":op,"id":Facts.STONE,"gem_count":int(gems),"gold":int(p.gold),"fee":int(policy.stone_silver),"message":"用%d单机银两购买白碧石一枚；不是原灵石商店价格。"%int(policy.stone_silver)}
	if op not in ["mend","blood_mend"] or facts.target(id)=="":return no("route","请选择有下一品的背包装备。")
	if Addition.inspect(p).is_empty():return no("profile","原装备个体记录无效，不能改良。")
	if Addition.wear_lost(p,id)!=0:return no("wear","品质改良须满耐久；先修理所选的同一件装备。白碧石和血脂石都没有消耗。")
	if op=="blood_mend":
		if not policy.blood_enabled or not blood_source():return no("source","原血脂石品质改良用途未核或单机关闭。")
		gems=blood_stock(p)
		if gems<1:return no("gem","需一枚有真实来源的血脂石；可到开孔/镶嵌处购原石包并拆包。")
	elif gems<1:return no("gem","改良需要一枚白碧石。")
	var dest=facts.target(id);var is_armor=facts.armor_id(id);var is_weapon=facts.weapon_id(id)
	if not facts.entry_current(id) or not facts.entry_current(dest):return no("source","当前原品质谱不可核。")
	if is_weapon:
		var gate=weapon.quality_issue(p,id,dest)
		if gate!="":return no("weapon",gate)
	var issue=AddSource.check_transfer(p,id,dest,facts.source,transfer_cache)
	if issue!="":return no("addition",issue)
	var amount=p.inventory.get(id,0);var after=p.inventory.get(dest,0)
	if not Role._exact_int(amount,1,999999) or not Role._exact_int(after,0,999998):return no("stock","源装备未持有或目标库存异常。")
	if int(p.level)<int(facts.entry(dest).usRequiredLevel):return no("level","本机仅允许改良人物等级可穿戴的装备。")
	for k in ["bound_items","item_locks","locked_items","equipment_bindings"]:
		if not p.has(k):continue
		var rec=p[k]
		if (rec is Dictionary or rec is Array) and rec.is_empty():continue
		return no("locked","有未核实的绑定/锁定物品，不能消耗。")
	var slot="right_hand" if is_weapon else (Gear.slot_for(id) if not is_armor else str(facts.entry(id).slot))
	var worn=""
	if is_weapon:
		worn=Iron.hand(p)
		if worn!=id:return no("weapon","只改良实际已佩戴主手武器，不能借货架或副手。")
	elif is_armor:
		if not armor.rows.has(id) or not armor.rows.has(dest):return no("source","当前防具原谱缺失。")
		var catalog=armor.catalog(id);var gate=catalog.role_issue(p,id)
		if gate=="":gate=catalog.role_issue(p,dest)
		if gate!="":return no("role",gate)
		var slots=p.get(Armor.KEY,{})
		if not slots is Dictionary:return no("slot","防具槽异常。")
		worn=slots.get(slot,"")
		if not worn is String or (worn!="" and armor.worn(p,slot)!=worn):return no("slot","防具原佩戴记录与实际持有不符。")
	else:
		var slots=p.get("equipment_slots",{})
		if not slots is Dictionary:return no("slot","装备栏异常。")
		worn=p.get("equipped","") if slot=="charm" else slots.get(slot,"")
		if not worn is String or (worn!="" and (not Gear.owned(p,worn) or Gear.slot_for(worn)!=slot or (worn not in Gear.IDS and not facts.accessory_has(worn)))):return no("slot","佩戴记录或库存不一致。")
	if worn==dest and not Addition.record(p,id).is_empty():return no("slot","目标ID已有普通副本正在佩戴；先卸下，不能把新标记件暗换至原佩戴位置。")
	var out={"ok":true,"op":op,"id":id,"dest":dest,"slot":slot,"worn":worn,"armor":is_armor,"weapon":is_weapon,"marker":Addition.record(p,id).duplicate(true),"qty":int(amount),"dest_qty":int(after),"gem_count":int(gems),"gold":int(p.gold),"level":int(p.level),"message":"消耗一枚白碧石、升级一件%s，不收改良费；已佩戴时同槽替换。"%facts.label(id)+Addition.display(p,id)}
	if op=="blood_mend":
		var gain=fail_experience(p)
		if not gain.ok:return no("xp",gain.message)
		out.xp_gain=gain;out.xp_before=int(p.xp);out.failure_xp=int(policy.blood_failure_xp)
		out.chance_bp=int(policy.blood_success_bp)
		out.message="消耗一枚血脂石，成功率%.2f%%。成功：等级不变、升一品。失败：原件仍在；本机补%d人物经验，本次实际可收%d。确认才扣石。"%[out.chance_bp/100.0,out.failure_xp,int(gain.accepted)]
	return out
func quote(p:Dictionary,op:String,id:String="")->Dictionary:
	cancel();var r=preview(p,op,id)
	if not r.ok:return r
	serial+=1;pending=r.duplicate(true);pending.token=serial;bound=p
	return pending.duplicate(true)
func commit(p:Dictionary,ticket:int,writer:Callable)->Dictionary:
	if pending.is_empty() or not is_same(bound,p) or pending.token!=ticket or not writer.is_valid():return no("stale","此确认已失效。")
	var original=pending.duplicate(true);original.erase("token");cancel()
	if original.op=="blood_mend" and not blood_source(true):return no("source","血脂石原用途或材料来源变化。")
	if not facts.current(true) or (original.op in ["mend","blood_mend"] and (not facts.entry_current(original.id,true) or not facts.entry_current(original.dest,true))):return no("source","本机资料已改变，请重新导入；未支付。")
	var fresh=preview(p,original.op,original.id)
	if not fresh.ok or fresh!=original:return no("changed","库存、佩戴或配置已变，请重新核对。")
	var c=p.duplicate(true);var result=Facts.STONE
	if fresh.op=="buy":
		c.gold=int(c.gold)-fresh.fee;c.inventory[Facts.STONE]=fresh.gem_count+1
	else:
		result=fresh.dest
		var consume=[Facts.STONE,fresh.id]
		if fresh.op=="blood_mend":
			var a=Addition.inspect(c)
			if not BloodLedger.update_material(c,a,Addition.BLOOD,-1):return no("stock","血脂石与既有打孔/附灵库存不符。")
			c[Addition.KEY]=a;consume=[fresh.id]
			if not blood_success(fresh.chance_bp):
				var xp=XP.apply_hero(c,int(fresh.failure_xp),int(book.values.level_xp))
				if not xp.ok or xp!=fresh.xp_gain:return no("xp","成长预览已改变，未扣血脂石。")
				var saved=writer.call(c.duplicate(true))
				if not saved is Dictionary or saved.get("ok")!=true:return no("disk","没有保存：未扣石。")
				p.clear();p.merge(c,true)
				return {"ok":true,"code":"mend_failed","id":fresh.id,"accepted_xp":int(xp.accepted),"discarded_xp":int(xp.discarded),"message":"改良失败：实扣一枚血脂石，原装备、孔、品质与耐久不变；本体实收 %d 经验（达上限未收 %d）。"%[int(xp.accepted),int(xp.discarded)]}
		if not Addition.transfer_marker(c,fresh.id,result):return no("addition","追加个体冲突，未消耗。")
		for item in consume:
			var old=int(c.inventory[item])
			if old==1:c.inventory.erase(item)
			else:c.inventory[item]=old-1
		c.inventory[result]=fresh.dest_qty+1
		if fresh.worn==fresh.id:
			if fresh.weapon:
				var key=School.RECEIPTS if School.eligible(c) else Iron.RECEIPTS
				var premium=preload("res://game/premium_weapon_title.gd").transition(c,fresh.id,result)
				if premium<0:return no("weapon","商城武器UID来源迁移失败；不收费。")
				if premium==0:
					var receipts=c.get(key,{}).duplicate(true);receipts.erase(fresh.id);receipts[result]=1;c[key]=receipts
				c[Iron.KEY]=result
				if not weapon.equipped(c,result,true):return no("weapon","改良目标的本人主手原身份、熟练或外形未核，未保存。")
			elif fresh.armor:
				var slots=c.get(Armor.KEY,{}).duplicate();slots[fresh.slot]=result;c[Armor.KEY]=slots
				if armor.worn(c,fresh.slot)!=result:return no("slot","目标防具无法核验佩戴，未保存。")
			elif not Gear.change(c,fresh.slot,result):return no("slot","目标不能佩戴，未保存。")
	if c.has(Addition.KEY) and Addition.inspect(c).is_empty():return no("addition","追加个体账本无效，未保存。")
	var written=writer.call(c.duplicate(true))
	if not written is Dictionary or written.get("ok")!=true:return no("disk","存档失败；银两、装备、材料原样保留。")
	p.clear();p.merge(c,true)
	return {"ok":true,"code":fresh.op,"id":result,"message":("已购白碧石一枚。" if fresh.op=="buy" else "改良完成："+facts.label(result))+"已保存。"}
