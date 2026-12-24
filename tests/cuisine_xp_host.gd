extends "res://tests/immortal_pack_host.gd"
const Cook=preload("res://game/cooking.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("CUISINE_XP_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func bag_ready()->bool:return click("幻兽与装备") and click("装备与战利品") and ui.screen=="equipment"
func choose(d,c:int):
	d.choice.select(c-1);d.choice.item_selected.emit(c-1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed="";var legacy=OS.get_cmdline_user_args().has("--legacy")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-cuisine-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated previous actual role file"):done();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if legacy:
		if not ck(old.profile.singleplayer_cooking.version==1 and old.profile.singleplayer_cooking.profession_xp==240 and old.profile.singleplayer_cooking.learned.size()==2,"previous two actual cooked recipes and aggregate240"):done();return
	else:
		if not ck(old.profile.wins>=10 and old.profile[Immortal.KEY].used==2 and old.profile[Immortal.KEY].balance>=12 and not old.profile.has(Cook.KEY),"actual source curve and previously earned 13 wallet balance"):done();return
		write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
		write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"actual existing formal source game"):done();return
	var m=Cook.cached(ui.source)
	if not ck(m!=null and m.grade_source.levels.size()==8 and m.grade_source.titles.size()==10 and m.recipes.size()==747,"actual native 80 level rows and 8 recipe cuisines"):done();return
	for c in Cook.CUISINES:
		var rows=m.grade_source.levels[c];var good=rows.size()==10
		for i in range(10):good=good and rows[i].xp==Cook.LEVEL_XP[i] and rows[i].hero==30+i*10
		if not ck(good,"official curve equals native source rows, "+Cook.CUISINES[c]):done();return
	if legacy:
		var before=disk().profile;var l=m.ledger(before)
		if not ck(l.version==2 and l.unassigned_xp==240 and l.profession_xp==240 and l.learned==before.singleplayer_cooking.learned and l.cuisine_xp.values().all(func(x):return x==0) and before.singleplayer_cooking.version==1,"no silent migration until choice and no duplicate XP"):done();return
		if not ck(bag_ready() and click("副职业 · 烹饪"),"actual profession panel opens"):done();return
		var pg=ui.body.find_child("ProfessionPage",true,false)
		if not ck(pg!=null and not pg.legacy.disabled and pg.stat.text.contains("240"),"actual retained old experience shown"):done();return
		pg.legacy.pressed.emit();await process_frame
		var d=ui.get_node_or_null("CuisineXpDialog")
		if not ck(d!=null and d.visible,"dialog asks one specific cuisine"):done();return
		choose(d,3)
		d.canceled.emit();await process_frame
		if not ck(disk().profile.singleplayer_cooking==before.singleplayer_cooking,"cancel preserves actual old save"):done();return
		pg.legacy.pressed.emit();await process_frame
		d=ui.get_node("CuisineXpDialog");choose(d,3);d.confirmed.emit();await process_frame
		var p=disk().profile;var a=p.singleplayer_cooking
		if not ck(a.version==2 and a.unassigned_xp==0 and a.cuisine_xp["3"]==240 and a.cuisine_xp["1"]==0 and a.cuisine_xp["8"]==0 and a.profession_xp==240 and a.learned==before.singleplayer_cooking.learned and p.gold==before.gold and p.xp==before.xp,"explicit choice conserves 240 and both previous learned recipes; no hero grant"):done();return
		ck(pg.legacy.disabled and not m.assign_legacy(p,4).ok,"repeat migration disabled in actual UI and domain")
		if not ck(await reload_world() and disk().profile.singleplayer_cooking==a,"cold saved cuisine ledger exact"):done();return
		evidence={"migration":240,"cuisine":3,"learned":a.learned.size(),"location":ProjectSettings.globalize_path(SLOT)}
	else:
		if not ck(open_vessel(),"actual original currency panel"):done();return
		var k=vessel();var v=k.model
		if not ck(v.cook_sig.length()==64 and v.catalog[Cook.BUN].price==12 and v.cook_purchased(ui.profile,ui.source)==0,"native bun effect/price/identity ready, old wallet conserved"):done();return
		k.panel.find_child("ImmortalCatalogTab",true,false).pressed.emit()
		if not ck(select_good(k,Cook.BUN) and not k.pot_btn.disabled,"real original bun selectable and actual consumer ready"):done();return
		var before=disk().profile
		k.pot_btn.pressed.emit();await process_frame
		var paid=disk().profile
		if not ck(paid.inventory[Cook.BUN]==1 and paid[Immortal.KEY].balance==before[Immortal.KEY].balance-12 and paid[Immortal.KEY].spent==before[Immortal.KEY].spent+12 and paid[Immortal.COOK_KEY].count==1 and paid.xp==before.xp and paid.level==before.level and not paid.has(Cook.KEY),"actual paid one native item, no implicit experience"):done();return
		k.close();await process_frame
		if not ck(bag_ready(),"real inventory screen"):done();return
		var bag=ui.body.find_child("*",true,false)
		bag=null
		for child in ui.body.find_children("*","Control",true,false):
			if child.has_method("show_purchase") and child.has_method("_right_click"):bag=child;break
		if not ck(bag!=null and Cook.BUN in bag.owned,"actual bought bun appears in bag"):done();return
		bag.show_purchase(Cook.BUN)
		var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;bag._right_click(ev,bag.owned.find(Cook.BUN)%40);await process_frame
		var d=ui.get_node_or_null("CuisineXpDialog")
		if not ck(d!=null and d.visible and d.choice.item_count==8,"actual right-click offers eight cuisine choices"):done();return
		choose(d,6)
		if not ck(not d.get_ok_button().disabled and d.note.text.contains("浙菜"),"selected exact sixth cuisine, preview10000"):done();return
		var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
		d.confirmed.emit();await process_frame
		ck(disk().profile==paid and ui.profile.inventory[Cook.BUN]==1,"failed actual save leaves item and all XP unchanged")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
		d.confirmed.emit();await process_frame
		var p=disk().profile;var a=p.singleplayer_cooking
		if not ck(not p.inventory.has(Cook.BUN) and a.cuisine_xp["6"]==10000 and a.profession_xp==10000 and a.cuisine_xp["1"]==0 and a.cuisine_xp["2"]==0 and a.learned.is_empty() and a.bun_used==1 and p.xp==paid.xp and p.level==paid.level and p.pets==paid.pets and p[Immortal.KEY]==paid[Immortal.KEY],"actual item consumed, only sixth cuisine +10000, no additional spend, person, recipe or pet XP"):done();return
		ck(Immortal.cook_purchased(p,ui.source)==1 and not m.use_bun(p,6).ok,"same purchased count conserved, reuse refused")
		var forged=p.duplicate(true);forged.inventory[Cook.BUN]=1
		ck(Immortal.cook_purchased(forged,ui.source)==-1 and not m.bun_ready(forged,6),"unsettled extra bun invalidates wallet, cannot raise XP")
		var sample=p.duplicate(true);var b=sample[Cook.KEY]
		b.cuisine_xp["6"]=30326;b.profession_xp=30326
		ck(m.grade(sample,b,6)==2 and m.grade(sample,b,1)==1,"same source 30326 threshold unlocks selected cuisine only")
		if not ck(await reload_world() and disk().profile[Cook.KEY]==a and Immortal.cook_purchased(disk().profile,ui.source)==1,"cold same item use and independent cuisine XP receipts"):done();return
		evidence={"paid":12,"chosen":"浙菜","xp":10000,"other_cuisines":0,"wallet":p[Immortal.KEY].balance,"location":ProjectSettings.globalize_path(SLOT)}
	done()
