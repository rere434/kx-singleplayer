extends RefCounted
## Strict local composite source bindings. Only the actually admitted
## 500052 return-to-caster phase is currently dispatched. Other original
## definitions are prepared candidates, not automatic gameplay triggers.
const Local=preload("res://runtime/local_path.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const SCHEMA="kx.native-effect-lists/1"
const LOGICAL="ini/3deffectlist.ini"
const MAX_BYTES=131072
const LIMIT_DEPTH=8
const LIMIT_DELAY=60000
const LIMIT_LEAVES=512
var known={}
var plans={}
var proof={}
var proof_results={}
var route_rows={}
var route_source_read=false
var source_root=""
var cache_root=""
var failure="original composite data not prepared"

static func integer(v,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
static func name_ok(v)->bool:
	if not v is String:return false
	var p=RegEx.new();p.compile("^[A-Za-z0-9_-]{1,96}$")
	return p.search(v)!=null
static func sha_ok(v)->bool:
	if not v is String or v.length()!=64:return false
	var p=RegEx.new();p.compile("^[0-9a-f]{64}$");return p.search(v)!=null
static func walk(defs:Dictionary,key:String,delay:int,chain:Array,result:Array,used:Dictionary)->bool:
	if delay>LIMIT_DELAY or chain.size()>LIMIT_DEPTH or key in chain:return false
	if not defs.has(key):
		if used.has(key) or result.size()>=LIMIT_LEAVES:return false
		used[key]=true;result.append({"group":key,"delay_ms":delay});return true
	for row in defs[key]:
		if not walk(defs,row.group,delay+int(row.delay_ms),chain+[key],result,used):return false
	return true
static func expand(defs:Dictionary,name_:String)->Array:
	if not defs.has(name_):return []
	var result=[]
	return result if walk(defs,name_,0,[],result,{}) else []
static func parse(text:String)->Dictionary:
	text=text.trim_prefix("\uFEFF")
	if text.length()>MAX_BYTES or text.to_utf8_buffer().size()!=text.length():return {}
	for b in text.to_utf8_buffer():
		if b>127:return {}
	var section=RegEx.new();section.compile("^\\[([A-Za-z0-9_-]{1,96})\\]$")
	var amount=RegEx.new();amount.compile("^Amount=([1-9][0-9]?)$")
	var entry=RegEx.new();entry.compile("^([A-Za-z0-9_-]{1,96})[ \\t]+(0|[1-9][0-9]{0,4})$")
	var defs={};var current="";var expected=0;var used={}
	for raw in text.split("\n"):
		if raw.length()>1024:return {}
		var row=raw.strip_edges()
		if row.is_empty() or row.begins_with("#") or row.begins_with(";"):continue
		var x=section.search(row)
		if x:
			if not current.is_empty() and (expected==0 or defs[current].size()!=expected):return {}
			current=x.get_string(1).to_lower();expected=0;used={}
			if defs.has(current) or defs.size()>=256:return {}
			defs[current]=[];continue
		if current.is_empty():return {}
		if expected==0:
			x=amount.search(row)
			if not x or int(x.get_string(1))>64:return {}
			expected=int(x.get_string(1));continue
		x=entry.search(row)
		if not x or defs[current].size()>=expected or int(x.get_string(2))>LIMIT_DELAY:return {}
		var key=x.get_string(1).to_lower()
		if used.has(key):return {}
		used[key]=true;defs[current].append({"group":key,"delay_ms":int(x.get_string(2))})
	if current.is_empty() or expected==0 or defs[current].size()!=expected:return {}
	for k in defs:
		if expand(defs,k).is_empty():return {}
	return defs
# JSON numbers carry float type; compare exact integral semantics without
# accepting a fractional/extra field or reordered child.
static func same_rows(actual:Array,recorded)->bool:
	if not recorded is Array or recorded.size()!=actual.size():return false
	for i in actual.size():
		var q=recorded[i]
		if not q is Dictionary or q.size()!=2 or q.get("group")!=actual[i].group or not integer(q.get("delay_ms"),0,LIMIT_DELAY) or int(q.delay_ms)!=int(actual[i].delay_ms):return false
	return true
static func same_defs(actual:Dictionary,recorded)->bool:
	if not recorded is Dictionary or recorded.size()!=actual.size():return false
	for key in actual:
		if not same_rows(actual[key],recorded.get(key)):return false
	return true
static func source(root_path:String)->Dictionary:
	var path=Local.file(root_path,LOGICAL)
	if path.is_empty():return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>MAX_BYTES or f.get_length()<=0:return {}
	var before=FileAccess.get_sha256(path);var defs=parse(f.get_as_text())
	if defs.is_empty() or not sha_ok(before) or FileAccess.get_sha256(path)!=before:return {}
	return {"sha256":before,"definitions":defs}
func setup(root_path:String,cache_path:String,manifest:Dictionary)->void:
	source_root=root_path;cache_root=ProjectSettings.globalize_path(cache_path);known={"backtrack":true};plans.clear();proof.clear();proof_results.clear();route_rows.clear();route_source_read=false
	var actual=source(root_path);var c=manifest.get("effectLists",{})
	for key in actual.get("definitions",{}):known[key]=true
	if c is Dictionary and c.get("definitions") is Dictionary:
		for key in c.definitions:
			if name_ok(key):known[key]=true
	failure="original composite data not prepared"
	if actual.is_empty():failure="original composite definition absent/invalid";return
	if not c is Dictionary or c.get("schema")!=SCHEMA or c.get("status")!="read" or c.get("logical_path")!=LOGICAL or c.get("sha256")!=actual.sha256 or not same_defs(actual.definitions,c.get("definitions")) or c.get("runtime_contract")!="explicit_magic_phase_only":failure="original composite definition changed/unverified";return
	if manifest.get("materialPolicy")!="exact_embedded_name_only" or not c.get("children") is Dictionary or not c.get("plans") is Dictionary or c.plans.size()>256 or c.children.size()>LIMIT_LEAVES:return
	var gs=manifest.get("groups",{})
	if not gs is Dictionary:return
	proof=c.children
	for parent in c.plans:
		var p=c.plans[parent];var g=gs.get(parent,{})
		if not actual.definitions.has(parent) or not p is Dictionary or p.get("status")!="source_composite_definition" or not g is Dictionary or g.get("status")!="source_composite_definition" or g.get("composite_parent")!=true or g.has("src"):continue
		var leaves=expand(actual.definitions,parent)
		if not leaves.is_empty() and same_rows(leaves,p.get("leaves")):plans[parent]=leaves
	failure="original composite source not in current prepared selection or direct/C3 collision"
# Reuse the existing exact source/atlas verifier for the independent direct
# pet media profile. No change to the explicit composite lifecycle contract.
func setup_pet_direct(root_path:String,cache_path:String,profile:Dictionary,material_policy:String)->void:
	source_root=root_path;cache_root=ProjectSettings.globalize_path(cache_path);proof.clear();proof_results.clear()
	if material_policy!="exact_embedded_name_only" or profile.get("schema")!="kx.pet-batch-media-source/1" or profile.get("scope")!="independent_pet_source_candidates_only":return
	var names=profile.get("required_groups");var rows=profile.get("media_proofs")
	if not names is Array or names.size()>64 or not rows is Dictionary or rows.size()!=names.size():return
	var seen={}
	for k in names:
		if not name_ok(k) or k in seen or not rows.get(k) is Dictionary:return
		seen[k]=true
	proof=rows.duplicate(true)
	# 5670 lists two independent original windfire parent directories and
	# the skill's raw name cannot disambiguate them. A truncated local copy
	# (or an edited prepared report) must not accidentally authorize one.
	proof.erase("windfire")
	var unresolved=profile.get("binding_unresolved",{})
	if unresolved is Dictionary:
		for k in unresolved:proof.erase(k)
func is_composite(key:String)->bool:return known.has(key)

# Only exact actual original MagicType 500052 return phase. Do not turn an
# independent UI, name, lifecycle, discarded status or unknown raw recipe
# into a battle effect merely because it appears in the same list file.
func phase_leaves(id:String,grade:int,ref:Dictionary,route:Dictionary)->Array:
	if id!="500052" or grade<1 or grade>12 or ref!={"field":"strBackEffect","phase":"back","anchor":"caster","name":"backtrack"} or not plans.has("backtrack"):return []
	if not route_source_read:
		route_rows=Native.routes_from_source(source_root,{"500052":true});route_source_read=true
	var exact=route_rows.get(id+":"+str(grade),{})
	if exact.is_empty() or not Ranks.exact_route(exact,route) or exact.get("actions",{}).get("bHasBack")!="1" or not ref in exact.get("groups",[]):return []
	return plans.backtrack

static func finite(v,lo:float,hi:float)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)>=lo and float(v)<=hi
static func atlas_metadata(g:Dictionary)->bool:
	return integer(g.get("cellW"),1,2048) and integer(g.get("cellH"),1,2048) and integer(g.get("cols"),1,512) and integer(g.get("frames"),1,512) and finite(g.get("fps"),.001,120.) and finite(g.get("duration"),.001,120.) and finite(g.get("displayW"),1.,8192.) and finite(g.get("screenScale"),.01,32.) and g.get("anchor") is Array and g.anchor.size()==2 and g.anchor.all(func(x):return finite(x,-8.,8.))
static func safe_group_path(p:String,key:String)->bool:
	if p.is_empty() or p.length()>1024 or p.get_file().to_lower()!=key:return false
	var token=RegEx.new();token.compile("^[A-Za-z0-9_+.-]{1,120}$")
	for seg in p.split("/",true):
		if seg in [".",".."] or token.search(seg)==null:return false
	return true
func _check_child(key:String,groups:Dictionary)->Dictionary:
	var p=proof.get(key,{});var g=groups.get(key,{})
	if not p is Dictionary or not g is Dictionary:return {"ok":false,"reason":"original composite child unavailable"}
	if p.get("source_bound")!=true or p.get("source_scope")!="root" or p.get("status")!=g.get("status") or g.get("status") not in ["ready","partial"] or not g.has("src"):return {"ok":false,"reason":str(g.get("status","original composite child not prepared"))}
	var gp=str(p.get("source_group_path",""));var files=p.get("source_files",[]);var extra=g.get("extra",{})
	if not safe_group_path(gp,key) or g.get("source")!="root/c3/effect/"+gp or not sha_ok(g.get("source_content_signature")) or not sha_ok(p.get("atlas_sha256")) or not extra is Dictionary or not extra.get("inferMaterialLayers",[]) is Array or not extra.get("inferMaterialLayers",[]).is_empty() or not atlas_metadata(g) or not files is Array or files.is_empty() or files.size()>1024:return {"ok":false,"reason":"invalid child source proof"}
	var physical_dir="";var seen={};var count_c3=0;var bytes=0
	for row in files:
		if not row is Array or row.size()!=3 or not row[0] is String or row[0].get_base_dir()!=gp or not integer(row[1],1,134217728) or not sha_ok(row[2]):return {"ok":false,"reason":"invalid source file proof"}
		var leaf=str(row[0].get_file());var low=leaf.to_lower();var token=RegEx.new();token.compile("^[A-Za-z0-9_+.-]{1,120}$")
		if token.search(leaf)==null or low in seen or leaf.get_extension().to_lower() not in ["c3","dds"]:return {"ok":false,"reason":"invalid/duplicate child file"}
		seen[low]=true;bytes+=int(row[1]);count_c3+=1 if low.ends_with(".c3") else 0
		if bytes>134217728:return {"ok":false,"reason":"child source budget exceeded"}
		var path=Local.file(source_root,"c3/effect/"+str(row[0]))
		if path.is_empty() or (not physical_dir.is_empty() and path.get_base_dir()!=physical_dir):return {"ok":false,"reason":"original child source unavailable"}
		physical_dir=path.get_base_dir()
		var f=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()!=int(row[1]) or FileAccess.get_sha256(path)!=row[2]:return {"ok":false,"reason":"original child source changed"}
	if count_c3<1:return {"ok":false,"reason":"child has no original C3 motion"}
	var dir=DirAccess.open(physical_dir)
	if not dir:return {"ok":false,"reason":"child directory unavailable"}
	var actual={}
	for leaf in dir.get_files():
		if leaf.get_extension().to_lower() not in ["c3","dds"]:continue
		if dir.is_link(leaf) or actual.has(leaf.to_lower()):return {"ok":false,"reason":"child source directory ambiguous"}
		actual[leaf.to_lower()]=true
	if actual!=seen:return {"ok":false,"reason":"child source membership changed"}
	var atlas=str(g.src)
	if not atlas.begins_with("atlases/") or atlas.count("/")!=1 or atlas.get_extension().to_lower()!="webp":return {"ok":false,"reason":"invalid original prepared atlas"}
	var ap=Local.file(cache_root,atlas)
	var af=FileAccess.open(ap,FileAccess.READ) if not ap.is_empty() else null
	if not af or af.get_length()<12 or af.get_length()>134217728 or FileAccess.get_sha256(ap)!=p.atlas_sha256:return {"ok":false,"reason":"original child atlas changed/missing"}
	return {"ok":true}
func check_child(key:String,groups:Dictionary)->Dictionary:
	if not proof_results.has(key):proof_results[key]=_check_child(key,groups)
	return proof_results[key]
