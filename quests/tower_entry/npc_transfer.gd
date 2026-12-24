extends RefCounted
## Narrow local NPC send receipt for original 6184. The old original text
## confirms this NPC takes the character upstairs; exact server landing is
## unknown. Preserve the actual selected safe local landing and origin, no
## original R-route or free trial/reward.
const KEY="native_tower_entry_v1"
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Role=preload("res://game/role_creation.gd")
const Recovery=preload("res://game/local_rebirth.gd")
const Reader=preload("res://world/source_reader.gd")
static func hex(s)->bool:return s is String and s.length()==64 and s.is_valid_hex_number() and s==s.to_lower()
static func _cell(a)->bool:
	return a is Array and a.size()==2 and Role._exact_int(a[0],0,67) and Role._exact_int(a[1],0,67)
static func make(task_uid:String,a:String,b:String,cell:Array)->Dictionary:
	var n=[int(cell[0]),int(cell[1])]
	return {"kind":"local_original_npc_send","quest":"6184","uid":JSON.stringify([task_uid,"6184","1778","10080",a,b,n],"",true).sha256_text(),"source_npc":"1778","source_domain":"2060","source_sha":a,"target_npc":"1783","target_domain":"10080","target_sha":b,"map":"dragon-boss","landing":n}
static func valid(d:Dictionary,r)->bool:
	if not r is Dictionary or r.size()!=11 or not hex(d.get("uid")) or not hex(r.get("source_sha")) or not hex(r.get("target_sha")) or not _cell(r.get("landing")):return false
	return Compare.same_data(r,make(d.uid,r.source_sha,r.target_sha,r.landing))
static func shape(p:Dictionary,c:Dictionary,dest:Dictionary,w:Dictionary)->bool:
	if Recovery.locked(p) or Recovery.locked(c) or not p.get(KEY) is Dictionary or not c.get(KEY) is Dictionary:return false
	var before=p[KEY];var next=c[KEY]
	if before.get("phase")!=6 or before.has("send") or next.get("phase")!=7 or not valid(next,next.get("send")) or not before.get("paid") is Dictionary or before.paid.size()!=2 or not before.paid.has("6175") or not before.paid.has("6182") or not before.get("bag") is Dictionary or not before.bag.is_empty():return false
	var b=before.duplicate(true);var n=next.duplicate(true);b.erase("phase");n.erase("phase");n.erase("send")
	if not Compare.same_data(b,n):return false
	var x=p.duplicate(true);var y=c.duplicate(true);x.erase(KEY);y.erase(KEY)
	if not Compare.same_data(x,y):return false
	var r=next.send
	if dest.get("map")!=r.map or dest.get("logical_arrival")!=r.target_domain or not Compare.same_data(dest.get("cell"),r.landing):return false
	# The actual caller repeats real F/NPC, original terrain and visible
	# safe landing verification. The writer independently refuses other
	# original map/physical instances or an unrelated NPC.
	if w.get("map")!="dragon" or w.get("known_travel_domain")!="2060" or w.get("poi_domain")!="2060" or w.get("poi_npc_id")!="1778" or w.get("poi_cell")!=[116,129] or w.get("loaded_dmap_sha256")!=r.source_sha or not w.get("external",false) or w.get("tour",true) or w.get("engaged",true) or w.get("steps_left")!=0:return false
	var pos=w.get("cell",[])
	return pos is Array and pos.size()==2 and maxi(absi(int(pos[0])-116),absi(int(pos[1])-129))<=1
static func validate_transition(p:Dictionary,c:Dictionary,dest:Dictionary,w:Dictionary)->bool:
	if not shape(p,c,dest,w):return false
	var r=c[KEY].send;var reader=Reader.new();reader.open(str(w.get("source","")))
	for pair in [["map/map/dragon.dmap",r.source_sha],["map/map/dragon-boss.dmap",r.target_sha]]:
		var file=reader.locate(pair[0])
		if file=="" or FileAccess.get_sha256(file)!=pair[1]:return false
	return true
