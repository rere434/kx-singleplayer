extends "res://tests/five_foe_host.gd"
## Full real host from 6 to 10 original monsters; no fabricated directory/actor.
const CHOICES=["300800","412600","211300","401800","422900","100110","300110","200110","311700","300800"]
func exact_seats(n:int)->bool:
	await process_frame;await process_frame
	var arena=ui.stage;var ids=Formation.ids(n);var models={};var instances={}
	if not ck(ui.sim.battle_id=="" and ui.sim.units.size()==n+4 and ui.sim.order.size()==n+4 and arena.diagnostics().original_stage,"real stage and independent roster "+str(n)):return false
	for id in ids:
		var u=ui.sim.units[id];var av=arena.actors[id]
		models[av.unit_id]=true;instances[av.get_instance_id()]=true
		if not ck(arena.loaded[id] and av.unit_id==u.source_appearance and av.info().frames>1 and arena._foot(id).x<arena._foot("pet1").x,"original body in distinct arena instance "+id):return false
	if not ck(models.size()==mini(9,n) and instances.size()==n,"distinct source bodies / distinct entity count "+str(n)):return false
	if not ck(await owner() and click("普攻") and arena.legal==ids,"all live source enemies legal "+str(n)):return false
	for id in ids:
		if not ck(arena._target_at(arena._chest(id))==id and arena._target_at(arena._foot(id)+Vector2(arena._height(id)*.27,0.))==id,"center and ring unambiguous "+id):return false
	return true
