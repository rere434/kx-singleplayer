extends "res://tests/wangyue_ranks_host.gd"
const Passive=preload("res://game/wangyue_opening.gd")
const Pr=preload("res://game/wangyue_passive_ranks.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("WANGYUE_PASSIVE_RANKS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func study(pg,id:String,tier:int)->bool:
	var name_=str(pg.model.rows[id].name)
	if not click(name_) or pg.pick!=id:return false
	var before=int(disk().profile.gold);var fee=pg.model.cfg.fees[id] if tier==1 else pg.model.rank_for(id).fee(id,tier)
	if not click("预览修习" if tier==1 else "预览升阶") or not click("确认修习" if tier==1 else "确认升阶"):return false
	var p=disk().profile
	return int(p.martial_lessons.known.get(id,0))==tier and int(p.gold)==before-int(fee)
func observe_opening(rank_:int)->Dictionary:
	var s=ui.sim;var q=s.opening_summary
	if q.get("rank",0)!=rank_ or q.get("targets",0)!=2 or s.units.hero1.mp!=s.units.hero1.max_mp or not s.take_opening_events().is_empty():return {}
	var hits=[]
	for x in q.hits:
		var u=s.units[x.id];var n=u.max_hp-u.hp
		if n!=x.hp_loss or n<=0 or n>Pr.CAPS[rank_-1]:return {}
		hits.append(n)
	if Passive.ID in s.units.hero1.skills or not s.targets(Passive.ID).is_empty():return {}
	var before=s.units.enemy1.hp;ui.refresh_battle()
	if s.units.enemy1.hp!=before:return {}
	return {"rank":rank_,"hp_loss":hits,"stars":q.stars,"result":s.result}
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-wangyue-passive-ranks-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated actual new character"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1,"reward_gold":2000}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"true source and startup"):done();return
	var frm=form(ui.body);frm.school_buttons[5].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="开场精修";frm.name_input.text_changed.emit("开场精修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual ordinary start"):done();return
	for i in 3:
		if not ck(await earn(),"real earned victory "+str(i+1)):done();return
	if not ck(ui.profile.level>=110 and ui.profile.gold==6000 and click("本门修习"),"source-gated level and silver earned under isolated accelerated progression"):done();return
	var pg=page();var id=Passive.ID
	if not ck(pg!=null and pg.model.rank_for(id).limit.get(id)==9 and pg.tabs[id].icon!=null and click("含沙射影") and pg.btn.disabled,"original skill image, source grade ceiling, predecessor not yet learned"):done();return
	if not ck(study(pg,"501001",1),"actual required first lesson"):done();return
	for n in range(1,5):
		if not ck(study(pg,id,n),"actual paid passive grade "+str(n)):done();return
	ck(pg.auxiliary_line.text.contains("210点") and pg.title.text.contains("当前4阶"),"real current actual rank/cap UI")
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"actual cold entry with fourth grade"):done();return
	var mid=observe_opening(4)
	if not ck(not mid.is_empty(),"actual before turn damage, no mana or duplicate at IV"):done();return
	await create_timer(2.5).timeout
	if not ck(click("返回地图") and click("本门修习"),"actual return to grade learning"):done();return
	pg=page()
	for n in range(5,10):
		if not ck(study(pg,id,n),"actual paid passive grade "+str(n)):done();return
	ck(pg.title.text.contains("当前9阶") and pg.auxiliary_line.text.contains("1200点") and pg.source_line.text.contains("官网X–XII") and pg.btn.disabled,"actual conflicting source grades locked and explained")
	var saved=disk().profile
	if not ck(click("返回探索") and await reload_host() and int(ui.profile.martial_lessons.known[id])==9 and click("进入斗法"),"actual cold highest supported grade"):done();return
	var high=observe_opening(9)
	if not ck(not high.is_empty(),"actual highest verified passive real damage"):done();return
	if ui.sim.result=="":
		if not ck(click("自动 / 手动"),"ordinary live auto after opening"):done();return
		t=Time.get_ticks_msec()+60000
		while ui.sim.result=="" and Time.get_ticks_msec()<t:
			ui.auto_t.timeout.emit();await process_frame
	await process_frame
	if not ck(ui.sim.result=="win" and int(disk().profile.wins)==int(saved.wins)+1 and int(disk().profile.gold)==int(saved.gold)+2000,"true ordinary settlement once, including opening kill if any"):done();return
	ui.refresh_battle();ck(int(disk().profile.gold)==int(saved.gold)+2000,"replay victory never duplicates money")
	evidence={"actual_profile_level":saved.level,"before_last_wins":saved.wins,"gold_after_learning":saved.gold,"mid":mid,"high":high,"test_rules":{"level_xp":1,"reward_gold":2000}}
	click("返回地图");done()
