extends RefCounted
## Explicitly an offline score, not a recovered server equation.
const Role=preload("res://game/role_creation.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Add=preload("res://game/addition_state.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Policy=preload("res://game/school_counter_passives.gd")
const Aid=preload("res://game/school_assistance.gd")
const SocketPower=preload("res://game/equipment_socket_power.gd")
const GradePower=preload("res://game/native_equipment_quality_power.gd")
const KEY="local_battle_power"
static func natural(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func part(id:String,level,quality,rank,source_power,settings:Dictionary)->Dictionary:
	if not natural(level,0,9999) or not natural(quality,0,4) or not natural(rank,0,Add.HIGH_MAX) or not natural(source_power,0,1000000):return {}
	return {"id":id,"level":int(level),"quality":int(quality),"addition":int(rank),"raw_power":int(source_power),"points":floori(float(level)/float(settings.gear_level_divisor))+int(quality)*int(settings.quality_points)+int(rank)*int(settings.addition_points)+int(source_power)}
static func read(p:Dictionary,book,units:Dictionary,settings:Dictionary,prepared:Dictionary={})->Dictionary:
	if settings.is_empty() or not settings.enabled or Role.get_role(p).is_empty() or not natural(p.get("level"),1,9999) or not p.get("inventory") is Dictionary or Add.inspect(p).is_empty():return {}
	var eq=[];var seen={}
	var leveled=int(p.level)*int(settings.level_points)
	for slot in Gear.SLOTS:
		var id=Gear.worn(p,slot)
		if id=="" or not Gear.owned(p,id) or seen.has(id):continue
		var r=book.catalog.items.get(id,{})
		if not r.has("unAddBat") or not str(r.get("usRequiredLevel","")).is_valid_int() or not str(r.unAddBat).is_valid_int() or int(r.usRequiredLevel)>int(p.level) or not Add.usable(p,id,r):continue
		var a=part(id,int(r.usRequiredLevel),int(r.get("quality_rank",0)),int(Add.record(p,id).get("rank",0)),int(r.unAddBat),settings)
		if not a.is_empty():a.slot=slot;seen[id]=true;eq.append(a)
	for pair in preload("res://game/paired_reserve.gd").pairs(p,book.catalog.items):
		var v=pair[0];var r=pair[1];var a=part(v.id,int(r.usRequiredLevel),int(r.get("quality_rank",0)),int(v.get("mark",{}).get("rank",0)),int(r.get("unAddBat",0)),settings)
		if not a.is_empty():
			a.uid=int(v.uid);a.slot=str(r.slot)+"_2";eq.append(a)
	for slot in book.armor.LABEL:
		var id=book.armor.worn(p,slot)
		if id=="" or seen.has(id):continue
		var r=book.armor.rows.get(id,{})
		# Existing original ordinary armor admission fixes unAddBat=0.
		var a=part(id,r.get("usRequiredLevel",-1),0,0,0,settings)
		if not a.is_empty():a.slot=slot;seen[id]=true;eq.append(a)
	var weapon=Iron.mode(p,book.iron_weapon_facts)
	if weapon not in ["","demo","invalid"] and not seen.has(weapon):
		# Both current weapon source admissions explicitly require every
		# unhandled raw field (including source unAddBat) to be zero.
		var a=part(weapon,book.iron_weapon_facts.get("level",-1),0,0,0,settings)
		if not a.is_empty():a.slot="right_hand";eq.append(a)
	var pets=[];var active_ids={};var pts=0
	for uid in ["pet1","pet2"]:
		var u=units.get(uid,{})
		var pk=str(u.get("source_pet_id",""));var uuid=str(u.get("assist_uid",""))
		if pk=="" or active_ids.has(pk) or not p.get("pets") is Dictionary:continue
		var a=p.pets.get(pk,{})
		if not a is Dictionary:continue
		var stars=Aid.record_stars(a,u)
		if stars<0 or stars>10000 or uuid!=Aid.record_uid(a):continue
		active_ids[pk]=true;var n=stars*int(settings.pet_star_points);pts+=n;pets.append({"name":str(a.get("name","")),"key":pk,"uid":uuid,"stars":stars,"points":n})
	var equip=0
	var quality=GradePower.read(p,book)
	if not quality.is_empty():
		var filtered=[]
		for a in eq:
			var observed=quality.slots.get(a.slot,{})
			# A broken physical part contributes no gear estimate. Authoritative per-piece
			# grade below REPLACES, never adds to, the old configurable grade multiplier.
			if observed.get("status")=="broken":continue
			a.points-=int(a.quality)*int(settings.quality_points)
			a.quality_points=0
			if observed.get("status")=="native" and observed.id==a.id:
				a.quality=int(observed.grade);a.quality_points=int(observed.points);a.points+=a.quality_points
			filtered.append(a)
		eq=filtered
	for a in eq:equip+=int(a.points)
	if not quality.is_empty():
		# A true source-graded slot may be usable even if the older local level/extra
		# estimate has no part row. Include its quality exactly once, not a fabricated level.
		var accounted=0
		for a in eq:accounted+=int(a.get("quality_points",0))
		equip+=int(quality.total)-accounted
	var sockets=SocketPower.capture(p,book) if prepared.is_empty() else prepared
	if not sockets.get("ok",false):return {}
	var gems=int(sockets.total)
	var officer=int(units.get("hero1",{}).get("local_pet_office",{}).get("power",0))
	return {"schema":"kx.local-battle-power/1","total":leveled+equip+pts+gems+officer,"offices":officer,"level":leveled,"equipment":equip,"pets":pts,"gems":gems,"socket_components":sockets.duplicate(true),"quality_components":quality,"parts":eq,"pet_parts":pets}
static func text(power:Dictionary)->String:
	if power.is_empty():return "本机战斗力未核；原服公式未知。"
	var rows=[]
	for a in power.parts:rows.append("%s · 等级%d / 品质%d / 追加%d / 原表战力%d = %d"%[a.id,a.level,a.quality,a.addition,a.raw_power,a.points])
	for a in power.pet_parts:rows.append("%s · 当前出征个体本机%d星 = %d"%[a.name,a.stars,a.points])
	var quality:Dictionary=power.get("quality_components",{})
	if not quality.is_empty():
		rows.append("装备品质原分 %d（已含在实际佩戴中，不再叠加）：凡0／良3／上5／精8／仙15"%int(quality.total))
		for k in quality.slots:
			var g=quality.slots[k]
			if g.status=="native":rows.append("  %s %s · 品质 +%d"%[str(k),str(g.id),int(g.points)])
		if not quality.unknown.is_empty():rows.append("品质来源未核、暂不加分："+", ".join(quality.unknown))
		if not quality.broken.is_empty():rows.append("已损坏、暂不计："+", ".join(quality.broken))
		rows.append("本机等级/追加估值不等于原版全身最低追加；原版已废除「等级合适」每件+1。")
	var socket:Dictionary=power.get("socket_components",{})
	if socket.get("ok",false):
		rows.append("宝石本值 %d + 高级宝石额外 %d + 已核主手孔 %d + 非主手孔 %d"%[int(socket.base_gems),int(socket.high_bonuses),int(socket.weapon_holes),int(socket.get("other_holes",0))])
		if not socket.get("help34",false):rows.append("本机缺匹配的5670帮助第34节；非主手孔未计。")
		for r in socket.rows:rows.append("  %s #%d · %d点"%[str(r.id),int(r.uid),int(r.points)])
	return "本机战斗力 %d（非原服公式）\n人物等级 %d + 实际佩戴 %d + 已核出征幻兽 %d + 宝石/已核装备孔 %d + 圣使战力 %d\n开战锁定本次出征与实际佩戴，不随死亡/召回临时变；未核体、装备不计。\n%s"%[power.total,power.level,power.equipment,power.pets,power.gems,power.get("offices",0),"\n".join(rows)]
