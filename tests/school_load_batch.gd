extends SceneTree
## Read-only optional timing check; no character save. Target output counts rather than absolute timing.
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path():
		printerr("Pass an absolute local resource root as the sole argument");quit(2);return
	var rules=preload("res://rules/rule_book.gd").new()
	if not rules.setup().ok:quit(2);return
	var path=args[0];var before=Time.get_ticks_msec()
	var status=rules.load_school_training(path)
	var skills=rules.school_training.rows.size();var all_ready=rules.school_training.ready()
	var released=rules.school_training.batch_text==null
	for school in rules.combat_school_advanced.values():
		skills+=school.rows.size();all_ready=all_ready and school.ready();released=released and school.batch_text==null
	var elapsed=Time.get_ticks_msec()-before
	# An entirely new scan, including one for an invalid root, must never reuse the previous snapshot.
	var failed=rules.load_school_training("")
	var no_stale=not failed.ok and rules.school_training.rows.is_empty() and not rules.school_training.ready()
	for school in rules.combat_school_advanced.values():no_stale=no_stale and school.rows.is_empty() and not school.ready()
	var ok=status.ok and skills==9 and all_ready and released and no_stale
	print("SCHOOL_SCAN ",JSON.stringify({"ok":ok,"ms":elapsed,"verified_first_rank_courses":skills,"all_ready":all_ready,"transient_data_released":released,"wrong_root_uses_no_cached_skill":no_stale}))
	quit(0 if ok else 1)
