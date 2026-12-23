extends "res://tests/school_group_hot_host.gd"
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-group-hot-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"copy of legitimate isolated test learned save only"):done();return
	var save=disk().profile
	if not ck(save.level==103 and save.wins==2 and save.gold==17 and int(save.penglai_lessons.known.get("200083",0))==1,"same prior actual earned and paid group class"):done();return
	if not ck(await start_host(),"cold actual original host"):done();return
	await verify_battle(save)
