extends RefCounted
## Exact physical pieces, not generic gear type IDs. No enemy score, attack or damage formula.
const Add=preload("res://game/addition_state.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Wear=preload("res://game/xp_gem_reward.gd")
const POWER={"8001001":2,"8001002":4,"8001003":5}
static func zero()->Dictionary:
	return {"ok":true,"base_gems":0,"high_bonuses":0,"weapon_holes":0,"other_holes":0,"all_holes":0,"help34":false,"total":0,"rows":[]}
static func no(reason:String)->Dictionary:return {"ok":false,"message":reason}
static func capture(p:Dictionary,book)->Dictionary:
	var out=zero();var ledger=Add.inspect(p)
	if ledger.is_empty():return no("装备个体账本无效。")
	var holders=Wear.raw_slots(p,book)
	if p.has(Pair.KEY):
		var joint=Pair.inspect(p)
		if joint.is_empty():return no("独立饰品账本无法对应。")
		for slot in ["ring","ear"]:
			var key=joint.slots.get(slot,"")
			if key!="":
				var saved=joint.pieces[key]
				holders.append({"slot":slot+"_2","id":saved.id,"held":Pair.mark_of(saved)})
	var seen={};var checked=false;var source=book.socket_source
	var review=false
	if source!=null and holders.size()>0:review=source.power_terms.checked(source.root)
	out.help34=review
	for place in holders:
		var id:String=place.id;var slot:String=place.slot;var mark:Dictionary=place.get("held",ledger.pieces.get(id,{}))
		if not mark.has("socket"):continue
		var socket:Dictionary=mark.socket
		var gems=[];var base=0;var high=0;var holes=0
		for field in ["gem","gem2"]:
			var stone:String=socket.get(field,"")
			if not Add.gem_id(stone):continue
			var top=(int(stone)-8001001)%3==2
			if POWER.has(stone) or top:gems.append({"hole":1 if field=="gem" else 2,"id":stone,"base":int(POWER.get(stone,0)),"high_bonus":1 if top else 0})
		var blood=socket.get("method","")=="weapon_blood"
		if gems.is_empty() and not blood and not review:continue
		if place.has("held"):
			var record=book.catalog.items.get(id,{})
			if record.get("slot","")+"_2"!=slot or not Add.number(p.get("level"),int(record.get("usRequiredLevel",100000)),100000):return no("副槽物件与部位/人物等级不符。")
		if not checked:
			if source==null or not source.current():return no("未读到当次本机宝石原表。")
			checked=true
		if not source.item_current(id) or not source.piece_ok(id,mark) or source.role_issue(p,id)!="":return no("孔、原宝石与本件来源不符。")
		if slot=="right_hand":
			if not blood or not source.weapon_source.equipped(p,id):return no("主手真实来源、当前佩戴与孔型不符。")
			holes=int(socket.holes)
		elif blood:return no("非主手不能取得武器开洞战力。")
		elif review:holes=int(socket.holes)
		var row:Dictionary=source.row(id);var cap=Add.wear_cap(row);var wear=int(mark.get("wear",0))
		if cap<1 or wear>cap:return no("原耐久无法确认。")
		if wear==cap:continue
		var uid=int(mark.uid)
		if seen.has(uid):return no("同一个体出现在两个槽，不重复加分。")
		seen[uid]=true
		for g in gems:
			var spec=row.gems.get(g.id,{})
			if not spec.get("live",false) or not source.material_current(g.id) or int(spec.get("rank",0))!=(int(g.id)-8001001)%3+1:return no("该孔的原矿石/等级无证。")
			if g.base>0 and (spec.get("kind")!="power" or int(spec.value)!=int(g.base)):return no("战力宝石本身的本机原值不符。")
			base+=int(g.base);high+=int(g.high_bonus)
		out.base_gems+=base;out.high_bonuses+=high;out.all_holes+=holes
		if blood:out.weapon_holes+=holes
		else:out.other_holes+=holes
		out.rows.append({"slot":slot,"id":id,"uid":uid,"gems":gems,"weapon_holes":holes if blood else 0,"holes":holes,"points":base+high+holes})
	out.total=int(out.base_gems)+int(out.high_bonuses)+int(out.all_holes)
	return out
