extends SceneTree
const D=preload("res://game/cargo_loss.gd")
const Move=preload("res://game/cargo_movement.gd")
const Raw=preload("res://game/raw_collection.gd")
const Tools=preload("res://game/production_tools.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--slot") or not args.has("--seed"):quit(2);return
	var slot=args["--slot"];var seed=args["--seed"];var sha=FileAccess.get_sha256(slot);var oldsha=FileAccess.get_sha256(seed)
	var before=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var l=D.inspect(p);var rows=l.get("entries",[]);var b=Move.status(before);var current=Move.status(p)
	var checks=[b.ok and b.loaded and b.cargo==15000 and not before.has(D.KEY),not l.is_empty() and rows.size()==1,D.pending(p).is_empty(),current.ok and current.loaded and current.cargo==15000 and current.vehicle==b.vehicle,Compare.same_data(p[Raw.KEY].cargo,before[Raw.KEY].cargo),Compare.same_data(p.inventory,before.inventory) and Compare.same_data(p[Tools.KEY],before[Tools.KEY]) and p.gold==before.gold and p.wins==before.wins]
	if rows.size()==1:
		var d=rows[0];checks.append(d.state=="picked" and d.vehicle=="840021" and d.pickup_vehicle==d.vehicle and d.pickup_uid==d.vehicle_uid and d.vehicle_uid==D.cart_uid(before,b.vehicle))
		checks.append(d.map=="bamboo" and d.domain=="202" and D.cargo_units(d.cargo)==15000 and Compare.same_data(d.cargo,before[Raw.KEY].cargo) and not str(d.battle_id).begins_with("isolated") and d.raw_source==before[Raw.KEY].source)
	else:checks.append(false);checks.append(false)
	checks.append(FileAccess.get_sha256(slot)==sha and FileAccess.get_sha256(seed)==oldsha)
	print("CARGO_DEATH_COLD ",JSON.stringify({"checks":checks,"persisted":rows,"slot_sha":sha}));quit(1 if checks.has(false) else 0)
