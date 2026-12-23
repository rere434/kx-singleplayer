extends "res://tests/iron_weapon_host.gd"
## Retired real earned save copy, source supplement deliberately adds synthetic item/look bridge only.
## Test driver uses actual host controls and normal game timers, never grants money, XP or proficiency.
const S="420010"
const Training=preload("res://game/sword_training.gd")
var trace={}
var initial_gold=0
var initial_wins=0
func press(b)->bool:
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():return false
	b.pressed.emit();return true
func wait_until(cb:Callable,ms:int=45000)->bool:
	var t=Time.get_ticks_msec()+ms
	while not cb.call() and Time.get_ticks_msec()<t:await process_frame
	return cb.call()
func cold()->bool:
	if is_instance_valid(ui):ui.free();await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	return await wait_until(func():return ui.scanning==null and ui.screen=="world")
func pick(ctl,id:String)->bool:
	for i in ctl.shelf.item_count:
		if ctl.shelf.get_item_metadata(i)==id:
			ctl.shelf.select(i);ctl.shelf.item_selected.emit(i);return ctl.data.item_id==id
	return false
func run():
	root.size=Vector2i(1280,760)
	var synthetic="--qa-synthetic-link" in OS.get_cmdline_user_args()
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-sword-catalog-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuinely earned old profile"):done();return
	var before=FileAccess.get_file_as_string(SLOT)
	if not ck(await cold() and ui.profile.gold>=124 and ui.profile.wins>=1 and ui.profile.level>=11 and not ui.profile.has(Training.KEY) and Iron.hand(ui.profile)==Iron.ID and FileAccess.get_file_as_string(SLOT)==before,"earned old save cold start without migration/write"):done();return
	initial_gold=int(ui.profile.gold);initial_wins=int(ui.profile.wins)
	if not ck(actual_parts(ui.world_view._actor.info())[0][0]=="c3/weapon/420000","old real iron world mesh unchanged"):done();return
	if not ck(click("幻兽与装备") and click("装备与战利品"),"ordinary equipment UI"):done();return
	var bag=bag_view();var ctl=counter()
	if not ck(ctl!=null and ctl.data.entries.size()==7 and ctl.shelf.item_count==7,"actual seven sword catalogue"):
		done();return
	trace["catalog"]=ctl.data.entries.duplicate(true)
	var armor_before=ui.profile.inventory.duplicate(true);var iron_atk=int(bag.stat_values[2].text)
	if not ck(pick(ctl,S) and ctl.data.record.is_empty()!=synthetic and ctl.order.disabled,"old rank1 cannot buy next sword"):done();return
	if not synthetic:
		ck(ctl.data.why.contains(S+".1") and ctl.train.disabled and ui.profile.gold==initial_gold and FileAccess.get_file_as_string(SLOT)==before,"original sample no explicit mapping, no charge or sale")
		ck(not ctl.data.quote(ui.profile,"train").ok and not ctl.data.quote(ui.profile,"buy").ok and FileAccess.get_file_as_string(SLOT)==before,"missing source also rejected by quote backend")
		done();return
	if not ck(ctl.data.entries[S].ready and ctl.data.record.visual_id==S and not ctl.train.disabled,"explicit synthetic bridge proves compatible mesh and all seven action tracks"):done();return
	var real_write=ctl.save_to
	ctl.train.pressed.emit();ctl.save_to=func(_next):return {"ok":false};ctl.confirm.pressed.emit()
	ck(ui.profile.gold==initial_gold and not ui.profile.has(Training.KEY) and FileAccess.get_file_as_string(SLOT)==before,"failed training save does not spend or increase rank")
	ctl.save_to=real_write
	if not ck(press(ctl.train) and press(ctl.confirm) and ui.profile.gold==initial_gold-20 and ui.profile[Training.KEY]=={"rank":2,"wins_used":1} and ui.profile.wins==initial_wins,"real player spent 20 earned silver and one victory receipt to reach rank2"):done();return
	ck(not ctl.data.commit(ui.profile,ctl.save_to).ok and ui.profile.gold==initial_gold-20,"one-time training quote")
	if not ck(pick(ctl,S) and press(ctl.order) and press(ctl.confirm) and ui.profile.gold==initial_gold-124 and ui.profile.inventory.get(S)==1 and Iron.hand(ui.profile)==Iron.ID and ui.profile.inventory.get(Iron.ID)==1,"buy104 from actual shelf; old hand retained"):done();return
	ck(ctl.order.disabled and not ctl.data.commit(ui.profile,ctl.save_to).ok and ui.profile.inventory[S]==1,"no repeated purchase")
	if not ck(press(ctl.change) and Iron.hand(ui.profile)==S and actual_parts(bag.model_evidence)[0][0]=="c3/weapon/420010" and ui.profile.inventory[Iron.ID]==1,"actual replacement in right hand, old sword in pack"):done();return
	var new_atk=int(bag.stat_values[2].text)
	if not ck(new_atk>iron_atk and press(ctl.change) and Iron.hand(ui.profile)=="" and actual_parts(bag.model_evidence).is_empty(),"reversible remove"):done();return
	var naked=int(bag.stat_values[2].text)
	ck(iron_atk==naked+roundi(naked*.02)+6 and new_atk==naked+roundi(naked*.04)+8,"old and new source combat attack formula exact")
	if not ck(press(ctl.change) and Iron.hand(ui.profile)==S and click("返回探索") and actual_parts(ui.world_view._actor.info())[0][0]=="c3/weapon/420010","map actual newly worn original geometry"):done();return
	var after=FileAccess.get_file_as_string(SLOT)
	if not ck(await cold() and ui.profile.gold==initial_gold-124 and Iron.hand(ui.profile)==S and ui.profile[Training.KEY].rank==2 and FileAccess.get_file_as_string(SLOT)==after,"cold restart preserves exact hand, rank, gold and bytes"):done();return
	if not ck(actual_parts(ui.world_view._actor.info())[0][0]=="c3/weapon/420010" and ui.world_view._actor.set_action("walk"),"original map walking with new sword"):done();return
	if not ck(click("进入斗法") and ui.sim.units.hero1.atk==new_atk and actual_parts(ui.stage.actors.hero1.info())[0][0]=="c3/weapon/420010" and actual_parts(ui.stage.actors.hero2.info()).is_empty(),"real ordinary stage uses owner weapon model and exact attack only"):done();return
	var damage=0;var battle_start_hp=ui.sim.units.enemy1.hp
	for i in 20:
		var hud=ui.stage.get_node("BattleHUD")
		if not await wait_until(func():return ui.sim.result!="" or (not hud.cast_lock and not ui.sim.actor.begins_with("enemy")),20000):break
		if ui.sim.result!="":break
		if ui.sim.actor=="hero1":
			if not click("普攻"):break
			var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;ev.position=ui.stage._chest("enemy1");ui.stage._gui_input(ev)
			damage=battle_start_hp-int(ui.sim.units.enemy1.hp);break
		if not click("防御"):break
		await process_frame
	ck(damage>0,"actual timely selected normal attack damages enemy")
	trace["stat"]={"iron":iron_atk,"naked":naked,"new":new_atk,"hit":damage,"silver":ui.profile.gold}
	print("SWORD_HOST_TRACE ",JSON.stringify(trace))
	# On loss of source the right-hand record must remain, and normal battle must
	# not silently drop its stats. Only an explicit repair clears the hand.
	if not ck(click("返回地图"),"ordinary retreat before simulated source loss"):done();return
	if not ck(ui.source.begins_with(h+"/synthetic-source"),"guard changes only the private synthetic mapping"):done();return
	var path=ui.source.path_join("ini/weaponadjustbylook.ini")
	var mtxt=FileAccess.get_file_as_string(path);var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(mtxt.replace("420010.1=420010",""));f.close()
	var same=FileAccess.get_file_as_string(SLOT)
	if not ck(await cold() and Iron.hand(ui.profile)==S and ui.profile.inventory[S]==1 and FileAccess.get_file_as_string(SLOT)==same,"source loss cold reload retains equipped record and both items"):done();return
	click("进入斗法")
	ck(ui.screen=="world" and FileAccess.get_file_as_string(SLOT)==same,"invalid equipped source blocks battle, no unarmed silent fallback")
	if not ck(click("幻兽与装备") and click("装备与战利品"),"repair reached via ordinary bag"):done();return
	bag=bag_view();ctl=counter();var owned=ui.profile.inventory.duplicate(true);var balance=ui.profile.gold
	if not ck(ctl.repair.visible and press(ctl.repair) and press(ctl.confirm) and Iron.hand(ui.profile)=="" and ui.profile.inventory==owned and ui.profile.gold==balance,"explicit clear only, retains earned weapon, silver and other state"):done();return
	ck(click("返回探索") and click("进入斗法") and ui.sim.units.hero1.atk==naked and actual_parts(ui.stage.actors.hero1.info()).is_empty(),"clear returns to actual playable unarmed state")
	done()
