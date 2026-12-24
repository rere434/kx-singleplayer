extends RefCounted
## Ordinary vendor facts were loaded from these files. Cheap fingerprints are
## evaluated only on entering a vendor and when money might change, never hover.
const DB=preload("res://runtime/content_db.gd")
static func stamps(source:String,local_policy:String,default_policy:String)->Dictionary:
	var db=DB.new();db.root_path=source
	var out={}
	for path_parts in [["version.dat"],["ini","shop.dat"],["ini","sdb_tsv","ItemType.tsv"]]:
		var path=db._safe_file(path_parts)
		var h=FileAccess.get_sha256(path) if path!="" else ""
		if h.length()!=64:return {}
		out["/".join(path_parts)]=[path,h]
	for p in [default_policy,local_policy]:
		if p=="":continue
		var d=DirAccess.open(p.get_base_dir())
		if d==null or d.is_link(p.get_file()) or d.dir_exists(p.get_file()):return {}
		if not FileAccess.file_exists(p):
			if p==default_policy:return {}
			out[p]="absent"
		else:
			if FileAccess.get_size(p)>32768:return {}
			var h=FileAccess.get_sha256(p)
			if h.length()!=64:return {}
			out[p]=h
	return out
