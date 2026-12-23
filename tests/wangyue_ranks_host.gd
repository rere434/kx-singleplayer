extends "res://tests/trio_followup_host.gd"
const Up=preload("res://game/wangyue_ranks.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("WANGYUE_RANKS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func find_form(n):
	if n.has_signal("start_requested") and n.get("count_choice")!=null:return n
	for c in n.get_children():
		var f=find_form(c)
		if f!=null:return f
	return null
func three()->bool:
	if not click("自选演武 · 无奖励"):return false
	var f=find_form(ui.body)
	if f==null:return false
	var i=f.count_choice.get_item_index(3)
	if i<0:return false
	f.count_choice.select(i);f.count_choice.item_selected.emit(i)
	if f.cards.size()!=3:return false
	var chosen=["300800","412600","211300"]
	for k in 3:
		var sel=f.cards[k].select;var found=false
		for j in sel.item_count:
			if sel.get_item_metadata(j)==chosen[k]:sel.select(j);sel.item_selected.emit(j);found=true;break
		if not found:return false
	return not f.launch.disabled and click("开始演武") and ui.screen=="battle" and ui.sim.battle_id==""
func study(pg,id:String,tier:int)->bool:
	var name_=str(pg.model.rows[id].name)
	if not click(name_) or pg.pick!=id:return false
	var before=int(disk().profile.gold);var fee=pg.model.cfg.fees[id] if tier==1 else pg.model.rank_catalog.fee(id,tier)
	var preview="预览修习" if tier==1 else "预览升阶";var confirm="确认修习" if tier==1 else "确认升阶"
	if not click(preview) or not click(confirm):return false
	var p=disk().profile
	return int(p.martial_lessons.known.get(id,0))==tier and int(p.gold)==before-int(fee)
func observed(id:String,name_:String,mp:int,want:int)->Dictionary:
	if not await hero_turn():return {}
	var s=ui.sim;var before={};var mana=s.units.hero1.mp
	for uid in ["enemy1","enemy2","enemy3"]:
		before[uid]=s.units[uid].hp
	if not action(name_+"　·　"+str(mp)+" 法力",id,"enemy3"):return {}
	var got={}
	for uid in before:got[uid]=before[uid]-s.units[uid].hp
	if mana-s.units.hero1.mp!=mp or got.values().filter(func(x):return x>0).size()!=want or got.enemy3<=0:return {}
	return {"cost":mp,"hp_loss":got,"target_count":want,"no_ticket":s.battle_id==""}
func return_to_school()->bool:
	await create_timer(2.4).timeout
	if not click("返回资源台") or ui.screen!="home":return false
	return click("进入地图　→") and ui.screen=="world" and click("本门修习")
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-wangyue-ranks-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated fresh real profile"):done();return
	# Test-only accelerated progression/funding. Existing source grade
	# levels, all prerequisite chains and default tuition remain unchanged.
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[5].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="望月全阶";frm.name_input.text_changed.emit("望月全阶")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"normal actual starting level"):done();return
	for i in 3:
		if not ck(await earn(),"earned ordinary fight "+str(i+1)):done();return
	if not ck(ui.profile.level>=125 and ui.profile.gold==6000 and click("本门修习"),"earned level and gold under explicitly accelerated test policy"):done();return
	var pg=page()
	if not ck(pg!=null and pg.model.rank_catalog.limit.get("501001")==12 and pg.model.rank_catalog.limit.get("501003")==12 and pg.tabs["501001"].icon!=null and pg.tabs["501003"].icon!=null,"true source icons and both full curricula"):done();return
	if not ck(click("万箭穿心") and pg.btn.disabled and not click("预览修习"),"real prerequisite before even grade I"):done();return
	for n in range(1,5):
		if not ck(study(pg,"501001",n),"actual UI 六合箭"+str(n)):done();return
	if not ck(pg.title.text.contains("当前4阶") and pg.desc.text.contains("攻击3个敌人"),"real current grade IV description and three-target condition"):done();return
	if not ck(click("返回探索"),"real return for cold source profile"):done();return
	if not ck(await reload_host() and int(ui.profile.martial_lessons.known["501001"])==4,"cold reload current grade"):done();return
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(three() and ["enemy1","enemy2","enemy3"].all(func(id):return ui.stage.loaded.get(id,false)),"real three distinct native foes, no reward ticket"):done();return
	var mid=await observed("501001","六合箭",20,3)
	if not ck(not mid.is_empty(),"actual grade IV selected three-enemy HP in live arena"):done();return
	if not ck(await return_to_school() and FileAccess.get_file_as_bytes(SLOT)==before,"no-write actual demonstration returns to learning"):done();return
	pg=page()
	if pg==null:done();return
	for n in range(5,13):
		if not ck(study(pg,"501001",n),"actual UI 六合箭"+str(n)):done();return
	ck(pg.btn.disabled,"actual grade XII cannot be bought again")
	for n in range(1,13):
		if not ck(study(pg,"501003",n),"actual UI 万箭穿心"+str(n)):done();return
	ck(pg.btn.disabled and pg.title.text.contains("当前12阶"),"highest actual grade")
	var saved=disk().profile
	if not ck(click("返回探索") and await reload_host() and int(ui.profile.martial_lessons.known["501001"])==12 and int(ui.profile.martial_lessons.known["501003"])==12,"both exact high grades cold saved"):done();return
	ui.home();before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(three(),"second actual no-reward three-foe encounter"):done();return
	var high=await observed("501003","万箭穿心",110,1)
	if not ck(not high.is_empty(),"actual grade XII single real target at exact 110MP"):done();return
	await create_timer(2.4).timeout
	ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==before,"actual high-grade battle exit preserves all original receipts")
	evidence={"test_rules":{"level_xp":1,"reward_gold":2000},"actual_level":saved.level,"actual_wins":saved.wins,"gold_after_all_learning":saved.gold,"mid_four":mid,"max_single":high,"grade":saved.martial_lessons.known}
	done()
