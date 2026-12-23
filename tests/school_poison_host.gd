extends "res://tests/school_injury_host.gd"
const Venom=preload("res://game/school_poison.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_POISON_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func finish_status(s,v,id:String,initial:int,prior_hp:int)->bool:
	var st=Support.state(v,id).duplicate(true)
	if st.is_empty():return false
	var got=3-int(st.turns);var limit=Time.get_ticks_msec()+180000;var total=got*int(st.power)
	if initial-prior_hp!=int(st.initial_damage)+total:return false
	while not Support.state(v,id).is_empty() and s.result=="" and Time.get_ticks_msec()<limit:
		if not await wait_act():return false
		var ev=s.act("defend",s.actor);if not ev.ok:return false
		for e in ev.events:
			if e.kind=="damage" and e.skill==id and e.get("phase","")=="tick":
				got+=1;total+=int(e.amount)
		ui.handle_turn(ev)
	evidence[id]={"initial_loss":st.initial_damage,"each_tick":st.power,"ticks":got,"tick_total":total,"actual_total":initial-v.hp,"actual_target":v.source_appearance,"source_body":st.source_body}
	return got==3 and Support.state(v,id).is_empty() and initial-v.hp==int(st.initial_damage)+total
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-poison-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated actual slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual startup"):done();return
	var frm=form(ui.body);frm.school_buttons[3].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="血毒真修";frm.name_input.text_changed.emit("血毒真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"new formal Adventure"):done();return
	for i in 2:
		if not ck(await earn(),"actual ordinary victory "+str(i+1)):done();return
	if not ck(ui.profile.level==103 and ui.profile.gold==144 and click("本门修习"),"actual earned source level and tuition"):done();return
	var pg=support_page()
	if not ck(pg!=null and Venom.POISON_IDS.all(func(id):return pg.tabs.has(id)) and click("群魔袭") and pg.btn.disabled and click("血毒术") and pg.btn.disabled,"original skill entries and actual prerequisites"):done();return
	evidence.owned_icons=Venom.POISON_IDS.map(func(x):return pg.tabs[x].icon!=null)
	for k in ["300526","300054",Venom.GROUP,Venom.BLOOD]:
		if not ck(study_label(pg,k,str(pg.model.rows[k].name)),"actual paid lesson "+k):done();return
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and await hero_turn(),"cold actual arena"):done();return
	var s=ui.sim;var u=s.units.hero1;var pet=s.units.pet1;var v=s.units.enemy2;var w=s.units.enemy1
	if not ck(v.get("original_monster_target",false) and w.get("original_monster_target",false) and ui.stage.loaded.get("enemy1",false) and ui.stage.loaded.get("enemy2",false) and pet.source_pet_id=="starter" and Venom.POISON_IDS.all(func(id):return id in u.skills),"actual original foes and owned skill/main individual"):done();return
	var hp=v.hp;var other=w.hp;var mp=u.mp;var pm=pet.mp
	if not ck(action("群魔袭　·　16 法力",Venom.GROUP,"enemy2") and u.mp==mp-16 and pet.mp==pm and w.hp==other and v.hp<hp,"real selected group cost and main 0star one target"):done();return
	if not ck(await finish_status(s,v,Venom.GROUP,hp,v.hp),"actual three distinct recipient turns and stored group injury"):done();return
	if not ck(await drive_to("hero1"),"next actual owner opportunity"):done();return
	hp=w.hp;other=v.hp;mp=u.mp
	if not ck(action("血毒术　·　32 法力",Venom.BLOOD,"enemy1") and u.mp==mp-32 and v.hp==other and w.hp<hp and Support.state(w,Venom.BLOOD).power==mini(7000,roundi(w.max_hp*.1)),"true blood-poison initial max HP and unchanged other foe"):done();return
	if not ck(await finish_status(s,w,Venom.BLOOD,hp,w.hp),"actual three independent later poison ticks"):done();return
	await create_timer(2.5).timeout
	ck(click("返回地图") and await reload_host() and disk().profile==save,"unsettled encounter no saved reward or mutation")
	evidence.level=save.level;evidence.wins=save.wins;evidence.silver=save.gold;evidence.isolated_level_xp=1
	done()
