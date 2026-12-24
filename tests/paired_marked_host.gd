extends "res://tests/paired_double_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_MARKED_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func stats(unit:Dictionary)->Array:return [int(unit.max_hp),int(unit.max_mp),int(unit.atk),int(unit.def),int(unit.spd)]
func run():
	var home=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(home.get_file().begins_with("kx-paired-marked-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated genuine 22-win game save, not a fabricated entry"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var p=disk().profile;var id="141044";var remembered=State.record(p,id).duplicate(true)
	if not ck(p.wins==22 and remembered.uid==5 and remembered.rank==9 and remembered.socket.gem==State.MANA_GEM and remembered.has("binding") and Pair.inspect(p).slots.ring=="7" and Pair.inspect(p).slots.ear=="8","known actual bound +9 ring #5, two separate ordinary accessories and primary +9 ear #4"):finish();return
	if not ck(await start_host() and open_bag(),"real original host and native character equipment screen"):finish();return
	var pg=attach_open();var coin=int(ui.profile.gold)
	if not ck(pg!=null and pick_attach(pg,id,State.SOUL_BASIC) and action(pg,pg.buy_btn) and action(pg,pg.roll_btn) and int(ui.profile.gold)==coin-int(pg.system.cfg.basic_silver) and not ui.profile.inventory.has(State.SOUL_BASIC),"buy and consume one actual basic stone on original +9 #5; no inserted soul"):finish();return
	var spent=coin-int(ui.profile.gold);var mark=State.record(ui.profile,id).duplicate(true);var clean=mark.duplicate(true);clean.erase("soul")
	if not ck(same_native(clean,remembered) and pg.system.source.piece_ok(mark.soul) and click("返回人物背包"),"paid first soul is genuine; UID/curse/grade/hole/previous wear remain unchanged"):finish();return
	var u=bag();var d=dialog(u,"ring")
	if not ck(actu(d,"rest:7") and not Pair.inspect(ui.profile).slots.has("ring"),"unwear ordinary #7 without destroying or consuming it"):finish();return
	await close_dialog(u);u.show_purchase(id);u.wear.pressed.emit()
	if not ck(Gear.worn(ui.profile,"ring")==id and not Pair.prepare(ui.profile,ui.book,"take_mark",id).ok,"existing enhanced UID cannot occupy both original positions at once"):finish();return
	var asfirst=stats(model(ui.profile).units.hero1)
	u.clear_wear.pressed.emit();d=dialog(u,"ring")
	if not ck(Gear.worn(ui.profile,"ring")=="" and actu(d,"marked:"+id) and Pair.inspect(ui.profile).slots.ring=="5","actual original second character slot receives same physical marked UID"):finish();return
	var x=Pair.inspect(ui.profile);var piece=x.pieces["5"]
	if not ck(not ui.profile.inventory.has(id) and State.record(ui.profile,id).is_empty() and same_native(piece.mark,mark) and x.pieces["7"].id=="140030" and not x.pieces["7"].has("mark") and State.record(ui.profile,"151054").uid==4,"complete +9/soul/gem/binding & wear belong only to #5; independent other ring and ear unchanged"):finish();return
	await close_dialog(u)
	if not ck(stats(model(ui.profile).units.hero1)==asfirst and click("返回探索") and await reload_host() and click("进入斗法"),"identical real HP/MP/attack/def/speed after moving #5 from only main to only second; actual cold battle permitted"):finish();return
	if not ck(stats(ui.sim.units.hero1)==asfirst and Pair.inspect(ui.profile).pieces["5"].mark.soul==disk().profile[Pair.KEY].pieces["5"].mark.soul and await auto_win() and click("返回地图") and disk().profile.wins==23 and open_bag(),"23rd actual fight with enhanced secondary and accepted original-source affix"):finish();return
	u=bag();d=dialog(u,"ring");var moved=Pair.inspect(ui.profile).pieces["5"].mark.duplicate(true);var inc=int(moved.wear)-int(mark.get("wear",0));var recorded=moved.duplicate(true);recorded.wear=mark.wear
	if not ck(inc>0 and same_native(recorded,mark) and actu(d,"rest:5") and actu(d,"return:5") and same_native(State.record(ui.profile,id),moved),"settlement charges wear only; return preserves exact same original bound +9 + hole + soul + UID"):finish();return
	if not ck(not Pair.inspect(ui.profile).pieces.has("5") and int(ui.profile.inventory[id])==1 and Pair.inspect(ui.profile).pieces["7"].uid==7 and State.record(ui.profile,"151054").uid==4,"return restored one, never two, and did not change sibling identity"):finish();return
	measures={"wins":23,"uid":5,"ear_uid":4,"other_ring_uid":7,"stat_vector_hp_mp_atk_def_spd":asfirst,"actual_paid_silver":spent,"affix":mark.soul.attrs,"actual_wear_increase":inc};finish()
