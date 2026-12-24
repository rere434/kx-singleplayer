extends RefCounted
## An ordinary hero's actual equipment experience bonus. No effect on base encounter,
## companion/pet awards, Yuan amount, breeder training, or a separately staged rest bonus.
const Role=preload("res://game/role_creation.gd")
const State=preload("res://game/addition_state.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Policy=preload("res://game/socket_smith.gd")
const KEY="socket_experience_proof"
const RATES={"8001010":5,"8001011":8,"8001012":10}
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg,"code":"experience_gem"}
static func zero()->Dictionary:return {"ok":true,"bonus":0,"percent":0}
static func raw_slots(p:Dictionary,book)->Array:
	var equipped=[]
	for slot in Gear.SLOTS:
		var id=Gear.worn(p,slot)
		if id!="" and Gear.owned(p,id) and book.catalog.items.has(id) and int(p.get("level",0))>=int(book.catalog.items[id].usRequiredLevel):equipped.append({"slot":slot,"id":id})
	for slot in book.armor.LABEL:
		var id=book.armor.worn(p,slot)
		if id!="":equipped.append({"slot":slot,"id":id})
	var hand=Iron.hand(p)
	if hand not in ["","invalid"] and Iron.mode(p,book.iron_weapon_facts)==hand:equipped.append({"slot":"right_hand","id":hand})
	return equipped
## Read-only physical snapshot of all actual eligible owner gem holes at battle start.
## Settlement calls the same method with deep original source checks, before any wear or rewards.
static func capture(p:Dictionary,book,deep:=false)->Dictionary:
	var role=Role.get_role(p)
	if role.is_empty():return {"ok":true,"items":[],"raw_percent":0}
	var a=State.inspect(p)
	if a.is_empty():
		if p.has(Pair.KEY):return no("独立格与普通装备账本不能对应，此战不改经验。")
		# Do not reinterpret a malformed existing XP socket as a normal unmarked item.
		var raw=p.get(State.KEY,{})
		if raw is Dictionary and raw.get("pieces") is Dictionary:
			for item in raw.pieces.values():
				if item is Dictionary and item.get("socket") is Dictionary:
					for field in ["gem","gem2"]:
						if item.socket.get(field) in RATES:return no("经验宝石个体账本异常，不能核验此次经验。")
		return {"ok":true,"items":[],"raw_percent":0}
	var out=[];var total=0;var seen={};var source=book.socket_source
	var holders=raw_slots(p,book)
	if p.has(Pair.KEY):
		var ledger=Pair.inspect(p)
		if ledger.is_empty():return no("独立格实物号或记录无效，未核算经验。")
		for kind in ["ring","ear"]:
			var uid=ledger.slots.get(kind,"")
			if uid!="":
				var r=ledger.pieces[uid];holders.append({"slot":kind+"_2","id":r.id,"held":Pair.mark_of(r)})
	for slot in holders:
		var id:String=slot.id;var piece=slot.get("held",a.pieces.get(id,{}))
		if not piece.has("socket"):continue
		var gems=[]
		for k in ["gem","gem2"]:
			var stone=piece.socket.get(k,"")
			if RATES.has(stone):gems.append({"hole":1 if k=="gem" else 2,"stone":stone,"percent":int(RATES[stone])})
		if gems.is_empty():continue
		if slot.has("held") and (not book.catalog.items.has(id) or not State.number(p.get("level"),int(book.catalog.items[id].get("usRequiredLevel",100000)),100000)):return no("独立格经验宝石物品等级或当前原行不符。")
		if not source.current(deep) or not source.item_current(id,deep) or not source.piece_ok(id,piece) or source.role_issue(p,id)!="":return no("佩戴的经验宝石缺原部位/物品/来源证据；未改写奖励。")
		if slot.slot=="right_hand" and not source.weapon_source.equipped(p,id,deep):return no("经验宝石主手来源与实际人物不符。")
		var row=source.row(id);var cap=State.wear_cap(row);var wear=int(piece.get("wear",0))
		if cap<1 or wear>cap:return no("经验宝石实物耐久原谱异常。")
		if wear==cap:continue # The same actual physical worn but broken item has no active effect.
		if seen.has(int(piece.uid)):return no("相同经验宝石个体重复出现在多个槽，不能重复给经验。")
		seen[int(piece.uid)]=true
		for g in gems:
			var spec=row.gems.get(g.stone,{})
			if spec.get("kind")!="experience" or int(spec.get("value",-1))!=int(g.percent) or not spec.get("live",false):return no("经验宝石原值不符。")
			total+=int(g.percent)
		out.append({"id":id,"slot":slot.slot,"uid":int(piece.uid),"wear":wear,"cap":cap,"gems":gems})
	if out.is_empty():return {"ok":true,"items":[],"raw_percent":0}
	var cfg=Policy.settings()
	if cfg.is_empty() or total>out.size()*20:return no("经验宝石叠加配置或独立孔数量异常。")
	var hashes=[]
	for f in source.snapshots:hashes.append(str(f.sha))
	return {"ok":true,"schema":"kx.socket-xp/1","items":out,"raw_percent":total,"cap":int(cfg.experience_cap),"rounding":str(cfg.experience_rounding),"source_hashes":hashes,"owner":{"name":role.name,"avatar":role.avatar,"school":int(role.school_id),"level":int(p.level)}}
## Pure integer reward arithmetic, applied once to the already routed actual hero amount.
static func compute(base:int,total:int,limit:int,rounding:String)->Dictionary:
	if not State.number(base,0,1000000000) or not State.number(total,0,200) or not State.number(limit,1,160) or rounding not in ["floor","nearest","ceil"]:return no("经验宝石本机算式超范围。")
	var percentage=mini(total,limit);var raw=float(base)*float(percentage)/100.
	var extra=floori(raw)
	if rounding=="nearest":extra=roundi(raw)
	elif rounding=="ceil":extra=ceili(raw)
	return {"ok":true,"bonus":extra,"percent":percentage}
static func canonical(v):return JSON.parse_string(JSON.stringify(v))
## Caller has already checked win receipt, owner/Yuan routing and breeder plan.
## Pass the hero share BEFORE the independent rest stage. This function never mutates p, route, or res.
static func reward(p:Dictionary,book,res:Dictionary,hero_share:int,ordinary:bool,breeder_diverted:bool)->Dictionary:
	if not ordinary or breeder_diverted or hero_share<=0 or res.get("result")!="win":return zero()
	if res.get("yuanying") is Dictionary and res.yuanying.get("active")=="yuan":return zero()
	var role=Role.get_role(p)
	if role.is_empty() or not res.get("units") is Array:return zero()
	var actual={}
	for u in res.units:
		if not u is Dictionary or u.get("id")!="hero1" or u.get("side")!="ally":continue
		if not actual.is_empty():return no("经验宝石实际主角战斗快照重复。")
		actual=u
	if actual.is_empty() or actual.get("source_type")=="yuan" or actual.get("source_appearance")!=role.avatar or actual.get("name")!=role.name:return zero()
	var now=capture(p,book,true)
	if not now.ok:return now
	var old=actual.get(KEY,{})
	if now.items.is_empty():
		if not old is Dictionary or not old.is_empty():return no("战后经验宝石实物状态已变，请恢复核对后领普通战利品。")
		return zero()
	if not old is Dictionary or canonical(old)!=canonical(now):return no("普通战开始与结束的经验宝石物品、孔、磨损、来源或配置不一致，未发奖励。")
	return compute(hero_share,int(now.raw_percent),int(now.cap),str(now.rounding))
