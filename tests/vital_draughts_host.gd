extends "res://tests/alchemy_extended_host.gd"
const Vitals=preload("res://game/vital_draughts.gd")
const Yuan=preload("res://game/yuan_ying.gd")
var observed={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("VITALS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"observed":observed,"crafts":crafts}));quit(0 if failures.is_empty() else 1)
func put(path:String,data:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(data));f.close()
func wait_until(pred:Callable,ms:int=90000)->bool:
	var limit=Time.get_ticks_msec()+ms
	while not pred.call() and Time.get_ticks_msec()<limit:await process_frame
	return pred.call()
func press(b)->bool:
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():return false
	b.pressed.emit();return true
func pick(opt,key:String)->bool:
	for i in opt.item_count:
		if opt.get_item_metadata(i)==key:opt.select(i);opt.item_selected.emit(i);return true
	return false
func equip_page_widget():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "vital_popup" in n:return n
	return null
func use(w,key:String,id:String,blocked:bool=false)->bool:
	if not ck(pick(w.target_picker,key) and pick(w.item_picker,id),"real actual target/item selection "+key+"/"+id):return false
	var before=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if blocked:return ck(w.request.disabled and not press(w.request) and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"stronger active effect rejects weaker held item")
	if not ck(press(w.request) and press(w.cancel_btn) and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"actual use preview/cancel "+id):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(w.request) and DirAccess.make_dir_absolute(lock)==OK,"actual write lock before consumption"):return false
	var used=press(w.approve);DirAccess.remove_absolute(lock)
	if not ck(used and w.status.text.contains("保存失败") and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"failed actual timed use consumes nothing"):return false
	var who=w.model.target(ui.profile,key);var f=Vitals.FACTS[id]
	if not ck(press(w.request) and press(w.approve) and not press(w.approve) and not ui.profile.inventory.has(id),"one actual held pill consumption "+id):return false
	var rec=ui.profile[Vitals.KEY].targets[who.key][f[1]]
	var expected=before.duplicate(true);expected.inventory.erase(id);expected[Vitals.KEY]=ui.profile[Vitals.KEY].duplicate(true)
	return ck(rec.item==id and rec.until-rec.at==90 and Compare.same_data(expected,ui.profile) and Compare.same_data(expected,disk().profile),"exact target ledger with unchanged rest of real profile "+id)
func return_explore()->bool:return click("返回探索")
func actual_hero_turn()->bool:
	var deadline=Time.get_ticks_msec()+30000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		await process_frame
		var hud=ui.stage.get_node("BattleHUD")
		hud.execution_until=0;hud._process(.001)
		if ui.sim.actor=="hero1" and not hud.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud.cast_lock and not click("防御"):return false
	return false
func ordinary_base()->Dictionary:
	# Separate never persisted source-matched combat construction with no effect ledger.
	var plain=ui.profile.duplicate(true);plain.erase(Vitals.KEY)
	var sim=ui.sim.get_script().new().setup(ui.sim.book);sim.start(plain,345)
	sim.enable_yuanying(plain,ui.source)
	return {"hero":[sim.units.hero1.max_hp,sim.units.hero1.max_mp],"yuan":[sim.yuan_reserve.max_hp,sim.yuan_reserve.max_mp],"pet":[sim.units.pet2.max_hp,sim.units.pet2.max_mp]}
func run():
	root.size=Vector2i(1000,600)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-vital-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated formal account"):finish();return
	# Explicit local test configuration, not changed save, injected items or original 30min claim.
	put(Vitals.LOCAL,{"duration_seconds":90});put(Yuan.OVERRIDE,{"unlock_level":13});put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and not ui.profile.has(Vitals.KEY),"genuine new slot without grants or states"):finish();return
	for i in range(1,13):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"real ordinary victory "+str(i)):finish();return
		if i in [1,6,12]:print("VITAL_EARNED ",i," silver=",ui.profile.gold)
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==79 and pg.model.verified_herbs.size()==199,"all79 actual recipes and199 source ingredient variants"):finish();return
	var bill=0
	# Make both complete five-step chains, then another starting pill of each for independent targets.
	for rid in ["10601","10602","10603","10604","10605","10701","10702","10703","10704","10705","10601","10701"]:
		bill+=pg.model.fee(rid)
		if not await one_recipe(pg,rid,false):finish();return
	if not ck(pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100029",0)==1 and ui.profile.inventory.get("1100034",0)==1 and ui.profile.inventory.get("1100025",0)==1 and ui.profile.inventory.get("1100030",0)==1 and ui.profile.gold==864-bill,"all actual treatment pills earned, no gifted or store-bought advanced medicine"):finish();return
	if not ck(click("返回背包") and click("元婴") and click("凝结元婴"),"actual formation UI available under explicit isolated unlock"):finish();return
	var yp=null
	for n in ui.body.get_children():
		if "confirm" in n and "awaken" in n:yp=n;break
	if not ck(yp!=null and yp.confirm.visible,"actual formation confirmation"):finish();return
	yp.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(Yuan.status(ui.profile).exists and click("返回人物"),"real independent named owner Yuan, return from actual page"):finish();return
	if not ck(click("返回探索") and click("捕兽与出征") and click("孵化所"),"use earned silver to acquire native second individual"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"actual native hatch choices"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and hp.service.quote().seconds==1 and press(hp.buy_btn) and press(hp.confirm_btn),"real sea lion egg purchase with earned money"):finish();return
	if not ck(await wait_until(func():return hp.service.remaining()==0,6000),"real local shortened hatch timer"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.pets.hatched_1.deployed,"actual birth identity and deployment"):finish();return
	if not ck(click("返回探索") and click("幻兽与装备") and click("装备与战利品") and click("临时上限丹"),"actual owned four items in real backpack, opens timed effect window"):finish();return
	var ep=equip_page_widget();var w=ep.vital_popup
	if not ck(w!=null and w.model.items.size()==25 and w.model.target(ui.profile,"pet/hatched_1").key.begins_with("pet:") and w.model.target(ui.profile,"yuan").key=="yuan","actual target identity not borrowed from training"):finish();return
	if not use(w,"hero","1100029") or not use(w,"hero","1100025",true) or not use(w,"yuan","1100025") or not use(w,"yuan","1100030") or not use(w,"pet/hatched_1","1100034"):finish();return
	var exact=ui.profile.duplicate(true);var effect_ledger=exact[Vitals.KEY];var due=0
	for uid in effect_ledger.targets:
		for stat in effect_ledger.targets[uid]:due=maxi(due,int(effect_ledger.targets[uid][stat].until))
	observed["silver"]=ui.profile.gold;observed["fees"]=bill;observed["effects"]=effect_ledger;observed["ordinary_wins"]=ui.profile.wins
	# Change the configured future duration; existing purchased/held timed rows are fixed.
	put(Vitals.LOCAL,{"duration_seconds":1})
	w.close();await process_frame
	if not ck(click("返回探索") and await reload_host() and Compare.same_data(exact,ui.profile),"cold restart fixed absolute expiry; changed future duration does not reprice or extend existing treatment"):finish();return
	if not ck(click("进入斗法") and ui.sim.units.has("pet2") and ui.sim.units.pet2.source_pet_id=="hatched_1" and ui.stage.loaded.pet2,"real original sea lion body fights after reload"):finish();return
	var sim=ui.sim;var baseline=ordinary_base();observed["baseline"]=baseline
	var actual={"hero":[sim.units.hero1.max_hp,sim.units.hero1.max_mp],"yuan":[sim.yuan_reserve.max_hp,sim.yuan_reserve.max_mp],"pet":[sim.units.pet2.max_hp,sim.units.pet2.max_mp]}
	observed["buffed"]=actual
	if not ck(actual.hero==[baseline.hero[0]+1250,baseline.hero[1]] and actual.yuan==[baseline.yuan[0]+300,baseline.yuan[1]+150] and actual.pet==[baseline.pet[0],baseline.pet[1]+800] and not sim.units.hero2.has(Vitals.UNIT) and not sim.units.pet1.has(Vitals.UNIT),"actual separate original stats added once after equipment, no propagation to companion/starter"):finish();return
	if not ck(await actual_hero_turn() and click("辅助") and click("元婴参战") and sim.yuan_active=="yuan" and sim.units.hero1.source_appearance==Yuan.FACE and sim.units.hero1.max_hp==actual.yuan[0] and sim.units.hero1.max_mp==actual.yuan[1] and sim.yuan_reserve.max_hp==actual.hero[0],"real body switch keeps separate max effects, does not copy hero treatment"):finish();return
	var hp_before=sim.units.hero1.hp;var mp_before=sim.units.hero1.mp
	if not ck(await wait_until(func():return Time.get_unix_time_from_system()>=due,120000),"real 90-second timed effects naturally expire in the same fight"):finish();return
	var snap=sim.snapshot()
	var expired={"hero":[sim.yuan_reserve.max_hp,sim.yuan_reserve.max_mp],"yuan":[sim.units.hero1.max_hp,sim.units.hero1.max_mp],"pet":[sim.units.pet2.max_hp,sim.units.pet2.max_mp]};observed["expired"]=expired
	if not ck(expired==baseline and sim.units.hero1.hp==mini(hp_before,baseline.yuan[0]) and sim.units.hero1.mp==mini(mp_before,baseline.yuan[1]) and not sim.units.hero1.has(Vitals.UNIT) and not sim.yuan_reserve.has(Vitals.UNIT) and not sim.units.pet2.has(Vitals.UNIT),"actual expiry removes contributions and clamps current stat, never refills or revives"):finish();return
	if not ck(click("返回地图") and await reload_host() and Compare.same_data(ui.profile[Vitals.KEY],effect_ledger) and click("进入斗法"),"cold expired records do not reapply, no save edits"):finish();return
	sim=ui.sim
	ck(sim.units.hero1.max_hp==baseline.hero[0] and sim.units.hero1.max_mp==baseline.hero[1] and sim.units.pet2.max_mp==baseline.pet[1] and sim.yuan_reserve.max_mp==baseline.yuan[1] and ui.profile.gold==observed.silver and ui.profile.wins==12,"next actual fight restores exactly base stats, prior money/wins unchanged")
	finish()
