extends RefCounted
## Read-only release guard: ownership containers, never historical receipts/journals.
## No reinterpretation, eviction, auto-renaming or refund on conflict.
const Add=preload("res://game/addition_state.gd")
const BAD="当前保管记录不完整，无法核实个体归属；原个体留在原处，不领取或转移。"
static func match_pet(key,pet,id:String,uid:String,where_:String)->String:
	if not key is String or not pet is Dictionary:return BAD
	var birth=pet.get("birth6",{})
	if not birth is Dictionary or (pet.has("birth6") and (not birth.get("uid") is String or birth.uid.strip_edges()=="" or birth.uid.length()>160)):return BAD
	if key==id or (uid!="" and birth.get("uid")==uid):return "%s已有相同个体编号或 UID。未领取，也不会挪走或覆盖原个体。"%where_
	return ""
static func other_job(j,id:String,uid:String,where_:String)->String:
	if not j is Dictionary:return BAD
	if j.is_empty():return ""
	if not j.get("id") is String or not j.get("pet") is Dictionary:return BAD
	return match_pet(j.id,j.pet,id,uid,where_)
static func city_conflict(p:Dictionary,id:String,uid:String,except_key:String="")->String:
	if not p.has("local_city_pet_keeper_v1"):return ""
	var d=p["local_city_pet_keeper_v1"]
	if not d is Dictionary or d.get("v")!=1 or not d.get("pets") is Dictionary or d.pets.size()>30:return BAD
	for k in d.pets:
		if except_key!="" and k==except_key:continue
		var why=match_pet(k,d.pets[k],id,uid,"仙隐城公共幻兽仓库")
		if why!="":return why
	return ""
static func conflict(p:Dictionary,id:String,uid:String,own:String,slot:String="")->String:
	# Old captures with no birth6 predate stable UIDs: match their actual storage
	# key only. Never invent an identity or allow an unidentifiable new egg.
	if id=="" or own not in ["single","family","cage","class","barracks","roster","city"] or (uid=="" and own!="cage") or (own=="cage" and slot!=id):return BAD
	if own in ["roster","city"] and slot!=id:return BAD
	var other_city=city_conflict(p,id,uid,slot if own=="city" else "")
	if other_city!="":return other_city
	var house=p.get("singleplayer_home",{});var catch_=p.get("capture",{});var family=p.get("family_incubator_v1",{});var old=p.get("egg_hatch",{})
	if not house is Dictionary or not catch_ is Dictionary or not family is Dictionary or not old is Dictionary:return BAD
	# Missing optional system is legitimate on older saves; a present ledger with a
	# missing ownership member is not evidence that the container is empty.
	if (p.has("singleplayer_home") and not house.get("pets") is Dictionary) or (p.has("capture") and not catch_.get("cages") is Dictionary) or (p.has("family_incubator_v1") and not family.get("slots") is Dictionary) or (p.has("egg_hatch") and not old.get("job") is Dictionary):return BAD
	var school=p.get("local_pet_classroom_v1",{})
	if not school is Dictionary or (p.has("local_pet_classroom_v1") and not school.get("active") is Dictionary):return BAD
	var barracks=p.get("local_pet_barracks_v1",{})
	if not barracks is Dictionary or (p.has("local_pet_barracks_v1") and not barracks.get("stationed") is Dictionary):return BAD
	var bins=[["随身名册",p.get("pets")],["房屋幻兽仓库",house.get("pets",{})],["捕兽笼",catch_.get("cages",{})],["幻兽课堂",school.get("active",{})],["幻兽兵营",barracks.get("stationed",{})]]
	for pair in bins:
		var entries=pair[1]
		if not entries is Dictionary or entries.size()>10000:return BAD
		for key in entries:
			if own=="roster" and pair[0]=="随身名册" and key==slot:continue
			var v=entries[key]
			if pair[0] in ["捕兽笼","幻兽课堂","幻兽兵营"]:
				if not v is Dictionary or not v.get("pet") is Dictionary:return BAD
				if (own=="cage" and pair[0]=="捕兽笼" or own=="class" and pair[0]=="幻兽课堂" or own=="barracks" and pair[0]=="幻兽兵营") and key==slot:continue
				v=v.pet
			var why=match_pet(key,v,id,uid,pair[0])
			if why!="":return why
	if own!="single":
		var why=other_job(old.get("job",{}),id,uid,"旧单枚孵化位")
		if why!="":return why
	var bays=family.get("slots",{})
	if not bays is Dictionary or bays.size()>40:return BAD
	for key in bays:
		if own=="family" and key==slot:continue
		var why=other_job(bays[key],id,uid,"其他批量孵化格")
		if why!="":return why
	if p.has(Add.KEY):
		var marks=Add.inspect(p)
		if marks.is_empty():return BAD+" 请检查装备封印或其他装备保管记录。"
		for piece in marks.pieces.values():
			if not piece.has("seal"):continue
			var seal=piece.seal
			var why=match_pet(seal.get("key"),seal.get("pet"),id,uid,"装备封印")
			if why!="":return why
	return ""
static func full_message(count:int,capacity:int,caged:bool=false)->String:
	var kept="这只幻兽仍在原笼，不再付费或重新捕捉。" if caged else "这枚成蛋留在原格，不再付费、不重新孵化。"
	return "随身幻兽已满（%d/%d）。%s可去探索的「地图 → 本机房屋管理 → 幻兽仓库」寄存一只未任职储备宠，腾位后回来领取；未建宠仓须先建设。也可在幻兽名单查看是否已到等级，可免费开启下一随身格。"%[count,capacity,kept]

static func occupied(p:Dictionary)->int:
	var pets=p.get("pets");var school=p.get("local_pet_classroom_v1",{})
	if not pets is Dictionary or not school is Dictionary or (p.has("local_pet_classroom_v1") and not school.get("active") is Dictionary):return 1000000
	var camp=p.get("local_pet_barracks_v1",{})
	if not camp is Dictionary or (p.has("local_pet_barracks_v1") and not camp.get("stationed") is Dictionary):return 1000000
	var city=p.get("local_city_pet_keeper_v1",{})
	if not city is Dictionary or (p.has("local_city_pet_keeper_v1") and (city.get("v")!=1 or not city.get("pets") is Dictionary or city.pets.size()>30)):return 1000000
	return pets.size()+school.get("active",{}).size()
