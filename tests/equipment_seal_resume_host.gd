extends "res://tests/equipment_seal_host.gd"
# Resume only the exact first half host save; not needed for a clean normal test.
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-equip-seal-resume-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated exact first-half copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var p=disk().profile;var id="133081";var dest="133082";var key="fixture_seal_413200"
	var m=State.record(p,id);var prior=JSON.parse_string(FileAccess.get_file_as_string(SLOT+".bak")).profile
	if not ck(int(p.wins)==16 and int(p.gold)==3825 and Credit.balance(Credit.ledger(p))==10 and int(prior.gold)==3925 and Credit.balance(Credit.ledger(prior))==11 and m.uid==1 and m.rank==1 and same_native(m.seal.pet,prior.pets[key]) and m.socket==State.record(prior,id).socket and m.wear==State.record(prior,id).wear and not p.pets.has(key),"exact first-half actual seal after two earned tickets, complete pet and physical piece equal to validated prior save"):finish();return
	if not ck(await start_host() and open_bag(),"resume cold actual sealed host"):finish();return
	var pet=State.record(ui.profile,id).seal.pet.duplicate(true)
	var unsealed=ui.profile.duplicate(true);unsealed[State.KEY].pieces[id].erase("seal");unsealed.pets[key]=pet.duplicate(true)
	var base=model(unsealed).units.hero1.duplicate(true)
	var pg=seal_page_open()
	if not ck(pg!=null and pick_seal(pg,id,""),"actual sealed host UI on cold restart"):finish();return
	await continuation(pg,id,dest,pet,key,base)
