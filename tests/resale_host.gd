extends "res://tests/ordinary_capture_host.gd"
const Gear=preload("res://game/accessory_catalog.gd")
const Wear=preload("res://game/local_armor.gd")
const Sale=preload("res://game/ordinary_resale.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("RESALE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"example":measures}));quit(0 if failures.is_empty() else 1)
func bag():
	for b in ui.body.find_children("*","VBoxContainer",true,false):
		if b.has_method("_set_model"):return b
	return null
func shop_page():
	for b in ui.body.find_children("*","VBoxContainer",true,false):
		if "resale" in b and "bag_buttons" in b:return b
	return null
func open_bag()->bool:return click("幻兽与装备") and click("装备与战利品")
func choose_bag(pg,id:String)->bool:
	var i=pg.owned.find(id)
	if i<0:return false
	pg.cells[i%40].pressed.emit();return pg.selected==id
func select_owned(s,id:String)->bool:
	var i=s.bag_ids.find(id)
	if i<0:return false
	s.page_index=i/40;s.refresh();s.bag_buttons[i%40].pressed.emit();return s.chosen==id and s.bag_selected
func buy_id(s,id:String)->bool:
	var i=s.shelf_ids().find(id)
	if i<0:return false
	s.shelf_buttons[i].pressed.emit()
	if s.buy.disabled:return false
	s.buy.pressed.emit();s.confirm.pressed.emit();return s.last_bought==id
func sale_do(s,id:String,qty:int)->bool:
	if not select_owned(s,id):return false
	s.sale_qty.value=qty
	if s.sell.disabled:return false
	s.sell.pressed.emit()
	if not s.sale_confirm.visible:return false
	var before=int(ui.profile.inventory[id]);var gold=int(ui.profile.gold);var unit=s.resale.unit_price(id)
	s.sale_confirm.pressed.emit()
	return int(ui.profile.inventory.get(id,0))==before-qty and int(ui.profile.gold)==gold+unit*qty
