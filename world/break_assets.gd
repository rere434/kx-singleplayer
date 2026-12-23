extends RefCounted
## No server-spawn/Look link is inferred from an ordinal directory.
const Roles=preload("res://game/role_creation.gd")
const POLICY="res://rules/break_course.json"
const OVERRIDE="user://break_course.local.json"
static func settings()->Dictionary:
	var base=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not base is Dictionary or base.get("schema")!="kx.break-course/1":return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k=="schema" or not base.has(k):return {}
			base[k]=v[k]
	if not base.get("enabled") is bool or not Roles._exact_int(base.strikes,1,6) or not Roles._exact_int(base.height,40,140) or not Roles._exact_int(base.reach_steps,1,1) or not Roles._exact_int(base.max_targets,1,6):return {}
	return base

static func glyph_source(reader)->Dictionary:
	# Read only public-format local numeric columns and action groups, never a script command.
	var path=reader._under(reader.root,"ini/destructibleobj.dat")
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>1048576:return {}
	var sections={};var section=""
	for raw in f.get_buffer(f.get_length()).get_string_from_ascii().split("\n"):
		var l=raw.strip_edges()
		if l.begins_with("[") and l.ends_with("]"):
			section=l.substr(1,l.length()-2);continue
		if l.is_empty() or not l.substr(0,1).is_valid_int():continue
		var row=l.replace("\t"," ").split(" ",false)
		if not sections.has(section):sections[section]=[]
		sections[section].append(row)
	var readable={}
	for r in sections.get("DestructibleObj",[]):
		if r.size()<11 or r[4]!="330" or r[6]!="0" or not r[7].is_valid_int() or int(r[7])<200 or int(r[7])>8000:continue
		for a in sections.get("AttackActionPool_"+r[2],[]):
			if a.size()!=2 or a[0]!="401" or not a[1].is_valid_int():continue
			for hit in sections.get("WoundActionPool_"+r[3],[]):
				if hit.size()!=2 or hit[0]!="320" or not hit[1].is_valid_int():continue
				var sig=[int(r[7]),int(a[1]),int(hit[1])]
				if sig[1]>0 and sig[1]<=5000 and sig[2]>0 and sig[2]<=5000:readable[str(sig)]=sig
	# A timing disagreement cannot be assigned to a particular model without a new explicit Look link.
	if readable.size()!=1:return {}
	var sig=readable.values()[0]
	return {"attack":401,"wound":320,"smash":330,"interval_ms":sig[0],"attack_ms":sig[1],"wound_ms":sig[2]}

static func catalog(reader)->Array:
	var out=[];var base=reader._under(reader.root,"c3/destroyedrole")
	var dir=DirAccess.open(base) if base!="" else null
	if not dir:return out
	for n in dir.get_directories():
		if n.length()!=3 or not n.is_valid_int() or int(n)<1 or n!="%03d"%int(n) or dir.is_link(n):continue
		var rel="c3/destroyedrole/"+n;var all_here=true
		for filename in ["1.c3","1.dds","100.c3","320.c3","330.c3"]:
			if reader._under(reader.root,rel+"/"+filename)=="":all_here=false;break
		if all_here:out.append(n)
	out.sort();return out
