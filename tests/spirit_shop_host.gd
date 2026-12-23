extends "res://tests/school_support_host.gd"
const Mall=preload("res://game/local_spirit_shop.gd")
const Pot=preload("res://game/double_experience_potion.gd")
const State=preload("res://game/addition_state.gd")
const XP=preload("res://game/experience_progression.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SPIRIT_HOST "+JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func write_opt(path:String,data:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(data));f.close()
func shop():
	return ui.body.find_child("SpiritShop",true,false)
func buy(pg,id:String)->bool:
	pg.inspect(id)
	var confirm=pg.modal.find_child("ConfirmSpiritBuy",true,false)
	if confirm==null or confirm.disabled:return false
	confirm.pressed.emit()
	return pg.last_bought==id
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-spirit-shop-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh formal role slot"):done();return
	# Keep production Lv50 eligibility; test only guaranteed offer and day budget.
	write_opt("user://rules.local.json",{"level_xp":1})
	write_opt(Mall.LOCAL,{"chance_pct":100,"award":200,"daily_cap":200})
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var t=Time.get_ticks_msec()+120000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source startup and normal creator"):done();return
	var frm=form(ui.body);frm.school_buttons[6].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="灵石真修";frm.name_input.text_changed.emit("灵石真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and Mall.ledger(ui.profile).balance==0,"actual avatar, no starting currency"):done();return
	if not ck(await earn() and ui.profile.level==58 and Mall.ledger(disk().profile).balance==0,"actual Lv13 victory below field requirement no spirit award"):done();return
	if not ck(await earn() and ui.profile.level==103 and Mall.ledger(disk().profile).balance==200 and ui.profile.gold==144,"second actual ordinary source battle triggers earned-only currency"):done();return
	if not ck(click("灵石商店"),"actual world toolbar original mall entry"):done();return
	var pg=shop();await process_frame;await process_frame
	if not ck(pg!=null and pg.native_background and pg.model.goods.size()==431 and pg.model.categories.size()==26,"original 5670 mall background, full 431 distinct goods and 26 categories: "+(pg.model.why if pg!=null else "no page")):done();return
	var supported=[]
	for id in pg.model.goods:
		if pg.model.goods[id].route!="":supported.append(id)
	print("SPIRIT_LIVE ",JSON.stringify(supported))
	if not ck(pg.model.goods[Pot.LARGE_ID].route=="potion" and pg.model.goods[Pot.LARGE_ID].price==29 and pg.model.goods[State.PACK].price==12 and pg.model.goods[State.PACK].route=="addition" and pg.model.goods["8001020"].route=="socket" and pg.model.goods["8001020"].price==56,"exact original listed prices and consumers; original 1h separate ID"):done();return
	ck(pg.model.goods["8001002"].route=="" and not pg.model.goods.has("8003030"),"unimplemented power stat and absent experience ball not sold")
	pg.choose_group("all");ck(pg.listed.size()==15 and pg.page_label.text=="1/29","all original goods browsable with 3x5 page")
	pg.next.pressed.emit();ck(pg.page==1 and pg.listed.size()==15,"actual paging")
	pg.choose_group("500");ck(pg.listed.size()>0,"actual native equipment category")
	pg.choose_group("live");await process_frame
	var old=disk()
	pg.inspect("8001002");ck(pg.modal.find_child("ConfirmSpiritBuy",true,false).disabled and disk()==old,"unsupported original item read-only")
	pg.dismiss()
	pg.inspect(Pot.LARGE_ID)
	var confirm=pg.modal.find_child("ConfirmSpiritBuy",true,false)
	if not ck(confirm!=null and not confirm.disabled and disk()==old,"preview no debit or gift"):done();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close();confirm.pressed.emit()
	ck(disk()==old and Mall.ledger(ui.profile).balance==200 and not ui.profile.inventory.has(Pot.LARGE_ID),"real file write failure atomic")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	if not ck(buy(pg,Pot.LARGE_ID) and disk().profile.inventory[Pot.LARGE_ID]==1 and Mall.ledger(disk().profile).balance==171 and pg.model.potion.duration==3600,"actual buy one original 1-hour bottle for29"):done();return
	var a=Mall.ledger(ui.profile);ck(not pg.model.commit(ui.profile,1,pg.writer).ok and a==Mall.ledger(ui.profile),"old token cannot double debit")
	if not ck(buy(pg,State.PACK) and disk().profile.inventory[State.PACK]==1 and State.valid_material(disk().profile,State.inspect(disk().profile)) and Mall.ledger(disk().profile).balance==159,"actual +1 package preserved addition material ledger"):done();return
	if not ck(buy(pg,"8001020") and disk().profile.inventory["8001020"]==1 and State.valid_socket_material(disk().profile,State.inspect(disk().profile)) and Mall.ledger(disk().profile).balance==103,"actual middle mana gem with true socket supply ledger"):done();return
	pg.inspect(State.BLOOD);ck(pg.modal.find_child("ConfirmSpiritBuy",true,false).disabled and Mall.ledger(ui.profile).balance==103,"insufficient actual earned currency cannot buy blood stone")
	pg.dismiss()
	if not ck(pg.count_live()==supported.size(),"active catalog same as verified consumers"):done();return
	pg.back_requested.emit()
	if not ck(ui.screen=="world" and click("幻兽与装备") and click("装备与战利品"),"actual world return and backpack"):done();return
	if not ck(click("装备追加 · 补天石"),"real existing addition consumer"):done();return
	var addition=ui.body.find_child("AdditionSmith",true,false)
	if not ck(addition!=null and not addition.open_button.disabled,"existing addition consumer accepts bought original pack"):done();return
	addition.open_button.pressed.emit();addition.confirm.pressed.emit()
	if not ck(disk().profile.inventory.get(State.STONE)==1 and not disk().profile.inventory.has(State.PACK) and ui.profile.gold==144 and Mall.ledger(ui.profile).balance==103,"open real purchased pack to one qualified original stone, no silver debit"):done();return
	if not ck(click("返回人物背包"),"real equipment back from consumer"):done();return
	var bag=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if node.has_method("_set_model"):bag=node;break
	if not ck(bag!=null and Pot.LARGE_ID in bag.owned,"actual purchased bottle in backpack"):done();return
	bag.show_purchase(Pot.LARGE_ID)
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;bag._right_click(ev,bag.owned.find(Pot.LARGE_ID)%40)
	await process_frame
	var ph=ui.world_view.find_child("DoubleExperienceHost",true,false)
	if not ck(ph!=null and ph.opened and ph.plan.item_id==Pot.LARGE_ID,"right-click real purchased original 1-hour bottle opens actual confirmation"):done();return
	ph.confirm.pressed.emit();await process_frame
	var activated=disk().profile
	if not ck(activated[Pot.KEY].item==Pot.LARGE_ID and activated[Pot.KEY].end-activated[Pot.KEY].start==3600 and not activated.inventory.has(Pot.LARGE_ID) and ph.caption.visible,"true 3600 sec saved and consumed exactly one"):done();return
	var small=Pot.new();small.prepare(ui.source)
	var copied=activated.duplicate(true);copied.inventory[Pot.ID]=1
	ck(not small.use(copied,int(activated[Pot.KEY].start)).ok,"large and small cannot stack normal status")
	var model=Pot.new();model.prepare(ui.source,Pot.LARGE_ID)
	var expiry=int(activated[Pot.KEY].end);ck(model.status(activated,expiry).remain==0 and not model.status(activated,int(activated[Pot.KEY].start)-1).ok,"exact large expiry and backward clock")
	if not ck(await earn() and ui.profile.level==193 and ui.profile.gold==216 and Mall.ledger(ui.profile).balance==103 and Mall.ledger(ui.profile).earned==200,"third actual fight hero +90 versus normal45, daily cap no further LS"):done();return
	# Pure guards against unearned/custom receipts and backwards day.
	var before=ui.profile.duplicate(true);var after=before.duplicate(true);var receipt="guard-simulated"
	after.claimed.append(receipt);after.wins+=1
	ck(Mall.stage_win(before,after,{"result":"win","battle_id":receipt},ui.source,false)==0,"custom/quest flag no earning")
	ck(Mall.stage_win(before,after,{"result":"win","battle_id":receipt},ui.source,true,int(before[Mall.KEY].last)-1)==0,"clock rollback no earning")
	var saved=disk().profile
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);t=Time.get_ticks_msec()+150000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<t:await process_frame
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	if not ck(opened and ui.screen=="world" and ui.profile[Mall.KEY]==saved[Mall.KEY] and ui.profile[Pot.KEY]==saved[Pot.KEY] and click("灵石商店"),"cold actual role, purchase ledger and potion receipt preserved"):done();return
	pg=shop();ck(pg.balance_label.text.contains("103") and State.valid_socket_material(ui.profile,State.inspect(ui.profile)),"cold actual balance and bought gem supply valid")
	evidence={"original_goods":pg.model.goods.size(),"original_categories":pg.model.categories.size(),"live":supported,"first_win_balance":0,"second_win_earned":200,"potion_duration":3600,"normal_hero_xp":45,"boosted_hero_xp":90,"ordinary_wins":ui.profile.wins,"silver":ui.profile.gold,"remaining_spirit":Mall.ledger(ui.profile).balance,"native_bg":pg.native_background}
	done()
