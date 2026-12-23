extends "res://tests/breeder_host.gd"
## Verified cave drill counts as normal field training, but never arbitrary authored
## encounters. Genuine fresh role/UI/map walking/auto timers; no reward/result/XP injection.
func choose_cave()->bool:
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not pick_map("5topure05-01"):return false
	if ui.world_view.get_node("ExplorationHUD").drawer.visible:click("×")
	return ui.world_view.state().map=="5topure05-01"
func opened_gate():
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not click("本图练功"):return null
	var g=ui.world_view.get_node_or_null("WildDrillGate")
	if not is_instance_valid(g):return null
	await wait_until(func():return not is_instance_valid(g) or g.plan.phase in ["ready","failed"],45000)
	await process_frame
	return g if is_instance_valid(g) else null
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("BREEDER_DRILL_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,760)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-breeder-drill-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated adventure slot"):done();return
	if not ck(await boot() and ui.screen=="creation","actual play reaches creation"):done();return
	var frm=form(ui.body)
	if not ck(frm!=null and frm.service.schools.has(4),"actual original Zen choice"):done();return
	if frm.chosen!=4:frm.school_buttons[4].pressed.emit()
	if frm.leader!=0:frm.body_buttons[0].pressed.emit()
	frm.name_input.text="洞窟育师";frm.name_input.text_changed.emit("洞窟育师")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and R.opening_mode(ui.profile)=="adventure" and ui.profile.pets.size()==1 and ui.profile.gold==0,"new one-pet adventure, no XP or currency fixtures"):done();return
	if not ck(equipment() and press(ui.body.find_child("BreederOpen",true,false)),"actual cultivation entry"):done();return
	var pg=breeder()
	if not ck(pg!=null and press(pg.request) and press(pg.approve) and B.active(ui.profile) and click("返回人物装备") and click("返回探索"),"intentional breeder activation"):done();return
	if not ck(choose_cave(),"ordinary map menu reaches true original cave"):done();return
	var g=await opened_gate()
	if not ck(g!=null and g.plan.phase=="ready" and g.plan.probe.decoded==103 and g.plan.looks.size()==2 and g.plan.looks[0]!=g.plan.looks[1] and g.fight.disabled and not ui.start_wild_drill(g.plan),"original complete cave plus verified two distinct native models; no remote start"):done();return
	var plan=g.plan;var ids=plan.ids.duplicate();var looks=plan.looks.duplicate();var dest=plan.site.cell;var cell=[dest.x,dest.y]
	for id in ids:
		if not ck(plan.pool.rows[id].actions.size()==7 and plan.verified_monsters[id].has(plan.pool.rows[id].name),"actual species+instance row, native seven actions: "+str(id)):done();return
	var before=ui.profile.duplicate(true);var old_bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("走到练功点") and await wait_until(func():return is_instance_valid(g) and g.can_start() and not g.fight.disabled,45000) and ui.world_view.state().cell==cell and FileAccess.get_file_as_bytes(SLOT)==old_bytes,"real time walk to verified point, no automatic reward or save"):done();return
	if not ck(click("开始本图斗法") and ui.screen=="battle" and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and ui.field_previous.custom and ui.field_previous.drill and ui.battle_map_id=="5topure05-01" and ui.sim.units.enemy1.source_type==ids[0] and ui.sim.units.enemy2.source_type==ids[1],"formal cave drill actual native actors, distinct from authored/custom only and story"):done();return
	var receipt=str(ui.sim.battle_id);var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(not receipt.is_empty() and not receipt in before.claimed and DirAccess.make_dir_absolute(lock)==OK,"fresh ordinary receipt, isolated save failure scheduled"):done();return
	var ok=click("自动 / 手动") and await wait_until(func():return ui.sim.result!="",120000)
	var result=str(ui.sim.result);var rounds=int(ui.sim.round_no)
	print("BREEDER_DRILL_BATTLE ",JSON.stringify({"result":result,"rounds":rounds,"hero_hp":ui.sim.units.hero1.hp,"ids":ids,"looks":looks,"cell":cell}))
	if not ck(ok and result=="win","actual timed cave fight won, no results injected"):DirAccess.remove_absolute(lock);done();return
	ck(Compare.same_data(ui.profile,before) and FileAccess.get_file_as_bytes(SLOT)==old_bytes and ui.stage.find_child("RetryOrdinaryReward",true,false)!=null,"failed settling same drill receipt leaves the profile bytes intact")
	DirAccess.remove_absolute(lock)
	if not ck(click("重试保存战利品"),"actual retry through ordinary settlement control"):done();return
	var award=disk().profile;var expected=int(ui.book.values.reward_xp);var s=B.state(award)
	if not ck(s.active and s.level==0 and s.xp==expected and award.xp==before.xp and award.level==before.level and award.gold==before.gold+ui.book.values.reward_gold and award.wins==before.wins+1 and award.claimed.count(receipt)==1 and award.claimed.size()==before.claimed.size()+1,"one real trusted drill win turns original player XP into breeder XP, preserves ordinary reward and receipt count"):done();return
	ck(int(award.pets.starter.xp)==int(before.pets.starter.xp)+int(ui.book.values.pet_xp),"original pet receives existing experience normally")
	var paid=FileAccess.get_file_as_bytes(SLOT);ui.refresh_battle()
	ck(Compare.same_data(disk().profile,award) and FileAccess.get_file_as_bytes(SLOT)==paid,"refresh cannot pay same drill receipt twice")
	if not ck(click("返回地图") and await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01" and ui.world_view.state().cell==cell and B.active(ui.profile) and Compare.same_data(disk().profile,award) and FileAccess.get_file_as_bytes(SLOT)==paid,"cold return to original cave and exact earned profile/receipt, no replay"):done();return
	stations.append({"map":"5topure05-01","cell":cell,"native_ids":ids,"native_looks":looks,"rounds":rounds,"hero_xp":award.xp,"breeder":s,"ordinary_wins":award.wins,"silver":award.gold,"receipt_once":award.claimed.count(receipt)})
	done()
