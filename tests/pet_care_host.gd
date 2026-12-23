extends "res://tests/breeder_host.gd"
const Care=preload("res://game/pet_care.gd")
var low=false
var data={}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_CARE_HOST ",JSON.stringify({"passed":passed,"failures":failures,"low_incubator_config":low,"observed":data,"scope":"Godot 4.6 Linux headless actual host control signals and ordinary timed battle, not Windows or framebuffer"}));quit(0 if failures.is_empty() else 1)
func pet_page():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "hatch_panel" in n:return n
	return null
func open_care(pg,key:String):
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:
			pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if not ck(pg.picked_pet==key and press(pg.care_button),"actual owned-pet selection and visible care entry"):return null
	var w=pg.care_popup
	if not ck(is_instance_valid(w) and w.service.items.size()==3 and w.picked==key and w.portrait.texture!=null,"real original pet face and all three verified source rows: "+str(w.service.why)):return null
	return w
func buy(w,id:String,lock_test:bool=false)->bool:
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT);var count=int(old.inventory.get(id,0));var price=int(w.service.cfg.prices[id])
	if not ck(press(w.purchase[id]) and press(w.cancel) and ui.profile==old and FileAccess.get_file_as_bytes(SLOT)==raw,"cancel procurement changes no held medicine, silver or bytes"):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if lock_test:
		if not ck(press(w.purchase[id]) and DirAccess.make_dir_absolute(lock)==OK,"isolated write lock for actual purchase"):return false
		var denied=press(w.approve);DirAccess.remove_absolute(lock)
		if not ck(denied and ui.profile==old and FileAccess.get_file_as_bytes(SLOT)==raw and w.hint.text.contains("保存失败"),"writer refusal leaves whole purchase intact"):return false
	return ck(press(w.purchase[id]) and press(w.approve) and not press(w.approve) and ui.profile.gold==old.gold-price and ui.profile.inventory[id]==count+1 and disk().profile.inventory[id]==count+1,"pay once, actual bag "+id)
func consume(w,id:String,key:String,after:int,lock_test:bool=false)->bool:
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(press(w.use[id]) and press(w.cancel) and ui.profile==old and FileAccess.get_file_as_bytes(SLOT)==raw,"cancel medicine preview consumes nothing"):return false
	if lock_test:
		var lock=ProjectSettings.globalize_path(SLOT)+".writing"
		if not ck(press(w.use[id]) and DirAccess.make_dir_absolute(lock)==OK,"isolated use write lock"):return false
		var denied=press(w.approve);DirAccess.remove_absolute(lock)
		if not ck(denied and ui.profile==old and FileAccess.get_file_as_bytes(SLOT)==raw and w.hint.text.contains("保存失败"),"failed actual use cannot deduct bag or alter loyalty"):return false
	if not ck(press(w.use[id]) and press(w.approve) and not press(w.approve),"single intentional accepted use "+id):return false
	var expect=old.duplicate(true);expect.pets[key].loyalty=after
	var count=int(expect.inventory[id])-1
	if count==0:expect.inventory.erase(id)
	else:expect.inventory[id]=count
	return ck(ui.profile==expect and Compare.same_data(disk().profile,expect),"only selected pet loyalty and that pill count change; persisted exact profile")
