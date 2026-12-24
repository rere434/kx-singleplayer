extends "res://tests/school_healing_ranks_host.gd"
const Lessons=preload("res://game/school_counter_passives.gd")
const Counter=preload("res://game/school_counter.gd")
const BP=preload("res://game/local_battle_power.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_COUNTER_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func actual_attack(id:String,high:bool)->bool:
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return false
	var s=ui.sim
	var u=s.units.hero1;var power=u.get(BP.KEY,{})
	if power.is_empty() or (int(power.total)>=Lessons.FACT[id].threshold)!=high or id in u.skills:return false
	if high:
		# At earned high levels an unguarded sample opponent can be
		# one-shot. Use a real legal guard turn by each body, not a HP/stat
		# or RNG alteration, so a living target can actually answer.
		var held=false
		for n in 24:
			if s.actor=="hero1" and s.units.values().any(func(z):return z.side=="enemy" and z.get(Counter.MELEE,false) and z.hp>0 and z.guard):held=true;break
			if not await wait_act():return false
			var dr=s.act("defend",s.actor)
			if not dr.ok:return false
			ui.handle_turn(dr)
		if not held or not await wait_act():return false
	var receipt={}
	# Use only legal normal commands. Select the living candidate with the
	# largest actual HP; on strikes that kill, do not fabricate a counter.
	for tries in 3:
		var legal=s.targets("attack")
		legal=legal.filter(func(x):return s.units[x].get(Counter.MELEE,false) and s.units[x].hp>0 and (not high or s.units[x].guard))
		legal.sort_custom(func(a,b):return s.units[a].hp>s.units[b].hp)
		if legal.is_empty():break
		var v=s.units[legal[0]];var hp0=u.hp;var v0=v.hp
		var hud=ui.stage.get_node("BattleHUD")
		if not click("普攻"):return false
		# A real legal command against the chosen source actor. Use the
		# exact host BattleSim result so its receipts are auditable.
		var ev=s.act("attack",v.id)
		if not ev.ok:return false
		var impacts=ev.events.filter(func(x):return x.kind=="damage" and x.skill==Counter.ID)
		var blocks=ev.events.filter(func(x):return x.kind=="counter_immune" and x.skill==id)
		var starts=ev.events.filter(func(x):return x.kind=="counter_attack" and x.skill==Counter.ID)
		ui.handle_turn(ev)
		if v0>v.hp and v.hp>0 and ((high and blocks.size()==1 and starts.is_empty() and impacts.is_empty() and u.hp==hp0) or (not high and starts.size()==1 and impacts.size()==1 and hp0-u.hp==impacts[0].amount)):
			receipt={"score":power,"before_hp":hp0,"after_hp":u.hp,"target_hp_before":v0,"target_hp_after":v.hp,"events":ev.events};break
		if s.result!="" or not await hero_turn():break
	if receipt.is_empty():return false
	evidence["high" if high else "low"]=receipt
	if s.result!="":return false
	return await return_noaward(before)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0;var resume=false;var high_only=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
		if a=="--resume-low":resume=true
		if a=="--verify-high":resume=true;high_only=true
	if not ck(sid in [4,6] and h.get_file().begins_with("kx-counter-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT)==resume,"isolated actual named save"):done();return
	if high_only:
		if not ck(await start_host() and int(ui.profile.created_role.school_id)==sid and int(ui.profile.level)>=(200 if sid==4 else 150),"actual saved high-level learned host"):done();return
		var id0=Lessons.IMMUNE_ZEN if sid==4 else Lessons.IMMUNE_RAKSHA
		if not ck(ui.profile.martial_lessons.known.has(id0) and (sid!=4 or int(ui.profile.martial_lessons.known[Lessons.GUARD])==12),"actual paid skill persisted"):done();return
		if not ck(await actual_attack(id0,true),"actual real guard prevents one-shot and high threshold cancels actual counter"):done();return
		evidence.level=disk().profile.level;evidence.wins=disk().profile.wins;evidence.gold=disk().profile.gold;evidence.learned=disk().profile.martial_lessons.known;done();return
	if resume:
		if not ck(await start_host() and ui.profile.level==103 and int(ui.profile.wins)==2 and int(ui.profile.created_role.school_id)==sid,"actual low learned cold save, no fixture edit"):done();return
		var id0=Lessons.IMMUNE_ZEN if sid==4 else Lessons.IMMUNE_RAKSHA
		if not ck(ui.profile.martial_lessons.known.has(id0),"actual persisted learned passive"):done();return
		await high_training(sid,id0);return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+150000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="护体真修";frm.name_input.text_changed.emit("护体真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual formal new character"):done();return
	for i in 2:
		if not ck(await earn(),"earned actual ordinary victory "+str(i+1)):done();return
	var id=Lessons.IMMUNE_ZEN if sid==4 else Lessons.IMMUNE_RAKSHA
	if not ck(ui.profile.level==103 and ui.profile.gold==4000 and click("本门修习"),"original passive actual legal level and silver"):done();return
	var pg=support_page()
	if not ck(pg!=null and pg.tabs.has(id) and pg.tabs[id].icon!=null,"true native skill icon for passive "+id):done();return
	if sid==4:
		if not ck(study_label(pg,"400028",str(pg.model.rows["400028"].name)) and pg.tabs.has(Lessons.GUARD) and pg.tabs[Lessons.GUARD].icon!=null and study_label(pg,Lessons.GUARD,str(pg.model.rows[Lessons.GUARD].name)),"actual source prerequisite and paid passive I"):done();return
	if not ck(study_label(pg,id,str(pg.model.rows[id].name)) and click("返回探索") and await reload_host(),"true paid passive and cold real save"):done();return
	if not ck(await actual_attack(id,false),"actual source arena positive ordinary hit emits one real counter BELOW threshold"):done();return
	if not ck(click("进入地图　→"),"return from no-award arena to actual exploration"):done();return
	await high_training(sid,id)
func high_training(sid:int,id:String):
	for i in (3 if sid==4 else 2):
		if not ck(await earn(),"more actual ordinary reward "+str(i+1)):done();return
	if sid==4:
		if not ck(click("本门修习"),"actual legal grade XII via ordinary wins"):done();return
		var pg=support_page();var nm=str(pg.model.rows[Lessons.GUARD].name)
		for tier in range(2,13):
			if not ck(click(nm) and pg.pick==Lessons.GUARD and preload("res://tests/school_ui_actions.gd").pay(ui) and int(disk().profile.martial_lessons.known[Lessons.GUARD])==tier,"actual paid grade "+str(tier)):done();return
		if not ck(click("返回探索"),"return to actual map"):done();return
	if not ck(await reload_host(),"real cold high level save"):done();return
	if not ck(await actual_attack(id,true),"actual source arena positive ordinary hit suppresses real counter ABOVE threshold"):done();return
	evidence.level=disk().profile.level;evidence.gold=disk().profile.gold;evidence.wins=disk().profile.wins;evidence.learned=disk().profile.martial_lessons.known;evidence.isolated={"level_xp":1,"reward_gold":2000}
	done()
