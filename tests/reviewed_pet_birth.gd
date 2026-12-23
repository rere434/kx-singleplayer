extends SceneTree
const Birth=preload("res://game/pet_birth_stats.gd")
var good=0
var fail=[]
func _initialize():call_deferred("_run")
func ck(ok,label):
	if ok:good+=1
	else:fail.append(label)
func entry(ledger,uid):
	var p={"type_id":"100700"};var rng=RandomNumberGenerator.new();rng.seed=317+uid.length()
	ck(ledger.assign_new(p,"pet",rng,uid),"new unique record "+uid);return p
func _run():
	var src="";var plain="";var reviewed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--plain="):plain=a.trim_prefix("--plain=")
		if a.begins_with("--reviewed="):reviewed=a.trim_prefix("--reviewed=")
	var ledger=Birth.new()
	if not FileAccess.file_exists(plain) or not FileAccess.file_exists(reviewed):quit(2);return
	var r=ledger.open(src,plain);ck(r.ok and r.rows==900 and r.bridges==0,"actual source; default no links")
	if not r.ok:quit(3);return
	var before=ledger.rows.duplicate(true)
	var old=entry(ledger,"old1");var old2=entry(ledger,"old2");old.birth6.born.agi=110;old.birth6.current.agi=110
	var original=JSON.stringify(old)
	var new_source=ledger.open(src,reviewed)
	ck(new_source.ok and new_source.rows==900 and new_source.bridges==1,"one verified opt-in")
	var b=ledger.rows["100700"]
	ck(b.bounds==Birth.REVIEW_BOUNDS and b.local_bounds==Birth.REVIEW_LOCAL and b.conflicts=={"agi":{"client":[2,112],"codex":[1,77]}},"initial agility only, original retained")
	ck(b.fingerprint!=b.base_fingerprint and b.bridge.reviewed.kind=="reviewed_multisource" and not b.bridge.reviewed.official_foreign_key and b.bridge.pid==15,"distinct source fingerprint and honest provenance")
	for id in before:
		if id!="100700" and before[id]!=ledger.rows[id]:fail.append("unrelated row changed "+id)
	ck(ledger.rows["424100"].bounds=={"hp":[0,0],"mp":[0,0],"atk":[0,0],"def":[0,0],"agi":[0,0],"luck":[0,0]} and ledger.rows["424100"]==before["424100"],"placeholder remains untouched")
	ck(ledger.inspect(old).ok and ledger.inspect(old).bounds.agi==[2,112] and JSON.stringify(old)==original,"old out-of-new-range individual remains original")
	var fresh=entry(ledger,"fresh1");var fresh2=entry(ledger,"fresh2")
	ck(ledger.inspect(fresh).ok and fresh.birth6.source.used_bounds.agi==[1,77] and fresh.birth6.current.agi<=77,"new reviewed range")
	ck(ledger.inspect(JSON.parse_string(JSON.stringify(fresh))).ok,"new record survives JSON")
	var cfg={"fusion_rate":0.75,"fusion_formula":"linear","fusion_rounding":"floor","fusion_curve_scale":100}
	ck(ledger.preview(old,[old2],cfg).ok,"old-old still works")
	ck(ledger.preview(fresh,[fresh2],cfg).ok,"new-new works")
	ck(not ledger.preview(old,[fresh],cfg).ok and not ledger.preview(fresh,[old],cfg).ok and JSON.stringify(old)==original,"no mixing contracts/no write")
	var doc=JSON.parse_string(FileAccess.get_file_as_string(reviewed));var p={}
	for pet in doc.pets:
		if pet.pid==15:p=pet;break
	ck(not p.is_empty() and p.model_id==null,"not a model mapping")
	if p.is_empty():quit(4);return
	var bridge=p.sources.species_bound_bridge;var proof=bridge.reviewed
	var savepath="user://reviewed-test-tamper.json"
	var hash=proof.source_hashes["ini/SynPetEgg.ini"];proof.source_hashes["ini/SynPetEgg.ini"]="a".repeat(64)
	var file=FileAccess.open(savepath,FileAccess.WRITE);file.store_string(JSON.stringify(doc));file.close()
	ck(ledger.open(src,savepath).bridges==0 and ledger.rows["100700"].bounds.agi==[2,112],"changed proof hash refuses")
	proof.source_hashes["ini/SynPetEgg.ini"]=hash;p.initial.agility.max=78
	file=FileAccess.open(savepath,FileAccess.WRITE);file.store_string(JSON.stringify(doc));file.close()
	ck(ledger.open(src,savepath).bridges==0,"unreviewed changed official range refuses")
	ck(ledger.open(src,plain).bridges==0 and ledger.inspect(old).ok and JSON.stringify(old)==original,"disabling returns original new-birth range and leaves old record intact")
	ck(not ledger.inspect(fresh).ok,"reviewed record needs restored exact opt-in for source-bound operations")
	print("REVIEWED_PET_BIRTH ",JSON.stringify({"checks":good+fail.size(),"fails":fail,"rows":before.size(),"opt_in":1,"agility":[[2,112],[1,77]]}))
	quit(0 if fail.is_empty() else 1)
