extends RefCounted
## Independently verify original ordinal trap recipe and state row. The
## column names/timing are NOT recovered; the local placement/lifetime/contact
## mapping is explicit. Never use ordinary MagicType hit stub for a ground tile.
const NAMES={"501224":"冰冻陷阱","501225":"阳炎陷阱"}
const DB=preload("res://runtime/content_db.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const GRID="res://game/trap_grid.gd"
static func integer(v,low:int,high:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floor(float(v))==float(v) and int(v)>=low and int(v)<=high
static func coords(cell:String)->Vector2i:
	var a=cell.split(":",true)
	if a.size()!=3 or a[0]!="cell" or not a[1].is_valid_int() or not a[2].is_valid_int():return Vector2i(-1,-1)
	var v=Vector2i(int(a[1]),int(a[2]))
	return v if v.x>=0 and v.x<12 and v.y>=0 and v.y<10 and "cell:%d:%d"%[v.x,v.y]==cell else Vector2i(-1,-1)
static func cell_valid(cell:String)->bool:return coords(cell).x>=0
static func cell_uv(cell:String)->Vector2:
	var p=coords(cell)
	return Vector2((p.x+.5)/12.,(p.y+.5)/10.) if p.x>=0 else Vector2.ZERO
static func columns(id:String,rank:int)->Array:
	if id=="501224" and rank>=1 and rank<=9:return ["magic_501224","magic_501225_%d"%(floori(float(rank-1)/3.)+1),"magic_501225_beat","NULL"]
	if id=="501225" and rank>=1 and rank<=9:return ["magic_501225","buff225","trample_mine1","NULL"]
	return []
static func recipes(root:String)->Dictionary:
	var db=DB.new();db.root_path=root
	var p=db._safe_file(["ini","trapeffect.ini"])
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()>65536:return {}
	var groups={};var seen={};var split=RegEx.new();split.compile("\\S+")
	while f.get_position()<f.get_length():
		var ln=f.get_line().trim_prefix("\uFEFF").strip_edges()
		if ln.length()>2048:return {}
		var row=split.search_all(ln).map(func(m):return m.get_string())
		if row.size()<2 or not NAMES.has(row[0]) or not str(row[1]).is_valid_int() or int(row[1]) not in range(1,10) or str(int(row[1]))!=row[1]:continue
		var key=row[0]+":"+row[1]
		if seen.has(key):groups.erase(key);continue
		seen[key]=true
		if row.size()!=6:continue
		var want=columns(row[0],int(row[1]))
		if row.slice(2).map(func(x):return str(x).to_lower())!=want.map(func(x):return str(x).to_lower()):continue
		groups[key]=want
	p=db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()>4194304:return {}
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var out={};seen={}
	var keys=["dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc","dwScreen","dwCard"]
	if not keys.all(func(k):return h.count(k)==1):return {}
	var cols={}
	for k in keys:cols[k]=h.find(k)
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:return {}
		var raw=ln.get_slice("\t",cols.dwSkillID)
		var id=raw.left(6);var grade=int(raw.right(2));var key=id+":"+str(grade)
		if raw.length()!=8 or not groups.has(key) or raw!=id+"%02d"%grade:continue
		if seen.has(key):out.erase(key);continue
		seen[key]=true
		var row=ln.split("\t",true)
		if row.size()!=h.size():continue
		var ice=id=="501224"
		var want={"strNameEffect":"NULL","strAddEffect":"NULL" if ice else "trample_mine1","strStatusEffect":"buff504" if ice else "magic_406_ground","strEventEffect":"NULL" if ice else "trample_mine1","eIsGoodStatus":"0","bShow":"1","dwTurnAmount":"1" if ice else "3","strStatusName":"冰冻陷阱" if ice else "爆炸陷阱","strStatusDesc":"摆放一个冰冻陷阱" if ice else "摆放一个爆炸陷阱","dwScreen":"0","dwCard":"0"}
		if not want.keys().all(func(k):return row[cols[k]]==want[k]):continue
		out[key]={"groups":groups[key],"status":want.strStatusEffect,"tick":want.strEventEffect,"add":want.strAddEffect,"turns":int(want.dwTurnAmount)}
	return out

static func unit(s:Dictionary,id:String)->Dictionary:
	for u in s.get("units",[]):
		if u.get("id")==id:return u
	return {}
static func record(r:Dictionary,known:Dictionary)->bool:
	var id=str(r.get("skill",""));var rank=r.get("rank",0)
	if not NAMES.has(id) or not integer(rank,1,9) or not cell_valid(str(r.get("cell",""))) or str(r.get("owner",""))=="" or str(r.get("source_body",""))=="":return false
	var k=id+":"+str(int(rank));var spec=known.get(k,{})
	return not spec.is_empty() and r.get("trap_groups")==spec.groups and r.get("status_group")==spec.status and r.get("tick_group")==spec.tick
static func same(a:Dictionary,b:Dictionary,known:Dictionary)->bool:
	if not record(a,known) or not record(b,known):return false
	for k in ["skill","rank","cell","owner","source_body","trap_groups","status_group","tick_group"]:
		if a.get(k)!=b.get(k):return false
	return true
static func place_ok(s:Dictionary,looks:Dictionary,e:Dictionary,known:Dictionary,route:Dictionary)->bool:
	if e.get("kind")!="trap_place" or e.get("actor")!=e.get("owner") or e.get("actor")!="hero1" or e.get("target")!=e.get("cell") or not record(e,known) or not integer(e.get("amount"),1,100000) or not integer(e.get("ends_round"),int(s.get("round",0))+1,100000):return false
	var u=unit(s,"hero1");if u.is_empty() or u.get("source_appearance")!=e.source_body or looks.get("hero1")!=e.source_body or int(u.get("hp",0))<=0 or int(u.get("mp",0))<int(e.amount):return false
	if s.get("traps",{}).has(e.cell) or not e.has("source_route") or route.is_empty() or not Ranks.exact_route(e.source_route,route):return false
	if ResourceLoader.exists(GRID):
		var units={}
		for q in s.get("units",[]):units[str(q.id)]=q
		var grid=load(GRID)
		if not e.cell in grid.available(units,s.get("traps",{})):return false
	var a=route.actions
	return int(a.get("bHasIntone",0))==1 and int(a.get("uIntoneAction",0))==901 and int(a.get("uHitCount",-1))==0 and int(a.get("uAtkAction",-1))==0 and int(a.get("bHasAtk",-1))==(0 if e.skill=="501224" else 1)
static func trigger_record(s:Dictionary,looks:Dictionary,events:Array,index:int,known:Dictionary)->Dictionary:
	var e=events[index]
	if e.get("kind")!="trap_trigger" or e.get("actor")!=e.get("owner") or not record(e,known):return {}
	var cell=str(e.cell);var r=s.get("traps",{}).get(cell,{})
	if not same(e,r,known):return {}
	var v=unit(s,str(e.get("target","")))
	if v.is_empty() or v.get("side")==r.get("side") or looks.get(str(e.target))!=e.get("target_body") or v.get("source_appearance")!=e.get("target_body"):return {}
	for j in range(index-1,-1,-1):
		var q=events[j]
		if q.get("kind")=="trap_trigger" and q.get("cell")==cell:return {}
		if q.get("kind")=="trap_step" and q.get("target")==cell and q.get("actor")==e.target and q.get("stepping_body")==e.target_body and same(q,e,known):return r
	return {}
static func route_feedback(s:Dictionary,looks:Dictionary,e:Dictionary)->bool:
	if e.get("kind")!="trap_move" or e.get("skill")!="attack" or typeof(e.get("cancelled"))!=TYPE_BOOL or not e.get("cells") is Array or e.cells.is_empty() or e.cells.size()>120:return false
	var a=str(e.get("actor",""));var b=str(e.get("target",""))
	var units={}
	for u in s.get("units",[]):units[str(u.id)]=u
	if not units.has(a) or not units.has(b) or units[a].get("side")==units[b].get("side") or int(units[a].get("hp",0))<=0 or int(units[b].get("hp",0))<=0 or units[a].get("source_appearance")!=e.get("source_body") or looks.get(a)!=e.get("source_body") or units[a].get("local_counter_melee")!=true:return false
	if not ResourceLoader.exists(GRID):return false # never invent route when the actual shared grid module is absent
	var grid=load(GRID);var planned=grid.path(units,a,b)
	if e.cells.size()>planned.size() or e.cells!=planned.slice(0,e.cells.size()):return false
	return bool(e.cancelled) or e.cells.size()==planned.size()
static func key(r:Dictionary,target:String)->String:
	return "%s|%s|%s|%s|%d"%[str(r.get("owner","")),str(r.get("skill","")),str(r.get("cell","")),target,int(r.get("rank",0))]
static func state_key(r:Dictionary,target:String,generation:int)->String:
	return "trap_state:"+key(r,target)+":"+str(generation)
static func grid_key(r:Dictionary)->String:
	return "trap_grid:"+key(r,"ground")+":"+str(r.get("ends_round",0))
static func group_ref(name_:String,field:String,anchor:String)->Dictionary:
	return {} if name_.is_empty() or name_=="NULL" else {"name":name_,"field":field,"anchor":anchor}
