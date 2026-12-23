extends "res://tests/journey_ui.gd"
## Fresh real slot. Do not call grant/seed/synthetic damage, or edit real unit stats.
var report={}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("ALCHEMY_HOST ",JSON.stringify({"passed":passed,"failed":failures,"real_game":report}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-alchem-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated universe"):done();return
	if not ck(await start_host(),"source loaded; home to world"):done();return
	if not ck(ui.profile.gold==0 and ui.profile.wins==0 and click("进入斗法") and click("自动 / 手动"),"new actual account, no gift, actual ordinary fight"):done();return
	var limit=Time.get_ticks_msec()+45000;var first_actions=0
	while ui.sim.result=="" and Time.get_ticks_msec()<limit:
		ui.auto_t.timeout.emit();first_actions+=1;await process_frame
	if not ck(ui.sim.result=="win" and ui.profile.wins==1 and ui.profile.claimed.size()==1 and ui.profile.gold==72 and click("返回地图"),"ordinary win/settlement/72 actual silver"):done();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("药鼎 · 炼丹") and ui.screen=="alchemy","live complete Dan-room path"):done();return
	if not ck(click("  太一小还丹") and click("委托采药") and click("取消") and disk().profile.gold==72 and not disk().profile.has("singleplayer_alchemy"),"preview/cancel changes no storage"):done();return
	if not ck(click("委托采药") and click("确认委托") and disk().profile.gold==64 and int(disk().profile.inventory.get("4130001",0))==1 and int(disk().profile.inventory.get("4138601",0))==1 and int(disk().profile.singleplayer_alchemy.commissions)==1,"spends exactly one earned entit./8 silver for real ordered herb pair"):done();return
	if not ck(click("开炉炼制") and click("确认炼制") and not click("确认炼制") and int(disk().profile.inventory.get("1100006",0))==1 and not disk().profile.inventory.has("4130001") and not disk().profile.inventory.has("4138601"),"single pill from gathered herbs, no duplication"):done();return
	if not ck(click("返回背包") and ui.screen=="equipment" and click("返回探索") and ui.screen=="world" and await reload_host(),"actual restart from saved crafted item"):done();return
	if not ck(ui.profile.inventory.get("1100006",0)==1 and ui.profile.gold==64 and not ui.profile.has("singleplayer_medicine") and click("进入斗法"),"backpack exact; never claimed first-win kit"):done();return
	var steps=0;var spender="";var consumer="";var mp0=0;var mp1=0
	while ui.sim.result=="" and steps<80:
		steps+=1;var who:String=str(ui.sim.actor);var u:Dictionary=ui.sim.units[who]
		if who in ["hero1","hero2"] and u.hp>0 and int(u.get("sleep",0))==0 and int(u.get("bind",0))==0:
			if u.mp<u.max_mp:consumer=who;mp0=int(u.mp);mp1=int(u.max_mp);break
			if spender=="":
				var consumed=false
				for action in ui.sim.actions():
					var targets=ui.sim.targets(action.id)
					if action.enabled and action.cost>0 and not targets.is_empty():
						var result=ui.sim.act(action.id,targets[0])
						if result.ok:
							ui.handle_turn(result);spender=who;consumed=true;break
				if consumed:continue
		ui.handle_turn(ui.sim.auto_step())
	if not ck(consumer!="" and spender!="" and mp0<mp1,"actual character spent mana in real second battle"):done();return
	var hud=ui.stage.get_node("BattleHUD");var bridge=hud.get_node("BattleMedicine");hud.execution_until=0;hud._process(.001)
	if not ck(click("辅助") and click("道具　·　随身药囊"),"open real assist / medicine HUD"):done();return
	var sel=-1
	for i in bridge.rows.item_count:
		if bridge.rows.get_item_metadata(i)=="1100006":sel=i;break
	if not ck(sel>=0 and bridge.window.visible,"select actual crafted mana medicine"):done();return
	bridge.rows.select(sel);bridge.rows.item_selected.emit(sel)
	if not ck(not bridge.use_btn.disabled,"eligible self-use on current turn"):done();return
	var token=bridge.key;bridge.use_btn.pressed.emit()
	if not ck(ui.sim.units[consumer].mp==mp1 and not ui.profile.inventory.has("1100006") and not disk().profile.inventory.has("1100006") and disk().profile.singleplayer_medicine.last_turn==token,"refills actual MP, consumes one saved crafted item and an action"):done();return
	report={"first_fight_timer_actions":first_actions,"wins":ui.profile.wins,"silver":ui.profile.gold,"MP":[mp0,mp1],"user":consumer,"cast_by":spender,"used_original_item":1100006,"steps_in_second_fight":steps,"first_win_kit_claimed":bool(disk().profile.singleplayer_medicine.kit)}
	done()
