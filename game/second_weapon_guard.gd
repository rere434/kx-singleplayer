extends RefCounted
## Pure guard: does not inspect catalogs or grant ownership.
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const KEY="singleplayer_second_weapon_slot_v1"
const HAND="singleplayer_right_hand"
const CATS={"420":1,"560":2,"431":3,"440":3,"410":4,"561":4,"500":5,"570":6}
static func good_id(id)->bool:
	return id is String and id.length()==6 and id.is_valid_int() and str(int(id))==id and id.left(3) in CATS and int(id.right(3))<=Scope.MAX_WEAPON_SUFFIX and int(id.right(1))<=4
static func legacy_id(id)->bool:
	return good_id(id) and id.right(3) in ["000","010","020","030","040","050","060"]
static func held(p:Dictionary,id:String)->bool:
	if not good_id(id) or not p.has(KEY):return false
	var s=p[KEY]
	# Unknown prior data is preserved. Do not consume a weapon to "repair" a malformed slot.
	return not s is Dictionary or not good_id(s.get("item")) or s.get("item")==id
