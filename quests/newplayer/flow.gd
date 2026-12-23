extends RefCounted
const KEY="beginner_source_visit_v1"
const FIRST="3752"
func phase(p:Dictionary,r:Dictionary)->int:
	if not p.has(KEY):return 0
	if not p[KEY] is Dictionary:return -1
	var s:Dictionary=p[KEY]
	if s.get("v")!=1 or s.get("quest")!=FIRST or s.get("stage")!="visited" or s.get("stamp")!=r.get("stamp",""):return -1
	return 1
func _at(r:Dictionary,w:Dictionary,src:String)->bool:
	if r.get("id")!=FIRST or r.get("read_only",true) or w.get("external")!=true or w.get("source")!=src or w.get("map")!=r.physical or w.get("engaged")!=false or w.get("steps_left")!=0:return false
	var n:Dictionary=r.end;var c=w.get("cell",[])
	return w.get("poi_domain")==n.map and w.get("poi_npc_id")==n.id and w.get("poi_cell")==n.cell and c is Array and c.size()==2 and absf(c[0]-n.cell[0])<=1 and absf(c[1]-n.cell[1])<=1
func receive(p:Dictionary,catalog,w:Dictionary,on_site:bool,opt_in:bool,writer:Callable)->Dictionary:
	var r:Dictionary=catalog.records.get(FIRST,{})
	if not opt_in or not on_site or r.is_empty() or phase(p,r)!=0 or not _at(r,w,catalog.root):return {"ok":false,"message":"并未在原接引人处确认，或已访问/记录发生变化；没有改档。"}
	var lv=p.get("level")
	if (not lv is float and not lv is int) or not is_finite(float(lv)) or lv!=floor(lv) or lv<int(r.min) or lv>int(r.max):return {"ok":false,"message":"人物不在原任务等级范围。"}
	if not catalog.fresh(r):return {"ok":false,"message":"原任务表、地图或该场景的必需资料已变，请重读。"}
	if not writer.is_valid():return {"ok":false,"message":"无法写入本机存档。"}
	var next=p.duplicate(true);next[KEY]={"v":1,"quest":FIRST,"stage":"visited","stamp":r.stamp}
	var sent=writer.call(next)
	if not sent is Dictionary or sent.get("ok")!=true:return {"ok":false,"message":"保存失败，没有推进新手接引。"}
	p[KEY]=next[KEY]
	var n:Dictionary=r.end;var alias=str(r.end_check.get("npc_name",""))
	var title=str(n.name)+("（NPC名："+alias+"）" if alias!="" and alias!=n.name else "")
	return {"ok":true,"message":"已当面走访 %s · NPC %s，单机收据已存。不写原服旗标，也不发原奖。"%[title,n.id]}
