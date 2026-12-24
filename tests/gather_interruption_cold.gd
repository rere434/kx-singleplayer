extends SceneTree
## Read-only receipt comparison; a persisted work or interruption entry is not
## expected. The actual ordinary result and one finished raw batch are durable.
const Raw=preload("res://game/raw_collection.gd")
const C=preload("res://quests/bamboo_trial/trial.gd")
const Rest=preload("res://game/local_rest.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1;if not ok:errors.append(msg);printerr("GATHER_COLD_FAIL ",msg)
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--slot") or not args.has("--seed"):quit(2);return
	var slot=args["--slot"];var seed=args["--seed"];var sh=FileAccess.get_sha256(slot);var ph=FileAccess.get_sha256(seed)
	var fd=JSON.parse_string(FileAccess.get_file_as_string(slot));var sd=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if not fd is Dictionary or not sd is Dictionary or not fd.get("profile") is Dictionary or not sd.get("profile") is Dictionary:quit(2);return
	var p=fd.profile;var q=sd.profile
	ck(Rest.owner(p)==Rest.owner(q) and Rest.owner(p)!="","same real owner")
	ck(p.wins==q.wins+1 and p.gold==q.gold+72,"one ordinary reward only")
	var new=[]
	for id in p.claimed:
		if id not in q.claimed:new.append(id)
	ck(new.size()==1 and p.claimed.size()==q.claimed.size()+1,"single real new battle claim")
	ck(q[Raw.KEY].cargo.is_empty() and p[Raw.KEY].cargo.get("121",0)==500 and p[Raw.KEY].cargo.size()==1,"one actual 500 brass batch; no cancelled timber")
	ck(p[Raw.KEY].source==q[Raw.KEY].source and p[Raw.KEY].permit==q[Raw.KEY].permit and p[Raw.KEY].last>=q[Raw.KEY].last,"same original source/permit and current work receipt")
	ck(not p.has("gather_session") and not p.has("gather_interruption") and not p.has("pending_work") and not fd.has("gather_session") and not p.has(preload("res://game/cargo_loss.gd").KEY),"no persisted unfinished work or defeat cargo")
	var tools=true
	for id in ["811010","812010","840010"]:tools=tools and q.inventory.get(id,0)==1 and p.inventory.get(id,0)==1
	ck(tools and C.same_data(p.get(Raw.Production.KEY),q.get(Raw.Production.KEY)),"same actual paid original tools, no new upgrade receipt")
	ck(p[Raw.KEY].until.size()==1 and str(p[Raw.KEY].until.keys()[0]).begins_with("bamboo/") and str(p[Raw.KEY].until.keys()[0]).ends_with("/121") and p[Raw.KEY].until.values()[0]>p[Raw.KEY].last,"one completed physical resource cooldown")
	ck(fd.world.map=="bamboo" and FileAccess.get_sha256(slot)==sh and FileAccess.get_sha256(seed)==ph,"actual original map save and files not changed by read")
	print("GATHER_INTERRUPTION_COLD ",JSON.stringify({"checks":n,"errors":errors,"slot_sha256":sh,"battle_claim":new}));quit(0 if errors.is_empty() else 1)
