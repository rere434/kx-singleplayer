extends "res://tests/equipment_forge_host.gd"
const QSource=preload("res://game/quality_source.gd")
func launch_new()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or not click("创建人物 · 选择原生幻兽"):return false
	var form=view(ui.body,"created");if form==null:return false
	form.name_input.text="雾山";form.name_input.text_changed.emit("雾山")
	return click("冒险开局") and click("核对创建信息") and click("确认新建并保存")
func finish():
	if is_instance_valid(ui):ui.free()
	print("QUALITY_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func open_smith():
	if not click("品质改良 · 装备"):return null
	return ui.body.find_child("QualitySmith",true,false)
func choose(pg,id:String)->bool:
	var ix=pg.ids.find(id)
	if ix<0:return false
	pg.page=ix/40;pg.refresh()
	if pg.cells[ix%40].disabled:return false
	pg.cells[ix%40].pressed.emit();return pg.chosen==id
func run():
	root.size=Vector2i(1120,665);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-quality-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated local adventure"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility test"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and await duel() and disk().profile.gold==72 and open_bag() and click("饰品铺 · 单机试营业"),"real creation, ordinary win and normal jewelry shop"):finish();return
	var shop=null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in n:shop=n;break
	var id="121000";var improved="121001";var gem=QSource.STONE
	if not ck(shop!=null and shop.system.ids.size()==17 and not shop.system.ids.has(improved) and buy_id(shop,id),"ordinary 17-slot shop unchanged, earn and buy base cuff"):finish();return
	shop.back.pressed.emit();var bag_pg=bag()
	if not ck(bag_pg!=null and not bag_pg.wear.disabled,"base cuff wearable"):finish();return
	bag_pg.wear.pressed.emit()
	var before_sim=Sim.new().setup(ui.book);before_sim.start(ui.profile,91);var old=before_sim.units.hero1.atk;var old_dmg=before_sim._damage(before_sim.units.hero1,before_sim.units.enemy1,1.)
	var pg=open_smith()
	if not ck(pg!=null and pg.system.facts.edges.size()==68 and pg.art.diagnostics.Equip_MendBG.loaded and pg.art.diagnostics.Pack_BG.loaded and pg.mend_btn.icon!=null,"17 actual families, 68 consecutive quality edges and correct native panel/button/bag, not level forge"):finish();return
	if not ck(choose(pg,id) and pg.mend_btn.disabled and pg.detail.text.contains("攻击 +10% / +9"),"actual before/after stat shown; without a real stone disabled"):finish();return
	var original=FileAccess.get_file_as_bytes(SLOT)
	pg.buy_btn.pressed.emit();ck(pg.confirm.visible and pg.confirm.text=="确认采购" and FileAccess.get_file_as_bytes(SLOT)==original,"store preview free")
	pg.cancel.pressed.emit();ck(pg.token==0 and FileAccess.get_file_as_bytes(SLOT)==original,"cancel option does not charge")
	pg.buy_btn.pressed.emit();pg.confirm.pressed.emit()
	if not ck(disk().profile.inventory.get(gem)==1 and disk().profile.gold==5 and Gear.worn(ui.profile,"wrist")==id and not pg.mend_btn.disabled,"spent earned 54 on true white jade, no cash involved; actual sufficient bag"):finish();return
	original=FileAccess.get_file_as_bytes(SLOT);pg.mend_btn.pressed.emit();var t=pg.token;var writer=pg.persist_profile
	ck(pg.confirm.visible and pg.confirm.text=="确认改良" and original==FileAccess.get_file_as_bytes(SLOT),"no inventory write during improvement confirmation")
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(pg.status.text.contains("存档失败") and original==FileAccess.get_file_as_bytes(SLOT) and ui.profile.inventory.has(gem) and not pg.system.commit(ui.profile,t,writer).ok,"failed persistence atomic and stale receipt rejected")
	pg.mend_btn.pressed.emit();t=pg.token;pg.confirm.pressed.emit()
	if not ck(pg.chosen==improved and disk().profile.inventory.get(improved)==1 and not disk().profile.inventory.has(id) and not disk().profile.inventory.has(gem) and disk().profile.equipment_slots.wrist==improved and disk().profile.gold==5,"exact item+stone consumed, same level cuff replaced once, no second silver charge"):finish();return
	var done=FileAccess.get_file_as_bytes(SLOT);ck(not pg.system.commit(ui.profile,t,writer).ok and done==FileAccess.get_file_as_bytes(SLOT),"duplicate submit rejected")
	if not ck(click("返回人物背包") and bag().owned.has(improved) and click("返回探索") and await reload_host() and Gear.worn(ui.profile,"wrist")==improved and click("进入斗法"),"actual fresh loader reloads original grade variant and next active battle"):finish();return
	var after=Sim.new().setup(ui.book);after.start(ui.profile,91);var atk=ui.sim.units.hero1.atk;var dmg=after._damage(after.units.hero1,after.units.enemy1,1.)
	if not ck(atk>old and atk==after.units.hero1.atk and dmg>old_dmg and ui.sim.units.hero2.atk==before_sim.units.hero2.atk,"true higher hero attack and matched-seed damage, no phantom teammate buff"):finish();return
	measures={"families":17,"edges":68,"grade_0_atk":old,"grade_1_atk":atk,"same_seed_attack_before":old_dmg,"same_seed_attack_after":dmg,"silver_after":ui.profile.gold}
	if not ck(await auto_win() and click("返回地图"),"post-upgrade regular fight actually ends and returns"):finish();return
	if not ck(open_bag() and click("饰品铺 · 单机试营业"),"revisit ordinary merchant; no new tier on shelf"):finish();return
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in n:shop=n;break
	ck(not shop.resale.preview(ui.profile,improved,1).ok and not shop.resale.preview(ui.profile,gem,1).ok,"improved grade and guaranteed material cannot be recycled for profit")
	finish()
