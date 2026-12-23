extends "res://tests/school_native_sword_host.gd"
# Exact copied actual 4-win source slot from the first host attempt.
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-native-sword-host-") and FileAccess.file_exists(SLOT) and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/"),"isolated actual earlier earned file"):done();return
	var before=FileAccess.get_file_as_bytes(SLOT);var p=disk().profile
	if not ck(int(p.level)==193 and int(p.wins)==4 and int(p.gold)==8000 and not p.has("martial_lessons"),"exact earned four-victory unlearned profile"):done();return
	if not ck(await start_host() and FileAccess.get_file_as_bytes(SLOT)==before and click("本门修习"),"cold actual earned role enters original course from map"):done();return
	await learn_and_verify()
