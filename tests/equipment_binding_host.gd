extends "res://tests/equipment_nimbus_host.gd"
const Bond=preload("res://game/equipment_binding_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_BINDING_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func symbols(ids_to_buy:Array)->bool:
	if not click("杂货商 · 战斗补给"):return false
	var shop=ui.body.find_child("GroceryShop",true,false)
	if shop==null or not shop.system.loaded:return false
	for id in ids_to_buy:
		if shop.system.items.get(id,{}).get("kind")!="binding_symbol" or shop.system.price(id)!=1 or not buy_id(shop,id):return false
	shop.back.pressed.emit();return true
func right_symbol(id:String):
	var b=bag()
	if b==null or not select_bag(id):return null
	var i=b.owned.find(id)%40
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true
	b._right_click(ev,i)
	return ui.body.find_child("EquipmentBinding",true,false)
func binding_page_open():
	if not click("装备绑定 · 原符"):return null
	return ui.body.find_child("EquipmentBinding",true,false)
func pick_bind(pg,id:String)->bool:
	var ix=pg.ids.find(id)
	if ix<0:return false
	pg.page=ix/40;pg.refresh();pg.cells[ix%40].pressed.emit()
	return pg.chosen==id
func use_binding(pg,op:String)->bool:
	var b=pg.bind_btn if op=="bind" else (pg.unbind_btn if op=="unbind" else pg.complete_btn)
	if b.disabled:return false
	b.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();return pg.status.text.begins_with("已保存")
func tuning(seconds:int):
	var f=FileAccess.open(Bond.OVER,FileAccess.WRITE)
	f.store_string(JSON.stringify({"review_seconds":seconds}));f.close()
func real_wait(deadline:int):
	while Bond.now()<deadline:await create_timer(.1).timeout
func choose_sale(shop,id:String)->bool:
	var i=shop.bag_ids.find(id)
	if i<0:return false
	shop.page_index=i/40;shop.refresh();shop.bag_buttons[i%40].pressed.emit()
	return shop.chosen==id and shop.bag_selected
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-binding-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"own M46 exact verified isolated copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var p=disk().profile;var id="110021";var dest="110022";var plain="121030"
	if not ck(int(p.wins)==18 and int(p.gold)==2406 and State.record(p,id).uid==4 and State.record(p,id).nimbus.points==18000 and State.record(p,id).socket.gem2=="8001016" and int(p.inventory[plain])==1,"exact earned predecessor; no binding symbols injected"):finish();return
	if not ck(await start_host() and open_bag(),"cold source host actual equipment"):finish();return
	var money=int(ui.profile.gold)
	if not ck(symbols([Bond.BIND,Bond.UNBIND]) and int(ui.profile.gold)==money-2 and ui.profile.inventory[Bond.BIND]==1 and ui.profile.inventory[Bond.UNBIND]==1,"true ordinary Shop0 Item7/8 original item IDs at price1, units actual purchased"):finish();return
	var saved_pet=ui.profile.pets.get("fixture_seal_413200",{});var clone=ui.profile.duplicate(true);var test_seal=Seal.new();var test_bond=Bond.new()
	if test_seal.setup(external,ui.book,ui.growth.initials) and test_bond.setup(external,ui.book):
		var q=test_seal.quote(clone,"seal","133082","fixture_seal_413200")
		if q.ok and test_seal.commit(clone,q.token,func(_p):return {"ok":true}).ok:
			var b=test_bond.quote(clone,"bind","133082")
			ck(b.ok and test_bond.commit(clone,b.token,func(_p):return {"ok":true}).ok and test_bond.preview(clone,"unbind","133082",Bond.now()).code=="seal" and ui.profile.pets.has("fixture_seal_413200") and ui.profile.inventory[Bond.BIND]==1,"detached existing source-seal fixture tests raw forbidden unbinding; real roster and token untouched")
		else:ck(false,"detached source-seal fixture path")
	else:ck(false,"actual raw seal and binding source loaded in detached test")
	var pg=right_symbol(Bond.BIND);var before=State.record(ui.profile,id).duplicate(true);var stats=model(ui.profile).units.hero1.duplicate(true)
	if not ck(pg!=null and pg.prompt.text.contains("永恒之符") and pg.art.diagnostics.Equip_BG.loaded and pg.art.diagnostics.Pack_BG.loaded and pick_bind(pg,id) and not pg.bind_btn.disabled,"actual original inventory right-click enters reference-backed binding selection"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT);pg.bind_btn.pressed.emit()
	ck(pg.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"reference warm confirmation, no consumption until decision")
	pg.reject.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel binding atomic")
	pg.bind_btn.pressed.emit();var writer=pg.persist_profile;var stale=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"failed writer/repeat no consumption")
	if not ck(use_binding(pg,"bind"),"actual one permanent symbol binds chosen physical piece"):finish();return
	var marked=State.record(disk().profile,id);var stamp=marked.binding.duplicate(true)
	if not ck(marked.uid==before.uid and marked.socket==before.socket and marked.nimbus==before.nimbus and int(marked.wear)==int(before.wear) and int(marked.binding.release_at)==0 and not ui.profile.inventory.has(Bond.BIND) and ui.profile.inventory[Bond.UNBIND]==1,"actual bound UID4 retains original nimbus, two gems, wear and separate unbind symbol"):finish();return
	ck(model(ui.profile).units.hero1.max_mp==stats.max_mp and model(ui.profile).units.hero1.spd==stats.spd and State.protected_id(ui.profile,id),"binding itself does not alter battle stats")
	if not ck(click("返回人物背包"),"return to real quality and addition"):finish();return
	var improve=open_smith()
	if not ck(mend(improve,id,dest) and same_native(State.record(disk().profile,dest).binding,stamp) and State.record(ui.profile,dest).uid==4 and click("返回人物背包"),"true quality enhancement preserves binding on same UID"):finish();return
	var add=open_add()
	if not ck(add_stone(add,dest) and State.record(ui.profile,dest).rank==1 and same_native(State.record(disk().profile,dest).binding,stamp) and State.record(ui.profile,dest).socket.gem=="8001019" and click("返回人物背包"),"actual normal addition to bound equipment preserves marker and both stones"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and State.record(ui.profile,dest).binding.release_at==0 and ui.sim.units.hero1.max_mp==no_charm_gems(dest).max_mp+250 and ui.sim.units.hero1.spd==no_charm_gems(dest).spd+50,"cold original battle and previous two native effects survive binding/quality/addition"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==19 and open_bag(),"actual normal victory while bound; original wear settlement remains"):finish();return
	pg=right_symbol(Bond.UNBIND)
	if not ck(pg!=null and pg.prompt.text.contains("解封之符") and pick_bind(pg,dest) and not pg.unbind_btn.disabled,"right-click actual owned release symbol opens same original selection"):finish();return
	pg.unbind_btn.pressed.emit()
	ck(pg.system.pending.q.delay==432000,"historical default five days, actual source date and configured fixed deadline")
	pg.confirm.pressed.emit()
	var pending=State.record(ui.profile,dest).binding.duplicate(true)
	if not ck(int(pending.release_at)-int(pending.request_at)==432000 and not ui.profile.inventory.has(Bond.UNBIND) and State.protected_id(ui.profile,dest) and pg.complete_btn.disabled and pg.unbind_btn.disabled,"five-day pending record still protected and duplicate request frozen"):finish();return
	if not ck(click("返回人物背包") and symbols([Bond.BIND,Bond.UNBIND]),"buy actual replacement symbols, no auto gift"):finish();return
	pg=right_symbol(Bond.BIND)
	if not ck(pg!=null and pick_bind(pg,dest) and use_binding(pg,"bind") and State.record(ui.profile,dest).binding.request_at==0 and State.record(ui.profile,dest).binding.release_at==0 and not ui.profile.inventory.has(Bond.BIND),"actual re-binding cancels existing pending audit, consumes new original eternal symbol"):finish();return
	if not ck(click("返回人物背包"),"return before test-only short review"):finish();return
	tuning(2)
	pg=right_symbol(Bond.UNBIND)
	if not ck(pg!=null and pick_bind(pg,dest) and use_binding(pg,"unbind"),"actual request with explicit isolated two-second setting, no production override"):finish();return
	var notice=State.record(disk().profile,dest).binding;var deadline=int(notice.release_at)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Bond.OVER))
	ck(deadline-int(notice.request_at)==2 and Bond.config().review_seconds==432000 and State.protected_id(ui.profile,dest),"deadline remains request-time policy despite restore default")
	await real_wait(deadline)
	if not ck(click("返回人物背包") and not State.record(ui.profile,dest).has("binding") and State.record(ui.profile,dest).uid==4 and State.record(ui.profile,dest).nimbus.points==18000 and State.record(ui.profile,dest).rank==1 and State.record(ui.profile,dest).socket.gem2=="8001016","actual automatic due finalization via equipment entry, no extra symbol, all enhancements retained"):finish();return
	# Separate plain source spare verifies binding itself, not preexisting gems,
	# blocks actual ordinary resale. Afterwards one physical item is sold normally.
	if not ck(click("饰品铺 · 单机试营业"),"real resale source view"):finish();return
	var shop=merchant()
	if not ck(choose_sale(shop,plain) and not shop.sell.disabled,"actual unmarked ordinary spare is sellable before binding"):finish();return
	shop.back.pressed.emit()
	if not ck(symbols([Bond.BIND,Bond.UNBIND]),"actual two original symbols for plain spare"):finish();return
	pg=right_symbol(Bond.BIND)
	if not ck(pg!=null and pick_bind(pg,plain) and use_binding(pg,"bind") and State.record(ui.profile,plain).has("binding") and State.record(ui.profile,plain).rank==0,"plain physical gear receives only binding marker"):finish();return
	var plain_uid=int(State.record(ui.profile,plain).uid)
	if not ck(click("返回人物背包") and click("饰品铺 · 单机试营业"),"actual NPC ordinary recovery view after bind"):finish();return
	shop=merchant()
	if not ck(choose_sale(shop,plain) and shop.sell.disabled and not shop.resale.preview(ui.profile,plain,1).ok,"binding alone blocks ordinary actual resale; no lost gear"):finish();return
	shop.back.pressed.emit();tuning(2);pg=right_symbol(Bond.UNBIND)
	if not ck(pg!=null and pick_bind(pg,plain) and use_binding(pg,"unbind"),"plain gear enters timed pending review with actual release symbol"):finish();return
	var until=int(State.record(ui.profile,plain).binding.release_at)
	ck(State.protected_id(ui.profile,plain) and not State.pure_wear(ui.profile,plain),"ordinary protection remains until safe completion")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Bond.OVER));await real_wait(until)
	if not ck(click("返回人物背包") and not State.record(ui.profile,plain).has("binding") and int(State.record(ui.profile,plain).uid)==plain_uid and State.pure_wear(ui.profile,plain) and click("饰品铺 · 单机试营业"),"actual matured plain mark retains physical UID as zero wear, now ordinary recoverable"):finish();return
	shop=merchant()
	if not ck(choose_sale(shop,plain) and not shop.sell.disabled,"actual recovered after unbind, not falsely blocked"):finish();return
	var earned=int(shop.resale.unit_price(plain));var gold=int(ui.profile.gold)
	shop.sale_qty.value=1;shop.sell.pressed.emit();shop.sale_confirm.pressed.emit()
	if not ck(not disk().profile.inventory.has(plain) and State.record(ui.profile,plain).is_empty() and int(ui.profile.gold)==gold+earned,"actual sale only after matured binding removed, no duplicate UID, paid tracked amount"):finish();return
	shop.back.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and not State.record(ui.profile,dest).has("binding") and State.record(ui.profile,dest).uid==4 and not ui.profile.inventory.has(plain),"cold persisted bindings cleared, former protected item sold, main UID4 and enhancements remain"):finish();return
	measures={"from":id,"to":dest,"uid":4,"new_rank":1,"nimbus":18000,"review_default_seconds":432000,"isolated_short_review_seconds":2,"ordinary_plain_uid":plain_uid,"resale_silver":earned,"real_next_wins":ui.profile.wins}
	finish()
