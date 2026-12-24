extends RefCounted
## Local stations are never original NPCs or source gates.
const Source=preload("res://world/source_reader.gd")
const Maps=preload("res://world/map_labels.gd")
const Gate=preload("res://world/native_gate.gd")
const Patio=preload("res://game/local_patrol.gd")
const CONFIG="res://rules/local_travel.json"
const ORDER=["bamboo","southgate","hou-pk01","5topure05-01"]
const DIRS=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP,Vector2i(1,1),Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1)]
var cfg:Dictionary={}
var index
var native
var source:=""
var supplement:=""
func fail(t:String)->Dictionary:return {"ok":false,"reason":t}
func setup(root:String,extra:String)->bool:
	source=root;supplement=extra;cfg={}
	var c=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not c is Dictionary or c.get("schema")!="kx.local-travel/1" or not c.get("maps") is Dictionary:return false
	for id in ORDER:
		var row=c.maps.get(id,{})
		if not row is Dictionary or not row.has_all(["name","dmap","dims","picture","domains","spots","exclude"]):return false
		cfg[id]=row
	index=Maps.new();index.scan(root);native=Gate.new()
	return index.fresh() and native.read_tables(root)
static func point(a)->Vector2i:return Vector2i(int(a[0]),int(a[1]))
static func on_mask(g:Dictionary,c:Vector2i)->bool:
	return c.x>=0 and c.y>=0 and c.x<int(g.cols) and c.y<int(g.rows) and g.grid[c.y*int(g.cols)+c.x]!=0
static func can_step(g:Dictionary,from:Vector2i,to:Vector2i)->bool:
	return on_mask(g,to) and (from.x==to.x or from.y==to.y or (on_mask(g,Vector2i(from.x,to.y)) and on_mask(g,Vector2i(to.x,from.y))))
static func xy(g:Dictionary,c:Vector2)->Vector2:
	return Vector2(g.origin)+Vector2((c.x-c.y)*float(g.step.x),(c.x+c.y)*float(g.step.y))
static func path(g:Dictionary,start:Vector2i,end:Vector2i)->Array:
	if not on_mask(g,start) or not on_mask(g,end):return []
	if int(g.cols)*int(g.rows)>20000:return long_path(g,start,end)
	var visited={start:start};var queue:Array[Vector2i]=[start];var i=0
	while i<queue.size() and i<20000 and not visited.has(end):
		var c=queue[i];i+=1
		for d in DIRS:
			var n=c+d
			if not visited.has(n) and can_step(g,c,n):visited[n]=c;queue.append(n)
	if not visited.has(end):return []
	var result:Array=[end];var at=end
	while at!=start:at=visited[at];result.push_front(at)
	return result
# Packed parents/queue avoid Variant Dictionary footprint and prove actual
# reachability across full original DMAP dimensions, not a 20k early cutoff.
static func long_path(g:Dictionary,start:Vector2i,end:Vector2i)->Array:
	var w=int(g.cols);var h=int(g.rows);var count=w*h
	if count<1 or count>4000000 or g.grid.size()!=count or not on_mask(g,start) or not on_mask(g,end):return []
	if start==end:return [end]
	var first=start.y*w+start.x;var goal=end.y*w+end.x
	var prev=PackedInt32Array();prev.resize(count);prev.fill(-1)
	var queue=PackedInt32Array();queue.append(first);prev[first]=first
	var i=0
	while i<queue.size() and prev[goal]<0:
		var idx=int(queue[i]);i+=1
		var c=Vector2i(idx%w,int(idx/w))
		for d in DIRS:
			var n=c+d
			if n.x<0 or n.y<0 or n.x>=w or n.y>=h:continue
			var k=n.y*w+n.x
			if prev[k]>=0 or not can_step(g,c,n):continue
			prev[k]=idx;queue.append(k)
	if prev[goal]<0:return []
	var rev=[];var at=goal
	while at!=first:
		rev.append(Vector2i(at%w,int(at/w)));at=int(prev[at])
	rev.reverse();return rev
static func nearby(a:Vector2i,b:Vector2i,dist:int=2)->bool:
	return b.x>=0 and maxi(absi(a.x-b.x),absi(a.y-b.y))<=dist
func reserved(id:String,g:Dictionary,spawn:Vector2i)->Array:
	var result=[]
	for p in cfg[id].exclude:result.append(point(p))
	var entry=spawn+Vector2i(-1,-5)
	if not on_mask(g,entry):
		var best=2147483647;var chosen=Vector2i(-1,-1)
		for y in int(g.rows):
			for x in int(g.cols):
				var n=Vector2i(x,y);var cost=n.distance_squared_to(entry)
				if on_mask(g,n) and cost<best:best=cost;chosen=n
		entry=chosen
	result.append(entry);result.append(spawn)
	for domain in cfg[id].domains:
		for flag in index.flags.get(domain,[]):result.append(flag.cell)
		for key in native.proof.route_cells:
			if key.get_slice(":",0)!=domain:continue
			var coords=key.get_slice(":",1).split(",")
			if coords.size()==2:result.append(Vector2i(int(coords[0]),int(coords[1])))
		for key in native.proof.steps:
			if key.get_slice(":",0)!=domain:continue
			var coords=key.get_slice(":",1).split(",")
			if coords.size()==2:result.append(Vector2i(int(coords[0]),int(coords[1])))
	for item in g.get("props",[]):result.append(item.get("at",Vector2i(-1,-1)))
	return result
