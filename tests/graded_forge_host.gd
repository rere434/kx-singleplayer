extends "res://tests/quality_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("GRADED_FORGE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func merchant():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in n:return n
	return null
func select_bag(id:String)->bool:
	var pg=bag();if pg==null:return false
	var ix=pg.owned.find(id)
	if ix<0:return false
	pg.page=ix/40;pg.refresh()
	pg.cells[ix%40].pressed.emit();return pg.selected==id
func buy_grade(id:String,wear:bool)->bool:
	if not click("饰品铺 · 单机试营业"):return false
	var shop=merchant()
	if shop==null or not buy_id(shop,id):return false
	shop.back.pressed.emit()
	if wear:
		if not select_bag(id) or bag().wear.disabled:return false
		bag().wear.pressed.emit()
	var smith=open_smith()
	if smith==null or not choose(smith,id):return false
	smith.buy_btn.pressed.emit();smith.confirm.pressed.emit()
	if smith.mend_btn.disabled:return false
	smith.mend_btn.pressed.emit();smith.confirm.pressed.emit()
	var result=str(int(id)+1)
	return smith.chosen==result and disk().profile.inventory.has(result) and not disk().profile.inventory.has(id) and click("返回人物背包")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-graded-forge-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated formal adventure"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var first="121001";var next="121011";var hp_first="120001";var hp_next="120011"
	if not ck(await launch_new() and await duel() and open_bag() and buy_grade("121000",true) and Gear.worn(ui.profile,"wrist")==first and int(disk().profile.gold)==5,"real first victory, buy ordinary cuff/stone, genuine quality1 worn"):finish();return
	var forge=open_forge()
	if not ck(forge!=null and forge.system.routes.size()==23 and forge.system.graded_routes.size()==44 and select_id(forge,first) and forge.upgrade.disabled and forge.system.preview(ui.profile,first).code=="level" and forge.detail.text.contains("品质1"),"23 old and 44 same-grade routes; actual grade preview, Lv15 gate"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await duel() and open_bag() and buy_grade("120000",false) and Gear.worn(ui.profile,"wrist")==first,"second earned material, grade1 life cuff stays unworn"):finish();return
	if not ck(click("返回探索"),"return without editing save"):finish();return
	for i in 3:
		if not ck(await duel(),"normal victory to Lv15 "+str(i+3)):finish();return
	if not ck(int(ui.profile.level)==15 and int(ui.profile.wins)==5 and open_bag(),"natural level15 unlocks both target rows"):finish();return
	var before=Sim.new().setup(ui.book);before.start(ui.profile,91);var old_atk=before.units.hero1.atk;var old_hit=before._damage(before.units.hero1,before.units.enemy1,1.)
	forge=open_forge()
	if not ck(select_id(forge,first) and forge.system.target(first)==next and forge.system.fee(first)==48 and forge.detail.text.contains("攻击 +12% / +14") and not forge.upgrade.disabled,"source rank retained, actual target stats and local 48 fee"):finish();return
	var cash=int(ui.profile.gold);var old=FileAccess.get_file_as_bytes(SLOT)
	forge.upgrade.pressed.emit();ck(forge.confirm.visible and old==FileAccess.get_file_as_bytes(SLOT),"preview no payment")
	forge.cancel.pressed.emit();ck(old==FileAccess.get_file_as_bytes(SLOT),"cancelled grade upgrade no mutation")
	forge.upgrade.pressed.emit();var writer=forge.persist_profile
	forge.persist_profile=func(_p):return {"ok":false}
	forge.confirm.pressed.emit()
	forge.persist_profile=writer
	ck(old==FileAccess.get_file_as_bytes(SLOT) and ui.profile.inventory.has(first) and Gear.worn(ui.profile,"wrist")==first,"writer failure original grade retained")
	forge.upgrade.pressed.emit();var token=forge.token;forge.confirm.pressed.emit()
	if not ck(forge.latest==next and Gear.worn(disk().profile,"wrist")==next and not disk().profile.inventory.has(first) and not disk().profile.inventory.has("121010") and int(disk().profile.gold)==cash-48 and ui.profile.inventory.has(hp_first),"equipment stays same Grade1 and slot, no extra stone or cash"):finish();return
	old=FileAccess.get_file_as_bytes(SLOT);ck(not forge.system.commit(ui.profile,token,writer).ok and old==FileAccess.get_file_as_bytes(SLOT),"stale confirmation no double debit")
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and Gear.worn(ui.profile,"wrist")==next and click("进入斗法"),"real cold reload grade1 Lv15 and next ordinary battle"):finish();return
	var after=Sim.new().setup(ui.book);after.start(ui.profile,91);var new_atk=ui.sim.units.hero1.atk;var new_hit=after._damage(after.units.hero1,after.units.enemy1,1.)
	if not ck(new_atk>old_atk and new_hit>old_hit and ui.sim.units.hero2.atk==before.units.hero2.atk,"genuine attack improvements and matched seed, companion unaffected"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag() and select_bag(hp_first) and not bag().wear.disabled,"naturally earned next victory and legitimate owned life cuff"):finish();return
	bag().wear.pressed.emit()
	var pre_hp=Sim.new().setup(ui.book);pre_hp.start(ui.profile,91);var old_hp=pre_hp.units.hero1.max_hp
	forge=open_forge();cash=int(ui.profile.gold)
	if not ck(select_id(forge,hp_first) and forge.system.target(hp_first)==hp_next and forge.system.fee(hp_first)==48 and forge.detail.text.contains("生命 +14% / +70"),"exact second grade-preserving route and distinct HP stats"):finish();return
	forge.upgrade.pressed.emit();forge.confirm.pressed.emit()
	if not ck(forge.latest==hp_next and Gear.worn(disk().profile,"wrist")==hp_next and int(disk().profile.gold)==cash-48 and disk().profile.inventory.has(next) and not disk().profile.inventory.has(hp_first),"life rank1 upgraded, attack rank1 stored and retained"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"second grade cold reload actual battle"):finish();return
	var new_hp=ui.sim.units.hero1.max_hp
	if not ck(new_hp>old_hp and ui.sim.units.hero2.max_hp==pre_hp.units.hero2.max_hp,"actual life increase only on owner"):finish();return
	if not ck(await auto_win() and click("返回地图") and open_bag() and click("饰品铺 · 单机试营业"),"normal battle ends with life upgrade and genuine merchant"):finish();return
	var shop=merchant();ck(not shop.resale.preview(ui.profile,next,1).ok and not shop.resale.preview(ui.profile,hp_next,1).ok,"no ordinary merchant resale of either upgraded grade")
	measures={"white_paths":23,"graded_paths":44,"attack_before":old_atk,"attack_after":new_atk,"hit_before":old_hit,"hit_after":new_hit,"hp_before":old_hp,"hp_after":new_hp,"fee_each":48,"wins":ui.profile.wins}
	finish()