func finish():
	if is_instance_valid(ui):ui.free()
	print("TEN_ENEMY_HOST ",JSON.stringify({"checks":passed,"failures":failures,"observed":proof,"scope":"real source files, actual 6–10 fighters; no quest/economy mutation"}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1120,665)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-ten-foe-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"disposable slot"):finish();return
	if not ck(await start_host(),"real starter profile and source"):finish();return
	ui.save();var before_slot=FileAccess.get_file_as_bytes(SLOT);var initial=ui.profile.duplicate(true);ui.home();var normal=ui.sim
	var cases={}
	for n in range(6,10):
		if not ck(selection(n,CHOICES.slice(0,n)) and click("开始演武") and await exact_seats(n),"actual playable formation "+str(n)):finish();return
		var b=hp(n);pick("enemy%d"%n);var a=hp(n)
		if not ck(a["enemy%d"%n]<b["enemy%d"%n] and b.keys().filter(func(id):return b[id]!=a[id])==["enemy%d"%n],"only final selected real opponent loses HP"):finish();return
		cases[str(n)]=ui.stage.diagnostics().avatar_sources
		if not ck(click("返回资源台") and ui.sim==normal and FileAccess.get_file_as_bytes(SLOT)==before_slot,"all counts leave identical save"):finish();return
	if not ck(selection(10,CHOICES),"ten selectable with ninth+one real duplicate"):finish();return
	var f=find_form(ui.body);var s=f.cards[8].select
	for i in s.item_count:
		if s.get_item_metadata(i)=="300800":s.select(i);s.item_selected.emit(i);break
	if not ck(f.launch.disabled,"three copies / <9 distinct appearances reject"):finish();return
	for i in s.item_count:
		if s.get_item_metadata(i)=="311700":s.select(i);s.item_selected.emit(i);break
	if not ck(not f.launch.disabled and click("开始演武") and await exact_seats(10),"ten live bodies with legitimate duplicate"):finish();return
	var e1=ui.sim.units.enemy1;var e10=ui.sim.units.enemy10
	if not ck(e1.source_type==e10.source_type and e1.source_appearance==e10.source_appearance and e1.name=="骨将军·1" and e10.name=="骨将军·10","same true identity, separate seat-labelled entities"):finish();return
	var b=hp(10);pick("enemy10");var a=hp(10)
	if not ck(a.enemy10<b.enemy10 and a.enemy1==b.enemy1 and b.keys().filter(func(id):return b[id]!=a[id])==["enemy10"],"same-model instance actual independent damage"):finish();return
	# Ten enemies can kill the first actor before a second turn. Use another unmodified no-reward battle for the next manual command.
	if not ck(click("返回资源台") and selection(10,CHOICES) and click("开始演武"),"fresh ten-enemy sparring for separate skill check"):finish();return
	if not ck(await owner(),"fresh ten enemy actual owner turn"):finish();return
	if not ck(click("法术") and click("剑气千秋　·　18 法力"),"real all-target skill button"):finish();return
	if not ck(ui.stage.legal.size()==10 and click("用列表选目标"),"actual 10-target all-enemy skill and keyboard fallback list"):finish();return
	var list=ui.target_list
	if not ck(list.item_count==10 and list.get_item_metadata(9)=="enemy10" and list.get_item_text(9)=="骨将军·10","unique actual tenth target dropdown metadata and display"):finish();return
	list.select(9);list.item_selected.emit(9)
	var mp=ui.sim.units.hero1.mp;var prior=hp(10);var fx=ui.stage.sk_fx;var issued=int(fx.issued_fx)
	if not ck(click("施放所选技能"),"real dropdown submit"):finish();return
	ui.auto_t.stop();var after=hp(10);var damage={}
	for id in after:damage[id]=prior[id]-after[id]
	var want={}
	for id in prior:
		var u=ui.sim.units[id];want[id]=mini(prior[id],clampi(roundi(u.max_hp*ui.sim.book.values.hp_wave_ratio),ui.sim.book.values.hp_wave_min,ui.sim.book.values.hp_wave_max))
	if not ck(damage==want and mp-ui.sim.units.hero1.mp==18,"one actual skill cost and ten committed HP changes"):finish();return
	var pulses=fx._queue.filter(func(e):return str(e.id)=="100008" and e.ph=="hit")
	if not ck(pulses.size()==2 and pulses[0].impact.contacts.map(func(c):return c.id)==Formation.ids(10) and pulses[1].impact.contacts.map(func(c):return c.id)==Formation.ids(10),"two source visual beats own ten contacts each"):finish();return
	fx._process(1.81);fx._process(.5)
	if not ck(int(fx.issued_fx)-issued==24,"24 original phase instances, not 10 separate skill costs"):finish();return
	proof.ten={"damage":damage,"cost":18,"visual_anchors":24,"same_body":[e1.source_appearance,e10.source_appearance],"ordinary_roster_unchanged":true}
	if not ck(await auto_fight(),"complete real ten-enemy fight"):finish();return
	proof.ten.result=ui.sim.result;ui.save();ui.refresh_battle()
	if not ck(not ui.growth.claim_reward(ui.profile,ui.sim.snapshot()).ok and click("返回资源台") and ui.profile==initial and FileAccess.get_file_as_bytes(SLOT)==before_slot,"never grants victory reward or progress even after saving"):finish();return
	if not ck(click("自选演武 · 无奖励") and click("发现更多本机物种") and click("读取本机目录"),"full-root variant seat entry still works"):finish();return
	var d=_page(ui.body)
	if not ck(await _wait_idle(d.pool),"dynamic roster ready"):finish();return
	var i10=d.count_choice.get_item_index(10);d.count_choice.select(i10);d.count_choice.item_selected.emit(i10)
	if not ck(d.extra_buttons.size()==8 and d.extra_buttons[7].visible and d.slot_ids.size()==10,"dynamic tenth assignment button exists"):finish();return
	# Verify and assign a real last-seat model in that actual UI; no need to check nine repeated files again.
	d._select("469");d.btn_check.pressed.emit()
	if not ck(await _wait_idle(d.pool),"real bone general verified"):finish();return
	d._refresh(true);d._select("469")
	for i in d.variants.item_count:
		if str(d.variants.get_item_metadata(i))=="300800":d.variants.select(i);d.variants.item_selected.emit(i);break
	d._assign(9)
	if not ck(d.slot_ids[9]=="300800" and d.btn_duel.disabled,"actual variant page tenth assignment alone does not unblock fight"):finish();return
	for row in [["101","841100"],["146","311700"],["400","420100"],["404","300110"],["429","422900"],["443","211300"],["470","412600"],["480","401800"]]:
		d._select(row[0]);d.btn_check.pressed.emit()
		if not ck(await _wait_idle(d.pool),"original verified variant "+row[0]):finish();return
		d._refresh(true);d._select(row[0])
		for j in d.variants.item_count:
			if str(d.variants.get_item_metadata(j))==row[1]:d.variants.select(j);d.variants.item_selected.emit(j);break
		d._assign(["101","146","400","404","429","443","470","480"].find(row[0]))
	d._select("469")
	for j in d.variants.item_count:
		if str(d.variants.get_item_metadata(j))=="300800":d.variants.select(j);d.variants.item_selected.emit(j);break
	d._assign(8)
	if not ck(not d.btn_duel.disabled and click("开始无奖演武") and await exact_seats(10) and click("返回资源台"),"ten full-root discovered source instances fight, including exact tenth repeat"):finish();return
	var fpol=FileAccess.open(Formation.OVER,FileAccess.WRITE);fpol.store_string('{"max_enemies":9}');fpol.close()
	if not ck(not ui.sparring_catalog.make_battle(ui.book,ui.profile,CHOICES).ok and selection(9,CHOICES.slice(0,9)) and find_form(ui.body).count_choice.get_item_index(10)<0,"local cap 9 blocks ten in logic and UI"):finish();return
	for bad in ['{"max_enemies":11}','{"max_enemies":5.5}','{"max_enemies":10,"unknown":true}']:
		fpol=FileAccess.open(Formation.OVER,FileAccess.WRITE);fpol.store_string(bad);fpol.close()
		ck(Formation.policy().is_empty() and not ui.sparring_catalog.make_battle(ui.book,ui.profile,CHOICES.slice(0,2)).ok,"invalid local config fails closed "+bad)
	ck(FileAccess.get_file_as_bytes(SLOT)==before_slot and ui.profile==initial,"unchanged local save after every large formation")
	proof.counts=cases;finish()
