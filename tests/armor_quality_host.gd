extends "res://tests/armor_completion_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("ARMOR_QUALITY_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func white_model(originals:Dictionary)->Dictionary:
	# Diagnostic only: compare actual model with same physical state hypothetically still white.
	var p=ui.profile.duplicate(true)
	for slot in originals:
		var id=p.armor_worn_v1[slot];var white=originals[slot];var marker=p[State.KEY].pieces[id]
		p[State.KEY].pieces.erase(id);p[State.KEY].pieces[white]=marker
		p.inventory.erase(id);p.inventory[white]=1;p.armor_worn_v1[slot]=white
	return model(p).units.hero1
func stripped()->Dictionary:
	var p=ui.profile.duplicate(true)
	for slot in ["robe","boots","belt"]:
		var id=p.armor_worn_v1[slot];p[State.KEY].pieces[id].erase("socket")
	return model(p).units.hero1
func same_marker(a:Dictionary,b:Dictionary)->bool:
	# JSON reloaded numbers may be FLOAT while actual settlement uses INT.
	# Compare normalized serialized values, including every UID/stone/wear/shape field.
	return not a.is_empty() and JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
func quality(pg,id:String,dest:String)->bool:
	if not choose(pg,id) or pg.buy_btn.disabled:return false
	pg.buy_btn.pressed.emit();pg.confirm.pressed.emit()
	if pg.mend_btn.disabled:return false
	pg.mend_btn.pressed.emit();pg.confirm.pressed.emit()
	return pg.chosen==dest and State.record(disk().profile,dest).uid==State.record(ui.profile,dest).uid
