extends "res://tests/ordinary_capture_host.gd"
const Trial=preload("res://quests/bamboo_trial/trial.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Armor=preload("res://game/local_armor.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("BAMBOO_TRIAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"example":measures}));quit(0 if failures.is_empty() else 1)
func create_role()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or not click("创建人物 · 选择原生幻兽"):return false
	var form=view(ui.body,"created")
	if form==null or not form.school_buttons.has(6):return false
	# This regression verifies the original M22 party with its earned gear and the pet1 slot.
	if not form.mode_buttons.has("experience"):return false
	form.mode_buttons.experience.pressed.emit()
	form.school_buttons[6].pressed.emit();form.body_buttons[1].pressed.emit()
	form.name_input.text="竹影";form.name_input.text_changed.emit("竹影")
	return click("核对创建信息") and click("确认新建并保存")
func open_board():
	var w=ui.world_view;var j=w.find_child("QuestJournalHost",true,false);var b=w.get_node_or_null("BambooTrialJournal")
	if b==null or j==null:return null
	j.open_journal()
	if not j.page.visible:return null
	b.launch.pressed.emit();await process_frame
	return b if b.window.visible else null
func walk_stage(b)->bool:
	if b==null or b.approach.disabled:return false
	b.approach.pressed.emit();var w=ui.world_view
	for i in 1000:
		if w.state().steps_left==0:break
		w._process(.05)
		await process_frame
	return not b.window.visible and w.state().steps_left==0
func learn()->bool:
	if not click("本门修习"):return false
	for art in ["绝命之刃","幻雷之刃"]:
		if not click(art) or not preload("res://tests/school_ui_actions.gd").pay(ui):return false
	return click("返回探索")
func buy_and_wear(store:String,id:String)->bool:
	if not click("幻兽与装备") or not click("装备与战利品") or not click(store):return false
	var shop=null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in n:shop=n;break
	if shop==null:return false
	var i=shop.system.ids.find(id)
	if i<0:return false
	shop.shelf_buttons[i].pressed.emit()
	if shop.buy.disabled:return false
	shop.buy.pressed.emit();shop.confirm.pressed.emit()
	if shop.last_bought!=id:return false
	shop.back.pressed.emit()
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if node.has_method("_set_model"):
			if node.selected!=id or node.wear.disabled:return false
			node.wear.pressed.emit();return click("返回探索")
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-bamboo-trial-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated fresh named character"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await create_role() and int(disk().profile.created_role.school_id)==6,"real male Luocha created at bamboo"):finish();return
	var b=await open_board()
	if not ck(b!=null and b.window.get_meta("original_skin",false) and b.plan.pool!=null and b.fight.disabled and b.approach.disabled and not ui.profile.has(Trial.KEY),"actual original mission window and 3-win gate before play"):finish();return
	b.window.hide()
	for i in 3:
		if not ck(click("进入斗法") and await auto_win() and click("返回地图"),"genuine ordinary victory "+str(i+1)):finish();return
	if not ck(int(disk().profile.wins)==3 and int(disk().profile.gold)==216,"3 ordinary wins earn actual gold without grant"):finish();return
	if not ck(learn() and disk().profile.martial_lessons.known.has("600005"),"purchase two permitted school spells with earned silver"):finish();return
	if not ck(buy_and_wear("饰品铺 · 单机试营业","121000") and Gear.worn(ui.profile,"wrist")=="121000","buy and equip true wrist"):finish();return
	b=await open_board();var prior=ui.profile.duplicate(true)
	if not ck(b!=null and b.selected_status.stage==0 and not b.approach.disabled and b.fight.disabled and not ui.start_bamboo_trial(b),"no remote start"):finish();return
	if not ck(await walk_stage(b) and ui.world_view.state().cell==[19,24],"native reachable grass coordinate one via actual pathfinder"):finish();return
	b=await open_board()
	if not ck(b!=null and not b.fight.disabled,"ready onsite"):finish();return
	b.fight.pressed.emit();await process_frame
	if not ck(ui.screen=="battle" and ui.sim.battle_id.begins_with(Trial.PREFIX+"1/") and ui.sim.units.enemy1.source_type=="100110" and ui.sim.units.enemy2.source_type=="300800" and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and ui.stage.actors.enemy1.unit_id=="monster_400","native sea lion and bone general actual scene"):finish();return
	ck(ui.stage.get_node("BattleHUD").wild_capture==null and ui.sim.units.hero1.skills==["600008","600005"] and ui.sim.units.pet2.source_pet_id=="pet1","real learned skills and pet, capture disabled")
	ck(not ui.bamboo_trial_session.plan.settle(ui.profile,ui.sim,func(_p):return {"ok":true}).ok,"unfinished cannot settle")
	var init_atk=ui.sim.units.hero1.atk;var init_def=ui.sim.units.hero1.def
	if not ck(click("返回试炼点") and Trial.same_data(ui.profile,prior) and not disk().profile.has(Trial.KEY),"retreat before victory, no progress/coins/claims"):finish();return
	if not ck(await reload_host(),"cold reopen without progress"):finish();return
	b=await open_board()
	if b.fight.disabled:
		if not ck(await walk_stage(b),"first path still reachable"):finish();return
		b=await open_board()
	b.fight.pressed.emit()
	var before_loss=ui.profile.duplicate(true);var bytes_loss=FileAccess.get_file_as_bytes(SLOT)
	var turns=0
	# No HP edits. All friends defend; foes act normally until real loss.
	while ui.sim.result=="" and turns<490:
		var who=ui.sim.actor;var action=ui.sim.auto_step() if who.begins_with("enemy") else ui.sim.act("defend",who)
		if not action.ok:break
		turns+=1
	ui.refresh_battle()
	if not ck(ui.sim.result=="lose" and not ui.profile.has(Trial.KEY) and Trial.same_data(ui.profile,before_loss) and FileAccess.get_file_as_bytes(SLOT)==bytes_loss and ui.bamboo_trial_session.settlement.get("code")=="lose","true defensive loss after "+str(turns)+" valid commands: "+str(ui.sim.result)+" / "+str(ui.bamboo_trial_session.settlement)):finish();return
	if not ck(click("返回试炼点"),"return after failed challenge"):finish();return
	b=await open_board();b.fight.pressed.emit();ui.block_save=true
	if not ck(await auto_win(),"first stage genuine win under write failure"):finish();return
	ui.block_save=false
	if not ck(not ui.profile.has(Trial.KEY) and not disk().profile.has(Trial.KEY) and ui.stage.get_node("BattleHUD").ftr.has_node("RetryTrialReceipt"),"rejected write records no milestone"):finish();return
	var stage_receipt=ui.sim.battle_id
	if not ck(click("重试保存试炼成果") and Trial.ledger(disk().profile).get("stage",-1)==1 and int(disk().profile.gold)==int(prior.gold),"retry saves stage1 only: "+str(ui.bamboo_trial_session.settlement)):finish();return
	var p1=disk().profile;ui.refresh_battle()
	ck(Trial.same_data(disk().profile,p1) and int(p1.wins)==3 and p1.claimed==prior.claimed and stage_receipt in p1[Trial.KEY].receipts,"redraw no duplicate stage")
	if not ck(click("返回试炼点") and await reload_host(),"cold resume actual first stage clear"):finish();return
	if not ck(buy_and_wear("防具商 · 鞋与腰带","181000") and ui.profile[Armor.KEY].boots=="181000","equip real defensive boots between stages"):finish();return
	b=await open_board()
	if not ck(b!=null and b.selected_status.stage==1 and b.phases[0].text.begins_with("已通过") and b.fight.disabled and await walk_stage(b) and ui.world_view.state().cell==[23,25],"stage2 unlock and walk to second grass coordinate"):finish();return
	b=await open_board();var before=ui.profile.duplicate(true)
	if not ck(b!=null and not b.fight.disabled,"second gate onsite"):finish();return
	b.fight.pressed.emit();await process_frame
	if not ck(ui.screen=="battle" and ui.sim.units.enemy1.source_type=="311700" and ui.sim.units.enemy1.name=="BOSS树妖" and ui.stage.actors.enemy1.unit_id=="monster_146" and ui.stage.loaded.enemy1 and ui.stage.actors.enemy2.unit_id=="monster_480" and ui.stage.loaded.enemy2,"true Boss tree and chief meshes"):finish();return
	ck(ui.sim.units.enemy1.skills.is_empty() and ui.sim.units.enemy1.max_hp==2650 and ui.sim.wood_guard_active() and ui.stage.get_node("BattleHUD").summary.text.contains("木甲") and ui.sim.units.enemy2.skills==["6101360"] and ui.sim.units.hero1.def>init_def and ui.sim.units.hero1.atk==init_atk,"wood armor visible, chief true skill, boots genuinely increase defense")
	var chief_mp=int(ui.sim.units.enemy2.mp)
	if not ck(await wait_for_owner(),"manual owner turn"):finish();return
	ck(chief_mp==1200 and int(ui.sim.units.enemy2.mp)==300,"source 6101360 on actual chief consumes900 MP, template300×4=1200")
	var mana=ui.sim.units.hero1.mp;var enemy_hp=[ui.sim.units.enemy1.hp,ui.sim.units.enemy2.hp]
	if not ck(click("法术") and click("幻雷之刃　·　15 法力") and ui.stage.get_node("BattleHUD").chosen=="600005","learned actual school spell"):finish();return
	step_target("enemy1")
	var hp=[ui.sim.units.enemy1.hp,ui.sim.units.enemy2.hp]
	ck(ui.sim.units.hero1.mp==mana-15 and hp[0]<enemy_hp[0] and hp[1]<enemy_hp[1],"learned spell truly damages both enemies")
	# Capture immutable first-stage-earned profile for independent visual QA only when requested.
	if OS.get_environment("KX_TRIAL_VISUAL")=="1":
		print("VISUAL_READY ",ProjectSettings.globalize_path(SLOT));await create_timer(2).timeout
	# Real tactical rather than brute-force line: focus the guard, then finish the exposed boss.
	var turns_guard=0
	while ui.sim.result=="" and ui.sim.units.enemy2.hp>0 and turns_guard<150:
		var a=ui.sim.actor;var action=ui.sim.auto_step() if a.begins_with("enemy") else ui.sim.act("attack","enemy2")
		if not action.ok:break
		ui.handle_turn(action);turns_guard+=1;await process_frame
	ck(ui.sim.units.enemy2.hp==0 and not ui.sim.wood_guard_active() and (ui.sim.result!="" or ui.stage.get_node("BattleHUD").summary.text.contains("已解除")),"real focus-fire kills guard, visible armor removed")
	if ui.sim.result=="":
		if not ck(await auto_win(),"genuine boss victory "+str(ui.sim.result)):finish();return
	else:
		if not ck(ui.sim.result=="win","genuine boss victory"):finish();return
	var won=disk().profile;var rec=Trial.ledger(won);var reward=Trial.read_policy().values.rewards
	if not ck(rec.ok and rec.stage==2 and int(won.gold)==int(before.gold)+int(reward.first_silver) and int(won.level)*100+int(won.xp)==int(before.level)*100+int(before.xp)+int(reward.first_xp) and int(won.inventory.get(Trial.REWARD_ITEM,0))==int(before.inventory.get(Trial.REWARD_ITEM,0))+1,"single boss prize exactly configured gold/XP/wrist: "+str(ui.bamboo_trial_session.settlement)+" / "+str(ui.log_text)):finish();return
	ck(won.wins==before.wins and Trial.same_data(won.claimed,before.claimed) and Trial.same_data(won.pets,before.pets) and not ui.growth.claim_reward(won.duplicate(true),ui.sim.snapshot()).ok,"ordinary reward rejects trial ID; no pet XP or ordinary wins")
	ui.refresh_battle();ck(Trial.same_data(disk().profile,won),"repeat result no duplicate final rewards")
	if not ck(click("返回试炼点") and await reload_host(),"cold reload complete milestone"):finish();return
	b=await open_board();ck(b!=null and b.selected_status.complete and b.fight.disabled and b.approach.disabled and not ui.start_bamboo_trial(b) and Trial.same_data(disk().profile,won),"cold refusal of both cleared stages")
	b.window.hide()
	measures={"hp_before":enemy_hp,"hp_after":hp,"atk":init_atk,"def_before":init_def,"ordinary_wins":won.wins,"silver":won.gold,"level":won.level,"reward":won.inventory[Trial.REWARD_ITEM]}
	ck(click("进入斗法") and ui.sim.units.enemy1.source_type=="300800" and await auto_win() and int(disk().profile.wins)==4 and int(disk().profile.gold)==int(won.gold)+72,"normal postchapter fight still works")
	finish()
