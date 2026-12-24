extends RefCounted
## A convenience pointer to one born, carried specimen. Never an ownership record, trade, or battle slot.
const Custody=preload("res://game/mature_egg_custody.gd")
const Cap=preload("res://game/capture_system.gd")
const Rel=preload("res://game/pet_relief.gd")
const Role=preload("res://game/role_creation.gd")
static func word(v,maxn:int)->bool:
	if not v is String or v.length()<1 or v.length()>maxn or v.strip_edges()!=v:return false
	for i in v.length():
		var c=v.unicode_at(i);if c<32 or c==127:return false
	return true
static func canonical(v)->bool:
	if not v is Dictionary or v.size()!=5 or v.get("kind")!="stroll" or not word(v.get("id"),160) or not word(v.get("uid"),160):return false
	var type=v.get("species");if not type is String or type.length()>9 or not type.is_valid_int() or int(type)<1 or str(int(type))!=type:return false
	var placement=v.get("seat")
	return placement in ["reserve","pet1","pet2","deputy1","deputy2","first1","first2","first3","first4","first5","first6","first7","first8","first9"]
static func seat(p:Dictionary,k:String,pet:Dictionary)->String:
	if not pet.get("deployed") is bool:return ""
	var main=Cap.formation(p)
	if pet.deployed:
		if pet.has(Rel.KEY) or pet.has(Rel.FIRST):return ""
		for pos in ["pet1","pet2"]:
			if main.get(pos,{}).get("id")==k:return pos
		return ""
	if pet.has(Rel.KEY) and pet.has(Rel.FIRST):return ""
	if pet.has(Rel.KEY):
		return "deputy"+str(int(pet[Rel.KEY])) if Role._exact_int(pet[Rel.KEY],1,2) else ""
	if pet.has(Rel.FIRST):
		return "first"+str(int(pet[Rel.FIRST])) if Role._exact_int(pet[Rel.FIRST],1,9) else ""
	return "reserve"
static func deny(why:String)->Dictionary:return {"ok":false,"why":why}
static func resolve(h,s,ref:Dictionary,require_strolling:bool=false)->Dictionary:
	if not canonical(ref):return deny("遛宠快捷位格式无效。")
	if not is_instance_valid(s) or not s.enabled or s.config_issue!="" or h.training or h.block_save or h.screen!="world" or h.world_view!=s.w or s.w._tour or s.w._merchant_open() or s.w._occupied or s.w.is_jumping():return deny("当前地图或本机配置不能遛宠。")
	var p=h.profile.get("pets",{}).get(ref.id)
	if not p is Dictionary or p.get("type_id")!=ref.species or not p.get("birth6") is Dictionary or p.birth6.get("uid")!=ref.uid:return deny("原来绑定的那只幻兽不在随身名单；不带出同名或同种替身。")
	var born=h.growth.initials.inspect(p)
	if not born.ok or born.uid!=ref.uid:return deny("出生记录、原物种或UID无法复核。")
	if Custody.conflict(h.profile,ref.id,ref.uid,"roster",ref.id)!="":return deny("此个体保管归属冲突；未放出或转移。")
	if seat(h.profile,ref.id,p)!=ref.seat:return deny("出征或候补位置与绑定时不同；恢复原位或重新绑定。")
	if require_strolling and (s.selected!=ref.id or s.birth_uid!=ref.uid or not is_instance_valid(s.actor)):return deny("请先用原遛宠按钮放出要绑定的这一只。")
	return {"ok":true,"name":str(p.get("name","幻兽")),"ref":ref}
static func current(h,s)->Dictionary:
	if not is_instance_valid(s) or s.selected=="" or s.birth_uid=="":return deny("请先实际放出一只随身宠。")
	var p=h.profile.get("pets",{}).get(s.selected);if not p is Dictionary:return deny("随身名册未见当前遛宠。")
	var ref={"kind":"stroll","id":str(s.selected),"uid":str(s.birth_uid),"species":str(p.get("type_id","")),"seat":seat(h.profile,s.selected,p)}
	return resolve(h,s,ref,true)
static func fire(h,s,ref:Dictionary)->Dictionary:
	var proof=resolve(h,s,ref)
	if not proof.ok:
		if is_instance_valid(s) and s.selected==ref.get("id") and s.birth_uid==ref.get("uid"):s.rest()
		return proof
	if s.selected!="":
		if s.selected!=ref.id or s.birth_uid!=ref.uid:return deny("另一只幻兽正在同行；请先收回，不自动换宠。")
		s.rest();return {"ok":true,"why":"已收回 "+proof.name+"；出战阵容未改。"}
	if not s.choose(ref.id):return deny(s.last_message if s.last_message!="" else "原身体或动作不完整，未显示替身。")
	return {"ok":true,"why":proof.name+" 已出来同行。"}
