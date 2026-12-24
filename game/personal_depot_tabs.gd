extends RefCounted
## Source tabs have separate ledgers. In the absence of per-tab original capacity, share 40 admission slots conservatively.
const Cap=preload("res://game/personal_depot_expansion.gd")
const Role=preload("res://game/role_creation.gd")
const F="singleplayer_personal_food_depot_v1"
const H="singleplayer_personal_herb_depot_v1"
static func exact(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func owner(p:Dictionary)->Array:
	var r=Role.get_role(p)
	return [] if r.is_empty() else [str(r.name),str(int(r.school_id)),str(int(r.leader)),str(r.starter_type)]
static func herb(id)->bool:
	if not id is String or id.length()!=7 or not id.is_valid_int() or str(int(id))!=id:return false
	var v=int(id)-4130000;return v>=0 and v<=10409 and v%100<10
static func food(id)->bool:
	return id is String and id.length()==7 and id.is_valid_int() and str(int(id))==id and id.left(3) in ["422","423","424"]
static func limit(id)->int:return 1 if food(id) and id.begins_with("424") else 99
static func herbs(p:Dictionary)->Dictionary:return ledger(p,H)
static func foods(p:Dictionary)->Dictionary:return ledger(p,F)
static func ledger(p:Dictionary,key:String)->Dictionary:
	var who=owner(p);if who.is_empty() or not p.get("inventory") is Dictionary:return {}
	var l=p.get(key,{"v":1,"owner":who,"slots":{},"rev":0})
	var cap=Cap.cap(p);if cap<40:return {}
	if not l is Dictionary or l.size()!=4 or not exact(l.get("v"),1,1) or l.get("owner")!=who or not exact(l.get("rev"),0,2147483647) or not l.get("slots") is Dictionary or l.slots.size()>cap:return {}
	for k in l.slots:
		var s=l.slots[k]
		if not k is String or not k.is_valid_int() or k!=str(int(k)) or not exact(int(k),1,cap) or not s is Dictionary or s.size()!=2 or not (herb(s.get("id")) if key==H else food(s.get("id"))) or not exact(s.get("n"),1,limit(s.id)):return {}
	return l

static func available(l:Dictionary,id:String)->int:
	var n=0
	for item in l.get("slots",{}).values():
		if item.id==id:n+=int(item.n)
	return n
static func draw(p:Dictionary,used:Dictionary)->bool:
	if used.is_empty():return true
	var st=foods(p);if st.is_empty() or int(st.rev)>=2147483647:return false
	var out=st.duplicate(true)
	for id in used:
		if not food(id) or not exact(used[id],1,999999) or available(st,id)<int(used[id]):return false
		var left=int(used[id])
		for n in range(1,Cap.cap(p)+1):
			if left<=0:break
			var row=out.slots.get(str(n),{})
			if row.get("id")!=id:continue
			var take=mini(left,int(row.n));left-=take;row.n=int(row.n)-take
			if row.n==0:out.slots.erase(str(n))
		if left!=0 or available(st,id)-available(out,id)!=int(used[id]):return false
	out.rev=int(st.rev)+1;p[F]=out;return not foods(p).is_empty()
