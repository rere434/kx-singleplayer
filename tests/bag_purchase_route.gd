extends "res://tests/school_created_host.gd"
const Weapon=preload("res://game/iron_weapon.gd")
func bag():
	for b in ui.body.find_children("*","VBoxContainer",true,false):
		if b.has_method("_set_model"):return b
	return null
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-bag-route-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated no prior slot"):done();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference"):done();return
	var baseline="--observe-old" in OS.get_cmdline_user_args()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec()+50000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"fresh actual creation"):done();return
	var f=form(ui.body)
	f.school_buttons[1].pressed.emit();f.body_buttons[0].pressed.emit();f.name_input.text="问药";f.name_input.text_changed.emit("问药")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and disk().profile.created_role.name=="问药","Shushan female saved"):done();return
	if not ck(click("进入斗法") and ui.sim.units.hero1.name=="问药" and click("自动 / 手动"),"ordinary battle of created character"):done();return
	var turns=0
	while ui.sim.result=="" and turns<110:ui.auto_t.timeout.emit();turns+=1;await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.gold==72 and click("返回地图"),"new character really won 72"):done();return
	# This optional private form of the normal save (before shopping) is for identical visual replay.
	if "--keep-earned-visual-copy" in OS.get_cmdline_user_args():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SLOT),h.path_join("earned.json"))
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("杂货商 · 战斗补给"),"actual grocery menu"):done();return
	var s=ui.body.find_child("GroceryShop",true,false)
	if not ck(s.system.loaded,"original table for shop"):done();return
	for i in [0,3,3]:
		s.shelf_buttons[i].pressed.emit();s.buy.pressed.emit();s.confirm.pressed.emit()
	if not ck(ui.profile.gold==36 and disk().profile.inventory.get("1000000")==1 and disk().profile.inventory.get("1001000")==2,"3 verified purchased copies, 18+9+9 silver"):done();return
	# Browse something else, then cancel its quote: these must not appear as the last acquisition.
	s.shelf_buttons[0].pressed.emit();s.buy.pressed.emit();s.cancel.pressed.emit()
	if not baseline:
		var good=s.persist_profile;s.persist_profile=func(_p):return {"ok":false}
		s.buy.pressed.emit();s.confirm.pressed.emit();s.persist_profile=good
		ck(s.last_bought=="1001000" and ui.profile.gold==36 and disk().profile.gold==36,"failed save cannot create or replace last successful receipt")
	s.back.pressed.emit();var pg=bag()
	if not ck(pg!=null and pg._icon("1000000")!=null and pg._icon("1001000")!=null,"real DDS item icons in equipment view"):done();return
	stations.append({"turns":turns,"last_bought":"1001000","selected_after_return":pg.selected,"detail":pg.detail.text,"balance":pg.silver.text,"bag":ui.profile.inventory.duplicate()})
	if not baseline:
		ck(pg.selected=="1001000" and pg.detail.text.contains("回灵药") and pg.detail.text.contains("×2") and pg.detail.text.contains("法力"),"back on purchased actual medicine and its effect")
		var idx:=int(pg.owned.find("1001000"))
		ck(idx>=0 and pg.quantities[idx].text=="2" and pg.receipt_note.visible and pg.receipt_note.text.contains("共 2") and pg.receipt_note.text.contains("回灵药"),"distinct transient purchase marker and real total")
		pg.cells[pg.owned.find("1000000")].pressed.emit()
		ck(pg.selected=="1000000" and not pg.receipt_note.visible and pg.detail.text.contains("生命"),"manual choice dismisses purchase receipt, preserves quantities")
	if not baseline:
		if not ck(click("杂货商 · 战斗补给"),"start new shop visit"):done();return
		s=ui.body.find_child("GroceryShop",true,false);s.shelf_buttons[3].pressed.emit();s.buy.pressed.emit();s.cancel.pressed.emit();s.back.pressed.emit();pg=bag()
		ck(not pg.receipt_note.visible and disk().profile.gold==36,"leaving without purchase never shows an invented new item")
	var c=pg.iron_counter
	if not ck(c!=null and not c.order.disabled,"source-verified native body1 iron sword"):done();return
	c.order.pressed.emit();c.confirm.pressed.emit()
	if not ck(disk().profile.gold==5 and disk().profile.inventory.get(Weapon.ID)==1 and pg.selected==Weapon.ID and Weapon.hand(ui.profile)=="","31 paid but not automatically worn"):done();return
	pg.wear.pressed.emit()
	ck(Weapon.hand(ui.profile)==Weapon.ID and disk().profile[Weapon.KEY]==Weapon.ID,"equip sword from actual bag, persist")
	ck(pg.model_evidence.get("parts",[]).any(func(pp):return str(pp.path)=="c3/weapon/420000"),"actual sword mesh attached")
	if not ck(click("返回探索") and await reload_host() and ui.profile.gold==5 and Weapon.hand(ui.profile)==Weapon.ID and click("幻兽与装备") and click("装备与战利品"),"restart preserves geld, medicines, equipment"):done();return
	pg=bag()
	if not baseline:ck(not pg.receipt_note.visible,"purchase marker not saved across restart")
	stations.append({"gold_after_blade":ui.profile.gold,"right_hand":Weapon.hand(ui.profile),"saved_quantity":ui.profile.inventory.get("1001000")})
	done()
