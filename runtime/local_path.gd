extends RefCounted
## Case-preserving lookup for a known clear-file name under a local asset root.
## Walk only the given components, never follow links or pick between case collisions.
static func file(root_path:String,rel:String)->String:
	var root=root_path.strip_edges().replace("\\","/")
	if root.is_empty() or not root.is_absolute_path() or root.begins_with("//") or rel.is_empty() or rel.is_absolute_path() or rel.contains(":") or rel.contains("\\"):return ""
	var names=rel.split("/",true)
	var path=root.simplify_path()
	for i in names.size():
		var key=names[i]
		if key.is_empty() or key in [".",".."]:return ""
		var d=DirAccess.open(path)
		if not d:return ""
		var matches=PackedStringArray()
		# Directory/file collisions should not be resolved differently on different hosts.
		for n in d.get_directories()+d.get_files():
			if n.to_lower()==key.to_lower():matches.append(n)
		if matches.size()!=1 or d.is_link(matches[0]):return ""
		if i<names.size()-1 and not d.dir_exists(matches[0]):return ""
		if i==names.size()-1 and not d.file_exists(matches[0]):return ""
		path=path.path_join(matches[0])
	return path
