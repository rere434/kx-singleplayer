extends SceneTree
const A=preload("res://game/pet_arts.gd")
const B=preload("res://game/pet_birth_stats.gd")
const Pack=preload("res://game/egg_package.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(1);return
	var root=args[0];var path=args[1];var ledger=B.new()
	if not ledger.open(root,"").ok:quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(path));var art=A.new();art.load_local(root)
	var pack=Pack.source(root,ledger,true);var count=0
	for key in p.pets:
		if p.pets[key].get("type_id") not in ["401600","413500"]:continue
		var proof=art.fortitude.owned(p,key,ledger)
		if proof.is_empty() or art.fortitude.rank_of(p.pets[key])!=1 or art.next_rank(p,key,ledger).ok:quit(3);return
		if pack.direct_rows.get(proof.acquisition.egg_item,{}).get("price")!=2:quit(4);return
		count+=1
	print("FORTITUDE_FINAL_COLD ",count," ",FileAccess.get_sha256(path))
	quit(0 if count==2 else 5)
