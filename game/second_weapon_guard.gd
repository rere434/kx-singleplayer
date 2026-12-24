extends RefCounted
## Pure guard: does not inspect catalogs or grant ownership.
const KEY="singleplayer_second_weapon_slot_v1"
const HAND="singleplayer_right_hand"
const CATS={"420":1,"560":2,"431":3,"440":3,"410":4,"561":4,"500":5,"570":6}
static func good_id(id)->bool:
	return id is String and id.length()==6 and id.left(3) in CATS and id.right(3) in ["000","010","020","030","040","050","060"]
static func held(p:Dictionary,id:String)->bool:
	if not good_id(id) or not p.has(KEY):return false
	var s=p[KEY]
	# Unknown prior data is preserved. Do not consume a weapon to "repair" a malformed slot.
	return not s is Dictionary or not good_id(s.get("item")) or s.get("item")==id
