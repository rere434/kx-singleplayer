extends "res://tests/adventure_first_pet.gd"
const Incense=preload("res://game/avoid_incense.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("AVOID_INCENSE "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func open_shop():
	if not click("幻兽与装备") or not click("装备与战利品") or not click("杂货商 · 战斗补给"):return null
	return ui.find_child("GroceryShop",true,false)
func host_panel():
	return ui.world_view.find_child("AvoidIncenseHost",true,false) if ui.screen=="world" else null
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-incense-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated fresh real role"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference"):finish();return
	if not ck(await new_adventure() and click("进入斗法") and await auto_win() and click("返回地图") and int(ui.profile.gold)==72,"actual ordinary first win funds the source item"):finish();return
	var m=Incense.new()
	if not ck(m.prepare(ui.source) and m.facts.status_id==7 and m.facts.price==5000 and m.settings.duration_seconds==900 and m.settings.level_gap==10,"real item/status/ANI proof: "+m.why):finish();return
	var shop=open_shop()
	if not ck(shop!=null and shop.system.loaded and shop.system.ids[9]==Incense.ID and shop.system.price(Incense.ID)==50 and shop.system.items[Incense.ID].stack==5,"real shop0 ninth zero-based slot, original 5000/local50, stack5"):finish();return
	shop.shelf_buttons[9].pressed.emit()
	if not ck(not shop.buy.disabled,"original incense now buys normally"):finish();return
	shop.buy.pressed.emit();shop.cancel.pressed.emit();ck(disk().profile.gold==72 and not disk().profile.inventory.has(Incense.ID),"cancel quote no debit")
	shop.buy.pressed.emit();shop.confirm.pressed.emit()
	if not ck(disk().profile.gold==22 and disk().profile.inventory.get(Incense.ID,0)==1,"real purchase saved 50 silver and one item"):finish();return
	shop.back.pressed.emit();await process_frame
	var ep=null
	for v in ui.body.find_children("*","VBoxContainer",true,false):
		if v.has_method("_set_model"):ep=v;break
	if not ck(ep!=null and ep.owned.has(Incense.ID),"real backpack includes source item"):finish();return
	ep.show_purchase(Incense.ID)
	var i=ep.owned.find(Incense.ID)%40
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;ep._right_click(ev,i)
	await process_frame
	var h=host_panel()
	if not ck(h!=null and h.opened and h.mode=="use","bag right click real world use confirm"):finish();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("save test lock");lock.close()
	var before=disk().duplicate(true)
	h.confirm.pressed.emit()
	ck(disk()==before and ui.profile.inventory[Incense.ID]==1 and not ui.profile.has(Incense.KEY),"failed atomic write does not debit or create status")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	h.confirm.pressed.emit();await process_frame
	var p=disk().profile;var recorded=p.get(Incense.KEY,{})
	if not ck(not p.inventory.has(Incense.ID) and recorded.get("expires",0)-recorded.get("started",0)==900 and h.caption.visible and h.lower.visible and typeof(h.lower)==TYPE_OBJECT and h.lower is TextureButton,"actual consume once and real lower cancellation DDS; exact 15min ledger"):finish();return
	var proof=FileAccess.open("user://incense-active-verified.json",FileAccess.WRITE);proof.store_buffer(FileAccess.get_file_as_bytes(SLOT));proof.close()
	var dup=p.duplicate(true);dup.inventory[Incense.ID]=1
	var t=int(recorded.started)
	ck(not m.use(dup,t).ok and m.status(p,t+900).remain==0 and not m.status(p,t-1).ok,"no unverified stacking, expires after 900, rollback below activation rejected")
	var c=ui.local_auto_patrol;c.button.pressed.emit()
	if not ck(not c.active and c.why.contains("等级未证"),"actual empty-level source cannot pretend original levels: conservative auto patrol stops"):finish();return
	var marker=ui.world_view.find_child("LocalPatrol",true,false)
	marker.flip()
	var limit=Time.get_ticks_msec()+12000
	while marker.busy and Time.get_ticks_msec()<limit:await process_frame
	ck(not marker.enabled and marker.warning.contains("等级未证"),"optional player patrol auto-discovery also stopped")
	# Real explicit ordinary challenge remains possible under active incense.
	if not ck(click("进入斗法") and await auto_win() and click("返回地图"),"manual ordinary battle works normally under active status"):finish();return
	p=disk().profile
	if not ck(p.wins==2 and p.gold==94 and p[Incense.KEY]==recorded,"manual battle gold reward unmodified; same incense ledger"):finish();return
	# The optional threshold uses explicit local configured levels, never unknown original monster table columns.
	var f=FileAccess.open(Incense.LOCAL,FileAccess.WRITE)
	var level=int(p.level)
	f.store_string(JSON.stringify({"offline_monster_levels":{"300800":level+10,"412600":level+10}}));f.close()
	var low=Incense.new();ck(low.prepare(ui.source) and low.rule(p,["300800","412600"],t).kind=="protected","configured exactly +10 dark encounter still protected")
	f=FileAccess.open(Incense.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"offline_monster_levels":{"300800":level+11,"412600":level+10}}));f.close()
	var high=Incense.new();ck(high.prepare(ui.source) and high.rule(p,["300800","412600"],t).kind=="high" and not high.rule(p,["300800","412600"],t).blocked,"configured +11 bypasses, not original levels")
	c=ui.local_auto_patrol;c.button.pressed.emit()
	ck(c.active and c.mode=="walking","actual high-level exception lets user initiate auto patrol")
	if c.active:c.stop("test manual stop")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Incense.LOCAL))
	# Ensure current walk has actually stopped before cold save.
	limit=Time.get_ticks_msec()+5000
	while ui.world_view.state().steps_left>0 and Time.get_ticks_msec()<limit:await process_frame
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	limit=Time.get_ticks_msec()+95000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<limit:await process_frame
	var opened=false
	for btn in ui.body.find_children("*","Button",true,false):
		if btn.text.begins_with("进入地图") and not btn.disabled and btn.is_visible_in_tree():btn.pressed.emit();opened=true;break
	await process_frame;await process_frame
	h=host_panel()
	if not ck(opened and h!=null and h.lower.visible and h.plan.status(ui.profile,Incense.Rest.now()).remain>0 and ui.profile[Incense.KEY]==recorded,"cold reload exact source status/time/token still active; patrol starts off"):finish();return
	h.lower.pressed.emit();ck(h.opened and h.mode=="extinguish","original functional lower-right button opens actual extinguish confirmation")
	h.close();ck(disk().profile[Incense.KEY]==recorded,"cancel extinguish leaves status active")
	h.lower.pressed.emit();h.confirm.pressed.emit();await process_frame
	if not ck(not h.caption.visible and disk().profile[Incense.KEY].extinguished>=t and not disk().profile.inventory.has(Incense.ID) and disk().profile.gold==94,"extinguish atomic save; neither refund nor additional rewards"):finish();return
	c=ui.local_auto_patrol;c.button.pressed.emit();ck(c.active,"actual auto patrol can start after extinguish")
	if c.active:c.stop("test end")
	measures={"price_source":5000,"price_local":50,"duration":900,"max_level_gap":10,"status_id":7,"wins":disk().profile.wins,"silver":disk().profile.gold,"natural_status_art":h.native_status,"remaining_when_extinguished":0}
	finish()
