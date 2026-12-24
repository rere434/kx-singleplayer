extends RefCounted
## Resolve one existing loose FILE under the caller-selected root, never a directory,
## link, case collision, network path, archive or a different resource root.
static func file(root_path:String,rel:String)->String:
	var root=root_path.strip_edges().replace("\\","/")
	if root.is_empty() or not root.is_absolute_path() or root.begins_with("//") or rel.is_empty() or rel.is_absolute_path() or rel.contains(":") or rel.contains("\\"):return ""
	var names=rel.split("/",true)
	for key in names:
		if key.is_empty() or key in [".",".."]:return ""
	root=root.simplify_path()
	if names.size()>1 and names[0].to_lower()=="ini":
		var clear=names.duplicate();clear[0]="ini_明文"
		var chosen=probe(root,clear)
		if chosen.status!="missing":return chosen.path # unsafe/unreadable is NOT absence
	return probe(root,names).path

static func probe(root:String,names:PackedStringArray)->Dictionary:
	var path=root
	for i in names.size():
		var key=names[i].to_lower()
		var d=DirAccess.open(path)
		if not d:return {"status":"unreadable","path":""}
		var matches=PackedStringArray()
		# Both kinds participate; a file and directory differing only by case
		# must not resolve differently on Windows and a case-sensitive host.
		for n in d.get_directories()+d.get_files():
			if n.to_lower()==key:matches.append(n)
		if matches.is_empty():return {"status":"missing","path":""}
		if matches.size()!=1 or d.is_link(matches[0]):return {"status":"unsafe","path":""}
		if i<names.size()-1 and not d.dir_exists(matches[0]):return {"status":"unsafe","path":""}
		if i==names.size()-1 and not d.file_exists(matches[0]):return {"status":"unsafe","path":""}
		path=path.path_join(matches[0])
	return {"status":"ok","path":path}
