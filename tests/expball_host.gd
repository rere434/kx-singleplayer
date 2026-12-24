extends "res://tests/pet_feed_host.gd"
## Actual separate formal profile, real ordinary victories, fixed source item supply, no save injection.
var results={}
func done():
	if failures.is_empty() and results.is_empty():failures.append("完整玩家流程未达最终实战收据。")
	if is_instance_valid(ui):ui.free();ui=null
	print("EXPBALL_HOST ",JSON.stringify({"passed":passed,"failures":failures,"observed":results,"scope":"Linux Godot4.6 actual host controls and battle timers; isolated hero level_xp10 and hatch seconds1 only; not Windows pixels"}));quit(0 if failures.is_empty() else 1)
func open_feed(pg,key:String):
	if pg==null:ck(false,"actual capture page missing");return null
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if not ck(pg.picked_pet==key and press(pg.feed_button),"actual selected own pet and visible feed entry"):return null
	var w=pg.feed_popup
	if not ck(is_instance_valid(w),"feed window actually instantiated"):return null
	if not ck(w.service.row.get("id")==Feed.ITEM and w.service.row.energy==1800 and w.key==key and w.face.texture!=null,"original own pet and verified fixed energy row"):return null
	return w
func tab(w,id:String)->bool:
	return press(w.ball_tab if id==Feed.BALL else w.crystal_tab) and w.selected_item==id
func ui_buy(w,id:String,lock_test:bool=false)->bool:
	if not tab(w,id):return false
	var b=w.ball_purchase if id==Feed.BALL else w.purchase
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	var count=int(old.inventory.get(id,0));var fee=w.service.price(id)
	if lock_test:
		if not ck(press(b) and tab(w,Feed.ITEM if id==Feed.BALL else Feed.BALL) and old==ui.profile and FileAccess.get_file_as_bytes(SLOT)==raw and not press(w.confirm),"switch item cancels stale confirmation before any payment"):return false
		if not tab(w,id):return false
		var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		if not ck(press(b) and DirAccess.make_dir_absolute(lock)==OK,"locked actual ball purchase"):return false
		var denied=press(w.confirm);DirAccess.remove_absolute(lock)
		if not ck(denied and old==ui.profile and FileAccess.get_file_as_bytes(SLOT)==raw and w.hint.text.contains("保存失败"),"failed write does not buy"):return false
	return ck(press(b) and press(w.confirm) and not press(w.confirm) and ui.profile.gold==old.gold-fee and int(ui.profile.inventory[id])==count+1 and int(disk().profile.inventory[id])==count+1,"actual local earned-silver acquisition "+id)
func ui_feed(w,id:String,k:String,crystals:int,total:int,lock_test:bool=false)->bool:
	if not tab(w,id):return false
	var b=w.ball_feed if id==Feed.BALL else w.feed
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	var q=w.service.check(old,k,"feed",id)
	if not ck(q.ok and q.growth.earned==(80 if id==Feed.BALL else 120),"exact local amount from actual source-bound item "+id):return false
	if lock_test:
		if not ck(press(b) and press(w.cancel) and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT),"actual fee/feed cancel no mutation"):return false
		var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		if not ck(press(b) and DirAccess.make_dir_absolute(lock)==OK,"locked actual ball feed"):return false
		var denied=press(w.confirm);DirAccess.remove_absolute(lock)
		if not ck(denied and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT) and w.hint.text.contains("保存失败"),"no dose, XP or daily count on failed save"):return false
	if not ck(press(b) and press(w.confirm) and not press(w.confirm),"one actual confirmed feed"):return false
	var expected=old.duplicate(true);var chosen:Dictionary=expected.pets[k]
	chosen.level=q.growth.level;chosen.xp=q.growth.xp;chosen.attrs.hp=q.growth.hp;chosen.attrs.atk=q.growth.atk
	var state=q.daily.duplicate(true);state.crystals=crystals;state.total=total;chosen[Feed.KEY]=state
	var count=int(expected.inventory[id])-1
	if count==0:expected.inventory.erase(id)
	else:expected.inventory[id]=count
	return ck(Compare.same_data(ui.profile,expected) and Compare.same_data(disk().profile,expected),"same UID; only selected pet, held item and shared day receipt changed")
