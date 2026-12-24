extends RefCounted
## Frozen, independently reviewed identities, never a generic name join. This
## review does not supply price, physical items, appearance files or birth stats.
const Links=preload("res://game/direct_egg_sources.gd")
const MANIFEST="res://rules/reviewed_dedicated_egg_links.json"
const CATS=["人形系","野鬼系","海洋系","灵兽系"]
var catalog
var accepted={}
static func content_rows(s:String,tab:bool=false)->Array:
	var out=[]
	for l in s.split("\n",false):
		var a=l.strip_edges()
		if a=="" or a.begins_with(";") or a.begins_with("#") or a.begins_with("["):continue
		out.append(Array(a.split("\t",true) if tab else a.replace("\t"," ").split(" ",false)))
	return out
static func bounds_proof(b:Dictionary)->String:
	var pieces=PackedStringArray()
	for k in ["hp","mp","atk","def","agi","luck"]:
		var pair=b.get(k,[])
		if not pair is Array or pair.size()!=2:return ""
		for v in pair:
			if not (v is int or v is float) or v<0 or v>100000 or v!=int(v):return ""
			pieces.append(str(int(v)))
		if pair[0]>pair[1]:return ""
	return ",".join(pieces).sha256_text()
static func evidence(egg:String,r:Dictionary)->Array:
	return ["reviewed-multisource/1",JSON.stringify([egg,r.type,r.name,r.look,int(r.pid),r.family,r.bounds_proof]).sha256_text()]
func prepare(births,syn:String,buy:String,trade:String,manifest=null)->Dictionary:
	accepted={}
	# Runtime load avoids a cyclic preload through the pre-existing family classifier.
	catalog=load("res://game/egg_codex_family.gd").new()
	catalog.read(births.codex_input)
	if births.version!="5670" or syn=="" or buy=="" or trade=="" or (catalog.size_>=0 and not catalog.valid):return accepted
	if manifest==null:manifest=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary or manifest.size()!=3 or manifest.get("client")!="5670" or manifest.get("schema")!="kx.reviewed-dedicated-egg-links/1" or not manifest.get("rows") is Dictionary or manifest.rows.size()>128:return accepted
	var checked=Links.parse(syn,buy);var buy_rows=content_rows(buy);var trade_rows=content_rows(trade);var syn_rows=content_rows(syn,true)
	if not syn.contains("幻兽类型ID") or not syn.contains("对应的幻兽蛋礼包") or not syn.contains("[Main]"):return accepted
	if syn_rows.is_empty() or buy_rows.size()>4096 or trade_rows.size()>4096 or syn_rows.size()>4096:return accepted
	if not syn_rows.all(func(a):return a.size()==4 and Links.digits(a[0],8) and Links.digits(a[1],5) and Links.digits(a[2],8) and Links.digits(a[3],9)):return accepted
	var wanted_types={};var wanted_names={};var wanted_pids={}
	for e in manifest.rows:
		var r=manifest.rows[e]
		if not Links.digits(e,9) or e=="10109900" or not r is Dictionary or r.size()!=6 or not Links.digits(r.get("type"),8) or not Links.digits(r.get("look"),4) or not r.get("name") is String or r.name=="" or r.name.length()>128 or r.get("family") not in CATS or not (r.get("pid") is int or r.get("pid") is float) or r.pid<1 or r.pid>100000 or int(r.pid)!=r.pid or not r.get("bounds_proof") is String or r.bounds_proof.length()!=64 or not r.bounds_proof.is_valid_hex_number():return {}
		if wanted_types.has(r.type) or wanted_names.has(r.name) or wanted_pids.has(int(r.pid)):return {}
		wanted_types[r.type]=true;wanted_names[r.name]=true;wanted_pids[int(r.pid)]=true
	var all_births={}
	for b in births.rows.values():
		var proof=bounds_proof(b.local_bounds);var key=b.name+"|"+proof
		all_births[key]=int(all_births.get(key,0))+1
	for e in manifest.rows:
		var r=manifest.rows[e];var sid=r.type
		var listed=checked.listing.get(e,[])
		if listed.size()!=3 or listed[0]!=r.name or buy_rows.filter(func(a):return a.size()>0 and a[0]==r.name).size()!=1:continue
		var found=trade_rows.filter(func(a):return a.size()>0 and (a[0]==sid or (a.size()>1 and a[1]==r.name)))
		if found.size()!=1 or found[0].size()!=5 or found[0][0]!=sid or found[0][1]!=r.name:continue
		if not found[0].slice(2).all(func(x):return x=="0" or Links.digits(x,9)):continue
		# Absent original pair is distinct from malformed/contradictory original pair.
		var relevant=syn_rows.filter(func(a):return a.size()>0 and (a[0]==sid or (a.size()>3 and a[3]==e)))
		if not relevant.is_empty():
			if relevant.size()!=1 or checked.bridge.get(e,[])!=relevant[0] or relevant[0].size()!=4 or relevant[0][0]!=sid:continue
		var b=births.rows.get(sid,{})
		if b.is_empty() or b.name!=r.name or b.bounds!=b.local_bounds or b.local_bounds.get("hp",[0,0])[1]<1:continue
		if bounds_proof(b.local_bounds)!=r.bounds_proof or all_births.get(r.name+"|"+r.bounds_proof)!=1:continue
		if catalog.valid:
			var o=catalog.rows.get(r.name,{})
			if o.get("pid")!=int(r.pid) or o.get("family")!=r.family or o.get("bounds")!=b.local_bounds:continue
		accepted[e]=r.duplicate(true)
	return accepted
func current(deep:bool=false)->bool:return catalog!=null and catalog.current(deep)
