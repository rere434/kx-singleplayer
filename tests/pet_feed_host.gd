extends "res://tests/breeder_host.gd"
## Ordinary new adventure; only sanctioned local timing/hero XP pacing settings.
## No profile, battle status, currency, pet XP or level injection.
const Feed=preload("res://game/pet_feed.gd")
const Leveling=preload("res://game/pet_leveling.gd")
var evidence_feed={}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_FEED_HOST ",JSON.stringify({"passed":passed,"failures":failures,"observed":evidence_feed,"scope":"real Linux Godot4.6 headless player controls; test-only local owner level_xp45 and hatch seconds1, exact original owner>=20 gate; no Win11/graphic/audio claim"}));quit(0 if failures.is_empty() else 1)
func pet_page():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "feed_popup" in n:return n
	return null
func open_feed(pg,key:String):
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if not ck(pg.picked_pet==key and press(pg.feed_button),"actual selected own pet and visible feed entry"):return null
	var w=pg.feed_popup
	if not ck(is_instance_valid(w) and w.service.row.get("id")==Feed.ITEM and w.service.row.energy==1800 and w.key==key and w.face.texture!=null,"selected actual pet face, verified fixed-energy row "+str(w.service.why)):return null
	return w
func buy(w,lock_test:bool=false)->bool:
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	var qty=int(old.inventory.get(Feed.ITEM,0));var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(w.purchase) and press(w.cancel) and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT),"cancel proved no money or inventory change"):return false
	if lock_test:
		if not ck(press(w.purchase) and DirAccess.make_dir_absolute(lock)==OK,"actual purchase with locked slot"):return false
		var refused=press(w.confirm);DirAccess.remove_absolute(lock)
		if not ck(refused and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT) and w.hint.text.contains("保存失败"),"failed save no money or crystal lost"):return false
	return ck(press(w.purchase) and press(w.confirm) and not press(w.confirm) and ui.profile.gold==old.gold-24 and ui.profile.inventory[Feed.ITEM]==qty+1 and disk().profile.inventory[Feed.ITEM]==qty+1,"real earned silver purchases one original item once")
func feed(w,pet_key:String,used:int,lock_test:bool=false)->bool:
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT);var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	var q=w.service.check(old,pet_key,"feed")
	if not ck(q.ok and q.growth.earned==120 and press(w.feed) and press(w.cancel) and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT),"preview/cancel actual XP120 no write"):return false
	if lock_test:
		if not ck(press(w.feed) and DirAccess.make_dir_absolute(lock)==OK,"locked real feeding request"):return false
		var refused=press(w.confirm);DirAccess.remove_absolute(lock)
		if not ck(refused and old==ui.profile and raw==FileAccess.get_file_as_bytes(SLOT) and w.hint.text.contains("保存失败"),"failed actual consumption no XP, daily count or inventory altered"):return false
	if not ck(press(w.feed) and press(w.confirm) and not press(w.confirm),"actual feed confirmed once"):return false
	var next=old.duplicate(true);var a:Dictionary=next.pets[pet_key];a.level=q.growth.level;a.xp=q.growth.xp;a.attrs.hp=q.growth.hp;a.attrs.atk=q.growth.atk
	var rec=q.daily.duplicate(true);rec.crystals=used;rec.total=used;a[Feed.KEY]=rec
	var count=int(next.inventory[Feed.ITEM])-1
	if count==0:next.inventory.erase(Feed.ITEM)
	else:next.inventory[Feed.ITEM]=count
	return ck(ui.profile==next and Compare.same_data(disk().profile,next),"exact only selected pet ordinary level/XP/stats/daily and one item; other pets, births, Dao, stars, owner XP unchanged")
