extends "res://tests/equipment_dragon_high_host.gd"
# Resume a real verified checkpoint after the first actual default 3-day
# extraction. The original test failed only strict dictionary int/float
# comparison, not the transaction; the exact physical receipt is checked.
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-dragon-high-resume-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual extraction checkpoint"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var id="121071";var charm="110023";var weapon="431123"
	var a=State.inspect(old);var rows=a.get(State.DRAGON_PROTECTION,{}).get("5000012",[]);var m=State.record(old,id)
	if not ck(int(old.wins)==22 and int(old.gold)==2070 and stock(old,12)==1 and rows.size()==1 and int(rows[0].until)-int(rows[0].issued)==259200 and m.uid==2 and m.rank==2 and m.points==40 and m.socket.gem=="8001012" and m.socket.gem2=="8001021" and m.wear==190 and not m.has("dragon") and m.has("binding") and int(m.binding.release_at)==0,"actual first extraction persisted physical UID, exact default deadline, and previous state"):finish();return
	if not ck(await start_host() and open_bag(),"cold actual extraction checkpoint continued, no repeated high generation"):finish();return
	var pg=dragon_open()
	if not ck(pg!=null and pg.system.source.current(true),"original source ready after cold resume"):finish();return
	await continue_after_extract(pg,id,charm,weapon,m.binding.duplicate(true),int(rows[0].until))
