extends "res://tests/school_created_host.gd"
const Iron=preload("res://game/iron_weapon.gd")
func counter():return ui.body.find_child("IronWeaponCounter",true,false)
func bag_view():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if n.has_method("_set_model"):return n
	return null
func actual_parts(info:Dictionary)->Array:
	var a=[]
	for part in info.get("parts",[]):
		if str(part.path).begins_with("c3/weapon/"):a.append([part.path,int(part.vertices),int(part.triangles)])
	return a
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-iron-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated slot for created character"):done();return
	var separate="--iron-look3-authorized-fixture" in OS.get_cmdline_user_args()
	var denied="--iron-look3-without-override" in OS.get_cmdline_user_args()
	var from_local="--iron-look3-from-local" in OS.get_cmdline_user_args()
	var other=separate or denied or from_local
	var alternate="--iron-alt-rounding" in OS.get_cmdline_user_args()
	if alternate:
		var file=FileAccess.open(Iron.LOCAL,FileAccess.WRITE)
		file.store_string('{"rounding":"ceil","apply_order":"flat_then_percent"}');file.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec()+45000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"creation reachable"):done();return
	var frm=form(ui.body)
	if not ck(frm!=null and frm.service.schools.has(1),"Shushan in actual local table"):done();return
	frm.school_buttons[1].pressed.emit();frm.body_buttons[1 if other else 0].pressed.emit();frm.name_input.text="试剑";frm.name_input.text_changed.emit("试剑")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and Iron.eligible(ui.profile) and ui.screen=="world","saved selected Shushan body"):done();return
	if not ck(ui.world_view._actor!=null and actual_parts(ui.world_view._actor.info()).is_empty(),"created role has empty hand on actual world before purchase"):done();return
	if not ck(click("进入斗法"),"first ordinary battle"):done();return
	var stage=ui.stage;var actor=stage.actors.hero1;var base=int(ui.sim.units.hero1.atk);var companion=int(ui.sim.units.hero2.atk)
	if not ck(stage.loaded.hero1 and actual_parts(actor.info()).is_empty() and ui.sim.units.hero1.right_hand=="","visibly unarmed before purchase"):done();return
	var n=0
	while ui.sim.result=="" and n<160:
		var z=ui.sim.auto_step();if not z.ok:break
		ui.handle_turn(z);n+=1
	if not ck(ui.sim.result=="win" and ui.profile.gold==72 and click("返回地图") and click("幻兽与装备") and click("装备与战利品"),"earned 72 and reached real equipment panel"):done();return
	var pg=bag_view();var ctl=counter();if denied:
		ck(ctl!=null and ctl.data.record.is_empty() and ctl.order.disabled and ctl.data.why.contains("420000.3") and ui.profile.gold==72,"unchanged sample lacks explicit override and cannot debit")
		ck(actual_parts(pg.model_evidence).is_empty() and Iron.hand(ui.profile)=="" and not ui.profile.inventory.has(Iron.ID),"no substituted mesh or issued item for this role")
		done();return
	if not ck(ctl!=null and not ctl.data.record.is_empty() and not ctl.order.disabled,"exact price, item, visual mapping, slots, DDS all verified: "+(ctl.data.why if ctl!=null else "")):done();return
	if not ck(actual_parts(pg.model_evidence).is_empty() and int(pg.stat_values[2].text)==base,"paper doll and ATK both start unarmed"):done();return
	var raw=FileAccess.get_file_as_string(SLOT);var cache=ctl.save_to
	ctl.order.pressed.emit();ctl.save_to=func(_v):return {"ok":false}
	ctl.confirm.pressed.emit();ck(FileAccess.get_file_as_string(SLOT)==raw and not ui.profile.inventory.has(Iron.ID),"failed purchase rolls back")
	ctl.save_to=cache;ctl.order.pressed.emit();ctl.confirm.pressed.emit();ctl.purchase()
	ck(ui.profile.gold==41 and disk().profile.inventory.get(Iron.ID)==1 and not disk().profile.has(Iron.KEY) and actual_parts(pg.model_evidence).is_empty(),"31 silver, one tangible inventory item, not equipped automatically")
	ctl.change.pressed.emit()
	var acquired:Dictionary=pg.model_evidence;var weapon_parts=actual_parts(acquired);var observed=int(pg.stat_values[2].text)
	if not ck(weapon_parts.size()==1 and weapon_parts[0][0]==("c3/weapon/420010" if separate else "c3/weapon/"+str(ctl.data.record.visual_id)) and weapon_parts[0][1]>2 and weapon_parts[0][2]>0 and disk().profile[Iron.KEY]==Iron.ID,"paper doll has exact original mesh & persisted slot"):done();return
	ck(observed==(base+6+ceili((base+6)*.02) if alternate else base+roundi(base*.02)+6),"paper doll reflects source weapon modifiers with selected local rules")
	if alternate:ck(pg.detail.text.contains("向上取整") and pg.detail.text.contains("先固定后百分比"),"UI explains active rounding and base")
	var was=ui.profile.duplicate(true);var e=ctl.data;var wrong=was.duplicate(true);wrong.created_role.school_id=2
	ck(not Iron.eligible(wrong) and not e.quote(wrong,"buy").ok and Iron.mode(wrong,e.record)=="demo","no cross-school issue or display mapping")
	wrong=was.duplicate(true);wrong.created_role.leader=(0 if other else 1);wrong.created_role.avatar=("player_0001" if other else "player_0003")
	ck(Iron.eligible(wrong) and Iron.mode(wrong,e.record)=="" and not e.check(wrong,"wear").ok,"separate look must not use facts verified for other wearer")
	ck(Iron.mode(ui.growth.new_profile(),e.record)=="demo","demonstration team keeps previous display")
	if not ck(click("人物配点"),"attributes page reachable"):done();return
	var points=null
	for page in ui.body.find_children("*","VBoxContainer",true,false):
		if page.has_method("_load_art") and "portrait" in page:points=page;break
	ck(points!=null and actual_parts(points.portrait.info())==weapon_parts,"attribute window exact owned mesh")
	if not ck(click("返回人物装备") and click("返回探索") and ui.world_view._actor!=null and actual_parts(ui.world_view._actor.info())==weapon_parts,"world has exact equipped mesh before restart"):done();return
	var world=ui.world_view
	var hud=world.get_node_or_null("ExplorationHUD");hud._refresh()
	ck(hud.avatar!=null and actual_parts(hud.avatar.info())==weapon_parts,"world HUD has same hand")
	ck(world._actor.set_action("walk") and actual_parts(world._actor.info())==weapon_parts,"original walking track keeps equipped mesh")
	world.leader_next();hud._refresh()
	ck(actual_parts(world._actor.info()).is_empty() and actual_parts(hud.avatar.info()).is_empty(),"switch to companion cannot borrow owner's weapon")
	world.leader_next();hud._refresh()
	ck(actual_parts(world._actor.info())==weapon_parts and actual_parts(hud.avatar.info())==weapon_parts,"switch back restores exactly the worn mesh")
	if not ck(await reload_host() and ui.profile.gold==41 and ui.profile[Iron.KEY]==Iron.ID and ui.world_view._actor!=null and actual_parts(ui.world_view._actor.info())==weapon_parts and click("进入斗法"),"restored actual equipped weapon and original bag plus world appearance"):done();return
	stage=ui.stage;actor=stage.actors.hero1
	if not ck(ui.sim.units.hero1.atk==observed and ui.sim.units.hero2.atk==companion and actual_parts(actor.info())==weapon_parts and stage.loaded.hero1,"same native right-hand mesh and real ATK in combat only for wearer"):done();return
	var shot=actor.info();ck(actor.set_action("attack") and actor.info().frames>=2 and actual_parts(actor.info())==weapon_parts,"attack uses verified 420 motion/mesh")
	var amount=0;var done_actor=""
	for step in 28:
		if ui.sim.result!="":break
		if ui.sim.actor=="hero1":
			var targets=ui.sim.targets("attack");var res=ui.sim.act("attack",targets[0])
			for event in res.events:
				if event.get("kind")=="damage" and event.get("actor")=="hero1":amount=int(event.amount);done_actor=str(event.target)
			ui.handle_turn(res);break
		ui.handle_turn(ui.sim.auto_step())
	ck(amount>0,"normal attack actually damaged "+done_actor)
	if not ck(click("返回地图"),"return to source map"):done();return
	if alternate:
		var prior=FileAccess.get_file_as_bytes(SLOT);var f=FileAccess.open(Iron.LOCAL,FileAccess.WRITE);f.store_string('{"pct":99}');f.close()
		click("进入斗法");ck(ui.screen=="world" and ui.profile[Iron.KEY]==Iron.ID and FileAccess.get_file_as_bytes(SLOT)==prior,"illegal request cannot override raw attack, silently strip weapon, or enter ordinary fight")
		f=FileAccess.open(Iron.LOCAL,FileAccess.WRITE);f.store_string('{"rounding":"ceil","apply_order":"flat_then_percent"}');f.close()
	if not ck(click("幻兽与装备") and click("装备与战利品"),"can go back to paper doll"):done();return
	pg=bag_view();ctl=counter();ctl.change.pressed.emit()
	ck(actual_parts(pg.model_evidence).is_empty() and int(pg.stat_values[2].text)==base and disk().profile[Iron.KEY]=="" and disk().profile.inventory.get(Iron.ID)==1 and ui.profile.gold==41,"remove leaves real item but reverts model and attack")
	ck(click("返回探索") and ui.world_view._actor!=null and actual_parts(ui.world_view._actor.info()).is_empty(),"unequip also removes mesh from actual world")
	ck(click("进入斗法") and ui.sim.units.hero1.atk==base and actual_parts(ui.stage.actors.hero1.info()).is_empty(),"ordinary battle reflects unequip")
	stations.append({"loaded_parts":weapon_parts,"idle_clip":shot.path,"base_atk":base,"equipped_atk":observed,"gold":ui.profile.gold,"ordinary_hit":amount,"turns_first_win":n});done()
