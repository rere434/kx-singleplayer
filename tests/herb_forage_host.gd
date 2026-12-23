extends "res://tests/adventure_first_pet.gd"
const Forage=preload("res://game/herb_forage.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("HERB_FORAGE ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func open_forage(id:String):
	if not ui.world_view.get_node("ExplorationHUD").drawer.visible:click("地图")
	if not click("采药外勤"):return null
	var g=ui.world_view.get_node_or_null("WildDrillGate")
	if g==null:return null
	for i in g.ingredient.item_count:
		if g.ingredient.get_item_metadata(i)==id:g.ingredient.select(i);g.ingredient.item_selected.emit(i);break
	var until=Time.get_ticks_msec()+60000
	while g.plan.phase not in ["ready","failed"] and Time.get_ticks_msec()<until:
		g.plan.step();await process_frame
	g._process(0)
	return g
func approach(g)->bool:
	if not click("走到采药点"):return false
	for i in 1024:
		if ui.world_view.state().steps_left==0:break
		ui.world_view._process(.08);await process_frame
	g._process(0)
	return g.can_start()
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-herb-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated slot"):finish();return
	if not ck(await new_adventure() and ui.profile.gold==0 and not ui.profile.has(Forage.KEY),"real new character, no grants"):finish();return
	if not ck(click("进入斗法") and await auto_win() and click("返回地图") and ui.profile.gold==72 and ui.profile.wins==1,"earn actual opening silver"):finish();return
	if not ck(choose_map("5topure05-01"),"complete original cave"):finish();return
	var p0=disk().profile;var points=[]
	for material in ["4130001","4138601"]:
		var g=await open_forage(material)
		if not ck(g!=null and g.plan.phase=="ready" and not g.plan.native_site and g.plan.site.name=="本机外勤采点" and not g.can_start(),"local practice honestly named, no remote click before walk "+material):finish();return
		points.append(str(g.plan.site.cell))
		if not ck(await approach(g) and not g.fight.disabled,"physically walked to valid cell "+material):finish();return
		var p=g.plan
		if not ck(click("开始采药战") and ui.screen=="battle" and ui.field_previous.herb_plan==p and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2,"true source actors, no placeholder "+material):finish();return
		var wins=int(ui.profile.wins);var money=int(ui.profile.gold);var old=FileAccess.get_file_as_bytes(SLOT)
		if material=="4130001":
			if not ck(click("返回地图") and FileAccess.get_file_as_bytes(SLOT)==old and not disk().profile.has(Forage.KEY),"abort before winning no silver/cooldown/material"):finish();return
			g=await open_forage(material)
			if not ck(g!=null and await approach(g) and click("开始采药战"),"abandoned point remains available"):finish();return
			p=g.plan
		if not ck(await auto_win() and ui.profile.gold==money-4 and int(ui.profile.inventory.get(material,0))==1 and ui.profile.wins==wins and p.settled,"victory yielded exact prescription material, 4 silver, not ordinary payout"):finish();return
		var receipt=FileAccess.get_file_as_bytes(SLOT);ui.refresh_battle()
		if not ck(receipt==FileAccess.get_file_as_bytes(SLOT) and disk().profile.inventory.get(material,0)==1,"no duplicate result receipt"):finish();return
		if not ck(click("返回地图") and await reload_host(),"actual cold restart"):finish();return
		g=await open_forage(material)
		if not ck(g!=null and g.plan.phase=="ready" and g.plan.check_harvest(ui.profile).message.contains("恢复") and not await approach(g) and not g.can_start(),"point cooldown survives cold restart"):finish();return
		g.close();await process_frame
	if not ck(points[0]!=points[1] and disk().profile.gold==64 and disk().profile.singleplayer_herb_forage.sites.size()==2 and disk().profile.singleplayer_herb_forage.recent.size()==2 and disk().profile.claimed==p0.claimed,"independent physical points and two durable receipts; ordinary awards unchanged"):finish();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("药鼎 · 炼丹") and click("  太一小还丹"),"actual alchemy recipe UI"):finish();return
	if not ck(click("开炉炼制") and click("确认炼制") and not click("确认炼制") and disk().profile.inventory.get("1100006",0)==1 and not disk().profile.inventory.has("4130001") and not disk().profile.inventory.has("4138601") and not disk().profile.has("singleplayer_alchemy"),"craft from collected herbs only, original commission remains unspent"):finish();return
	if not ck(click("返回背包") and click("返回探索") and await reload_host() and click("进入斗法"),"actual persisted pill to ordinary battle"):finish();return
	var steps=0;var spender="";var consumer="";var mp0=0;var mp1=0
	while ui.sim.result=="" and steps<80:
		steps+=1;var who:String=ui.sim.actor;var u=ui.sim.units[who]
		if who in ["hero1","hero2"] and u.hp>0 and int(u.get("sleep",0))==0 and int(u.get("bind",0))==0:
			if u.mp<u.max_mp:consumer=who;mp0=int(u.mp);mp1=int(u.max_mp);break
			if spender=="":
				var consumed=false
				for action in ui.sim.actions():
					var targets=ui.sim.targets(action.id)
					if action.enabled and action.cost>0 and not targets.is_empty():
						var r=ui.sim.act(action.id,targets[0])
						if r.ok:
							ui.handle_turn(r);spender=who;consumed=true;break
				if consumed:continue
		ui.handle_turn(ui.sim.auto_step())
	if not ck(consumer!="" and mp0<mp1,"ordinary mana was really spent"):finish();return
	var hud=ui.stage.get_node("BattleHUD");var bridge=hud.get_node("BattleMedicine");hud.execution_until=0;hud._process(.001)
	if not ck(click("辅助") and click("道具　·　随身药囊"),"open actual medication HUD"):finish();return
	var sel=-1
	for i in bridge.rows.item_count:
		if bridge.rows.get_item_metadata(i)=="1100006":sel=i;break
	if not ck(sel>=0 and bridge.window.visible,"craft is actual native item 1100006"):finish();return
	bridge.rows.select(sel);bridge.rows.item_selected.emit(sel);bridge.use_btn.pressed.emit()
	if not ck(ui.sim.units[consumer].mp==mp1 and not ui.profile.inventory.has("1100006") and not disk().profile.inventory.has("1100006"),"ordinary fight consumes exact craft and restores real MP"):finish();return
	measures={"walk_points":points,"silver":disk().profile.gold,"wins":disk().profile.wins,"MP":[mp0,mp1],"sites":disk().profile.singleplayer_herb_forage.sites}
	finish()
