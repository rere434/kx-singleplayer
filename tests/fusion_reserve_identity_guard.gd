extends SceneTree
## Read-only, real prior appointment. Mutated negative controls never enter the host/writer.
const Policy=preload("res://game/fusion_policy.gd")
var n=0;var failures=[]
func ck(good:bool,msg:String):
	n+=1
	if not good:failures.append(msg);printerr("FAIL ",msg)
func _initialize():call_deferred("run")
func run():
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):path=a.trim_prefix("--verified-slot=")
	if not FileAccess.file_exists(path):printerr("Need actual prior office slot");quit(2);return
	var sha=FileAccess.get_sha256(path);var p=JSON.parse_string(FileAccess.get_file_as_string(path)).profile
	var role=p.local_pet_offices.roles["102"];var key=role.key;var sibling=""
	for k in p.pets:
		if k!=key and p.pets[k].type_id==role.type and p.pets[k].birth6.uid!=role.uid and p.pets[k].level>=30 and p.pets[k].get("deployed")==false:sibling=k;break
	ck(p.pets[key].birth6.uid==role.uid and sibling!="" and p.pets[key].level>=30,"genuine mature same-species pair and exact office 102")
	if sibling=="":quit(2);return
	var pol=Policy.new();var backup=p.duplicate(true)
	for mode in ["guide","quick"]:
		var q=p.duplicate(true);q.fusion_mode=mode
		ck(pol.qualify(q,sibling,key).code=="assigned","confirmed office held, "+mode)
		ck(pol.qualify(q,key,sibling).ok,"same-name sibling stays eligible, serving main retains office, "+mode)
		for x in ["uid","key","type"]:
			var h=q.duplicate(true);h.local_pet_offices.roles["102"][x]="broken_reference"
			ck(pol.qualify(h,sibling,key).code=="office_record","damaged "+x+" blocks, does not pretend currently serving: "+mode)
		for mark in ["relief_deputy","relief_first_echelon"]:
			var h=q.duplicate(true);h.pets[sibling][mark]=-1
			ck(pol.qualify(h,key,sibling).code=="reserve","malformed assignment still blocks irreversible use, "+mark+"/"+mode)
		var h=q.duplicate(true);h.pets["duplicate"]=h.pets[sibling].duplicate(true)
		ck(pol.qualify(h,key,sibling).code=="identity","duplicate unit UID blocked, "+mode)
	var lock=Policy.confirmation_ids(p,key,[sibling])
	ck(lock.get(key)==role.uid and lock.get(sibling)==p.pets[sibling].birth6.uid,"both true UIDs frozen")
	var h=p.duplicate(true);h.pets[sibling]=h.pets[key].duplicate(true)
	ck(Policy.confirmation_ids(h,key,[sibling]).is_empty(),"equal UID is not another individual")
	var old={"pets":{"a":{"level":30},"b":{"level":20}}};var old_copy=old.duplicate(true)
	var legacy=Policy.confirmation_ids(old,"a",["b"]);old.pets.b.level=21
	ck(not legacy.is_empty() and legacy!=Policy.confirmation_ids(old,"a",["b"]) and legacy.b.legacy.level==old_copy.pets.b.level,"old records compare deep, not backfilled")
	ck(p==backup and sha==FileAccess.get_sha256(path),"no touched slot/office/UID")
	print("FUSION_RESERVE_IDENTITY_READONLY ",JSON.stringify({"checks":n,"failures":failures,"real_office":"102","source_slot_unchanged":sha==FileAccess.get_sha256(path)}))
	quit(0 if failures.is_empty() else 1)
