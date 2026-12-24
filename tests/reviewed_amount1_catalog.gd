extends SceneTree
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
const L=preload("res://game/reviewed_amount1_egg.gd")
const F=preload("res://game/family_incubator.gd")
var n=0;var failures=[]
func _initialize():call_deferred("run")
func ck(x:bool,msg:String)->bool:
	n+=1;if not x:failures.append(msg)
	return x
func finish():print("AMOUNT1_CATALOG_SOURCE ",JSON.stringify({"passed":n-failures.size(),"errors":failures}));quit(0 if failures.is_empty() else 1)
func run():
	var arg=OS.get_cmdline_user_args()
	if not ck(arg.size()==2 and OS.get_environment("HOME").get_file().begins_with("kx-amount1-guard-") and FileAccess.file_exists(arg[1]),"existing official private import + isolated home"):finish();return
	var root_=arg[0];var official=arg[1];var original=FileAccess.get_sha256(official)
	var b=B.new()
	if not ck(b.open(root_,official).ok,"actual authoritative imported book"):finish();return
	var p=P.source(root_,b,true);var family=F.new()
	if not ck(p.limited_reviewed.size()==39 and p.limited_rows.size()==34 and p.direct_ids().size()==48 and p.limited_link_reader.verifier.catalog.valid and family.open(p),"actual 124-entry book and current original rows reprove 39 candidates, default closed"):finish();return
	ck(p.limited_reviewed.keys().all(func(e):return family.families.by_egg.get(e,{}).get("origin")=="local_catalog" and family.eligible_family(e)==p.limited_reviewed[e].family),"all 39 independently classified using actual imported official PID/endpoints")
	ck(L.source_reason(p.limited_reviewed["10102100"],{"56001":true})!="" and L.source_reason(p.limited_reviewed["10312300"],{"63001":true})!="","unknown sampled riding variant still waits for actual review even if same group number is present")
	var d=JSON.parse_string(FileAccess.get_file_as_string(official))
	var file="user://optional-codex-test.json";var out=FileAccess.open(file,FileAccess.WRITE);out.store_string(JSON.stringify(d));out.close()
	var bb=B.new();bb.open(root_,file);var live=P.new()
	ck(live.prepare(root_,bb) and live.limited_reviewed.size()==39 and live.fresh(true),"isolated copied actual imported book initially matches")
	for a in d.pets:
		if a.name=="阿呆":a.initial.hp.max=int(a.initial.hp.max)+1
	out=FileAccess.open(file,FileAccess.WRITE);out.store_string(JSON.stringify(d));out.close()
	ck(not live.fresh(true),"changed authoritative endpoint invalidates already read source")
	var updated=P.new();updated.prepare(root_,bb)
	ck(updated.limited_reviewed.size()==38 and updated.limited_rows.size()==33 and not updated.limited_reviewed.has("10101800") and updated.direct_rows.size()==48 and FileAccess.get_sha256(official)==original,"only conflicting reviewed species now withheld; unrelated original 48 and source book unchanged")
	finish()
