extends "res://tests/battle_medicine_ui.gd"
## Genuine player entry points, real shop registry/icons, real first victory, two durable purchases, real MP spend.
func press_visible(label:String)->bool:
	for b in app.body.find_children("*","Button",true,false):
		if b.text==label and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();return true
	return false
func open_shop():
	if app.screen=="world" and not press_visible("幻兽与装备"):return null
	if app.screen=="pets" and not press_visible("装备与战利品"):return null
	if app.screen!="equipment":return null
	var b=null
	for each in app.body.find_children("*","Button",true,false):
		if each.text=="杂货商 · 战斗补给":b=each;break
	if b==null or b.disabled:return null
	b.pressed.emit();return app.body.find_child("GroceryShop",true,false)
func go():
	var h=OS.get_environment("KX_MEDICINE_UI_HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-grocery-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated fresh slot"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference"):finish();return
	if not ck(await host(),"actual main → world"):finish();return
	var pg=open_shop()
	if not ck(pg!=null and pg.system.loaded and pg.shelf_buttons.size()==20 and pg.bag_buttons.size()==40 and pg.system.ids.size()==16,"grocery button opens verified 16/20 original rack and bag"):finish();return
	var found=[]
	for i in 16:
		pg.shelf_buttons[i].pressed.emit()
		if i<6:
			var rec=pg.system.items[pg.chosen];found.append([rec.id,rec.name,rec.stat,rec.amount,rec.stack,pg.system.price(rec.id)])
			ck(rec.reason=="" and pg.system.price(rec.id)==[18,45,90,9,24,45][i],"correct shop price / verified potion "+rec.id)
		elif i in [7,8]:ck(pg.system.items[pg.chosen].get("kind")=="binding_symbol" and pg.system.price(pg.chosen)==1 and pg.system.quote(app.profile,pg.chosen).get("code")=="funds","real binding symbol shelf; no funds/free grant "+pg.chosen)
		elif i>=12:ck(pg.buy.disabled and pg.system.quote(app.profile,pg.chosen).get("code") in ["site","funds","role","tool_source","tool_identity","display_only"],"fresh character cannot receive unearned commercial production tool "+pg.chosen)
		elif i in [10,11]:ck(pg.buy.disabled and pg.system.quote(app.profile,pg.chosen).get("code") in ["funds","pact_ledger","display_only"],"no free original signed pet item "+pg.chosen)
		elif i==9 and pg.system.items[pg.chosen].reason=="":ck(pg.buy.disabled and pg.system.price(pg.chosen)==50 and pg.system.quote(app.profile,pg.chosen).get("code") in ["funds","role"],"verified incense listed, fresh funds/role gate")
		else:ck(pg.buy.disabled and pg.system.quote(app.profile,pg.chosen).get("code")=="display_only","browse only "+pg.chosen)
	evidence.stock=found;evidence.icons=pg.diagnostics.get("stock_icons",{});evidence.panels=[pg.diagnostics.get("Shop_BG"),pg.diagnostics.get("Pack_BG")]
	ck(pg.diagnostics.Shop_BG.loaded and pg.diagnostics.Pack_BG.loaded and pg.diagnostics.stock_icons.loaded_ids.size()>=6,"genuine shop and bag art/item icons")
	pg.shelf_buttons[3].pressed.emit();ck(pg.buy.disabled and not pg.system.quote(app.profile,pg.chosen).ok,"insufficient fresh funds cannot buy or use")
	pg.back.pressed.emit();app.enter_world();app.enter_battle();var steps=0
	while app.sim.result=="" and steps<700:
		var res=app.sim.auto_step()
		if not res.ok:break
		app.handle_turn(res);steps+=1
	if not ck(app.sim.result=="win" and app.profile.wins==1 and app.profile.gold>=27,"first real victory funded two purchases"):finish();return
	for id in pg_ids():ck(not app.profile.inventory.has(id),"no free grocery potion "+id)
	var wage=int(app.profile.gold);app.exit_battle();pg=open_shop()
	if not ck(pg!=null and pg.system.loaded,"revisit same real shelf after win"):finish();return
	var raw=FileAccess.get_file_as_string(SLOT)
	pg.shelf_buttons[3].pressed.emit();pg.buy.pressed.emit();pg.cancel.pressed.emit();ck(app.profile.gold==wage and raw==FileAccess.get_file_as_string(SLOT),"cancelled quote does not deduct")
	pg.buy.pressed.emit();var cb:Callable=pg.persist_profile
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=cb
	ck(app.profile.gold==wage and raw==FileAccess.get_file_as_string(SLOT),"simulated disk failure does not charge/award")
	pg.buy.pressed.emit();pg.confirm.pressed.emit();pg.pay()
	ck(app.profile.gold==wage-9 and int(disk().profile.inventory.get("1001000",0))==1,"real MP potion purchase once")
	pg.shelf_buttons[0].pressed.emit();pg.buy.pressed.emit();pg.confirm.pressed.emit()
	ck(app.profile.gold==wage-27 and int(disk().profile.inventory.get("1000000",0))==1,"purchase second medicine with previous funds")
	pg.back.pressed.emit()
	var equipment=null
	for page in app.body.find_children("*","VBoxContainer",true,false):
		if page.has_method("_set_model"):equipment=page;break
	ck(equipment!=null and equipment.medicine_rows.has("1001000") and equipment.medicine_rows["1001000"].amount==300,"real bag labels shop potion with client effect")
	app.free();app=null;await process_frame
	if not ck(await host(),"real restart with purchased stock"):finish();return
	ck(app.profile.gold==wage-27 and app.profile.inventory.get("1001000")==1 and app.profile.inventory.get("1000000")==1,"both purchases and gold persisted")
	app.enter_battle();var hud=app.stage.get_node("BattleHUD");var med=hud.get_node("BattleMedicine");var n=0;var who="";var pre=0;var spent=false
	while n<80 and app.sim.result=="":
		var actor=str(app.sim.actor);var unit=app.sim.units[actor]
		if actor in ["hero1","hero2"]:
			if int(unit.mp)<int(unit.max_mp):who=actor;pre=int(unit.mp);break
			if not spent:
				var taken=false
				for act in app.sim.actions():
					var ts=app.sim.targets(act.id)
					if act.enabled and act.cost>0 and not ts.is_empty():
						app.handle_turn(app.sim.act(act.id,ts[0]));spent=true;taken=true;break
				if taken:n+=1;continue
		app.handle_turn(app.sim.auto_step());n+=1
	if not ck(spent and who!="" and pre<int(app.sim.units[who].max_mp),"real actor depleted own MP by casting"):finish();return
	hud.execution_until=0;hud._process(.001)
	if not ck(choose(hud,med,"1001000") and not med.use_btn.disabled,"ordinary assist → purchased potion → select"):finish();return
	var target=mini(pre+300,int(app.sim.units[who].max_mp));var sig=med.key
	var old=app.sim.snapshot();raw=FileAccess.get_file_as_string(SLOT)
	med.write_override=func(_p):return {"ok":false}
	med.use_btn.pressed.emit();ck(raw==FileAccess.get_file_as_string(SLOT) and app.sim.snapshot()==old,"failed combat commit changes neither save nor health/turn")
	med.write_override=Callable();med.use_btn.pressed.emit();med.use()
	ck(not med.window.visible and app.sim.units[who].mp==target and not app.profile.inventory.has("1001000") and disk().profile[K].last_turn==sig and app.profile.inventory["1000000"]==1,"single-use MP recovery and receipt, correct other stock")
	ck(not app.profile[K].kit,"shop purchase/use does not claim M7 kit")
	app.exit_battle();app.free();app=null;await process_frame
	if not ck(await host(),"second restart after consumption"):finish();return
	ck(app.profile[K].last_turn==sig and app.profile.gold==wage-27 and not app.profile.inventory.has("1001000") and app.profile.inventory["1000000"]==1,"consumed potion stays consumed, spare stock remains")
	var before_mode=FileAccess.get_file_as_string(SLOT)
	app.home();app.sparring_page();var creatures=app.sparring_catalog.rows.keys() if app.sparring_catalog!=null else []
	if not ck(creatures.size()>=2,"unrewarded sparring available"):finish();return
	app.sparring_start(creatures.slice(0,2));hud=app.stage.get_node("BattleHUD");med=hud.get_node("BattleMedicine")
	hud.open_mode("assist");med.open();med.claim();med.use();app.grocery_page()
	ck(app.screen=="battle" and not med.window.visible and not med.authorized() and FileAccess.get_file_as_string(SLOT)==before_mode,"unrewarded sparring cannot open vendor or draw from bought stock")
	app.exit_battle()
	evidence.first_win_actions=steps;evidence.gold_first=wage;evidence.gold_end=wage-27;evidence.restored=[who,pre,target];evidence.legacy_kit_separate=true;finish()
func pg_ids():return ["1000000","1000010","1000020","1001000","1001010","1001020"]
