extends RefCounted
## Read the practice destinations, not the server encounter table. Missing domains never become original coordinates.
const Reader=preload("res://world/source_reader.gd")
const Codec=preload("res://runtime/content_db.gd")
const TABLES=["GameMap.dat","MapDesType.ini","MapDestination.ini"]
var stamps:Dictionary={}
var domain_map:Dictionary={}
var places:Dictionary={}
var facts:Dictionary={}
func _number(s:String,limit:int)->bool:
	return s!="0" and s.length()<=8 and s.is_valid_int() and str(int(s))==s and int(s)>0 and int(s)<=limit
func _sections(t:String)->Array:
	var out=[];var s={}
	for v in t.split("\n",false):
		var l=v.strip_edges()
		if l.begins_with("["):
			if not s.is_empty():out.append(s)
			s={"name":l.substr(1,l.length()-2),"invalid":false} if l.ends_with("]") else {}
		elif not s.is_empty() and l.contains("="):
			var i=l.find("=");var k=l.left(i).strip_edges().to_lower()
			if k in ["file","type","mapid","pos","mark","npcid"]:
				if s.has(k):s.invalid=true
				s[k]=l.substr(i+1).strip_edges()
	if not s.is_empty():out.append(s)
	return out
func scan(root:String):
	stamps.clear();domain_map.clear();places.clear();facts={}
	var r=Reader.new();r.open(root)
	var c=Codec.new();c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var texts={}
	for key in TABLES:
		var p=r.locate("ini/"+key);stamps[key]="" if p=="" else FileAccess.get_sha256(p) if FileAccess.get_size(p)<=8388608 else "oversize"
		if stamps[key] in ["","oversize"]:continue
		var b=FileAccess.get_file_as_bytes(p)
		if b.is_empty() or b.find(0)>=0:continue
		texts[key]=c._decode(b,c._utf8_probe(b)).trim_prefix("\uFEFF")
	var count=0
	for line in str(texts.get(TABLES[1],"")).split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("12="):count+=1 if s=="12=练级点" else 100
	var seen={}
	for s in _sections(texts.get(TABLES[0],"")):
		var id=str(s.name)
		if not _number(id,99999999):continue
		if seen.has(id) or s.invalid:seen[id]=false;domain_map.erase(id);continue
		seen[id]=true
		var rel=str(s.get("file","")).replace("\\","/").to_lower()
		if not rel.begins_with("map/map/") or rel.count("/")!=2 or not rel.ends_with(".dmap"):continue
		var stem=rel.get_file().get_basename()
		if r.valid_stem(stem):domain_map[id]=stem
	if count!=1:return
	var re_=RegEx.create_from_string("^([0-9]{1,3})[~～-]([0-9]{1,3})(练功点|练级点)$")
	var distinct={}
	for s in _sections(texts.get(TABLES[2],"")):
		if s.invalid or s.get("type","")!="12" or s.get("npcid","")!="0" or not domain_map.has(s.get("mapid","")):continue
		var m=re_.search(s.name)
		if not m:continue
		var low=int(m.get_string(1));var high=int(m.get_string(2))
		if low<=0 or high<low:continue
		var pos=str(s.get("pos","")).split(",")
		if pos.size()!=2:continue
		var valid=true
		for v in pos:
			if v!="0" and not _number(v,8191):valid=false
		if not valid:continue
		var mark=str(s.get("mark",""))
		if mark!=s.name and not mark.ends_with("适合"+m.get_string(1)+"~"+m.get_string(2)+"级玩家"):continue
		var id=str(s.mapid);var cell=Vector2i(int(pos[0]),int(pos[1]));var key=id+"/"+str(cell)
		if distinct.has(key):distinct[key]={};continue
		distinct[key]={"domain":id,"name":str(s.name),"cell":cell,"low":low,"high":high}
	for point in distinct.values():
		if point.is_empty():continue
		var id=point.domain
		if not places.has(id):places[id]=[]
		places[id].append(point)
		facts[domain_map[id]]=true
func unchanged(root:String)->bool:
	var r=Reader.new();r.open(root)
	for key in stamps:
		var p=r.locate("ini/"+key)
		var curr="" if p=="" else FileAccess.get_sha256(p) if FileAccess.get_size(p)<=8388608 else "oversize"
		if curr!=stamps[key]:return false
	return true
func here(map_id:String,arrival:String,world,cell:Vector2i,lv:int)->Dictionary:
	var domain=arrival
	if domain=="":
		var n=0
		for id in domain_map:
			if domain_map[id]==map_id:domain=id;n+=1
		if n!=1:return {}
	if domain_map.get(domain)!=map_id:return {}
	var best={};var best_score=INF
	for p in places.get(domain,[]):
		if not world.is_reachable_cell(p.cell):continue
		var gap=maxi(0,maxi(int(p.low)-lv,lv-int(p.high)))
		var d=cell.distance_squared_to(p.cell);var score=float(gap)*200000000.+d
		if score<best_score:best=p;best_score=score
	return best.duplicate()
