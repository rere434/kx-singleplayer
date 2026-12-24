extends RefCounted
## Source inventory only. Does not infer species from names, numerical proximity or appearance.
const POLICY="res://rules/dedicated_egg_policy.json"
const OVER="user://dedicated_egg.local.json"
static func digits(raw,limit:int)->bool:
	if not raw is String or raw.length()<1 or raw.length()>limit or raw[0]=="0":return false
	for i in raw.length():
		var u=raw.unicode_at(i)
		if u<48 or u>57:return false
	return true
static func policy(path:String=OVER)->String:
	var base=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not base is Dictionary or base.size()!=2 or base.get("schema")!="kx.dedicated-egg-policy/1" or base.get("mode") not in ["explicit_and_reviewed","reviewed_only","disabled"]:return ""
	if FileAccess.file_exists(path):
		var f=FileAccess.open(path,FileAccess.READ)
		if f==null or f.get_length()>4096:return ""
		var p=JSON.parse_string(f.get_as_text())
		if not p is Dictionary or p.size()!=1 or p.get("mode") not in ["explicit_and_reviewed","reviewed_only","disabled"]:return ""
		return str(p.mode)
	return str(base.mode)
static func parse(syn:String,buy:String)->Dictionary:
	var links={};var types={};var duplicate_eggs={};var listings={};var duplicate_listing={}
	for ln in syn.split("\n",false):
		var a=ln.strip_edges().split("\t",true)
		var sid=str(a[0]);var valid_sid=digits(sid,8)
		if valid_sid:types[sid]=int(types.get(sid,0))+1
		if a.size()<4 or not digits(a[3],9):continue
		var egg=str(a[3])
		if links.has(egg):duplicate_eggs[egg]=true
		links[egg]=Array(a) if a.size()==4 and valid_sid and digits(a[1],5) and digits(a[2],8) else []
	for ln in buy.split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<2 or not digits(a[1],9):continue
		var egg=str(a[1]);if listings.has(egg):duplicate_listing[egg]=true
		listings[egg]=Array(a) if a.size()==3 and a[0].length()<=128 and digits(a[2],8) and int(a[2])<=1000000 else []
	if links.size()>4096 or listings.size()>4096:return {"listing":{},"bridge":{}}
	for e in duplicate_listing:listings.erase(e)
	var valid={}
	for e in links:
		var r=links[e]
		if not r.is_empty() and types[r[0]]==1 and not duplicate_eggs.has(e) and not listings.get(e,[]).is_empty():valid[e]=r
	return {"listing":listings,"bridge":valid}
