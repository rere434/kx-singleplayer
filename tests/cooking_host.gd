extends "res://tests/adventure_first_pet.gd"
const Kitchen=preload("res://game/cooking.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("COOK_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func fixture_opts(v:Dictionary):
	var f=FileAccess.open(Kitchen.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func kitchen():
	if not ui.world_view.get_node("ExplorationHUD").drawer.visible:click("地图")
	if not click("烹饪副职"):return null
	var k=ui.world_view.get_node_or_null("ExplorationHUD/CookingHost")
	if k==null:return null
	var until=Time.get_ticks_msec()+50000
	while not k.loaded and Time.get_ticks_msec()<until:
		await process_frame
		if k.proof!=null and k.proof.phase=="failed":break
	return k
func select_recipe(k,c:int,id:String)->bool:
	for i in k.chooser.item_count:
		if int(k.chooser.get_item_metadata(i))==c:k.chooser.select(i);k.chooser.item_selected.emit(i);break
	for i in k.rows.item_count:
		if k.rows.get_item_metadata(i)==id:
			k.rows.select(i);k.rows.item_selected.emit(i);return k.selected==id
	return false
func go_to(k)->bool:
	if k._arrived():return true
	if not click("走到灶位"):return false
	for i in 1024:
		if ui.world_view.state().steps_left==0:break
		ui.world_view._process(.08)
		await process_frame
	if not k._arrived() or not k.sign.visible:return false
	k.sign.pressed.emit();await process_frame
	return k.panel.visible and k._arrived()
func await_finish(k)->bool:
	var deadline=Time.get_ticks_msec()+40000
	while Time.get_ticks_msec()<deadline and k.done.disabled:
		await process_frame
	return not k.done.disabled
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-cook-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"new isolated formal slot"):finish();return
	if OS.get_cmdline_user_args().has("--accelerate-cook-test"):fixture_opts({"time_divisor":35})
	if not ck(await new_adventure() and ui.profile.gold==0 and not ui.profile.has(Kitchen.KEY),"no money or cooking gifts"):finish();return
	if not ck(click("进入斗法") and await auto_win() and click("返回地图") and ui.profile.gold==72 and ui.profile.wins==1,"ordinary battle earns original opening currency"):finish();return
	if not ck(choose_map("5topure05-01"),"actual cave terrain for local stove"):finish();return
	var k=await kitchen()
	if not ck(k!=null and k.loaded and k.logic.recipes.size()==747 and k.logic.bad==30 and k.spot_text.text.contains("非原厨师大厅"),"all 747 original linked recipes, 3 mismatches withheld, explicit practice station"):finish();return
	for sz in [Vector2i(1280,760),Vector2i(900,570)]:
		root.size=sz
		for j in 6:await process_frame
		var outer=k.panel.get_global_rect();var inner=k.eat.get_global_rect();print("COOK_LAYOUT ",sz," / ",outer," / eat ",inner," / world ",k.w.size)
		if not ck(Rect2(Vector2.ZERO,Vector2(sz)).encloses(outer) and outer.encloses(inner),"actual cooking panel/action contained at "+str(sz)):finish();return
	root.size=Vector2i(1280,760);await process_frame
	if not ck(select_recipe(k,1,"1001") and k.learn.disabled and k.start.disabled and not k._arrived(),"cannot use station remotely"):finish();return
	if not ck(await go_to(k) and not k.learn.disabled,"walk to actual reachable local station and click marker"):finish();return
	var station=k.station_key;var old_wins=ui.profile.wins
	if not ck(click("学习菜谱") and disk().profile.gold==70 and int(disk().profile.singleplayer_cooking.learned["1001"].level)==1,"learn flour and pay one fee"):finish();return
	var f=k.logic.offer(ui.profile,"1001")
	if not ck(f.ok and f.cost==3 and f.recipe.ingredients=={"4222010":1} and f.recipe.seconds==35,"original wheat recipe, price conversion and source duration"):finish();return
	if not ck(click("开始烹饪") and disk().profile.gold==67 and disk().profile.singleplayer_cooking.job.product=="4240020" and not ui.profile.inventory.has("4240020"),"one durable timed order, pay only missing wheat"):finish();return
	var saved=disk();var dur=int(saved.profile.singleplayer_cooking.job.end)-int(saved.profile.singleplayer_cooking.job.start)
	if not ck(dur==f.duration and not click("开始烹饪"),"duplicate start refused; stored exact duration"):finish();return
	k.close();await process_frame
	if not ck(await reload_host(),"cold reload during cooking"):finish();return
	k=await kitchen()
	if not ck(k!=null and k.loaded and k.station_key==station and k._arrived() and disk().profile.singleplayer_cooking.job.product=="4240020","same physical station and pending order after restart"):finish();return
	if not ck(await await_finish(k) and click("出锅领取") and not click("出锅领取") and disk().profile.inventory.get("4240020",0)==1 and disk().profile.singleplayer_cooking.profession_xp==100 and disk().profile.singleplayer_cooking.cuisine_xp["1"]==100 and disk().profile.singleplayer_cooking.cuisine_xp["8"]==0,"original flour produced once, source profession experience"):finish();return
	if not ck(select_recipe(k,8,"8005") and click("学习菜谱"),"learn authentic Qingzha lake shrimp recipe"):finish();return
	var offer=k.logic.offer(ui.profile,"8005");var wallet=int(ui.profile.gold)
	if not ck(offer.ok and int(offer.held.get("4240020",0))==1 and offer.recipe.product=="4251020" and offer.cost==16,"the second dish really consumes our prior flour; only shortage purchased"):finish();return
	if not ck(click("开始烹饪") and not disk().profile.inventory.has("4240020") and disk().profile.gold==wallet-16,"ingredient + silver atomically committed"):finish();return
	if not ck(await await_finish(k) and click("出锅领取") and disk().profile.inventory.get("4251020",0)==1 and disk().profile.singleplayer_cooking.plates.size()==1 and disk().profile.singleplayer_cooking.profession_xp==240 and disk().profile.singleplayer_cooking.cuisine_xp["1"]==100 and disk().profile.singleplayer_cooking.cuisine_xp["8"]==140 and disk().profile.singleplayer_cooking.unassigned_xp==0 and int(disk().profile.singleplayer_cooking.learned["8005"].level)==2,"actual dish, source skill/cook XP and level progression"):finish();return
	k.close();await process_frame
	if not ck(await reload_host(),"dish persists after full restart"):finish();return
	k=await kitchen()
	var before=disk().profile;var base=int(ui.book.values.level_xp)
	if not ck(k.loaded and k.food.item_count==1 and not k.eat.disabled and click("使用菜肴"),"actual fresh dish use to character"):finish();return
	var after=disk().profile
	if not ck(not after.inventory.has("4251020") and after.singleplayer_cooking.plates.is_empty() and after.singleplayer_cooking.meal_receipts.size()==1 and after.wins==old_wins and after.gold==49 and ((int(after.level)-int(before.level))*base+int(after.xp)-int(before.xp))==30,"dish consumed, real hero XP +30, no win/gold reward"):finish();return
	if not ck(not click("使用菜肴"),"duplicate use refused"):finish();return
	var copy=before.duplicate(true);var now=int(Time.get_unix_time_from_system());copy.singleplayer_cooking.plates[0].expires=now-1
	var bad_use=k.logic.eat(copy,0,base)
	if not ck(not bad_use.ok and k.logic.eat(copy,0,base,true).ok and copy.inventory.has("4251020"),"expired meal cannot gain XP; discarding stage doesn't mutate input"):finish();return
	var ten=before.duplicate(true)
	for i in k.logic.settings.meals_per_day:ten.singleplayer_cooking.meal_receipts.append(now)
	if not ck(not k.logic.eat(ten,0,base).ok and ten.inventory.get("4251020",0)==1,"24 hour meal quota refuses and preserves inventory"):finish();return
	var future=before.duplicate(true);future.singleplayer_cooking.meal_receipts=[now+60]
	if not ck(not k.logic.eat(future,0,base).ok,"clock rollback after previous meal rejected"):finish();return
	var foreign=after.duplicate(true)
	foreign.singleplayer_cooking.job={"id":"8005","level":2,"product":"4251020","start":now-50,"end":now-15,"site":"alien/1,2","source":k.logic.signature,"fresh_until":now+120}
	if not ck(not k.logic.finish(foreign,station).ok,"other location cannot issue pending food"):finish();return
	var disabled=Kitchen.new()
	fixture_opts({"allow_apprentice":false})
	if not ck(disabled.prepare(ui.source) and disabled.grade(ui.profile,disabled.ledger(ui.profile))==0,"default official 30 gate available when local apprenticeship turned off"):finish();return
	fixture_opts({"price_divisor":0})
	if not ck(Kitchen.config().is_empty(),"invalid conversion refused instead of free market"):finish();return
	measures={"station":station,"duration":dur,"catalog":k.logic.recipes.size(),"silver":after.gold,"profession_xp":after.singleplayer_cooking.profession_xp,"cuisines":after.singleplayer_cooking.cuisine_xp,"hero_xp":[before.xp,after.xp],"level":[before.level,after.level],"wins":after.wins}
	finish()