func _visible_pixel(g:Dictionary,r,p:Vector2,cache:Dictionary,stamps:Dictionary)->bool:
	var lay:Dictionary=g.layers[-1];var local=p-Vector2(lay.offset)
	var tile=Vector2i((local/128.).floor())
	if tile.x<0 or tile.y<0 or tile.x>=int(lay.cols) or tile.y>=int(lay.rows):return false
	var key:int=lay.ids[tile.y*int(lay.cols)+tile.x]
	if key==65535:return false
	var file:String=str(lay.files.get(key,""))
	if file=="":return false
	if not cache.has(file):
		cache[file]=r.decode_image(file)
		if cache[file]!=null:stamps[file]=FileAccess.get_sha256(file)
	var im:Image=cache[file]
	if im==null or stamps.get(file,"")=="":return false
	var uv=(local-Vector2(tile)*128.)/128.
	var px=Vector2i(uv*Vector2(im.get_size())).clamp(Vector2i.ZERO,im.get_size()-Vector2i.ONE)
	return im.get_pixelv(px).a>=0.65
func _leg_visible(g:Dictionary,r,trail:Array,cache:Dictionary,stamps:Dictionary)->bool:
	if trail.is_empty():return false
	for i in trail.size():
		var p=xy(g,Vector2(trail[i]))
		if not _visible_pixel(g,r,p,cache,stamps):return false
		if i>0:
			var prev=xy(g,Vector2(trail[i-1]))
			for t in [.25,.5,.75]:
				if not _visible_pixel(g,r,prev.lerp(p,t),cache,stamps):return false
	return true
func inspect(id:String)->Dictionary:
	if not cfg.has(id):return fail("不是本机四张正式探索地景。")
	var row=cfg[id];var r=Source.new();r.open(source,supplement)
	var primary=Source.new();primary.open(source)
	var dmap=primary.locate("map/map/"+id+".dmap")
	if dmap=="" or not primary.ids().has(id):return fail("缺源实体 "+id+".dmap")
	if FileAccess.get_sha256(dmap)!=row.dmap:return fail("原地形版本与已验证站位不符；不猜地址。")
	var domains:Array=index.ids_by_file.get(id,[]).duplicate();domains.sort()
	var expected:Array=row.domains.duplicate();expected.sort()
	if domains!=expected:return fail("逻辑图域变化，暂不设单机站。")
	var g=r.read_map(id)
	if g.has("error"):return fail(str(g.error))
	if Vector2i(g.cols,g.rows)!=point(row.dims) or Vector2i(g.picture)!=point(row.picture) or g.layers.is_empty():return fail("原图格网或地表尺寸变化。")
	var stamps={dmap:row.dmap}
	if id=="bamboo":
		for rel in Patio.BAMBOO_FILES:
			var f=r.locate(rel)
			if f=="" or FileAccess.get_sha256(f)!=Patio.BAMBOO_FILES[rel]:return fail("竹林已验证地景指纹不符。")
			stamps[f]=Patio.BAMBOO_FILES[rel]
	var total:=0;var present:=0
	for lay in g.layers:
		total+=int(lay.total);present+=int(lay.present)
		for rel in [lay.source,lay.ani]:
			var f=r.locate(rel)
			if f=="":return fail("缺原地表索引 "+str(rel))
			stamps[f]=FileAccess.get_sha256(f)
	var spawn=r.spawn_cell(g)
	if spawn!=Vector2i(int(g.cols/2),int(g.rows/2)):return fail("中心出生点不可走；不另猜返程落点。")
	var occupied=reserved(id,g,spawn);var cached={}
	for value in row.spots:
		var c=point(value);var available=true
		for p in occupied:
			if nearby(c,p):available=false;break
		if not available:continue
		if id=="bamboo":
			var map_point=xy(g,Vector2(c))*Vector2(450,188)/Vector2(g.picture)
			if not Geometry2D.is_point_in_polygon(map_point,PackedVector2Array(Patio.BAMBOO_VIEW)):continue
		var safe=path(g,spawn,c)
		if safe.is_empty() or not _leg_visible(g,r,safe,cached,stamps):continue
		var back=path(g,c,spawn)
		if back.is_empty() or not _leg_visible(g,r,back,cached,stamps):continue
		for file in stamps:
			if FileAccess.get_sha256(file)!=stamps[file]:return fail("核验过程中资源已变。")
		return {"ok":true,"id":id,"name":row.name,"station":c,"spawn":spawn,"total":total,"present":present,"missing":total-present,"missing_layers":g.get("missing_layers",[]).duplicate(),"digest":row.dmap,"source_signature":index.index.signatures.duplicate(true),"native_signature":native.tables.duplicate(true),"stamps":stamps,"forward":safe,"reverse":back,"raw":g,"reader":r}
	return fail("无真实可达、可见主地表且有返程的无冲突站位。")
func fingerprint(q:Dictionary)->Dictionary:
	var p=q.duplicate(false);p.erase("raw");p.erase("reader");return p
func original_precedence(w,destination:String)->bool:
	var possible:Array=native.by_file.get(w._current_id,[])
	for logical in possible:
		if not Gate.allows_domain(w._arrival_domain,logical,possible):continue
		for key in native.proof.routes:
			if key.get_slice("-",0)!=logical:continue
			var q=native.proof.proof(key)
			if q.ok and native.maps.get(q.dest_domain,"")==destination and Gate.new().verify(w,logical,key).ok:return true
	return false
func source_domain_ok(w)->bool:
	if not cfg.has(w._current_id):return false
	return w._arrival_domain=="" or (cfg[w._current_id].domains.size()==1 and cfg[w._current_id].domains[0]==w._arrival_domain)
