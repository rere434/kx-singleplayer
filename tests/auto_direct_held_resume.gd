extends SceneTree
const H=preload("res://game/egg_hatch.gd")
const B=preload("res://game/pet_birth_stats.gd")
const P=preload("res://game/egg_package.gd")
const D=preload("res://app/persistence.gd")
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or not FileAccess.file_exists(args[1]):quit(2);return
	var seed=FileAccess.get_sha256(args[1]);var saved=JSON.parse_string(FileAccess.get_file_as_string(args[1]));var profile=saved.profile;var j=profile.get("egg_hatch",{}).get("job",{})
	if j.is_empty() or not j.get("held") or P.EGGS.has(j.pet.birth6.acquired.egg_item_id):quit(2);return
	var db=B.new()
	if not db.open(args[0],"").ok:quit(2);return
	var m=P.source(args[0],db,true);var tamper=profile.duplicate(true)
	tamper[P.KEY].receipts[str(int(tamper.egg_hatch.serial))].uid="egg-"+"0".repeat(64)
	var bad_link=profile.duplicate(true);bad_link[P.DIRECT_KEY].receipts.clear()
	var ok=[D.unpack_slot(saved).ok,H.valid_save(profile),not m.ledger(profile).is_empty(),m.receipt_valid(profile,j),not H.valid_save(tamper),not H.valid_save(bad_link),FileAccess.get_sha256(args[1])==seed]
	print("DYNAMIC_INFLIGHT_RECEIPT_GUARD ",JSON.stringify(ok));quit(0 if false not in ok else 1)