func run():
	root.size=Vector2i(900,570)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-expball-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not preload("res://app/persistence.gd").slot_artifacts(SLOT),"isolated fresh ordinary slot"):done();return
	var file=FileAccess.open("user://rules.local.json",FileAccess.WRITE);file.store_string('{"level_xp":10}');file.close()
	file=FileAccess.open(Hatch.OVER,FileAccess.WRITE);file.store_string('{"seconds":1}');file.close()
	if not ck(await boot() and ui.screen=="creation" and ui.book.values.level_xp==10 and ui.book.values.pet_level_xp==80,"explicit hero pacing only; real new adventure entry"):done();return
	var frm=form(ui.body)
	if not ck(frm!=null and frm.service.schools.has(4),"actual school creation"):done();return
	if frm.chosen!=4:frm.school_buttons[4].pressed.emit()
	if frm.leader!=0:frm.body_buttons[0].pressed.emit()
	frm.name_input.text="竹境经验球";frm.name_input.text_changed.emit("竹境经验球")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and ui.profile.gold==0 and ui.profile.pets.size()==1 and R.opening_mode(ui.profile)=="adventure","started with one actual pet, zero silver, Lv13"):done();return
	if not ck(await timed_win() and ui.profile.level==17 and ui.profile.gold==72,"real first victory owner17 below crystal20"):done();return
	if not ck(click("捕兽与出征") and click("孵化所"),"normal new pet acquisition"):done();return
	var pg=pet_page();var hp=pg.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok,45000),"original incubator catalog ready"):done();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and press(hp.buy_btn) and press(hp.confirm_btn) and ui.profile.gold==32,"actual native sea lion egg paid"):done();return
	if not ck(await wait_until(func():return hp.service.remaining()==0,6000),"expiry of permitted local 1s incubation"):done();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and ui.profile.pets.hatched_1.level==1 and not ui.profile.pets.hatched_1.deployed and ui.profile.pets.hatched_1.type_id=="100110","real independent sea lion claim"):done();return
	var before=ui.profile.pets.hatched_1.duplicate(true)
	var w=open_feed(pg,"hatched_1");if w==null:done();return
	if not ck(w.service.ball_row.id==Feed.BALL and w.service.ball_row.source_emoney==29 and w.service.cfg.ball_silver==18 and w.service.xp_per(Feed.BALL)==80 and tab(w,Feed.ITEM) and w.purchase.disabled and w.feed.tooltip_text.contains("20"),"true source29灵石 vs local18银, crystal gate still applied"):done();return
	if not ck(ui_buy(w,Feed.BALL,true) and ui_feed(w,Feed.BALL,"hatched_1",0,1,true) and ui.profile.level==17 and ui.profile.pets.hatched_1.level==2 and ui.profile.pets.hatched_1.xp==0,"actual ordinary ball used below owner20; one shared count only"):done();return
	w.close();await process_frame
	if not ck(click("返回探索") and await timed_win() and ui.profile.level==22 and await timed_win() and ui.profile.level==26 and ui.profile.gold==158 and ui.profile.wins==3,"two more actual wins cross the owner20 gate"):done();return
	if not ck(click("捕兽与出征"),"pet food returns through same surface"):done();return
	pg=pet_page();w=open_feed(pg,"hatched_1");if w==null:done();return
	if not ck(ui_buy(w,Feed.ITEM) and ui_feed(w,Feed.ITEM,"hatched_1",1,2) and ui_buy(w,Feed.ITEM) and ui_feed(w,Feed.ITEM,"hatched_1",2,3),"two actual crystals share existing ball count; separate magic count2"):done();return
	if not ck(ui_buy(w,Feed.BALL) and ui_feed(w,Feed.BALL,"hatched_1",2,4) and ui_buy(w,Feed.BALL) and ui_feed(w,Feed.BALL,"hatched_1",2,5),"third ball overall reaches combined five"):done();return
	if not ck(ui_buy(w,Feed.BALL) and ui_buy(w,Feed.ITEM),"extra real items held before refusal"):done();return
	var unspent=ui.profile.duplicate(true);var sha=FileAccess.get_file_as_bytes(SLOT)
	if not ck(tab(w,Feed.BALL) and w.ball_feed.disabled and w.ball_feed.tooltip_text.contains("次数") and not press(w.ball_feed) and tab(w,Feed.ITEM) and w.feed.disabled and w.feed.tooltip_text.contains("次数") and not press(w.feed) and ui.profile==unspent and sha==FileAccess.get_file_as_bytes(SLOT),"both held items refused after same-UID shared5; both counts and bytes preserved"):done();return
	var after=ui.profile.pets.hatched_1.duplicate(true)
	ck(after.birth6==before.birth6 and after.total_stars==before.total_stars and after.loyalty==before.loyalty and after.level==7 and after.xp==0 and after.attrs.hp==before.attrs.hp+108 and after.attrs.atk==before.attrs.atk+18,"3 balls80 +2 crystals120 =480 XP, exactly6 levels, no birth/loyalty/stars changes")
	w.close();await process_frame
	w=open_feed(pg,"starter");if w==null:done();return
	if not ck(w.service.daily(w.service.subject(ui.profile,"starter")).total==0 and ui_feed(w,Feed.BALL,"starter",0,1) and ui.profile.pets.hatched_1==after,"other genuine UID independent allowance and no changes to first"):done();return
	if not ck(ui_buy(w,Feed.BALL) and ui.profile.gold==14,"obtained spare ball using earned funds only"):done();return
	w.close();await process_frame
	if not ck(click("返回探索"),"back to actual map"):done();return
	var saved=FileAccess.get_file_as_bytes(SLOT);var durable=ui.profile.duplicate(true)
	if not ck(await boot() and ui.screen=="world" and Compare.same_data(ui.profile,durable) and saved==FileAccess.get_file_as_bytes(SLOT),"cold persisted UID counts, exact stocks, XP and silver no rewrite"):done();return
	if not ck(click("捕兽与出征"),"open real feed after cold"):done();return
	pg=pet_page();w=open_feed(pg,"hatched_1");if w==null:done();return
	if not ck(tab(w,Feed.BALL) and w.ball_feed.disabled and w.service.daily(w.service.subject(ui.profile,"hatched_1")).total==5 and int(ui.profile.inventory[Feed.BALL])==1 and int(ui.profile.inventory[Feed.ITEM])==1,"both genuine spare items remain and shared cap persists"):done();return
	w.close();await process_frame
	if not ck(press(pg.btn_deploy) and ui.profile.pets.hatched_1.deployed and click("返回探索") and equipment(),"deploy genuinely grown pet / ordinary bag"):done();return
	var pack=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if "ball_row" in node:pack=node;break
	if not ck(pack!=null and pack.ball_row.get("id")==Feed.BALL and pack._name(Feed.BALL)==Feed.BALL_NAME,"actual general pack reads original ordinary ball name"):done();return
	var found=false
	for cell in pack.cells:
		if cell.get_meta("item_id","")==Feed.BALL:found=press(cell);break
	ck(found and pack.selected==Feed.BALL and pack.detail.text.contains("经验值球") and pack.detail.text.contains("5次") and pack.wear.disabled,"actual bag cell shows usable player route and shared rule")
	if not ck(click("返回探索") and click("进入斗法"),"real ordinary battle after reload"):done();return
	var u=ui.sim.units.get("pet2",{})
	ck(u.get("source_pet_id")=="hatched_1" and u.source_appearance=="monster_400" and ui.stage.loaded.get("pet2",false) and u.max_hp==after.attrs.hp+int(u.get("source_stat_medals",{}).get("added",{}).get("max_hp",0)) and u.atk==after.attrs.atk+int(u.get("source_stat_medals",{}).get("added",{}).get("atk",0)),"true sea lion original body and grown battle stats")
	results={"hero_level":ui.profile.level,"wins":ui.profile.wins,"silver":ui.profile.gold,"sea_lion":{"initial_lv":before.level,"initial_hp":before.attrs.hp,"initial_atk":before.attrs.atk,"lv":after.level,"xp":after.xp,"hp":after.attrs.hp,"atk":after.attrs.atk,"uid":after.birth6.uid,"daily":after[Feed.KEY]},"starter_daily":ui.profile.pets.starter[Feed.KEY],"remaining_ball":ui.profile.inventory[Feed.BALL],"remaining_crystal":ui.profile.inventory[Feed.ITEM],"battle_max_hp":u.get("max_hp"),"battle_atk":u.get("atk")}
	done()
