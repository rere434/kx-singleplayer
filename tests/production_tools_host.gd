extends "res://tests/raw_collection_host.gd"
const Tools=preload("res://game/production_tools.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("PRODUCTION_TOOLS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func buy_white()->bool:
	if not click("幻兽与装备") or not click("装备与战利品") or not click("品质改良 · 装备"):return false
	var pg=ui.body.find_child("QualitySmith",true,false)
	if pg==null or pg.buy_btn.disabled:return false
	var gold=int(ui.profile.gold);var gems=int(ui.profile.inventory.get(Tools.STONE,0))
	pg.buy_btn.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();await process_frame
	if not ck(disk().profile.gold==gold-54 and int(disk().profile.inventory.get(Tools.STONE,0))==gems+1,"actual existing white stone procurement with earned 54 local silver"):return false
	return click("返回人物背包") and click("返回探索")
func open_tools(g):
	if g==null or not g.loaded or not await walk_to(g,true) or g.tool_upgrade.disabled:return null
	g.tool_upgrade.pressed.emit();await process_frame
	return g.get_node_or_null("ProductionToolWindow")
func press(w,kind:String,op:String)->bool:
	var b=w.find_child("Tool"+kind+op,true,false)
	if b==null or b.disabled:return false
	b.pressed.emit();return w.confirm.visible
func do_paid(w,kind:String,op:String)->bool:
	if not press(w,kind,op):return false
	w.confirm.get_ok_button().pressed.emit();w.confirm.hide();await process_frame
	return true
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME");var seed="";var source="";var extra=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--before="):seed=a.trim_prefix("--before=")
		elif a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
	if not ck(home.get_file().begins_with("kx-tools-proof-") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated real prior base tool slot"):finish();return
	var sha=FileAccess.get_sha256(seed);var prior=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(prior.gold==57 and prior.wins==1 and prior.inventory.get("811010")==1 and prior.inventory.get("812010")==1 and prior.inventory.get("840010")==1 and not prior.has(Tools.KEY),"prior actual three tools and 57 silver, no fabricated materials"):finish();return
	var f=FileAccess.open("user://connection.json",FileAccess.WRITE);f.store_string(JSON.stringify({"root":source,"supplement":extra}));f.close()
	# Only this test accelerates/expands collection batches to demonstrate
	# real >old-10000 capacity; source work speed itself remains default.
	opts({"batch_units":10000,"respawn_seconds":1,"process_seconds":1})
	f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_host() and await buy_white(),"cold actual player; obtain genuine original white material from already implemented smith"):finish();return
	var g=await gather_host()
	var panel=await open_tools(g)
	if not ck(panel!=null and g.model.production_ready and g.model.production.rows.size()==110,"actual existing local processor and 110 exact source variants in upgrade entry"):finish();return
	var b=disk().profile
	if not ck(press(panel,"811","quality") and panel.confirm.dialog_text.contains("白碧石1") and panel.confirm.dialog_text.contains("100→105"),"actual quality quote contains material and source effect"):finish();return
	panel.confirm.get_cancel_button().pressed.emit();panel.confirm.hide();await process_frame
	ck(disk().profile==b and not ui.profile.has(Tools.KEY),"cancel does not consume or create UID")
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(panel,"811","quality") and DirAccess.make_dir_absolute(lock)==OK,"actual slot CAS failure test"):finish();return
	panel.confirm.get_ok_button().pressed.emit();panel.confirm.hide();await process_frame;DirAccess.remove_absolute(lock)
	ck(disk().profile==b and not ui.profile.has(Tools.KEY),"actual failed save preserves stone/base tool and no UID")
	if not ck(await do_paid(panel,"811","quality"),"actual quality confirmation retried"):finish();return
	var r=disk().profile
	if not ck(Tools.hold(r,"811")=="811011" and not r.inventory.has(Tools.STONE) and r.gold==b.gold and g.model.production.state(r).families.has("811"),"actual same-level 良品 original tool, real one stone consumed"):print(g.message);finish();return
	var uid=g.model.production.state(r).families["811"].uid
	if not ck(await do_paid(panel,"811","level"),"actual level quote/confirmation"):finish();return
	var leveled=disk().profile;var record=g.model.production.state(leveled).families.get("811",{})
	if not ck(record.uid==uid and record.steps.size()==2 and record.origin=="legacy_base" and Tools.hold(leveled,"811")=="811021" and leveled.gold==1 and Tools.hold(leveled,"812")=="812010" and Tools.hold(leveled,"840")=="840010","actual same UID Lv2良品, prior ordinary axe/cart unaffected and 2 actual silver fee"):print(g.message);finish();return
	panel.queue_free();await process_frame
	if not ck(select_g(g,"121") and await walk_to(g,false) and click("开始采集") and g.task_ms==ceili(g.model.duration("121",leveled)*1000) and g.task_ms<ceili(g.model.duration("121",prior)*1000),"actual resource work has faster source-derived duration"):finish();return
	var actual=g.task_ms
	if not ck(await wait_job(g) and disk().profile[G.KEY].cargo.get("121",0)==10000,"actual completed upgraded pick job (test-only 10000 batch)"):finish();return
	if not ck(await walk_to(g,true) and click("加工车载原料") and await wait_job(g) and g.model.ledger(disk().profile).cargo.is_empty(),"actual upgraded pick cargo processed and retained goods"):finish();return
	g.close();await process_frame
	if not ck(choose_map("bamboo") and click("进入斗法") and await auto_win() and click("返回地图"),"one new actual ordinary battle funds cart stone, previous seed not modified"):finish();return
	if not ck(disk().profile.wins==2 and await buy_white(),"actual second white stone purchase after newly earned battle silver"):finish();return
	g=await gather_host();panel=await open_tools(g)
	if not ck(panel!=null and await do_paid(panel,"840","level"),"actual base cart upgraded to original level2 living vehicle"):finish();return
	var cart0=g.model.production.state(disk().profile).families.get("840",{})
	if not ck(cart0.current=="840020" and g.model.capacity(ui.profile)==12500 and await do_paid(panel,"840","quality"),"official level2 white capacity12500, actual next quality payment"):finish();return
	var carted=disk().profile;var cart1=g.model.production.state(carted).families.get("840",{})
	if not ck(cart1.current=="840021" and cart0.uid==cart1.uid and g.model.capacity(carted)==15000 and not carted.inventory.has(Tools.STONE),"actual same cart UID level2 良品 capacity15000, not ItemType unlabelled amount"):finish();return
	panel.queue_free();await process_frame
	if not ck(select_g(g,"121") and await walk_to(g,false) and click("开始采集") and await wait_job(g) and disk().profile[G.KEY].cargo.get("121",0)==10000,"actual first larger cart batch"):finish();return
	if not ck(not g.model.upgrade_quote(disk().profile,"840","quality").ok,"loaded cart cannot upgrade during transport"):finish();return
	if not ck(select_g(g,"200") and await walk_to(g,false) and click("开始采集") and await wait_job(g),"second real distinct wood site under upgraded capacity"):finish();return
	var final=disk().profile
	if not ck(final[G.KEY].cargo.get("200",0)==5000 and g.model.cargo_total(g.model.ledger(final))==15000,"actual 15000 cargo, exceeds prior 10000 white capacity without extra goods"):finish();return
	g.close();await process_frame
	if not ck(await reload_host(),"actual cold role restart with elevated cargo"):finish();return
	g=await gather_host()
	var cold=disk().profile;var rc=g.model.production.state(cold)
	ck(not rc.is_empty() and rc.families["811"].uid==uid and rc.families["840"].uid==cart1.uid and g.model.capacity(cold)==15000 and g.model.cargo_total(g.model.ledger(cold))==15000 and Tools.hold(cold,"812")=="812010","cold original advanced pick and same cart IDs, all cargo exactly retained")
	ck(FileAccess.get_sha256(seed)==sha and prior.wins==1,"genuine old seed byte-identical")
	measures={"slot":ProjectSettings.globalize_path(SLOT),"pick":"811021","pick_effect":121,"actual_job_ms":actual,"cart":"840021","actual_cargo":15000,"old_capacity":10000,"test_batch_units":10000,"pick_uid":uid,"cart_uid":cart1.uid}
	finish()
