extends "res://tests/quality_host.gd"
const SchoolWeapon=preload("res://game/school_weapon.gd")
const Iron=preload("res://game/iron_weapon.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("SCHOOL_WEAPON_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func launch_new()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or not click("创建人物 · 选择原生幻兽"):return false
	var frm=view(ui.body,"created");if frm==null:return false
	frm.school_buttons[3].pressed.emit();frm.body_buttons[1].pressed.emit()
	frm.name_input.text="双轮";frm.name_input.text_changed.emit("双轮")
	return click("冒险开局") and click("核对创建信息") and click("确认新建并保存")
func counter():return ui.body.find_child("IronWeaponCounter",true,false)
func no_blade(node)->bool:
	if node==null:return false
	return node.info().get("parts",[]).size()==3 and node.info().parts.all(func(x):return not str(x.path).begins_with("c3/weapon/"))
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-school-weapon-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh separated actual formal slot"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and int(disk().profile.created_role.school_id)==3 and await duel() and int(disk().profile.gold)==72 and open_bag(),"genuine 3rd school initial battle earns72"):finish();return
	var pg=bag();var c=counter();var first="431000";var advance="431010";var other="440000"
	if not ck(c!=null and c.school_mode and c.data.entries.size()==14 and c.data.entries.has(first) and not c.data.entries.has("420000") and c.skills_note.text.contains("轮 Lv1") and c.skills_note.text.contains("宝伞 Lv1"),"both actual source classes, 14 goods, independent level1, no borrowed sword"):finish();return
	c.choose(advance);ck(c.order.disabled,"rank2 cannot be bought early")
	c.choose(first)
	if not ck(not c.order.disabled and c.status.text.contains("仅实战属性") and no_blade(pg.avatar),"source currency and explicit missing appearance, original bare model"):finish();return
	var old=FileAccess.get_file_as_bytes(SLOT);c.ask();ck(c.confirm.visible and old==FileAccess.get_file_as_bytes(SLOT),"buy preview unchanged")
	var writer=pg.iron_save
	c.save_to=func(_p):return {"ok":false}
	c.purchase();c.save_to=writer
	ck(old==FileAccess.get_file_as_bytes(SLOT) and not ui.profile.inventory.has(first),"failed purchase leaves all untouched")
	var base=int(pg.stat_values[2].text);c.ask();c.purchase()
	if not ck(int(disk().profile.gold)==41 and disk().profile.inventory.get(first)==1 and SchoolWeapon.hand(ui.profile)=="" and int(pg.stat_values[2].text)==base,"earned 31 silver legal purchase without autoequip"):finish();return
	c.change.pressed.emit()
	var atk=int(pg.stat_values[2].text)
	if not ck(atk>base and SchoolWeapon.hand(disk().profile)==first and no_blade(pg.avatar) and pg.appearance_note.text.contains("仅实战属性") and not c.train.disabled,"worn real stats, no wrong weapon mesh"):finish();return
	c.ask_train();c.purchase()
	if not ck(int(disk().profile.gold)==21 and disk().profile[SchoolWeapon.RANK]=={"ranks":{"431":2.0},"wins_used":1.0} and SchoolWeapon.skill(ui.profile,"440",c.data.policy)==1,"paid actual one-win practice; only wheel rank2"):finish();return
	if not ck(click("返回探索") and await reload_host() and SchoolWeapon.hand(ui.profile)==first and no_blade(ui.world_view._actor) and click("进入斗法"),"cold persisted right hand, no borrowed world mesh, next actual battle"):finish();return
	var before=ui.profile.duplicate(true);before[SchoolWeapon.KEY]="";var sb=Sim.new().setup(ui.book);sb.start(before,88)
	var sa=Sim.new().setup(ui.book);sa.start(ui.profile,88)
	var low=sb._damage(sb.units.hero1,sb.units.enemy1,1.);var high=sa._damage(sa.units.hero1,sa.units.enemy1,1.)
	if not ck(ui.sim.units.hero1.atk==atk and ui.sim.units.hero2.atk==sb.units.hero2.atk and atk>sb.units.hero1.atk and high>low and no_blade(ui.stage.actors.hero1),"ordinary active combat and same-seed real higher damage, companion unchanged"):finish();return
	if not ck(await auto_win() and click("返回地图") and await duel() and open_bag(),"earn second and third normal victory before actual next weapon"):finish();return
	c=counter();c.choose(advance)
	if not ck(not c.order.disabled,"earned silver, player level and practiced weapon requirements met"):finish();return
	c.ask();c.purchase();c.change.pressed.emit()
	if not ck(disk().profile.inventory.get(first)==1 and disk().profile.inventory.get(advance)==1 and SchoolWeapon.hand(disk().profile)==advance,"actual next grade purchase and wearing; first retained"):finish();return
	var upgraded=int(bag().stat_values[2].text)
	c.choose(other);c.ask();c.purchase();c.change.pressed.emit()
	if not ck(SchoolWeapon.hand(disk().profile)==other and SchoolWeapon.skill(ui.profile,"440",c.data.policy)==1 and SchoolWeapon.skill(ui.profile,"431",c.data.policy)==2,"new class still independent despite switching"):finish();return
	c.change.pressed.emit();ck(SchoolWeapon.hand(disk().profile)=="" and disk().profile.inventory.get(other)==1 and int(bag().stat_values[2].text)<upgraded,"unwear removes only current bonus")
	measures={"base":base,"worn":atk,"same_seed_hit_empty":low,"same_seed_hit_worn":high,"next_worn":upgraded,"silver":ui.profile.gold,"classes":c.skills_note.text}
	finish()
