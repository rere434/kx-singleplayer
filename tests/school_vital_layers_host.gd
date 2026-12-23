extends "res://tests/school_group_hot_host.gd"
const Limit=preload("res://game/school_vital_skills.gd")
const Layer=preload("res://game/school_vital_layers.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SCHOOL_VITAL_LAYERS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [2,3] and h.get_file().begins_with("kx-school-vital-layers-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated actual slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1}');f.close()
	if sid==3:
		f=FileAccess.open(Limit.LOCAL,FileAccess.WRITE);f.store_string('{"shura_curse_mode":"guide_ordinary"}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+120000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual loaded client source"):done();return
	var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="上限真修";frm.name_input.text_changed.emit("上限真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"new named formal adventure"):done();return
	for i in 2:
		if not ck(await earn(),"ordinary earned win "+str(i+1)):done();return
	if not ck(ui.profile.level==103 and ui.profile.gold==144 and click("本门修习"),"actual natural normal reward and level"):done();return
	var pg=support_page();var ids=Limit.COURSE_IDS[sid]
	if not ck(pg!=null and ids.all(func(id):return pg.tabs.has(id) and pg.tabs[id].icon!=null) and click(str(pg.model.rows[ids[0]].name)) and pg.btn.disabled,"actual original icons and initial locked predecessor"):done();return
	if sid==3:ck(pg.model.rows["300000"].local_gp==0 and pg.model.rows["300000"].source_gp==500 and pg.model.rows["300000"].cost==64,"explicit historical alternative, not default")
	var path=["200005","200007"] if sid==2 else ["300005","300067"]
	for k in path+ids:
		if not ck(study_label(pg,k,"辅助系" if k=="200005" else str(pg.model.rows[k].name)),"true paid original lesson "+k):done();return
	var save=disk().profile
	if not ck(click("返回探索") and await reload_host(),"true original earned cold profile"):done();return
	await verify_cap_battle(save,sid)
func verify_cap_battle(save:Dictionary,sid:int)->void:
	var ids=Limit.COURSE_IDS[sid]
	ui.home();var original=FileAccess.get_file_as_bytes(SLOT)
	if not ck(enter_three_native() and ["enemy1","enemy2","enemy3"].all(func(id):return ui.stage.loaded.get(id,false)) and await hero_turn(),"actual original three opponents, actual normal field"):done();return
	var s=ui.sim;var owner=s.units.hero1
	var picks=["pet1","hero2"] if sid==2 else ["enemy2","enemy1"]
	var original_hp={};var original_mp={}
	for k in picks:original_hp[k]=int(s.units[k].max_hp);original_mp[k]=int(s.units[k].max_mp)
	for id in ids:
		if not ck(await drive_to("hero1"),"actual legal hero action"):done();return
		var row=s._skill(id);var stat=Layer.STAT[id];var current=stat.trim_prefix("max_");var cost=int(row.cost);var mp=owner.mp;var before={}
		for k in picks:before[k]=[int(s.units[k][stat]),int(s.units[k][current])]
		if not ck(action(str(row.name)+"　·　"+str(cost)+" 法力",id,picks[0]) and owner.mp==mp-cost,"actual real menu cast and cost "+id):done();return
		var got={}
		for k in picks:
			var v=s.units[k];var cap=int(before[k][0])+roundi(float(before[k][0])*.06)*(1 if sid==2 else -1)
			got[k]=[before[k][0],v[stat],before[k][1],v[current]]
			ck(v[stat]==cap and int(v[current])==mini(int(before[k][1]),cap) and int(Support.state(v,id).turns)==2 and v.has(Layer.UNIT),"actual cap and no free resource/damage "+id+"/"+k)
		var unaffected="hero1" if sid==2 else "enemy3"
		ck(Support.state(s.units[unaffected],id).is_empty(),"outside target pair untouched")
		evidence[id]={"cost":cost,"changes":got}
	var deadline=Time.get_ticks_msec()+200000
	while s.result=="" and Time.get_ticks_msec()<deadline:
		var active=false
		for k in picks:
			for id in ids:
				if not Support.state(s.units[k],id).is_empty():active=true
		if not active:break
		if not await wait_act():break
		var ev=s.act("defend",s.actor);if not ev.ok:break
		ui.handle_turn(ev)
	for k in picks:
		var v=s.units[k]
		ck(v.max_hp==original_hp[k] and v.max_mp==original_mp[k] and not v.has(Layer.UNIT) and v.hp<=v.max_hp and v.mp<=v.max_mp,"actual recipient-turn expiration restores both permanent maxima "+k)
	await create_timer(2.4).timeout
	ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==original,"unawarded scenario no formal save mutation")
	evidence.level=save.level;evidence.wins=save.wins;evidence.silver=save.gold;evidence.test_mode="guide_ordinary explicit, versus strict default" if sid==3 else "default original Penglai";evidence.isolated_level_xp=1
	done()
