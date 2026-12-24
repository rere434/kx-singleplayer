extends SceneTree
const M=preload("res://game/mineral_refining.gd")
const MineralCompare=preload("res://quests/bamboo_trial/trial.gd")
const State=preload("res://game/addition_state.gd")
const G=preload("res://game/raw_collection.gd")
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--slot") or not args.has("--seed"):quit(2);return
	var slot=args["--slot"];var seed=args["--seed"];var sha=FileAccess.get_sha256(slot);var oldsha=FileAccess.get_sha256(seed)
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var expected=State.record(old,"121071").duplicate(true);expected.wear=0
	var l=M.inspect(p);var e=l.get("ledger",{}).get("events",[]);var checks=[]
	checks.append(not old.has(M.KEY) and old.wins==34 and State.record(old,"121071").wear==1350)
	checks.append(MineralCompare.same_data(State.record(p,"121071"),expected) and MineralCompare.same_data(p.equipment_slots,old.equipment_slots))
	checks.append(p.wins==old.wins and p.gold==old.gold-35)
	checks.append(p.inventory.get("811010")==1 and p.inventory.get("840010")==1 and p[G.KEY].cargo.is_empty())
	checks.append(int(p.inventory.get("4112100",0))==400 and not p.inventory.has("4112140") and not p.inventory.has(State.GOLD_ORE))
	checks.append(l.get("processed",{}).get("121")==500 and l.get("spent",{}).get("121")==100 and M.credit(p,"121")==400)
	checks.append(l.get("outputs",{}).get("4112140")==1 and l.get("used",{}).get("4112140")==1 and M.owned(p,"4112140")==0)
	checks.append(e.size()==3 and e[0][1]=="process" and e[1][1]=="refine" and e[2][1]=="repair" and e[2][2]=="4112140" and e[2][3]=="121071" and int(e[2][4])==2 and int(e[2][5])==100 and e[2][7]==true and int(e[2][8])==20)
	checks.append(FileAccess.get_sha256(slot)==sha and FileAccess.get_sha256(seed)==oldsha)
	print("MINERAL_REPAIR_COLD ",JSON.stringify({"checks":checks,"target_uid":expected.uid,"flow":e,"sha":sha}));quit(1 if checks.has(false) else 0)
