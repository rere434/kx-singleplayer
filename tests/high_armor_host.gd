extends "res://tests/full_gear_addition_host.gd"
# Real host controls and atomic save; only the initial test level/funds are
# accelerated in this isolated fixture. All equipment and stones are purchased
# and applied using the actual gameplay pages.
const Disk=preload("res://app/persistence.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("HIGH_ARMOR_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func buy_inlay(pg,id,gem:String,hole:int=1)->bool:
	if not choose(pg,id) or not set_gem(pg,gem):return false
	if hole==2:pg.second_slot.pressed.emit()
	return perform(pg,pg.gem_button) and perform(pg,pg.inlay_button)
func buy_own_robe(shop,id:String)->bool:
	var ix=shop.shelf_ids().find(id)
	if ix<0:return false
	shop.shelf_buttons[ix].pressed.emit()
	if shop.chosen!=id or shop.buy.disabled:return false
	shop.buy.pressed.emit();shop.confirm.pressed.emit()
	return shop.last_bought==id
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-high-armor-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"strictly isolated fresh host"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility test"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new() and await duel() and FileAccess.file_exists(SLOT),"actual formal Shura and first ordinary victory"):finish();return
	var fixture=disk()
	if not ck(int(fixture.profile.wins)==1 and int(fixture.profile.created_role.school_id)==3,"real first-winner original identity"):finish();return
	# Explicit high-level scenario fixture, not a naturally earned high-level campaign.
	ui.free();ui=null;await process_frame
	fixture.profile.level=130;fixture.profile.gold=30000
	if not ck(Disk.write_json(SLOT,fixture).ok and await start_host() and open_bag() and click("服装商 · 门派衣服"),"isolated level130/30000 silver fixture, actual original clothes shop"):finish();return
	var id="133030";var graded="133031";var next="133041";var shop=merchant()
	if not ck(shop!=null and shop.system.ids.size()==24 and buy_own_robe(shop,id) and buy_own_robe(shop,id) and ui.profile.inventory[id]==2 and not shop.system.items.has("133040"),"actual two ordinary Lv60 robes bought, never fake high shelf"):finish();return
	shop.back.pressed.emit()
	if not ck(select_bag(id) and not bag().wear.disabled,"actual original Lv60 robe selectable"):finish();return
	bag().wear.pressed.emit()
	var pg=open_socket()
	if not ck(choose(pg,id) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and buy_inlay(pg,id,"8001013") and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and buy_inlay(pg,id,"8001021",2) and click("返回人物背包"),"two purchased real holes and +500 life, +500 mana"):finish();return
	var add=open_add()
	if not ck(add!=null and add_stone(add,id) and State.record(ui.profile,id).rank==1 and click("返回人物背包"),"one genuine paid original +1 addition on that physical robe"):finish();return
	if not ck(click("返回探索") and await duel() and open_bag(),"true victory adds ordinary wear to marked robe"):finish();return
	var original=State.record(ui.profile,id).duplicate(true)
	var smith=open_smith()
	if not ck(mend(smith,id,graded) and same_marker(State.record(ui.profile,graded),original) and click("返回人物背包"),"earned-fixture paid quality1 transaction preserves exact physical record"):finish();return
	var base=model(ui.profile).units.hero1.duplicate(true)
	var f=open_forge()
	if not ck(f!=null and f.system.advanced_routes.size()==1720 and f.diagnostics.Equip_UpgradeBG.loaded and f.diagnostics.Pack_BG.loaded and select_id(f,graded) and f.upgrade.disabled and f.buy_stone.visible and not f.buy_stone.disabled and f.name_note.text=="强化斑斓石","actual reference upgrade panel, original item entrance and stone gate"):finish();return
	var cash=int(ui.profile.gold);var before=FileAccess.get_file_as_bytes(SLOT)
	f.buy_stone.pressed.emit();ck(f.confirm.visible and f.token>0 and FileAccess.get_file_as_bytes(SLOT)==before,"stone confirmation preview has no write")
	f.cancel.pressed.emit();ck(f.token==0 and FileAccess.get_file_as_bytes(SLOT)==before,"cancel actual UI leaves all unchanged")
	f.buy_stone.pressed.emit();f.confirm.pressed.emit()
	if not ck(int(ui.profile.gold)==cash-120 and f.system.stone_stock(disk().profile)==1 and not f.upgrade.disabled,"actual paid strengthened stone and target now enabled"):finish();return
	before=FileAccess.get_file_as_bytes(SLOT);f.upgrade.pressed.emit();var token=f.token;var writer=f.persist_profile
	f.persist_profile=func(_p):return {"ok":false}
	f.confirm.pressed.emit();f.persist_profile=writer
	ck(before==FileAccess.get_file_as_bytes(SLOT) and not f.system.commit(ui.profile,token,writer).ok,"failed writer and duplicate confirmation can't consume")
	f.upgrade.pressed.emit();f.confirm.pressed.emit()
	if not ck(f.latest==next and ui.book.armor.worn(ui.profile,"robe")==next and same_marker(State.record(disk().profile,next),original) and disk().profile.inventory[id]==1 and f.system.stone_stock(disk().profile)==0 and int(disk().profile.gold)==cash-120,"real Lv60→80 UI transaction, exact original item state/remainder preserved"):finish();return
	for i in range(4):
		var dest=str(int(next)+10)
		if not ck(select_id(f,next) and f.upgrade.disabled and not f.buy_stone.disabled,"next exact high edge waits for stone"):finish();return
		f.buy_stone.pressed.emit();f.confirm.pressed.emit();f.upgrade.pressed.emit();f.confirm.pressed.emit()
		if not ck(f.latest==dest and same_marker(State.record(disk().profile,dest),original) and ui.book.armor.worn(ui.profile,"robe")==dest,"real paid original next high grade-preserving stage "+dest):finish();return
		next=dest
	if not ck(next=="133081" and f.system.target(next)=="133091" and int(ui.profile.gold)==cash-600 and click("返回人物背包") and select_bag(next) and bag().detail.text.contains("品质1") and bag().detail.text.contains("追加+1") and bag().detail.text.contains("生命上限 +500") and bag().detail.text.contains("法力上限 +500"),"five actual stones bought and consumed, Lv130 exact checkpoint UI detail"):finish();return
	if not ck(click("返回探索") and await reload_host() and ui.book.armor.worn(ui.profile,"robe")==next and click("进入斗法"),"cold host reload and actual ordinary battle"):finish();return
	var cold=ui.sim.units.hero1.duplicate(true);var plain=no_gems(next).units.hero1
	if not ck(cold.def>base.def and cold.max_hp==plain.max_hp+500 and cold.max_mp==plain.max_mp+500 and State.record(ui.profile,next).uid==original.uid and State.record(ui.profile,next).rank==1 and await auto_win() and click("返回地图"),"real high grade battle defense increases; exact dual gems, original UID/+1, victory"):finish();return
	measures={"fixture_level":130,"fixture_silver":30000,"wins":ui.profile.wins,"source":"133031","dest":next,"def_before":base.def,"def_after":cold.def,"uid":original.uid,"wear_before":original.wear,"wear_after":State.wear_lost(ui.profile,next),"actual_stones":5,"gold_spent_on_high_forge":600,"ordinary_spare":disk().profile.inventory[id]}
	finish()