func duel()->bool:return click("进入斗法") and await auto_win() and click("返回地图")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-resale-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated account only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new(),"actual named character"):finish();return
	for i in 3:
		if not ck(await duel(),"normal victory "+str(i+1)):finish();return
	var id="110010"
	if not ck(int(ui.profile.gold)==216 and int(ui.profile.inventory[id])==3 and open_bag(),"3 actual ordinary victories and 3 water charms"):finish();return
	var pg=bag()
	if not ck(choose_bag(pg,id) and not pg.wear.disabled,"choose actual earned charm"):finish();return
	pg.wear.pressed.emit()
	if not ck(Gear.worn(ui.profile,"charm")==id and click("饰品铺 · 单机试营业"),"wear then open original shop"):finish();return
	var s=shop_page();var pro=disk().profile
	if not ck(s!=null and s.resale.allowed.size()==17 and select_owned(s,id) and s.sell.disabled and s.sale_hint.text.contains("佩戴"),"17 exact items, original equipped same-ID stack protected"):finish();return
	s.sell.pressed.emit();ck(s.sale_token==0 and disk().profile==pro,"attempt even programmatic disabled click doesn't sell worn stack")
	s.back.pressed.emit();pg=bag()
	if not ck(choose_bag(pg,id) and not pg.clear_wear.disabled,"real gear UI selection for removal"):finish();return
	pg.clear_wear.pressed.emit()
	if not ck(Gear.worn(ui.profile,"charm")=="" and click("饰品铺 · 单机试营业"),"real unequip then same merchant"):finish();return
	s=shop_page()
	if not ck(select_owned(s,id) and s.sale_row.visible and s.resale.unit_price(id)==29,"actual water charm buy59 silver, local recovery29, right bag selection"):finish();return
	s.sale_qty.value=2;s.sell.pressed.emit()
	var stamp=s.sale_token;var raw=FileAccess.get_file_as_bytes(SLOT)
	ck(stamp>0 and s.sale_confirm.visible and s.sale_hint.text.contains("共收 58 银") and FileAccess.get_file_as_bytes(SLOT)==raw,"select amount2 quote58, no unsettled mutation")
	s.sale_cancel.pressed.emit()
	ck(not s.resale.commit(ui.profile,stamp,s.persist_profile).ok and raw==FileAccess.get_file_as_bytes(SLOT),"cancelled quote cannot be paid")
	s.sale_qty.value=2;s.sell.pressed.emit();var real_writer=s.persist_profile
	s.persist_profile=func(_p):return {"ok":false}
	s.sale_confirm.pressed.emit()
	s.persist_profile=real_writer
	ck(s.status.text.contains("写入失败") and raw==FileAccess.get_file_as_bytes(SLOT) and int(ui.profile.gold)==216 and int(ui.profile.inventory[id])==3,"actual refused save preserves exact loot and purse")
	s.sale_qty.value=2;s.sell.pressed.emit();stamp=s.sale_token;s.sale_confirm.pressed.emit()
	if not ck(int(disk().profile.gold)==274 and int(disk().profile.inventory[id])==1 and s.status.text.contains("收入58"),"commit actual loot quantity2 exactly once"):finish();return
	var after=FileAccess.get_file_as_bytes(SLOT)
	ck(not s.resale.commit(ui.profile,stamp,s.persist_profile).ok and after==FileAccess.get_file_as_bytes(SLOT),"repeated confirmation rejected")
	if not ck(buy_id(s,id) and int(ui.profile.gold)==215 and int(ui.profile.inventory[id])==2 and sale_do(s,id,1),"actual buy then resell of same source item"):finish();return
	ck(int(ui.profile.gold)==244 and int(ui.profile.inventory[id])==1,"buy-sell loop costs30; no free profit")
	s.back.pressed.emit();pg=bag()
	if not ck(click("返回探索") and await reload_host() and int(ui.profile.gold)==244 and int(ui.profile.inventory[id])==1 and open_bag() and click("杂货商 · 战斗补给"),"cold load first saved proceeds, normal medicine shop"):finish();return
	s=shop_page();var med="1001000";var red="1000000"
	if not ck(s.resale.allowed.size()==6 and buy_id(s,med) and buy_id(s,med) and buy_id(s,red),"two blue and one red actual source medicines bought"):finish();return
	ck(s.resale.unit_price(med)==4 and s.resale.unit_price(red)==9 and not s.resale.allowed.has("2010014"),"verified ordinary six meds; no talisman/quest/egg sale")
	if not ck(sale_do(s,med,2) and not ui.profile.inventory.has(med) and int(ui.profile.gold)==216 and int(ui.profile.inventory[red])==1,"grocery sale amount2 actually removes emptied stack, refunds8, leaves red intact"):finish();return
	ck(not s.resale.preview(ui.profile,med,1).ok,"cannot re-sell an exhausted stack")
	if not ck(buy_id(s,med) and int(ui.profile.gold)==207 and int(ui.profile.inventory[med])==1,"real buy of replenishment after sale"):finish();return
	s.back.pressed.emit()
	if not ck(click("防具商 · 鞋与腰带"),"ordinary armor vendor opened from actual bag"):finish();return
	s=shop_page();var boot="181000"
	if not ck(s.resale.allowed.size()==16 and buy_id(s,boot) and buy_id(s,boot),"two original defense boots actually purchased"):finish();return
	s.back.pressed.emit();pg=bag()
	if not ck(pg.selected==boot and not pg.wear.disabled,"select purchased original armor"):finish();return
	pg.wear.pressed.emit()
	if not ck(ui.profile[Wear.KEY].boots==boot and click("防具商 · 鞋与腰带"),"actual armor worn"):finish();return
	s=shop_page();ck(select_owned(s,boot) and s.sell.disabled and s.sale_hint.text.contains("佩戴"),"worn armor cannot be sold even with spare identical")
	s.back.pressed.emit();pg=bag()
	if not ck(choose_bag(pg,boot) and not pg.clear_wear.disabled,"actual armor removal control"):finish();return
	pg.clear_wear.pressed.emit()
	if not ck(click("防具商 · 鞋与腰带"),"return to merchant with unworn armor"):finish();return
	s=shop_page()
	if not ck(sale_do(s,boot,1) and int(ui.profile.gold)==160 and int(ui.profile.inventory[boot])==1 and not ui.profile[Wear.KEY].has("boots"),"one of two unworn boots sold at15, other preserved"):finish();return
	s.back.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and int(ui.profile.gold)==160 and int(ui.profile.inventory[boot])==1 and int(ui.profile.inventory[med])==1 and Gear.worn(ui.profile,"charm")=="" and not ui.profile[Wear.KEY].has("boots"),"cold load all real inventory and no hidden equipped item"):finish();return
	measures={"wins":ui.profile.wins,"post_sale_gold":ui.profile.gold,"reward_charm_sale_qty":2,"reward_charm_unit":29,"medicine_unit":4,"armor_unit":15,"remaining":ui.profile.inventory.duplicate()}
	if not ck(open_bag() and click("饰品铺 · 单机试营业"),"reopen for ordinary new purchase"):finish();return
	s=shop_page()
	if not ck(buy_id(s,id) and int(disk().profile.gold)==101 and int(disk().profile.inventory[id])==2,"saved proceeds actually fund same original purchase"):finish();return
	s.back.pressed.emit()
	if not ck(click("服装商 · 门派衣服"),"existing same-role clothing counter"):finish();return
	s=shop_page();var school=int(ui.profile.created_role.school_id);var robe=str(130+school)+"000";var other=str(130+(2 if school==1 else 1))+"000"
	var fixture=ui.profile.duplicate(true);fixture.inventory[other]=1
	ck(s.resale.allowed.size()==24 and not s.resale.preview(fixture,other,1).ok,"24 original clothing entries, mismatched school cannot use resale")
	if not ck(buy_id(s,robe),"buy legitimate own school clothing"):finish();return
	s.back.pressed.emit();pg=bag()
	if not ck(pg.selected==robe and not pg.wear.disabled,"own school attire actually in normal bag"):finish();return
	pg.wear.pressed.emit()
	if not ck(ui.profile[Wear.KEY].robe==robe and click("服装商 · 门派衣服"),"actual worn clothing and normal store"):finish();return
	s=shop_page();ck(select_owned(s,robe) and s.sell.disabled,"raw worn clothing also safe")
	s.back.pressed.emit();pg=bag()
	if not ck(choose_bag(pg,robe) and not pg.clear_wear.disabled,"ordinary attire unequip control"):finish();return
	pg.clear_wear.pressed.emit()
	if not ck(click("服装商 · 门派衣服"),"return to clothing shop"):finish();return
	s=shop_page();var old_gold=int(ui.profile.gold);var cloth_quota=s.resale.unit_price(robe)
	if not ck(sale_do(s,robe,1) and int(disk().profile.gold)==old_gold+cloth_quota and not ui.profile.inventory.has(robe),"own school genuine unworn clothing recycles atomically"):finish();return
	s.back.pressed.emit()
	ck(click("返回探索") and await reload_host() and not disk().profile.inventory.has(robe) and int(ui.profile.gold)==old_gold+cloth_quota,"clothing final sale durable")
	measures["robe_id"]=robe;measures["robe_unit"]=cloth_quota;measures["final_gold"]=ui.profile.gold
	finish()
