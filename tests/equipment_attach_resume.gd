extends "res://tests/equipment_attach_host.gd"
# Actual first attached result was written because the prior test's
# inline-lambda syntax swallowed its simulated confirmation and deliberately
# stale writer call was therefore still valid. Resume exact paid save and
# test the failed-write guard with a separate, real white stone.
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-attach-resume-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated first attached actual checkpoint"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var id="121071";var dest="121072";var charm="110023";var weapon="431123";var m=State.record(old,id)
	if not ck(int(old.gold)==1890 and int(old.wins)==23 and not old.inventory.has(State.SOUL_BASIC) and int(State.inspect(old).get(State.SOUL_BASIC_SUPPLY,-1))==0 and m.uid==2 and m.dragon.rank==14 and m.rank==2 and m.points==40 and m.has("binding") and m.soul.attrs.size()==1 and m.soul.attrs[0].stat=="def" and m.soul.attrs[0].value==82 and not m.has("soul_offer"),"actual first stone paid and direct single result on intact previously enhanced UID2"):finish();return
	if not ck(await start_host() and open_bag(),"cold actual first result source host"):finish();return
	var pg=attach_open();var first=m.soul.duplicate(true)
	if not ck(pg!=null and pg.system.source.current(true) and pick_attach(pg,id,State.SOUL_BASIC) and pg.system.source.piece_ok(first),"native actual persisted attached record"):finish();return
	var baseline=model(clean_soul(ui.profile,id)).units.hero1
	ck(delta(model(ui.profile).units.hero1,baseline)==[0,0,0,82,0],"cold actual persisted single attachment correctly affects only defense")
	await continue_first(pg,id,dest,charm,weapon,first,baseline)
