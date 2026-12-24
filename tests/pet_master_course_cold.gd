extends SceneTree
const C=preload("res://game/pet_master_course.gd")
const M=preload("res://game/pet_master.gd")
var n=0;var errs=[]
func ck(v:bool,msg:String):
	if v:n+=1
	else:errs.append(msg)
func _initialize():
	var args={};for x in OS.get_cmdline_user_args():
		if x.begins_with("--") and x.contains("="):args[x.get_slice("=",0)]=x.substr(x.find("=")+1)
	var h=OS.get_environment("HOME");if not h.get_file().begins_with("kx-hanyunzi-cold-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/"):quit(2);return
	for k in ["--slot","--seed","--asset-root"]:
		if not args.has(k):quit(2);return
	var path=args["--slot"];var seed=args["--seed"];var s=FileAccess.get_sha256(path);var s0=FileAccess.get_sha256(seed)
	if s.length()!=64 or s0.length()!=64 or s==s0:quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(path)).profile;var orig=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var c=C.new()
	ck(c.setup(args["--asset-root"]) and c.source_ok and c.fresh() and c.rows.size()==6,"six source rows and fresh exact source")
	var rec=C.record(p)
	ck(rec.get("phase")==6 and rec.get("paid")==2 and rec.get("held")=="","two crystals paid, surrendered task item")
	ck(rec.get("uid")=="care-"+str(M.owner(p)).sha256_text().left(20),"same owner-bound course and item lifetime")
	ck(p.pets==orig.pets and p.wins==orig.wins and p.xp==orig.xp and p.gold==orig.gold-48,"real seed: no pet or XP reward, only 48 proven silver spent")
	ck(not p.has(M.KEY) and p.inventory==orig.inventory,"no job granted, all purchased material consumed")
	ck(not c.quote(p,"accept").ok and not c.quote(p,"return").ok,"cannot duplicate course or reward")
	var bad=p.duplicate(true);bad[C.KEY].owner="wrong";ck(not c.data(bad).ok,"bad owner cannot change task")
	bad=p.duplicate(true);bad[C.KEY].paid=1;ck(not c.data(bad).ok,"mismatched receipts refused")
	bad=p.duplicate(true);bad.inventory=[];ck(not c.data(bad).ok,"bad inventory fails closed")
	for txt in ['{"allow_local_course":1}','{"allow_local_course":true,"grant_job":true}','{"allow_local_course":true,"allow_local_course":false}']:
		var f=FileAccess.open(C.OVER,FileAccess.WRITE);f.store_string(txt);f.close();ck(C.policy().is_empty(),"bad override blocked")
	ck(FileAccess.get_sha256(path)==s and FileAccess.get_sha256(seed)==s0,"both genuine source saves unchanged")
	print("PET_MASTER_COURSE_COLD ",JSON.stringify({"passed":n,"failures":errs,"spent_silver":orig.gold-p.gold,"pet_count":p.pets.size()}));quit(0 if errs.is_empty() else 1)