func socket_one(pg,id:String,gem:String)->bool:
	return choose(pg,id) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and buy_inlay(pg,id,gem)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-armor-quality-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh real role without injected silver"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and await duel() and open_bag() and click("服装商 · 门派衣服"),"normal first victory and real school clothes shop"):finish();return
	var robe=str(130+int(ui.profile.created_role.school_id))+"000";var boot="181000";var belt="161000";var s=merchant()
	if not ck(s!=null and buy_robe(s,robe) and buy_robe(s,robe) and disk().profile.inventory[robe]==2,"true two white robes, original 31 silver"):finish();return
	s.back.pressed.emit()
	if not ck(select_bag(robe) and not bag().wear.disabled,"normal robe wears"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await duel() and open_bag() and click("防具商 · 鞋与腰带"),"ordinary second victory, buy other authentic slots"):finish();return
	s=merchant()
	if not ck(buy_id(s,boot) and buy_id(s,belt),"actual defense shoe and agility belt bought"):finish();return
	s.back.pressed.emit()
	for id in [boot,belt]:
		if not ck(select_bag(id) and not bag().wear.disabled,"actual worn "+id):finish();return
		bag().wear.pressed.emit()
	if not ck(click("返回探索") and await duel() and open_bag(),"third ordinary receipt wears all three physical pieces"):finish();return
	var pg=open_socket()
	if not ck(socket_one(pg,robe,"8001013") and click("返回人物背包") and click("返回探索") and await duel() and open_bag(),"earned robe first +500 life, next real win"):finish();return
	pg=open_socket()
	if not ck(socket_one(pg,boot,"8001016") and click("返回人物背包") and click("返回探索") and await duel() and open_bag(),"earned shoe +50 speed, next real win"):finish();return
	pg=open_socket()
	if not ck(socket_one(pg,belt,"8001019") and click("返回人物背包") and click("返回探索"),"earned belt +250 mana, retains original agility base"):finish();return
	while int(ui.profile.level)<20 and int(ui.profile.wins)<22:
		if not await duel():ck(false,"normal victory cycle");finish();return
	if not ck(int(ui.profile.level)>=20 and open_bag(),"naturally reached level20, funds generated in existing combat"):finish();return
	pg=open_socket()
	if not ck(choose(pg,robe) and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and buy_inlay(pg,robe,"8001020",2) and click("返回人物背包"),"actual second robe socket +400 mana before quality"):finish();return
	var old_ids={"robe":robe,"boots":boot,"belt":belt};var ids={}
	var records={}
	for slot in old_ids:records[slot]=State.record(disk().profile,old_ids[slot]).duplicate(true);ids[slot]=str(int(old_ids[slot])+1)
	var raw_before=model(ui.profile).units.hero1
	var q=open_smith()
	if not ck(q!=null and q.system.facts.armor_grade.items.size()==200 and q.system.facts.armor_grade.edges.size()==160 and q.system.facts.edges.size()==68 and q.art.diagnostics.Equip_MendBG.loaded and q.art.diagnostics.Pack_BG.loaded,"200 real defense grade rows/160 transitions plus old 68 accessories and native window & bag"):finish();return
	for slot in old_ids:
		var id=old_ids[slot];var dest=ids[slot]
		if not ck(quality(q,id,dest) and same_marker(State.record(disk().profile,dest),records[slot]) and State.record(ui.profile,id).is_empty() and ui.book.armor.worn(ui.profile,slot)==dest,"actual one-stone same-grade-family upgrade of marked "+slot):finish();return
	ck(int(disk().profile.inventory[robe])==1 and not disk().profile.inventory.has(q.system.facts.STONE),"old unenhanced robe duplicate preserved, all stones individually spent")
	if not ck(click("返回人物背包") and select_bag(ids.robe) and bag().detail.text.contains("品质1") and bag().detail.text.contains("生命上限 +500") and bag().detail.text.contains("法力上限 +400") and click("返回探索") and click("进入斗法"),"grade and both independent native gem values in real bag and actual next battle"):finish();return
	var upgraded=ui.sim.units.hero1
	if not ck(upgraded.max_hp==raw_before.max_hp and upgraded.max_mp==raw_before.max_mp and upgraded.def>raw_before.def and upgraded.spd>raw_before.spd and ui.sim.units.hero2.max_hp==model(ui.profile).units.hero2.max_hp and await auto_win() and click("返回地图") and open_bag(),"quality raises native real defense and speed while four gemstones remain"):finish();return
	# Grade1 -> grade2 for actual two-hole robe, then keep quality2 level.
	q=open_smith();var robe_second=str(int(robe)+2);var prior=State.record(ui.profile,ids.robe).duplicate(true)
	if not ck(quality(q,ids.robe,robe_second) and same_marker(State.record(disk().profile,robe_second),prior) and click("返回人物背包"),"second original robe quality transition preserves exact UID, both gems and loss"):finish();return
	ids.robe=robe_second
	var forge=open_forge()
	if not ck(forge!=null and forge.system.armor_graded_routes.size()==120 and forge.system.graded_routes.size()==44,"120 real defense same-grade level edges, prior 44 accessory edges retained"):finish();return
	var destinations={};var white_targets={}
	for slot in ids:
		var old=ids[slot];var dest=str(int(old)+10);destinations[slot]=dest;white_targets[slot]=str(int(old_ids[slot])+10);var rec=State.record(ui.profile,old).duplicate(true)
		if not ck(select_id(forge,old) and forge.system.target(old)==dest and not forge.upgrade.disabled,"real level eligibility, keep grade "+slot):finish();return
		var cash=int(ui.profile.gold);var fee=int(forge.system.fee(old));forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
		if not ck(forge.latest==dest and same_marker(State.record(disk().profile,dest),rec) and ui.book.armor.worn(ui.profile,slot)==dest and int(ui.profile.gold)==cash-fee,"same quality actual next level and physical marker "+slot):finish();return
	if not ck(click("返回人物背包") and select_bag(destinations.robe) and bag().detail.text.contains("品质2") and click("返回探索") and await reload_host() and click("进入斗法"),"cold restart after all three same-grade level upgrades"):finish();return
	var cold=ui.sim.units.hero1;var baseline=stripped();var white=white_model(white_targets)
	if not ck(cold.max_hp==baseline.max_hp+500 and cold.max_mp==baseline.max_mp+650 and cold.spd==baseline.spd+50 and cold.def>white.def and cold.spd>white.spd,"all four stones cold actual +500HP/+650MP/+50SPD, grade defense/speed on actual hero"):finish();return
	measures={"uid":{"robe":records.robe.uid,"shoe":records.boots.uid,"belt":records.belt.uid},"destinations":destinations,"worn_grade1":[upgraded.def,upgraded.spd],"white_reference":[white.def,white.spd],"cold":[cold.max_hp,cold.max_mp,cold.spd,cold.def],"wins":ui.profile.wins,"grade_rows":200,"grade_edges":160,"level_grade_edges":120}
	# Existing shop must remain usable with graded clothes currently worn, but not sell graded items.
	if not ck(await auto_win() and click("返回地图") and open_bag() and click("服装商 · 门派衣服"),"real clothes shop with upgraded own-grade garment worn"):finish();return
	s=merchant()
	ck(s!=null and s.shelf_ids().size()==4 and s.system.ids.size()==24 and not s.system.items.has(destinations.robe) and s.system.armor.worn(ui.profile,"robe")==destinations.robe and not s.resale.preview(ui.profile,destinations.robe,1).ok,"merchant white shelves unchanged, no higher-quality sale or resale")
	finish()
