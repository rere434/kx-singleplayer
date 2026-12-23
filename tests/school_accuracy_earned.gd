extends "res://tests/school_accuracy_host.gd"
# Resume genuine earned-only isolated Shura slot after correcting unrelated
# high-grade description duplicate handling. Copy the cold slot exact,
# never insert skills, alter attributes, or change awards.
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-accuracy-host-") and FileAccess.file_exists(SLOT) and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/"),"true earlier isolated earned slot"):done();return
	var original=FileAccess.get_file_as_bytes(SLOT);var p=disk().profile
	if not ck(int(p.level)==103 and int(p.gold)==4000 and int(p.wins)==2 and not p.has("martial_lessons"),"cold receipt of two earlier earned wins, no taught skills, no save changes"):done();return
	if not ck(await start_host() and FileAccess.get_file_as_bytes(SLOT)==original,"actual unchanged earned-only cold profile"):done();return
	if not ck(click("本门修习"),"actual formal source school"):done();return
	var pg=support_page();var ids=AttributeSkills.COURSE_IDS[3]
	if not ck(pg!=null and ids.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null) and click("迷魂咒") and pg.btn.disabled,"three original icons, first-grade valid despite separate ambiguous later keys"):done();return
	for id in ["300005","300067"]+ids:
		if not ck(study_label(pg,id,str(pg.model.rows[id].name)),"actual individually paid "+id):done();return
	p=disk().profile
	if not ck(click("返回探索") and await reload_host(),"true legal learned cold profile"):done();return
	await verify_accuracy(p,3)
