extends RefCounted
## Reviewed category evidence: fixed candidate record + actual source row
## digest + body/type agreement. Neither bare prefixes nor official PIDs
## authorize a local type. Actual data is always loaded from the user's root.
static func read(m,kind:String)->Dictionary:
	if kind not in ["ghost","ocean"]:return {}
	var version_path=m.db._safe_file(["version.dat"])
	if version_path=="" or FileAccess.get_file_as_string(version_path).strip_edges()!="5670":return {}
	var list_=JSON.parse_string(FileAccess.get_file_as_string("res://rules/reviewed_"+kind+"_species.json"))
	if not list_ is Dictionary or list_.get("schema")!="kx.reviewed-"+kind+"-facts/1" or list_.get("client")!="5670" or not list_.get("rows") is Dictionary:return {}
	var path=m.db._safe_file(["ini","EudemonType.ini"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>8*1024*1024:return {}
	var data=f.get_buffer(f.get_length());var seen={};var offset=0;var approved={}
	while offset<data.size():
		var end=data.find(10,offset);if end<0:end=data.size()
		var raw=data.slice(offset,end);offset=end+1
		if raw.size()>65536:return {}
		var sep=raw.find(9)
		if sep<1 or sep>12:continue
		var id=raw.slice(0,sep).get_string_from_ascii()
		if not list_.rows.has(id):continue
		if seen.has(id):approved.erase(id);continue
		seen[id]=true;var rec=list_.rows[id]
		if not rec is Dictionary or not id.begins_with("3" if kind=="ghost" else "1"):continue
		var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw)
		if ctx.finish().hex_encode()!=str(rec.get("row_sha256","")):continue
		approved[id]=str(rec.look)
	return {"file":path,"stamp":m.stamp(path),"rows":approved,"version_path":version_path,"version_stamp":m.stamp(version_path)}
static func current(m,record:Dictionary)->Dictionary:
	return record.rows.duplicate() if not record.is_empty() and m.db._safe_file(["ini","EudemonType.ini"])==record.file and m.stamp(record.file)==record.stamp and m.db._safe_file(["version.dat"])==record.get("version_path") and m.stamp(record.version_path)==record.get("version_stamp") else {}
static func matching(u:Dictionary,record:Dictionary)->bool:
	var id=str(u.get("source_type",""));var look=str(record.get(id,""))
	return look!="" and u.get("source_appearance","")=="monster_"+look
