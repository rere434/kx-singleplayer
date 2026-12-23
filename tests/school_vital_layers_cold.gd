extends "res://tests/school_vital_layers_host.gd"
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-vital-layers-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"copy of legally trained isolated test slot"):done();return
	var save=disk().profile
	if not ck(save.level==103 and save.wins==2 and save.gold==21 and save.created_role.school_id==3 and save.martial_lessons.known.has("300000") and save.martial_lessons.known.has("300001") and Limit.settings().shura_curse_mode=="guide_ordinary","actual prior earned course chain, explicit alternative"):done();return
	if not ck(await start_host(),"cold actual loaded original sources"):done();return
	await verify_cap_battle(save,3)
