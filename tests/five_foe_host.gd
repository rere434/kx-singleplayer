extends "res://tests/native_discovery_host.gd"
const Formation=preload("res://game/local_battle_formation.gd")
var proof={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("FIVE_FOE_HOST ",JSON.stringify({"passed":passed,"failures":failures,"observed":proof,"scope":"actual local resource hall, original bodies and real stage, no reward; isolated main slot"}));quit(0 if failures.is_empty() else 1)
func selection(n:int,defined:Array=[])->bool:
	if not click("自选演武 · 无奖励"):return false
	var f=find_form(ui.body)
	if f==null:return false
	var index=f.count_choice.get_item_index(n)
	if index<0 or f.count_choice.is_item_disabled(index):return false
	if f.count_selected!=n:f.count_choice.select(index);f.count_choice.item_selected.emit(index)
	if not defined.is_empty():
		for i in defined.size():
			var b=f.cards[i].select
			for j in b.item_count:
				if b.get_item_metadata(j)==defined[i]:b.select(j);b.item_selected.emit(j);break
	return f.cards.size()==n and f._ids().size()==n and not f.launch.disabled
func owner():
	var until=Time.get_ticks_msec()+45000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		await process_frame;ui.auto_t.stop()
		var hud=ui.stage.get_node("BattleHUD")
		if hud.cast_lock:continue
		if ui.sim.actor=="hero1":return true
		if ui.sim.actor.begins_with("enemy"):ui.handle_turn(ui.sim.auto_step())
		else:ui.pick_battle_command("defend")
	return false
func hp(n:int)->Dictionary:
	var d={}
	for id in Formation.ids(n):d[id]=ui.sim.units[id].hp
	return d
func pick(id:String)->void:
	var input=InputEventMouseButton.new();input.button_index=MOUSE_BUTTON_LEFT;input.pressed=true;input.position=ui.stage._chest(id)
	ui.stage._gui_input(input);ui.auto_t.stop()
func check_seats(n:int)->bool:
	await process_frame;await process_frame
	var ids=Formation.ids(n)
	if not ck(ui.sim.units.values().filter(func(u):return u.side=="enemy").size()==n and ui.sim.order.size()==n+4 and ui.stage.diagnostics().original_stage and ui.sim.battle_id=="","all actual units, no reward ticket"):return false
	var seen={};var arena=ui.stage
	for id in ids:
		var unit=ui.sim.units[id];var actor=arena.actors[id];seen[actor.unit_id]=true
		if not ck(arena.loaded[id] and actor.unit_id==unit.source_appearance and actor.info().frames>1 and arena._foot(id).x<arena._foot("pet1").x,"actual original body, independent position "+id):return false
	if not ck(seen.size()==n,"all enemy model directories distinct"):return false
	return true
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-five-foe-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new slot"):finish();return
	if not ck(await start_host(),"actual original resource root and ordinary legacy profile"):finish();return
	ui.save();var bytes=FileAccess.get_file_as_bytes(SLOT);ui.home()
	var normal=ui.sim;var profile0=ui.profile.duplicate(true)
	# Original 2 still opens by default; switch to 4 and validate no duplicated appearance selection.
	if not ck(selection(4) and find_form(ui.body).cards.size()==4,"actual four-seat selector"):finish();return
	var f=find_form(ui.body);var b=f.cards[3].select;b.select(0);b.item_selected.emit(0)
	if not ck(f.launch.disabled and ui.screen=="sparring","duplicate original body cannot launch"):finish();return
	b.select(3);b.item_selected.emit(3)
	if not ck(not f.launch.disabled and click("开始演武") and ui.screen=="battle" and await check_seats(4),"true four foes enter production arena"):finish();return
	if not ck(await owner() and click("普攻") and ui.stage.legal==Formation.ids(4),"four living real legal targets"):finish();return
	for id in Formation.ids(4):
		ck(ui.stage._target_at(ui.stage._chest(id))==id,"chest picks exact fourth-formation seat "+id)
	var before=hp(4);pick("enemy4");var after=hp(4)
	if not ck(after.enemy4<before.enemy4 and after.enemy1==before.enemy1 and after.enemy2==before.enemy2 and after.enemy3==before.enemy3,"legal manual click damages only fourth foe"):finish();return
	if not ck(click("返回资源台") and ui.sim==normal and FileAccess.get_file_as_bytes(SLOT)==bytes and ui.profile==profile0,"escape no write or progress"):finish();return
	var choices=["300800","412600","211300","401800","422900"]
	if not ck(selection(5,choices) and find_form(ui.body).art_trial.disabled and click("开始演武") and await check_seats(5),"five separately chosen real bodies; borrowed-school two-only route remains unchanged"):finish();return
	if not ck(await owner() and click("法术") and click("剑气千秋　·　18 法力") and ui.stage.legal==Formation.ids(5),"source all-target skill accepts five living targets"):finish();return
	var arena=ui.stage
	for id in Formation.ids(5):
		ck(arena._target_at(arena._chest(id))==id,"chest picks exact fifth-formation seat "+id)
		ck(arena._target_at(arena._foot(id)+Vector2(arena._height(id)*.27,0.))==id,"legal ring picks exact seat "+id)
	var before_mp=int(ui.sim.units.hero1.mp);before=hp(5);var fx=arena.sk_fx
	var ready=fx.describe("100008",1)
	if not ck(not ready.is_empty() and fx.groups.has("shhill_si"),"real own-source skill cache available"):finish();return
	var old_fx=int(fx.issued_fx);pick("enemy5");after=hp(5)
	var damage={};for id in after:damage[id]=before[id]-after[id]
	var wanted={}
	for id in Formation.ids(5):
		var u=ui.sim.units[id];wanted[id]=mini(before[id],clampi(roundi(u.max_hp*ui.sim.book.values.hp_wave_ratio),ui.sim.book.values.hp_wave_min,ui.sim.book.values.hp_wave_max))
	if not ck(before_mp-int(ui.sim.units.hero1.mp)==18 and damage==wanted,"all five actual HP changes by one skill cost"):finish();return
	var pulses=fx._queue.filter(func(e):return str(e.id)=="100008" and e.ph=="hit")
	if not ck(pulses.size()==2 and pulses[0].impact.contacts.size()==5 and pulses[1].impact.contacts.size()==5 and pulses[0].impact.contacts.map(func(x):return x.id)==Formation.ids(5) and pulses[1].impact.contacts.map(func(x):return x.id)==Formation.ids(5),"actual resolved two pulses each own five contacts"):finish();return
	fx._process(1.81);fx._process(.5)
	if not ck(int(fx.issued_fx)-old_fx==14,"one cast+one screen+two ground+ten resolved original hit anchors"):finish();return
	proof.five={"ids":choices,"damage":damage,"mp":18,"visual_anchors":14}
	if not ck(await auto_fight(),"actual five-enemy fight settles"):finish();return
	proof.five.result=ui.sim.result;ui.save();ui.refresh_battle()
	if not ck(ui.profile==profile0 and FileAccess.get_file_as_bytes(SLOT)==bytes and not ui.growth.claim_reward(ui.profile,ui.sim.snapshot()).ok and click("返回资源台") and ui.sim==normal,"cannot redeem no-reward result or change the existing save"):finish();return
	# Expanded discovery route: original model group scan then choose five actual variants.
	if not ck(click("自选演武 · 无奖励") and click("发现更多本机物种") and click("读取本机目录"),"live full-root discovery entry"):finish();return
	var d=_page(ui.body)
	if not ck(await _wait_idle(d.pool),"real index finished"):finish();return
	var cidx=d.count_choice.get_item_index(5);d.count_choice.select(cidx);d.count_choice.item_selected.emit(cidx)
	var rows=[["101","841100"],["400","420100"],["443","211300"],["480","401800"],["469","300800"]]
	for i in rows.size():
		var pair=rows[i];d._select(pair[0]);d.btn_check.pressed.emit()
		if not ck(await _wait_idle(d.pool),"actual discovered source model "+pair[0]):finish();return
		d._refresh(true);d._select(pair[0])
		for j in d.variants.item_count:
			if str(d.variants.get_item_metadata(j))==pair[1]:d.variants.select(j);d.variants.item_selected.emit(j);break
		d._assign(i)
	if not ck(not d.btn_duel.disabled and click("开始无奖演武") and await check_seats(5) and ui.sim.units.enemy1.source_type=="841100","five full-root originals can enter via actual variant page"):finish();return
	if not ck(click("返回资源台") and FileAccess.get_file_as_bytes(SLOT)==bytes,"variant quit leaves same slot"):finish();return
	var h=FileAccess.open(Formation.OVER,FileAccess.WRITE);h.store_string('{"max_enemies":3}');h.close()
	if not ck(selection(3) and find_form(ui.body).count_choice.get_item_index(4)<0 and not ui.sparring_catalog.make_battle(ui.book,ui.profile,choices).ok and click("开始演武") and await check_seats(3) and click("返回资源台"),"config restricts expansion, real established triple still plays"):finish();return
	if not ck(selection(2) and click("开始演武") and await check_seats(2) and click("返回资源台"),"existing 2-enemy practice still plays"):finish();return
	if not ck(FileAccess.get_file_as_bytes(SLOT)==bytes and ui.profile==profile0,"all practice modes leave exact profile untouched"):finish();return
	finish()
