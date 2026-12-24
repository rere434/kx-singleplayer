extends RefCounted
## Original map image is keyed by the logical domain, NOT the physical DMAP stem.
var scanned=false
var domain_to_file:Dictionary={}
var files_to_domains:Dictionary={}
var images:Dictionary={}
func parse_table(bytes:PackedByteArray,wanted:Array)->Dictionary:
	var rows={};var dup={};var active=""
	if bytes.is_empty() or bytes.find(0)>=0:return rows
	# Unused fields can contain GBK descriptions. Only ASCII keys / required paths are interpreted.
	for raw in bytes.get_string_from_ascii().split("\n",false):
		var s=raw.strip_edges()
		if s.begins_with("["):
			active=""
			if s.ends_with("]"):
				var key=s.substr(1,s.length()-2)
				if key.is_valid_int() and key.length()<=10 and int(key)>0 and str(int(key))==key:
					if rows.has(key):dup[key]=true
					else:rows[key]={};active=key
		elif active!="" and s.contains("="):
			var key=s.get_slice("=",0).strip_edges().to_lower()
			if key not in wanted:continue
			if rows[active].has(key):dup[active]=true
			else:rows[active][key]=s.substr(s.find("=")+1).strip_edges().replace("\\","/").to_lower()
	for key in dup:rows.erase(key)
	return rows
func scan(reader)->void:
	if scanned:return
	scanned=true
	var maps=parse_table(reader._bytes("ini/gamemap.dat",8<<20),["file"])
	var mini=parse_table(reader._bytes("ani/minimap.ani",8<<20),["frameamount","frame0"])
	for d in maps:
		var f=str(maps[d].get("file",""))
		if f.count("/")!=2 or not f.begins_with("map/map/") or not f.ends_with(".dmap") or not reader.valid_stem(f.get_file().get_basename()):continue
		var id=f.get_file().get_basename();domain_to_file[d]=id
		if not files_to_domains.has(id):files_to_domains[id]=[]
		files_to_domains[id].append(d)
	for d in mini:
		var m:Dictionary=mini[d];var f=str(m.get("frame0",""))
		if m.get("frameamount","")!="1" or f.count("/")!=2 or not f.begins_with("data/minimap/") or f.get_extension() not in ["jpg","jpeg","tga","png","dds"] or not reader.valid_stem(f.get_file().get_basename()):continue
		images[d]=f
func binding(reader,id:String,domain:String="")->Dictionary:
	scan(reader)
	var ids:Array=files_to_domains.get(id,[])
	if ids.is_empty():return {"state":"missing_map_domain","path":""}
	if domain!="" and str(domain_to_file.get(domain,""))!=id:return {"state":"wrong_domain","path":""}
	var distinct:Dictionary={};var unresolved=false
	for d in ([domain] if domain!="" else ids):
		if not images.has(d):unresolved=true
		else:distinct[images[d]]=true
	if unresolved or distinct.size()!=1:return {"state":"domain_has_no_safe_unique_frame" if domain!="" else "no_unanimous_domain_image","path":""}
	var rel=str(distinct.keys()[0]);var path=reader.locate(rel)
	return {"state":"local_original_frame" if path!="" else "missing_declared_frame","path":path,"relative":rel,"resolution":"explicit_domain" if domain!="" else "all_mapped_domains_agree"}
