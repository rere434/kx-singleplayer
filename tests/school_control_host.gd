extends "res://tests/school_recovery_host.gd"
const Seal=preload("res://game/school_control.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_CONTROL_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func both_seed()->int:
	var r=RandomNumberGenerator.new()
	for i in range(1,200):
		r.seed=i
		if r.randf()<.7 and r.randf()<.7:return i
	return 1
func left(s,id:String)->int:
	var n=0
	for k in ["enemy1","enemy2"]:n+=int(Seal.state(s.units[k],id).get("turns",0))
	return n
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-control-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated formal slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1}');f.close()
	f=FileAccess.open(Seal.LOCAL,FileAccess.WRITE);f.store_string('{"escape_pct":0,"confusion_scope":"own_side"}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source startup"):done();return
	var frm=form(ui.body);frm.school_buttons[3].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="封印真修";frm.name_input.text_changed.emit("封印真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and await earn(),"real adventure and one actual ordinary victory"):done();return
	if not ck(ui.profile.level==58 and ui.profile.gold==72 and click("本门修习"),"actual source study level and silver"):done();return
	var pg=support_page()
	if not ck(pg!=null and Seal.CONTROL_IDS.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null),"both original icons"):done();return
	if not ck(click("凶兽封灵") and pg.btn.disabled and pg.skill_node==null and pg.board_caption.text.contains("原槽未标定") and click("凶兽啸天") and pg.btn.disabled and pg.skill_node==null,"native slots unlocated and original prerequisites real"):done();return
	for id in ["300526",Seal.STONE,Seal.CONFUSE]:
		if not ck(study_label(pg,id,str(pg.model.rows[id].name)),"actual paid learned "+id):done();return
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and await hero_turn(),"cold genuine original ordinary arena"):done();return
	var s=ui.sim;var u=s.units.hero1;var a=s.units.enemy1;var v=s.units.enemy2;var native_hp=[a.hp,v.hp]
	if not ck(a.get("original_monster_target",false) and v.get("original_monster_target",false) and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and Seal.CONTROL_IDS.all(func(id):return id in u.skills and not id in s.units.hero2.skills),"genuine wild original enemy IDs, no borrowed pet/person status"):done();return
	var mana=u.mp;s.rng.seed=both_seed()
	if not ck(action("凶兽封灵　·　50 法力",Seal.STONE,"enemy2") and u.mp==mana-50 and [a.hp,v.hp]==native_hp and left(s,Seal.STONE)>0,"real selected source stone cost, two independently affected, no fabricated damage"):done();return
	var skips=4-left(s,Seal.STONE);var deadline=Time.get_ticks_msec()+100000
	while left(s,Seal.STONE)>0 and s.result=="" and Time.get_ticks_msec()<deadline:
		if not await wait_act():break
		var ev=s.act("defend",s.actor);if not ev.ok:break
		skips+=ev.events.filter(func(e):return e.kind=="skip" and e.skill==Seal.STONE).size();ui.handle_turn(ev)
	if not ck(skips==4 and left(s,Seal.STONE)==0 and [a.hp,v.hp]==native_hp,"four total actual skipped native turns without fake HP loss"):done();return
	if not ck(await drive_to("hero1"),"next actual owner action"):done();return
	var before_hp=a.hp+v.hp;var owner_hp=u.hp;mana=u.mp;s.rng.seed=both_seed()
	if not ck(action("凶兽啸天　·　150 法力",Seal.CONFUSE,"enemy2") and u.mp==mana-150,"actual selected source confusion spell"):done();return
	var mis=4-left(s,Seal.CONFUSE);var events=[];deadline=Time.get_ticks_msec()+100000
	while left(s,Seal.CONFUSE)>0 and s.result=="" and Time.get_ticks_msec()<deadline:
		if not await wait_act():break
		var ev=s.act("defend",s.actor);if not ev.ok:break
		mis+=ev.events.filter(func(e):return e.kind=="confusion_attack").size()
		for e in ev.events:
			if e.kind=="damage" and e.get("phase","")=="confusion":events.append(e.duplicate())
		ui.handle_turn(ev)
	if not ck(mis>=2 and left(s,Seal.CONFUSE)==0 and a.hp+v.hp<before_hp and u.hp==owner_hp and events.all(func(e):return e.actor in ["enemy1","enemy2"] and e.target in ["enemy1","enemy2"] and e.actor!=e.target),"actual wild enemies attack one another during controlled turns, no item or escape reinterpretation"):done();return
	evidence={"stone_skips":skips,"confused_turns":mis,"enemy_total_loss":before_hp-a.hp-v.hp,"forced_damage_receipts":events,"level":save.level,"wins":save.wins,"silver":save.gold,"isolated_rules":{"level_xp":1,"escape_pct":0,"confusion_scope":"own_side","seed":"two ordinary 70% successes"}}
	await create_timer(2.4).timeout
	ck(click("返回地图") and await reload_host() and disk().profile==save,"unsettled encounter returns, no real save mutation")
	done()
