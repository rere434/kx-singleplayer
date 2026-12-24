extends "res://tests/adventure_first_pet.gd"
const Orders=preload("res://game/auto_orders.gd")
const Sim2=preload("res://game/battle_sim.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("AUTO_ORDERS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func find_dialog():
	return ui.stage.get_node_or_null("AutoOrdersDialog") if is_instance_valid(ui.stage) else null
func wait_actor(wanted:String)->bool:
	var n=0;var until=Time.get_ticks_msec()+120000
	while ui.sim.result=="" and n<100 and Time.get_ticks_msec()<until:
		ui.auto_t.stop()
		if ui.battle_presentation_blocked():await process_frame;continue
		if ui.sim.actor==wanted:return true
		var r=ui.sim.auto_step()
		if not r.ok:return false
		ui.handle_turn(r);n+=1
		await process_frame
	return ui.sim.actor==wanted and ui.sim.result==""
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-auto-orders-host-") and not FileAccess.file_exists(SLOT),"isolated new formal profile"):finish();return
	var f=FileAccess.open(Orders.OVER,FileAccess.WRITE);f.store_string('{"round_limit":1}');f.close()
	if not ck(await new_adventure() and click("进入斗法") and await auto_win() and click("返回地图"),"actual first natural win before learning"):finish();return
	if not ck(click("幻兽与装备") and click("装备与战利品"),"actual equipment and school entry"):finish();return
	ui.school_page();await process_frame
	var lesson=null
	for o in ui.body.find_children("*","VBoxContainer",true,false):
		if o.has_method("build_learning_action") and o.has_method("commit") and o.get("model")!=null:lesson=o;break
	if not ck(lesson!=null and lesson.model.check(ui.profile,"600008").ok,"actual earned silver, original paying lesson"):finish();return
	lesson.lesson("600008");preload("res://tests/school_ui_actions.gd").pay(ui);await process_frame;await process_frame
	ui.enter_world(true);await process_frame
	if not ck(click("进入斗法") and await wait_actor("hero1") and ui.sim.units.hero1.skills.has("600008"),"real learned skill and current actor in actual arena"):finish();return
	var hud=ui.stage.get_node("BattleHUD")
	if not ck(not ui.battle_presentation_blocked(),"real presentation gate has opened before configuring orders"):finish();return
	var stable=FileAccess.get_file_as_bytes(SLOT)
	hud.auto_settings_btn.pressed.emit();await process_frame
	var d=find_dialog()
	if not ck(d!=null and d.visible and d.original_skin and d.background.texture.get_size()==Vector2(193,458),"actual original automatic setup texture on the live UI"):finish();return
	var hero=d.actor_pickers.hero
	for i in hero.item_count:
		if hero.get_item_metadata(i)=="hero1":hero.select(i);hero.item_selected.emit(i);break
	var sp=d.skill_pickers.hero;var found=false
	for i in sp.item_count:
		if sp.get_item_metadata(i)=="600008":sp.select(i);sp.item_selected.emit(i);found=true;break
	if not ck(found and d.draft[Orders.actor_key(ui.sim.units.hero1)].skill=="600008","actual learned skill chosen using real selector"):finish();return
	d.confirmed.emit();await process_frame;await process_frame
	var k=Orders.actor_key(ui.sim.units.hero1)
	if not ck(ui.sim.auto_orders[k]=={"mode":"skill","skill":"600008"} and FileAccess.get_file_as_bytes(SLOT)==stable,"configuration changes runtime only; formal file byte-identical"):finish();return
	hud.auto_settings_btn.pressed.emit();await process_frame;d=find_dialog()
	d._choose_mode("hero","defend");d.canceled.emit();await process_frame;await process_frame
	if not ck(ui.sim.auto_orders[k].skill=="600008" and FileAccess.get_file_as_bytes(SLOT)==stable,"cancel preserves real prior commands and formal file"):finish();return
	var controlled=Sim2.new().setup(ui.book);controlled.start(ui.profile,9);controlled.actor="hero1";controlled.pos=controlled.order.find("hero1");controlled.auto_orders=ui.sim.auto_orders.duplicate(true);controlled.units.hero1.mp=0
	var fallback=Orders.selected(controlled)
	if not ck(fallback.skill=="attack" and fallback.fallback,"controlled insufficient MP falls back to the same real legal attack"):finish();return
	var old_actor=ui.sim.units.hero1;var old_mp=int(old_actor.mp);var round_start=int(ui.sim.round_no)
	ui.toggle_auto()
	var actual=ui.sim.auto_step()
	if not ck(actual.ok and actual.events.any(func(e):return e.kind=="cast" and e.actor=="hero1" and e.skill=="600008") and old_actor.mp<old_mp,"actual auto command uses chosen earned original skill"):finish();return
	ui.handle_turn(actual)
	var steps=0;var until=Time.get_ticks_msec()+120000
	while ui.automated and ui.sim.result=="" and steps<60 and Time.get_ticks_msec()<until:
		if ui.battle_presentation_blocked():await process_frame;continue
		ui.advance_auto();steps+=1;await process_frame
	if not ck(not ui.automated and ui.sim.round_no>=round_start+1 and ui.sim.result=="","real configured 1-round test cap hands control back, existing smart mode unaffected"):finish();return
	if not ck(click("返回地图") and FileAccess.get_file_as_bytes(SLOT)==stable and click("进入斗法") and ui.sim.auto_orders[k].skill=="600008","abandon does not issue rewards, same current session remembers exact body command"):finish();return
	measures={"actual_skill":"600008","actual_first_win":1,"setup_native":true,"round_limit_fixture":1,"profile_unchanged":true};finish()
