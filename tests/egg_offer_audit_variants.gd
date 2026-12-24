extends SceneTree
const A=preload("res://game/egg_offer_audit.gd")
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=1:quit(2);return
	var errs=[];var count=0
	for kind in ["one_missing","no_bridge_file","bad_dds","zero_hp","ambiguous","no_item_file","duplicate_face"]:
		var src=args[0].path_join(kind);var b=B.new()
		if not b.open(src,"").ok:errs.append(kind+": invalid test setup");continue
		var m=P.source(src,b,true);var a=A.new();if not a.init(m):errs.append(kind+": audit failed");continue
		var r=a.rows.get("908070601",{});if r.is_empty():errs.append(kind+": missing row");continue
		var ok=false
		match kind:
			"one_missing":ok=r.buy and r.face and r.art=="missing" and r.missing==["520.c3"] and a.inspect_body(r.id).contains("未具备")
			"no_bridge_file":ok=not r.buy and r.link=="unknown_source" and r.look=="" and "unreadable_bridge" in r.tags and not a.source_notes.is_empty() and r.art=="unmapped"
			"bad_dds":ok=not r.face and not r.buy and "portrait" in r.tags and r.art=="nine"
			"zero_hp":ok=not r.buy and r.face and r.bounds.is_empty() and "initial" in r.tags
			"ambiguous":ok=not r.buy and r.link=="ambiguous" and "ambiguous" in r.tags and r.art=="unmapped"
			"duplicate_face":ok=not r.face and not r.buy and "portrait" in r.tags
			"no_item_file":ok=not r.buy and r.item_price==-1 and "ambiguous" in r.tags and not a.source_notes.is_empty()
		if ok:count+=1
		else:errs.append(kind+":"+str(r.tags))
	print("OFFER_AUDIT_SYNTHETIC_NEGATIVES ",JSON.stringify({"passed":count,"errors":errs}));quit(0 if errs.is_empty() else 1)
