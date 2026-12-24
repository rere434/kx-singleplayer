extends RefCounted
## Player-invoked comparison of two independent ordinary pre-opening battle snapshots.
## Never simulates a turn, creates loot, issues a receipt or calls the player's writer.
const Sim=preload("res://game/battle_sim.gd")
const Add=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Seal=preload("res://game/equipment_seal_smith.gd")
const KEYS=["max_hp","max_mp","atk","def","spd"]
const LABEL=["生命","法力","攻击","防御","敏捷"]
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func equipped_issues(p:Dictionary,b)->String:
	if not p.has(Add.KEY) and not p.has(Pair.KEY):return ""
	if Add.inspect(p).is_empty():return "独立装备记录异常。"
	var pair_issue=Pair.battle_issue(p,b)
	if pair_issue!="":return pair_issue
	var ledger=b.egg_catalog.ledger if b.egg_catalog!=null else null
	var reason=Seal.battle_issue(p,b,ledger)
	if reason!="":return reason
	for service in [preload("res://game/equipment_refine_smith.gd"),preload("res://game/equipment_dragon_smith.gd"),preload("res://game/equipment_attach_smith.gd"),preload("res://game/equipment_high_add_smith.gd")]:
		reason=service.battle_issue(p,b)
		if reason!="":return reason
	for entry in Seal.equipped_items(p,b,false):
		var id=str(entry[0]);var mark=Add.record(p,id)
		if mark.is_empty():continue
		if int(mark.rank)>0 or int(mark.points)>0:
			if not b.addition_source.item_current(id,true) or not b.addition_source.supports_piece(id,mark):return "装备原追加表未核。"
		if mark.has("socket") or mark.has("nimbus"):
			if not b.socket_source.current(true) or not b.socket_source.item_current(id,true) or not b.socket_source.piece_ok(id,mark):return "本件原孔/宝石未核。"
			for gem in Add.socket_gems(mark):
				if not b.socket_source.material_current(gem,true):return "本件宝石原资料未核。"
	return ""
static func model(p:Dictionary,b)->Dictionary:
	var sim=Sim.new().setup(b)
	sim.start(p.duplicate(true),19,0,false)
	var hero=sim.units.get("hero1",{})
	if hero.is_empty():return {}
	var values=[]
	for k in KEYS:
		if not hero.has(k):return {}
		values.append(int(hero[k]))
	return {"values":values,"sets":hero.get("high_add_set_proof",{}).duplicate(true),"medicines":sim.vital_snapshot.duplicate(true)}
static func diff(p:Dictionary,candidate:Dictionary,b)->Dictionary:
	for test in [p,candidate]:
		var bad=equipped_issues(test,b)
		if bad!="":return no(bad)
	var before=model(p,b);var after=model(candidate,b)
	if before.is_empty() or after.is_empty():return no("当前角色战前状态无法核实。")
	if before.medicines!=after.medicines:return no("临时丹药已变化，请重新查看。")
	var d=[];var lines=PackedStringArray()
	for i in KEYS.size():
		var val=int(after.values[i])-int(before.values[i]);d.append(val)
		lines.append("%s　%d → %d　（%+d）"%[LABEL[i],before.values[i],after.values[i],val])
	var setline=PackedStringArray()
	for rk in [13,14]:
		var a=int(before.sets.get(rk,{}).get("count",0));var z=int(after.sets.get(rk,{}).get("count",0))
		if a!=z:setline.append("+%d套装件数 %d → %d"%[rk,a,z])
	if not setline.is_empty():lines.append("；".join(setline))
	lines.append("普通战斗开局技能前，不估算技能伤害、伤害减免、战后经验或官职收益。未改变当前装备。")
	return {"ok":true,"before":before.values,"after":after.values,"delta":d,"message":"\n".join(lines)}
static func primary(p:Dictionary,b,growth,id:String)->Dictionary:
	if not Gear.owned(p,id):return no("只比较自己实际持有的装备，不补假货。")
	var c=p.duplicate(true);var r;var title:String
	if b.catalog.items.has(id):
		var slot=Gear.slot_for(id);var worn=Gear.worn(p,slot)==id
		if slot=="" or not b.wear_source.item_current(id,true):return no("本件原物品资料尚未核实。")
		r=growth.unequip(c,slot) if worn else growth.equip(c,id);title="卸下" if worn else "戴入"
	elif b.armor.rows.has(id):
		var worn=b.armor.worn(p,b.armor.rows[id].slot)==id
		r=b.armor.change(c,id,worn,func(_clone):return {"ok":true});title="卸下" if worn else "戴入"
	else:return no("此页只比较实际饰品、防具；武器模式和耗材不作推算。")
	if not r.get("ok",false):return no(str(r.get("message","该件暂不能移动。")))
	var v=diff(p,c,b)
	if v.ok:v.message=title+"这件装备后\n"+str(v.message)
	return v
