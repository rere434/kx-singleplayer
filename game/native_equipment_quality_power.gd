extends RefCounted
## Item availability and quality are facts from the user's own 5670 catalog, not the
## last digit, item tooltip colour or a +N enhancement. No save is altered.
const Add=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Wear=preload("res://game/xp_gem_reward.gd")
const Terms=preload("res://game/equipment_power_terms.gd")
static func read(p:Dictionary,book)->Dictionary:
	var src=book.socket_source
	if src==null or not src.power_terms.checked(src.root):return {}
	var ledger=Add.inspect(p)
	if ledger.is_empty():return {}
	var holders=Wear.raw_slots(p,book)
	if p.has(Pair.KEY):
		var paired=Pair.inspect(p)
		if paired.is_empty():return {}
		for slot in ["ring","ear"]:
			var key=paired.slots.get(slot,"")
			if key!="":
				var v=paired.pieces[key];holders.append({"slot":slot+"_2","id":v.id,"held":Pair.mark_of(v),"durability":int(v.wear),"uid":int(v.uid)})
	var out={"total":0,"slots":{},"unknown":[],"broken":[]}
	var ids={}
	for place in holders:
		var id:String=place.id;var slot:String=place.slot;var m=place.get("held",ledger.pieces.get(id,{}));var uid=int(place.get("uid",m.get("uid",0)))
		if out.slots.has(slot) or (uid>0 and ids.has(uid)):return {}
		if uid>0:ids[uid]=true
		var row={"id":id,"slot":slot,"uid":uid,"status":"unverified","rank":int(m.get("rank",0)),"points":0}
		out.slots[slot]=row
		var item=src.row(id) if src.item_current(id) else {}
		if item.is_empty() or src.role_issue(p,id)!="" or (slot=="right_hand" and not src.weapon_source.equipped(p,id)):
			out.unknown.append(slot);continue
		if place.has("held") and (book.catalog.items.get(id,{}).get("slot","")+"_2"!=slot or not Add.number(p.get("level"),int(book.catalog.items[id].get("usRequiredLevel",100000)),100000)):
			out.unknown.append(slot);continue
		var lost=int(place.get("durability",m.get("wear",0)));var cap=Add.wear_cap(item)
		if cap<=0 or lost>cap:out.unknown.append(slot);continue
		if lost==cap:row.status="broken";out.broken.append(slot);continue
		var native={}
		if slot=="right_hand":
			var wg=src.weapon_source.grade_source
			if wg!=null and wg.has(id) and wg.current():native=wg.row(id)
		elif src.quality.entry_current(id):native=src.quality.entry(id)
		if not Add.number(native.get("quality_rank"),0,4):out.unknown.append(slot);continue
		var grade=int(native.quality_rank)
		row.grade=grade;row.status="native";row.points=int(Terms.QUALITY[grade]);out.total+=row.points
	return out
