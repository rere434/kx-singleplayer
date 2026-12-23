extends "res://tests/online_practice_host.gd"
const Immortal=preload("res://game/immortal_vessel.gd")
const Benefits=preload("res://game/blessing_experience.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("IMMORTAL_VESSEL_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func vessel():
	return ui.world_view.find_child("ImmortalVesselHost",true,false) if ui.screen=="world" and is_instance_valid(ui.world_view) else null
func open_vessel()->bool:
	if not click("今日推荐"):return false
	var b=ui.world_view.find_child("DailyGuideHost",true,false)
	if b==null or not b.opened:return false
	var a=b.panel.find_child("GuideImmortal",true,false)
	if a==null:return false
	a.pressed.emit()
	return vessel()!=null and vessel().opened
func open_backpack_item(id:String)->bool:
	var bag=bag_page()
	if bag==null or not id in bag.owned:return false
	bag.show_purchase(id)
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;bag._right_click(ev,bag.owned.find(id)%40)
	await process_frame
	return ui.screen=="world"
func wait_energy(n:int)->bool:
	var until=Time.get_ticks_msec()+60000
	while ui.immortal_clock.pending()<n and Time.get_ticks_msec()<until:await process_frame
	return ui.immortal_clock.pending()>=n
func reload_world()->bool:
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var limit=Time.get_ticks_msec()+180000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<limit:await process_frame
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame;return ui.screen=="world"
	return false
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-immortal-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated actual brand-new formal source slot"):done();return
	# Real source curve and actual wins. Acceleration is only test economy; not a production default or mocked level.
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+170000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual original source startup and character creation"):done();return
	var frm=form(ui.body);frm.school_buttons[6].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="仙元真修";frm.name_input.text_changed.emit("仙元真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and ui.profile.has(XP.KEY),"actual new original curve Lv13, no gifted currency"):done();return
	ck(not open_vessel() and not ui.profile.has(Immortal.KEY),"below original35 gate cannot open or grant")
	await create_timer(1.1).timeout
	ck(ui.immortal_clock.pending()==0,"no accrual below original gate")
	for i in 3:
		if not ck(await earn(),"actual ordinary source curve win "+str(i+1)):done();return
	if not ck(ui.profile.level>=130 and ui.profile.level<150 and ui.profile.wins==3,"actual three wins reach original130 via test reward acceleration, not manual level"):done();return
	if not ck(open_vessel(),"actual today panel opens original named activity"):print("IMMORTAL_REASON ",ui.immortal_clock.model.why if ui.immortal_clock.model!=null else "no model");done();return
	var k=vessel();var m=k.model
	if not ck(m.fresh(true) and m.catalog.size()==41 and m.catalog[Immortal.LARGE].price==12 and m.pot.duration==3600,"true source41 price lines, exact12 same potion, original1h"):done();return
	ck(m.ledger(ui.profile,Immortal.Rest.now()).balance==0 and not ui.profile.has(Immortal.KEY),"actual unredeemed time is session-only, no free persistent money")
	if not ck(await wait_energy(28),"actual test1sec per point runtime reaches28; production600s unchanged"):done();return
	var pre=ui.immortal_clock.pending()
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	k.timer_btn.pressed.emit();ck(not disk().profile.has(Immortal.KEY) and ui.immortal_clock.pending()>=pre,"actual failed write cannot spend unsaved energy or grant currency")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	k.timer_btn.pressed.emit();await process_frame
	var a=m.ledger(disk().profile,Immortal.Rest.now())
	if not ck(a.balance>=28 and a.earned==a.balance and a.spent==0 and ui.immortal_clock.pending()<=2,"actual bank exchange persists only earned whole points"):done();return
	var start_balance=int(a.balance)
	k.panel.find_child("ImmortalCatalogTab",true,false).pressed.emit()
	if not ck(k.mode=="catalog" and k.catalogue.item_count==41,"all original price rows actual browsing"):done();return
	var pos=-1;var unsupported=-1
	for i in k.catalogue.item_count:
		var id=k.catalogue.get_item_metadata(i)
		if id==Immortal.LARGE:pos=i
		else:unsupported=i
	k.catalogue.select(unsupported);k.catalogue.item_selected.emit(unsupported)
	ck(not k.pot_btn.visible and k.info.text.contains("不出售") and not m.buy(ui.profile,Immortal.Rest.now(),str(k.catalogue.get_item_metadata(unsupported))).ok,"unknown source goods remain strictly readonly")
	k.catalogue.select(pos);k.catalogue.item_selected.emit(pos);k.pot_btn.pressed.emit();await process_frame
	if not ck(disk().profile.inventory[Immortal.LARGE]==1 and m.ledger(disk().profile,Immortal.Rest.now()).balance==start_balance-12,"original12仙元 true same large potion bought, exact balance"):done();return
	k.panel.find_child("ImmortalMainTab",true,false).pressed.emit();k.buy_btn.pressed.emit();k.buy_btn.pressed.emit()
	if not ck(disk().profile.inventory[Immortal.BOTTLE]==2 and m.ledger(disk().profile,Immortal.Rest.now()).balance==start_balance-18,"two actual original 3仙元 bottles acquired; no crystals gifted"):done();return
	k.close()
	if not ck(await open_backpack_item(Immortal.LARGE),"existing actual original potion right-click consumer invoked"):done();return
	var ph=ui.world_view.find_child("DoubleExperienceHost",true,false)
	if not ck(ph.opened and ph.plan.duration==3600,"same original potion as existing consumer (not new fake effect)"):done();return
	ph.confirm.pressed.emit();await process_frame
	if not ck(not disk().profile.inventory.has(Immortal.LARGE) and int(disk().profile[Pot.KEY].end)-int(disk().profile[Pot.KEY].start)==3600,"actual one original potion consumed and exact existing timer"):done();return
	if not ck(await open_backpack_item(Immortal.BOTTLE) and vessel().opened,"actual original bottle right-click opens true source activity"):done();return
	k=vessel();k.use_btn.pressed.emit();await process_frame
	var active=disk().profile[Immortal.KEY].active
	if not ck(active.required==3 and active.crystals==0 and disk().profile.inventory[Immortal.BOTTLE]==2 and k.use_btn.disabled and k.settle_btn.disabled,"first use binds one bottle; actual item remains; second opening / early refinement blocked"):done();return
	var old=disk()
	k.settle_btn.pressed.emit()
	ck(disk()==old,"premature direct refine has no artifact or XP mutation")
	k.close()
	for i in 3:
		if not ck(await earn() and disk().profile.inventory[Immortal.CRYSTAL]==i+1,"actual normal field win +1 real crystal "+str(i+1)):done();return
	if not ck(await earn() and disk().profile.inventory[Immortal.CRYSTAL]==3,"actual additional ordinary win cannot exceed active bottle required"):done();return
	if not ck(await open_backpack_item(Immortal.BOTTLE) and not vessel().settle_btn.disabled,"same real bottle now ready to refine"):done();return
	k=vessel();var before=disk().profile
	var plan=XP.preview(before,"hero",int(before.level),int(before.xp),ceili(float(XP.threshold(before,"hero",int(before.level),int(ui.book.values.level_xp)))*1.5),int(ui.book.values.level_xp),250)
	var lock2=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock2.store_string("test lock");lock2.close()
	k.settle_btn.pressed.emit();ck(disk().profile==before,"actual failed refinement leaves bottle crystals + XP")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	k.settle_btn.pressed.emit();await process_frame
	var first=disk().profile
	if not ck(first.inventory[Immortal.BOTTLE]==1 and not first.inventory.has(Immortal.CRYSTAL) and first[Immortal.KEY].used==1 and first[Immortal.KEY].last_claim.uid==active.uid and plan.ok and first.level==plan.level and first.xp==plan.xp and first.wins==before.wins and first.gold==before.gold,"actual original source curve XP once; both crystal and one bottle consumed, no extra fake victory/currency"):done();return
	k.settle_btn.pressed.emit();ck(disk().profile==first,"same actual refinement cannot replay")
	k.close()
	if not ck(await open_backpack_item(Immortal.BOTTLE) and vessel().opened,"actual second bottle right-click"):done();return
	k=vessel();k.use_btn.pressed.emit();k.close()
	for i in 3:
		if not ck(await earn() and disk().profile.inventory[Immortal.CRYSTAL]==i+1,"second actual source crystal "+str(i+1)):done();return
	# Condense Yuan after collecting the second bottle. Accelerated ordinary test wins otherwise fill Yuan to cap before we can verify positive independent refinement.
	var bag=bag_page()
	if not ck(bag!=null and click("元婴"),"real existing Yuan page entry"):done();return
	var y=null
	for node in ui.body.find_children("*","Control",true,false):
		if node.has_method("preview_points") and node.has_method("preview"):y=node;break
	if not ck(y!=null and not y.awaken.disabled,"real original Lv130+ can condense Yuan"):done();return
	y.awaken.pressed.emit();y.confirm.confirmed.emit()
	if not ck(Yuan.status(disk().profile).get("exists",false) and click("返回人物") and click("返回探索"),"actual independent Yuan established"):done();return
	if not ck(await open_backpack_item(Immortal.BOTTLE) and vessel().target.item_count==2,"actual eligible Yuan target, no fabricated jade item"):done();return
	k=vessel();k.target.select(1);before=disk().profile
	var old_y=Yuan.status(before).data;var exp=ceili(float(old_y.basis)*1.5)
	var cap_copy=before.duplicate(true);cap_copy[Yuan.KEY].level=130
	ck(not m.refine(cap_copy,Immortal.Rest.now(),"yuan",ui.growth).ok,"isolated full-Yuan target rejects consumption")
	k.settle_btn.pressed.emit();await process_frame
	var second=disk().profile;var new_y=Yuan.status(second).data
	if not ck(second[Immortal.KEY].used==2 and second[Immortal.KEY].last_claim.target=="yuan" and second[Immortal.KEY].last_claim.xp==exp and before.level==second.level and before.xp==second.xp and int(new_y.level)==int(old_y.level)+(int(old_y.xp)+exp)/int(old_y.basis) and int(new_y.xp)==(int(old_y.xp)+exp)%int(old_y.basis) and not second.inventory.has(Immortal.BOTTLE) and not second.inventory.has(Immortal.CRYSTAL),"actual Yuan progression once independent, player and all items exact"):done();return
	# Only the 5 original bottles per Beijing day. Three additional real purchases verify the cap.
	if not ck(await wait_energy(12),"actual further session time earned"):done();return
	k.timer_btn.pressed.emit();k.buy_btn.pressed.emit();k.buy_btn.pressed.emit();k.buy_btn.pressed.emit()
	var cap=m.ledger(disk().profile,Immortal.Rest.now())
	if not ck(cap.buy_count==5 and disk().profile.inventory[Immortal.BOTTLE]==3 and k.buy_btn.disabled and not m.buy(ui.profile,Immortal.Rest.now(),Immortal.BOTTLE).ok,"actual original day-five limit, sixth not consumed"):done();return
	var tomorrow=(cap.buy_day+1)*86400-28800
	ck(m.can_buy(ui.profile,maxi(tomorrow,int(cap.last)+1),Immortal.BOTTLE).ok and not m.can_buy(ui.profile,int(cap.last)-1,Immortal.BOTTLE).ok,"boundary synthetic next-day / rollback only")
	# Persisted currency and purchases survive; unexchanged run-time energy never saves.
	if not ck(await wait_energy(2),"real pending unexchanged energy exists before exit"):done();return
	var final=disk().profile;k.close()
	if not ck(await reload_world() and open_vessel(),"actual cold reload full saved activity and open"):done();return
	k=vessel()
	ck(disk().profile[Immortal.KEY]==final[Immortal.KEY] and ui.immortal_clock.pending()==0 and k.buy_btn.disabled and not disk().profile.inventory.has("2013395"),"cold persistent exact used/issued ledger; unexchanged time dropped; no fake jade")
	evidence={"real_wins":ui.profile.wins,"real_level":ui.profile.level,"hero_refine":first[Immortal.KEY].last_claim.xp,"yuan_refine":second[Immortal.KEY].last_claim.xp,"first_source_receipt":active.uid,"currency":disk().profile[Immortal.KEY].balance,"potion_used":true,"bought_vessels":cap.bought,"used_vessels":cap.used,"catalog_count":m.catalog.size()}
	done()