func run():
	root.size=Vector2i(900,570)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-pet-feed-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not preload("res://app/persistence.gd").slot_artifacts(SLOT),"new isolated slot"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":45}');f.close()
	f=FileAccess.open(Hatch.OVER,FileAccess.WRITE);f.store_string('{"seconds":1}');f.close()
	if not ck(await boot() and ui.screen=="creation" and ui.book.values.level_xp==45 and ui.book.values.pet_level_xp==80,"explicit local hero pacing; ordinary pet XP80 unchanged"):done();return
	var frm=form(ui.body)
	if not ck(frm!=null and frm.service.schools.has(4),"actual native creation choice"):done();return
	if frm.chosen!=4:frm.school_buttons[4].pressed.emit()
	if frm.leader!=0:frm.body_buttons[0].pressed.emit()
	frm.name_input.text="竹境食晶";frm.name_input.text_changed.emit("竹境食晶")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and ui.profile.gold==0 and R.opening_mode(ui.profile)=="adventure" and ui.profile.pets.size()==1,"real new default Lv13, no granted pet or cash"):done();return
	var first_pet=ui.profile.pets.starter.duplicate(true)
	if not ck(click("捕兽与出征"),"ordinary pet menu"):done();return
	var pg=pet_page();var w=open_feed(pg,"starter")
	if w==null:done();return
	ck(w.feed.disabled and w.purchase.disabled and w.feed.tooltip_text.contains("20"),"original owner20 gate applies even when source row is ready")
	w.close();await process_frame
	if not ck(click("返回探索") and await timed_win() and ui.profile.level==14 and ui.profile.gold==72,"actual first win, owner Lv14 with earned silver"):done();return
	if not ck(click("捕兽与出征") and click("孵化所"),"buy native independent pet with actual winnings"):done();return
	pg=pet_page();var hp=pg.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok,45000),"real hatch index ready"):done();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and hp.service.quote().seconds==1 and press(hp.buy_btn) and press(hp.confirm_btn) and ui.profile.gold==32,"actual original sea lion egg paid in local silver"):done();return
	if not ck(await wait_until(func():return hp.service.remaining()==0,8000),"1 second isolation config elapsed, not a fake receipt"):done();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and ui.profile.pets.hatched_1.level==1 and ui.profile.pets.hatched_1.xp==0 and not ui.profile.pets.hatched_1.deployed and ui.profile.pets.hatched_1.type_id=="100110","true new reserve identity, not synthetic edit"):done();return
	var original=ui.profile.pets.hatched_1.duplicate(true)
	if not ck(click("返回探索"),"leave hatch and continue real adventure"):done();return
	for level in range(15,21):
		if not ck(await timed_win() and int(ui.profile.level)==level,"actual ordinary victory advances owner to Lv."+str(level)):done();return
	var starter_expected=first_pet.duplicate(true)
	Leveling.gain(starter_expected,7*int(ui.book.values.pet_xp),ui.book.values)
	if not ck(ui.profile.wins==7 and ui.profile.gold==464 and ui.profile.pets.hatched_1==original and ui.profile.pets.starter.level==starter_expected.level and ui.profile.pets.starter.xp==starter_expected.xp and ui.profile.pets.starter.attrs==starter_expected.attrs,"seven real ordinary receipts use same level/XP increments; reserve unchanged"):done();return
	if not ck(click("捕兽与出征"),"actual Lv20 player reaches pet feed"):done();return
	pg=pet_page();w=open_feed(pg,"hatched_1")
	if w==null:done();return
	if not ck(buy(w,true) and feed(w,"hatched_1",1,true),"first owner-qualified original crystal consumed"):done();return
	if not ck(ui.profile.pets.hatched_1.level==2 and ui.profile.pets.hatched_1.xp==40 and buy(w) and feed(w,"hatched_1",2),"second item uses same growth rule"):done();return
	if not ck(ui.profile.pets.hatched_1.level==4 and ui.profile.pets.hatched_1.xp==0 and buy(w) and w.feed.disabled and w.feed.tooltip_text.contains("次数"),"third crystal bought but held: daily two limit"):done();return
	var after=ui.profile.pets.hatched_1.duplicate(true)
	ck(after.birth6==original.birth6 and after.total_stars==original.total_stars and after.attrs.hp==original.attrs.hp+54 and after.attrs.atk==original.attrs.atk+9 and after.loyalty==original.loyalty,"3 actual levels; same birth, stars, loyalty and original growth")
	w.close();await process_frame
	if not ck(click("返回探索"),"return real map before cold process"):done();return
	var saved=FileAccess.get_file_as_bytes(SLOT);var prior=ui.profile.duplicate(true)
	if not ck(await boot() and ui.screen=="world" and Compare.same_data(ui.profile,prior) and saved==FileAccess.get_file_as_bytes(SLOT),"cold continuation preserves all exact feed receipts and inventory, no rewrite"):done();return
	if not ck(click("捕兽与出征"),"reopen after cold"):done();return
	pg=pet_page();w=open_feed(pg,"hatched_1")
	if w==null:done();return
	if not ck(w.feed.disabled and w.service.daily(w.service.subject(ui.profile,"hatched_1")).crystals==2 and ui.profile.inventory[Feed.ITEM]==1,"daily limit persisted, third original item retained"):done();return
	w.close();await process_frame
	if not ck(press(pg.btn_deploy) and ui.profile.pets.hatched_1.deployed and click("返回探索") and equipment(),"deploy newly grown actual sea lion and ordinary backpack"):done();return
	var pack=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if "feed_row" in node:pack=node;break
	if not ck(pack!=null and pack.feed_row.get("id")==Feed.ITEM and pack._name(Feed.ITEM)==Feed.NAME,"general backpack original item name"):done();return
	var found=false
	for cell in pack.cells:
		if cell.get_meta("item_id","")==Feed.ITEM:found=press(cell);break
	ck(found and pack.selected==Feed.ITEM and pack.detail.text.contains("喂食魔晶") and pack.wear.disabled,"actual item cell and real route, cannot equip")
	if not ck(click("返回探索") and click("进入斗法"),"ordinary rematch"):done();return
	var seat="pet2";var actor=ui.sim.units.get(seat,{})
	if not ck(actor.get("source_pet_id")=="hatched_1" and actor.source_appearance=="monster_400" and ui.stage.loaded.get(seat,false) and actor.max_hp==after.attrs.hp+int(actor.get("source_stat_medals",{}).get("added",{}).get("max_hp",0)) and actor.atk==after.attrs.atk+int(actor.get("source_stat_medals",{}).get("added",{}).get("atk",0)),"actual original sea lion body with exactly trained HP/attack in combat"):done();return
	evidence_feed={"hero_level":ui.profile.level,"wins":ui.profile.wins,"silver":ui.profile.gold,"native_pet_uid":after.birth6.uid,"before":{"lv":original.level,"xp":original.xp,"hp":original.attrs.hp,"atk":original.attrs.atk},"after":{"lv":after.level,"xp":after.xp,"hp":after.attrs.hp,"atk":after.attrs.atk},"day":after[Feed.KEY],"one_unspent":ui.profile.inventory[Feed.ITEM],"actual_battle_seat":seat}
	done()
