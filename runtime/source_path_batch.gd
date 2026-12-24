extends RefCounted
## A single synchronous source verification snapshot. No persisted or cross-
## transaction directory cache. Unambiguous exact path/type and links checked
## for every requested component; hash/size checks remain caller responsibilities.
var root=""
var dirs={}
var scans=0
var entries=0
func _init(base:String=""):root=base
func _index(path:String)->Dictionary:
	if dirs.has(path):return dirs[path]
	var d=DirAccess.open(path)
	if d==null:return {}
	var values={};var ambiguous={}
	for kind in ["directory","file"]:
		var names=d.get_directories() if kind=="directory" else d.get_files()
		for name in names:
			var key=name.to_lower();entries+=1
			if values.has(key):
				values.erase(key);ambiguous[key]=true
			elif not ambiguous.has(key):values[key]={"name":name,"kind":kind}
	scans+=1
	var result={"names":values,"ambiguous":ambiguous,"dir":d}
	dirs[path]=result;return result
func resolve(parts:Array)->Dictionary:
	if root=="" or parts.is_empty():return {"status":"missing","path":""}
	var path=root
	for i in parts.size():
		var key=str(parts[i]).to_lower()
		if key=="" or key in [".",".."] or key.contains("/") or key.contains("\\") or key.contains(":"):return {"status":"unsafe","path":""}
		var snapshot=_index(path)
		if snapshot.is_empty():return {"status":"unreadable","path":""}
		if snapshot.ambiguous.has(key):return {"status":"unsafe","path":""}
		if not snapshot.names.has(key):return {"status":"missing","path":""}
		var entry=snapshot.names[key];var expected="file" if i==parts.size()-1 else "directory"
		# Check each matched link now, not 20k unrelated entries; reject cross-
		# kind collisions as well (more conservative than legacy single-file resolver).
		if entry.kind!=expected or snapshot.dir.is_link(entry.name):return {"status":"unsafe","path":""}
		path=path.path_join(entry.name)
		if (expected=="file" and not FileAccess.file_exists(path)) or (expected=="directory" and not DirAccess.dir_exists_absolute(path)):return {"status":"unreadable","path":""}
	return {"status":"ok","path":path}
func safe_file(parts:Array)->String:
	if parts.size()>=2 and str(parts[0]).to_lower()=="ini":
		var overlay=parts.duplicate();overlay[0]="ini_明文"
		var r=resolve(overlay)
		if r.status=="ok":return str(r.path)
		if r.status!="missing":return "" # no fallback from unsafe plaintext.
	var orig=resolve(parts)
	return str(orig.path) if orig.status=="ok" else ""
