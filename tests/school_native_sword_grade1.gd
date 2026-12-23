extends "res://tests/school_native_sword_host.gd"
# Separate actual grade-I proof for the presentation seat, from the very
# same four-win unlearned source file; deliberately stop before upgrade.
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-native-sword-host-grade1-") and FileAccess.file_exists(SLOT) and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/"),"isolated earlier earned file"):done();return
	var p=disk().profile;var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(int(p.level)==193 and int(p.wins)==4 and int(p.gold)==8000 and not p.has("martial_lessons"),"actual untouched four-win earned source"):done();return
	if not ck(await start_host() and FileAccess.get_file_as_bytes(SLOT)==before and click("本门修习"),"real cold named character, actual map course"):done();return
	var pg=support_page()
	for id in ["100001","100701",Sword.ID]:
		if not ck(study_label(pg,id,str(pg.model.rows[id].name)),"actual individually paid "+id):done();return
	p=disk().profile
	ck(int(p.martial_lessons.known[Sword.ID])==1 and int(p.wins)==4 and int(p.level)==193 and int(p.gold)==7901,"genuine grade I exact saved state")
	evidence={"slot":ProjectSettings.globalize_path(SLOT),"known":p.martial_lessons.known,"gold":p.gold,"wins":p.wins,"level":p.level};done()
