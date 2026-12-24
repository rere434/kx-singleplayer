extends RefCounted
## Read-only projection for saved schema 1: a quantity is NOT a UID.
## Never materialise, grant, migrate or write a duplicate while inspecting a player.
const Gear=preload("res://game/accessory_catalog.gd")
const Add=preload("res://game/addition_state.gd")
static func fail(why:String)->Dictionary:return {"ok":false,"reason":why,"items":{},"slots":{}}
static func read(p:Dictionary)->Dictionary:
	if not p.get("inventory") is Dictionary or not p.get("equipment_slots",{}) is Dictionary:return fail("库存或原佩戴槽格式不符。")
	var marks=Add.inspect(p)
	if marks.is_empty():return fail("原实物号/追加/绑定记录损坏；不生成替代实物。")
	var at=p.get("equipment_slots",{});var res={"ok":true,"items":{},"slots":{"ring":"","ear":"","ring_2":"","ear_2":""}}
	for slot in ["ring","ear"]:
		var id=at.get(slot,"")
		if not id is String or (id!="" and (Gear.slot_for(id)!=slot or not Gear.owned(p,id))):return fail("佩戴记录没有对应的合法库存。")
		res.slots[slot]=id
	for id in p.inventory:
		if not id is String or Gear.slot_for(id) not in ["ring","ear"]:continue
		var count=p.inventory[id]
		if not Add.number(count,0,999999):return fail("戒耳库存数不是有效整数。")
		if int(count)==0:continue
		var slot=Gear.slot_for(id);var marked=marks.pieces.get(id,{});var worn=(res.slots[slot]==id)
		res.items[id]={"id":id,"kind":slot,"quantity":int(count),"marked_uid":int(marked.get("uid",0)),"plain_quantity":int(count)-(0 if marked.is_empty() else 1),"legacy_worn":worn,"worn_uid":int(marked.get("uid",0)) if worn else 0}
	return res
