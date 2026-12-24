extends RefCounted
## Shared local isometric screen projection/ground logic. Original uTarget14
## proves ground selection, not these server coordinates or path algorithm.
const Formation=preload("res://game/local_battle_formation.gd")
const COLS=12
const ROWS=10
const FEET={"hero1":Vector2(.64,.69),"hero2":Vector2(.76,.82),"pet1":Vector2(.51,.63),"pet2":Vector2(.58,.83),"enemy1":Vector2(.24,.42),"enemy2":Vector2(.39,.51)}
const TRIO_FEET={"enemy1":Vector2(.166,.38),"enemy2":Vector2(.365,.425),"enemy3":Vector2(.26,.65)}
static func feet(count_:int)->Dictionary:
	var a=FEET.duplicate()
	if count_==3:a.merge(TRIO_FEET,true)
	var extra=Formation.placements(count_)
	for id in extra:a[id]=extra[id].foot
	return a
static func coords(id:String)->Vector2i:
	var bits=id.split(":")
	if bits.size()!=3 or bits[0]!="cell" or not bits[1].is_valid_int() or not bits[2].is_valid_int():return Vector2i(-1,-1)
	var v=Vector2i(int(bits[1]),int(bits[2]))
	return v if valid(v) and key(v)==id else Vector2i(-1,-1)
static func valid(v:Vector2i)->bool:return v.x>=0 and v.x<COLS and v.y>=0 and v.y<ROWS
static func key(v:Vector2i)->String:return "cell:%d:%d"%[v.x,v.y]
static func normalized(v:Vector2i)->Vector2:return Vector2((v.x+.5)/COLS,(v.y+.5)/ROWS)
static func cell_at(uv:Vector2)->Vector2i:return Vector2i(floori(uv.x*COLS),floori(uv.y*ROWS))
static func occupied(units:Dictionary)->Dictionary:
	var count_=units.values().filter(func(u):return u.get("side")=="enemy").size()
	var layout=feet(count_);var result={};var used={}
	for id in units:
		var seat=str(units[id].get("physical_slot",id))
		if (seat!=id and (id not in ["hero1","pet1"] or seat not in ["hero1","pet1"])) or not layout.has(seat):return {}
		var v=cell_at(layout[seat])
		if not valid(v) or used.has(v):return {}
		used[v]=true;result[id]=v
	return result
static func available(units:Dictionary,traps:Dictionary)->Array:
	var occupied_=occupied(units)
	if occupied_.is_empty():return []
	var out=[]
	# Outer margin and HUD zones are not playable placements; actors still
	# may approach across inbounds edge cells.
	for y in range(2,9):
		for x in range(1,11):
			var c=Vector2i(x,y);var id=key(c)
			if not c in occupied_.values() and not traps.has(id):out.append(id)
	return out
static func distance(a:Vector2i,b:Vector2i)->int:return absi(a.x-b.x)+absi(a.y-b.y)
static func path(units:Dictionary,actor:String,target:String)->Array:
	var occ=occupied(units)
	if not occ.has(actor) or not occ.has(target) or actor==target:return []
	var start:Vector2i=occ[actor];var goal:Vector2i=occ[target]
	# Shared deterministic shortest approach to the actual target neighbor,
	# through empty cells only. No teleport/target cell overlap, no free move.
	var queue=[start];var parent={start:start};var blocked=occ.values()
	var finish=Vector2i(-1,-1)
	while not queue.is_empty():
		var c:Vector2i=queue.pop_front()
		if distance(c,goal)==1:finish=c;break
		var ns=[c+Vector2i(1,0),c+Vector2i(-1,0),c+Vector2i(0,1),c+Vector2i(0,-1)]
		ns.sort_custom(func(a,b):return distance(a,goal)<distance(b,goal) if distance(a,goal)!=distance(b,goal) else (a.y<b.y if a.y!=b.y else a.x<b.x))
		for q in ns:
			if not valid(q) or q in blocked or parent.has(q):continue
			parent[q]=c;queue.append(q)
	if not valid(finish):return []
	var reversed=[]
	while finish!=start:
		reversed.push_front(key(finish));finish=parent[finish]
	return reversed