func run():
	root.size=Vector2i(900,570)
	low="--low-loyalty" in OS.get_cmdline_user_args()
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-pet-care-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not preload("res://app/persistence.gd").slot_artifacts(SLOT),"fresh isolated formal slot"):done();return
	if low:
		# Normal accepted local incubator policy, not an edited save, altered battle or fake pet.
		var f=FileAccess.open(Hatch.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"loyalty":50,"seconds":1}));f.close()
	if not ck(await boot() and ui.screen=="creation","cold --play creation"):done();return
	var frm=form(ui.body)
	if not ck(frm!=null and frm.service.schools.has(4),"source-backed Zen choice"):done();return
	if frm.chosen!=4:frm.school_buttons[4].pressed.emit()
	if frm.leader!=0:frm.body_buttons[0].pressed.emit()
	frm.name_input.text="竹境照料";frm.name_input.text_changed.emit("竹境照料")
	if not ck(click("核对创建信息") and click("确认新建并保存") and R.opening_mode(ui.profile)=="adventure" and ui.profile.gold==0 and ui.profile.pets.size()==1 and ui.profile.pets.starter.loyalty==75,"new adventure default loyalty75, one own pet, no free silver"):done();return
	if not ck(click("捕兽与出征"),"actual player pet screen"):done();return
	var pg=pet_page();var before=FileAccess.get_file_as_bytes(SLOT);var w=open_care(pg,"starter")
	if w==null:done();return
	ck(w.purchase.values().all(func(b):return b.disabled) and w.use.values().all(func(b):return b.disabled) and FileAccess.get_file_as_bytes(SLOT)==before,"empty purse and bag block purchase/use; browsing read-only")
	w.close();await process_frame
	if not ck(click("返回探索") and await timed_win(),"actual ordinary first victory pays earned silver"):done();return
	if low:
		if not ck(await timed_win(),"second genuine victory to pay hatch and pills"):done();return
		if not ck(click("捕兽与出征") and click("孵化所"),"actual incubator after two wins"):done();return
		pg=pet_page();var hp=pg.hatch_panel
		if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok,45000),"incubator native species loaded"):done();return
		for i in hp.species_picker.item_count:
			if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
		if not ck(hp.service.quote().price==40 and hp.service.quote().seconds==1 and hp.service.cfg.loyalty==50 and press(hp.buy_btn) and press(hp.confirm_btn),"ordinary earned gold actually buys native sea lion under explicit low-loyalty local incubator policy"):done();return
		if not ck(await wait_until(func():return hp.service.remaining()==0,6000),"real original incubation time expires"):done();return
		hp.refresh()
		if not ck(press(hp.claim_btn) and pg.picked_pet=="hatched_1" and ui.profile.pets.hatched_1.loyalty==50 and ui.profile.pets.hatched_1.type_id=="100110","new actual own pet born with alternate configured loyalty50"):done();return
		if not ck(pg.btn_deploy.disabled and pg.system.deploy_preview(ui.profile,"hatched_1").code=="loyalty" and not ui.profile.pets.hatched_1.deployed,"genuine current departure gate blocks low-loyalty newborn"):done();return
	else:
		if not ck(click("捕兽与出征"),"regular default loyalty path"):done();return
		pg=pet_page()
	var key="hatched_1" if low else "starter"
	w=open_care(pg,key);if w==null:done();return
	var original=ui.profile.pets[key].duplicate(true);var start=int(original.loyalty)
	if not ck(buy(w,Care.IDS[0],true) and consume(w,Care.IDS[0],key,start+10,true),"three-clear pill actual +10"):done();return
	w.close();await process_frame
	if low:
		if not ck(not pg.btn_deploy.disabled and pg.system.deploy_preview(ui.profile,key).ok and press(pg.btn_deploy) and ui.profile.pets[key].deployed,"threshold60 restores actual eligibility and seat"):done();return
		w=open_care(pg,key);if w==null:done();return
	else:
		w=open_care(pg,key);if w==null:done();return
	if not ck(buy(w,Care.IDS[1]) and consume(w,Care.IDS[1],key,mini(100,start+30)),"three-sun pill capped actual gain"):done();return
	if not ck(buy(w,Care.IDS[2]),"third original pill actually purchased"):done();return
	if low:
		if not ck(consume(w,Care.IDS[2],key,100),"third pill +30 capped to actual +20"):done();return
	else:
		var preserved=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
		ck(w.use[Care.IDS[2]].disabled and not press(w.use[Care.IDS[2]]) and ui.profile==preserved and raw==FileAccess.get_file_as_bytes(SLOT),"full loyalty does not waste actual held third pill")
	# Guard-only probes use copies, never replace the real profile with invalid data.
	var s=w.service
	var fake=ui.profile.duplicate(true);fake.pets[key].loyalty=90
	ck(not s.check(fake,"non-owned",Care.IDS[0],"use").ok and not s.check(fake,key,"999999","buy").ok,"unowned/unknown medicine refused")
	fake.inventory[Care.IDS[0]]=1.5
	ck(not s.check(fake,key,Care.IDS[0],"use").ok,"fractional old inventory refused")
	var extra=ui.profile.duplicate(true);extra.pets["test_duplicate"]=extra.pets[key].duplicate(true)
	ck(s.subject(extra,key).is_empty(),"duplicate birth UID cannot target")
	var oldpet=ui.profile.pets[key].duplicate(true);var pay=int(ui.profile.gold);var wins=int(ui.profile.wins);var bag=ui.profile.inventory.duplicate(true)
	ck(oldpet.birth6==original.birth6,"no rebirth, six-stat reroll or alternate UID")
	w.close();await process_frame
	if not ck(click("返回探索"),"return to real exploration"):done();return
	var saved=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and ui.profile.pets[key].loyalty==100 and Compare.same_data(ui.profile.pets[key],oldpet) and Compare.same_data(ui.profile.inventory,bag) and ui.profile.gold==pay and ui.profile.wins==wins and FileAccess.get_file_as_bytes(SLOT)==saved,"cold continuation: loyalty, same UID, deployed status, actual purse and bag all persist without rewrite"):done();return
	if not low:
		if not ck(equipment(),"actual general backpack entry with retained third pill"):done();return
		var bag_page=null
		for node in ui.body.find_children("*","VBoxContainer",true,false):
			if "care_rows" in node:bag_page=node;break
		if not ck(bag_page!=null and bag_page.care_rows.has(Care.IDS[2]) and bag_page._name(Care.IDS[2])=="三花玉露丸","general bag knows correct source name, not unidentified item"):done();return
		var found=false
		for cell in bag_page.cells:
			if cell.get_meta("item_id","")==Care.IDS[2]:found=press(cell);break
		ck(found and bag_page.selected==Care.IDS[2],"actual third pill cell selected")
		ck(bag_page.detail.text.contains("照料本宠") and bag_page.wear.disabled,"actual backpack explanation is accurate and cannot wear")
		if not ck(click("返回探索"),"normal exit bag"):done();return
	if not ck(click("进入斗法") and ui.screen=="battle" and ui.sim.result=="","ordinary rematch from saved player"):done();return
	var seat=""
	for id in ["pet1","pet2"]:
		if ui.sim.units.get(id,{}).get("source_pet_id")==key:seat=id
	ck(seat!="" and (not low or ui.sim.units[seat].source_appearance=="monster_400") and (not low or ui.stage.loaded.get(seat,false)),"recovered pet is in actual ordinary combat, sea lion original body when low-case")
	data={"chosen":key,"start":start,"final":oldpet.loyalty,"gold":pay,"wins":wins,"inventory":bag,"battle_seat":seat,"original_body":ui.stage.loaded.get(seat,false),"prices":s.cfg.prices}
	done()
