extends RefCounted
## Caught, not yet released: a bag distinct from carried pets, incubator and house.
const KEY="capture_cage_space_v1"
const RULE="res://rules/capture_cage_space.json"
const OVER="user://capture_cage_space.local.json"
const Space=preload("res://game/pet_roster_space.gd")
const ORIGINAL_MAX=10
static func reject(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(RULE))
	if not c is Dictionary or c.size()!=2 or c.get("schema")!="kx.capture-cage-space/1":return {}
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>512:return {}
		var raw=f.get_as_text();var o=JSON.parse_string(raw)
		if not o is Dictionary or o.size()>1 or (not o.is_empty() and (not o.has("new_adventure_capacity") or raw.count('"new_adventure_capacity"')!=1)):return {}
		if o.has("new_adventure_capacity"):c.new_adventure_capacity=o.new_adventure_capacity
	return c if Space.whole(c.get("new_adventure_capacity"),1,ORIGINAL_MAX) else {}
static func mark_new(p:Dictionary,legacy:int)->Dictionary:
	var c=config();var who=Space.identity(p)
	if c.is_empty() or who.is_empty() or p.has(KEY) or not Space.whole(legacy,1,100000000):return reject("捕兽牢笼参数或角色身份异常；本次未建档。")
	p[KEY]={"v":1,"owner":who,"mode":"new_adventure" if who.opening=="adventure" else "preserved","limit":int(c.new_adventure_capacity) if who.opening=="adventure" else legacy}
	return {"ok":true}
static func inspect(p:Dictionary,legacy:int)->Dictionary:
	var cap=p.get("capture",{});var old=not p.has(KEY)
	if not cap is Dictionary or not cap.get("cages",{}) is Dictionary or not Space.whole(legacy,1,100000000):return reject("捕兽牢笼记录不完整；原笼保留。")
	var n=cap.get("cages",{}).size();var limit=legacy;var mode="preserved"
	if not old:
		var s=p[KEY];var who=Space.identity(p)
		if not s is Dictionary or s.size()!=4 or not Space.whole(s.get("v"),1,1) or who.is_empty() or not Space.same_owner(s.get("owner"),who) or s.get("mode") not in ["new_adventure","preserved"] or not Space.whole(s.get("limit"),1,100000000):return reject("牢笼资格与当前角色不符；原笼保留，仍可正常放出。")
		limit=int(s.limit);mode=s.mode
		if (mode=="new_adventure" and (who.opening!="adventure" or limit>ORIGINAL_MAX)) or (mode=="preserved" and who.opening=="adventure"):return reject("牢笼格数与建角来源不符；原笼保留。")
	return {"ok":true,"limit":limit,"n":n,"legacy":mode=="preserved","unmarked":old}
static func room(p:Dictionary,legacy:int)->Dictionary:
	var v=inspect(p,legacy)
	if not v.ok:return v
	if v.n>=v.limit:return {"ok":false,"full":true,"message":"牢笼已满（%d/%d），先放出已有幻兽；没有吞宠或扣费。"%[v.n,v.limit]}
	return v
