extends SceneTree
## Genuine existing host outputs, read-only. Negative probes duplicate actual
## records only in a disposable memory copy; never construct or save a pet.
const C=preload("res://game/mature_egg_custody.gd")
const Add=preload("res://game/addition_state.gd")
const J=preload("res://game/pet_journal.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const CITY="local_city_pet_keeper_v1"
const CAMP="local_pet_barracks_v1"
var checks=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("CUSTODY_CROSS_FAIL ",label)
func run():
	var arg={}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):arg[a.get_slice("=",0)]=a.substr(a.find("=")+1)
	for k in ["--city","--camp","--asset-root"]:
		if not arg.has(k):quit(2);return
	var cfile=arg["--city"];var bfile=arg["--camp"]
	if not FileAccess.file_exists(cfile) or not FileAccess.file_exists(bfile):quit(2);return
	var csha=FileAccess.get_sha256(cfile);var bsha=FileAccess.get_sha256(bfile)
	var city=JSON.parse_string(FileAccess.get_file_as_string(cfile)).profile
	var camp=JSON.parse_string(FileAccess.get_file_as_string(bfile)).profile
	var ck_=str(city[CITY].pets.keys()[0]);var cp=city[CITY].pets[ck_]
	var bk=str(camp[CAMP].stationed.keys()[0]);var bp=camp[CAMP].stationed[bk].pet
	var cu=str(cp.birth6.uid);var bu=str(bp.birth6.uid)
	ck(cu!="" and bu!="" and cu!=bu,"actual distinct original host records")
	ck(C.city_conflict(city,ck_,cu).contains("公共幻兽仓库") and C.conflict(city,ck_,cu,"city",ck_)=="","actual warehouse UID, proper own exclusion")
	ck(C.conflict(camp,bk,bu,"barracks",bk)=="","actual camp UID, proper own exclusion")
	ck(Add.pet_uid_present(city,cu) and Add.pet_uid_present(camp,bu),"seal custody lookup sees both actual containers")
	var dup=city.duplicate(true)
	dup[CAMP]={"stationed":{ck_:{"pet":cp.duplicate(true)}}}
	ck(C.conflict(dup,ck_,cu,"city",ck_).contains("幻兽兵营"),"controlled duplicated actual city UID in camp is rejected")
	dup=camp.duplicate(true);dup[CITY]={"v":1,"pets":{bk:bp.duplicate(true)}}
	ck(C.conflict(dup,bk,bu,"barracks",bk).contains("公共幻兽仓库"),"controlled duplicated actual camp UID in city is rejected")
	var birth=Birth.new();birth.open(arg["--asset-root"])
	var jc=J.project(city,birth);var jb=J.project(camp,birth)
	ck(jc.individuals.any(func(r):return r.uid==cu and r.location=="city" and r.verified),"journal actual public ownership")
	ck(jb.individuals.any(func(r):return r.uid==bu and r.location=="barracks" and r.verified),"journal actual camp ownership")
	ck(FileAccess.get_sha256(cfile)==csha and FileAccess.get_sha256(bfile)==bsha,"actual immutable host outputs unchanged")
	print("CITY_BARRACKS_CROSS ",JSON.stringify({"checks":checks,"errors":errors}));quit(0 if errors.is_empty() else 1)
