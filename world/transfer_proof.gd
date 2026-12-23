extends RefCounted
## Strict, local two-sided proof. One navigation anchor is not a game door.
## Last three Chgmap fields are deliberately opaque; do not infer destinations from them.
var routes:Dictionary={}
var steps:Dictionary={}
var bad:Dictionary={}
var audit:Dictionary={}
var route_cells:Dictionary={}

func _num(s:String,hi:int=99999999)->bool:
	return s.length()>0 and s.length()<=9 and s.is_valid_int() and str(int(s))==s and int(s)>=0 and int(s)<=hi
func _key(id_:String)->bool:
	var p=id_.split("-",false)
	return p.size()==2 and _num(p[0]) and _num(p[1],4095)
func _ck(dom:String,x:String,y:String)->String:return dom+":"+x+","+y
func read_sources(route_text:String,change_text:String)->void:
	routes.clear();steps.clear();bad.clear();route_cells.clear()
	var current:=""
	for raw in route_text.split("\n",false):
		var s=raw.strip_edges().to_lower()
		if s.begins_with("[") and s.ends_with("]"):
			current=s.substr(1,s.length()-2)
			if not _key(current):current="";continue
			if routes.has(current):bad[current]=true
			else:routes[current]={}
		elif current!="" and not s.begins_with(";") and not s.begins_with("//"):
			var eq=s.find("=")
			if eq<1:continue
			var k=s.left(eq).strip_edges()
			if not(k in ["cellx","celly","routeamount"] or k.begins_with("mapid") or k.begins_with("routeindex")):continue
			if routes[current].has(k):bad[current]=true
			routes[current][k]=s.substr(eq+1).strip_edges()
	for k in routes.keys():
		var row:Dictionary=routes[k]
		if not _num(str(row.get("cellx","")),8191) or not _num(str(row.get("celly","")),8191) or not _num(str(row.get("routeamount","")),64):bad[k]=true
	for k in bad:routes.erase(k)
	for k in routes:
		var row=routes[k];var at=_ck(k.get_slice("-",0),row.cellx,row.celly)
		route_cells[at]=int(route_cells.get(at,0))+1
	for raw in change_text.split("\n",false):
		var a=raw.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=6:continue
		var valid:=true
		for i in 6:
			if not _num(a[i]):valid=false
		if not valid or not _num(a[1],8191) or not _num(a[2],8191):continue
		var k=_ck(a[0],a[1],a[2]);steps[k]=int(steps.get(k,0))+1
	var links:=0;var resolved:=0;var ready:=0
	for k in routes:
		var r:Dictionary=routes[k]
		for i in int(r.routeamount):
			links+=1
			var dest=str(r.get("mapid"+str(i),""))+"-"+str(r.get("routeindex"+str(i),""))
			if routes.has(dest):resolved+=1
		if proof(k).ok:ready+=1
	audit={"route_records":routes.size(),"directed_links":links,"target_anchors":resolved,"unique_change_cells":steps.size(),"reciprocal_directions":ready,"rejected_sections":bad.size()}
func _fail(why:String)->Dictionary:return {"ok":false,"reason":why}
func proof(key:String)->Dictionary:
	if not routes.has(key):return _fail("原路线表缺失或同编号有冲突。")
	var r:Dictionary=routes[key];var source_dom=key.get_slice("-",0)
	if str(r.routeamount)!="1" or r.size()!=5:return _fail("此处不是唯一指向的路线，不能当作单一的门。")
	var dest=str(r.get("mapid0",""))+"-"+str(r.get("routeindex0",""))
	if not routes.has(dest):return _fail("找不到目标地图的同编号路线记录。")
	var v:Dictionary=routes[dest];var dst_dom=dest.get_slice("-",0)
	if source_dom==dst_dom:return _fail("不属于已核实的跨图路线。")
	if str(v.routeamount)!="1" or v.size()!=5 or str(v.get("mapid0",""))+"-"+str(v.get("routeindex0",""))!=key:return _fail("两端不是唯一且互指的原路线。")
	if route_cells.get(_ck(source_dom,r.cellx,r.celly),0)!=1 or route_cells.get(_ck(dst_dom,v.cellx,v.celly),0)!=1:return _fail("同一实际出口格有多个路线锚点，拒绝猜测。")
	if int(steps.get(_ck(source_dom,r.cellx,r.celly),0))!=1 or int(steps.get(_ck(dst_dom,v.cellx,v.celly),0))!=1:return _fail("两端的原切图记录没有在相同脚格精确匹配。")
	return {"ok":true,"record":key,"destination_record":dest,"source_domain":source_dom,"dest_domain":dst_dom,"source_cell":Vector2i(int(r.cellx),int(r.celly)),"dest_cell":Vector2i(int(v.cellx),int(v.celly))}
