extends "res://tests/immortal_pack_host.gd"
const Grass=preload("res://game/fusion_grass.gd")
const Feed=preload("res://game/pet_feed.gd")
const BirthStars=preload("res://game/local_star_assessment.gd")
var main_key=""
var donors=[]
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("FUSION_GRASS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func btn(b)->bool:
	if b==null or not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:return false
	b.pressed.emit();return true
func feed_page():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "feed_popup" in n:return n
	return null
func grow(key:String,minimum:int)->bool:
	var pg=feed_page()
	if pg==null:return ck(false,"real reserve feeding page")
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if not ck(pg.picked_pet==key and btn(pg.feed_button),"real selected own reserve "+key):return false
	var w=pg.feed_popup
	if w==null:return false
	var uid=ui.profile.pets[key].birth6.uid;var original=ui.profile.pets[key].birth6.duplicate(true);var doses=0;var gold=ui.profile.gold
	while int(ui.profile.pets[key].level)<minimum and doses<5:
		if not btn(w.ball_tab) or not btn(w.ball_purchase) or not btn(w.confirm):return ck(false,"real earned-silver ball purchase "+key)
		var q=w.service.check(ui.profile,key,"feed",Feed.BALL)
		if not q.ok or not btn(w.ball_feed) or not btn(w.confirm):return ck(false,"real held ball consumption "+key)
		doses+=1;await process_frame
	w.close();await process_frame
	var pet=disk().profile.pets[key]
	return ck(doses>0 and pet.birth6==original and pet.birth6.uid==uid and not pet.deployed and pet.level>=minimum and ui.profile.gold==gold-18*doses and pet[Feed.KEY].total==doses,"actually grew same reserve from paid original XP ball, "+key+":Lv"+str(pet.level))
func altar_main(key:String):
	if ui.screen=="world" and not click("幻兽与装备"):return null
	var a=ui.body.get_child(0)
	if a==null or not "chooser" in a:return null
	for i in a.chooser.item_count:
		if a.chooser.get_item_metadata(i)==key:a.chooser.select(i);a.chooser.item_selected.emit(i);break
	return a if a.focus==key else null
func choose_donor(a,key:String)->bool:
	for b in a.find_children("*","Button",true,false):
		if b.get_meta("pet_id","")==key and b.text.begins_with("选择 "):return btn(b)
	return false
func select_pair(k:String,d:String):
	var a=altar_main(k)
	if a==null or not choose_donor(a,d):return null
	return a
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed="";var only_pay=OS.get_cmdline_user_args().has("--purchase-only")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-paid-grass-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated actual previously held native reserve slot"):done();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	var snow=old.pets.keys().filter(func(x):return old.pets[x].type_id=="402700")
	if not ck(len(snow)==10 and old.wins==10 and old.gold>=144 and old.fusion_grass==0 and not old.has(Immortal.GRASS_KEY),"previous genuine M52 original ten snow embryos, earned money; no grass"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"actual previous ordinary-victory role and genuine reserve roster"):done();return
	if not only_pay:
		# Select an actual weak enough current birth and actual positive donor; never alter
		# born values, native star fields, levels or the daily count.
		var chosen=false
		for k in snow:
			for d in snow:
				if d==k:continue
				var q=ui.growth.initials.preview(ui.profile.pets[k],[ui.profile.pets[d]],ui.book.values)
				if not q.ok or q.total<=0:continue
				var star=ui.growth.star_policy.offer(ui.profile,ui.profile.pets[k],ui.growth.initials.inspect(ui.profile.pets[k]),q.after,true)
				if star.get("write",false) and int(star.get("next_effective",0))>=5:main_key=k;donors=[d];chosen=true;break
			if chosen:break
		if not ck(chosen,"actual selected positive birth pair for >=5 local stars; no reroll"):done();return
		for k in snow:
			if k!=main_key and not k in donors and donors.size()<7:donors.append(k)
		if not ck(click("捕兽与出征"),"actual own-roster feeding entry"):done();return
		if not await grow(main_key,30):done();return
		for k in donors:
			if not await grow(k,20):done();return
		if not ck(click("返回探索"),"actual world returned after real reserve leveling"):done();return
		var uid=ui.profile.pets[main_key].birth6.uid
		for i in 5:
			var a=select_pair(main_key,donors[i])
			if not ck(a!=null and a.held_egg_faces.has(main_key) and not ui.profile.pets[main_key].deployed and not donors[i] in [main_key],"exact real reserve main and distinct donor in actual altar"):done();return
			if i==0 and not a.star_opt:
				if not ck(click("启用单机初值评星（可选）"),"explicit normal local evaluation opt-in"):done();return
			var q=ui.growth.fusion_preview(ui.profile,main_key,donors[i],"",true)
			if not ck(q.ok and q.grass_cost==0 and q.daily_used==i,"free actual ordinal "+str(i+1)):done();return
			if not ck(click("幻化") and click("确认消耗副宠并幻化"),"real confirmed free fusion "+str(i+1)):done();return
			var p=disk().profile
			if not ck(p.pets[main_key].birth6.uid==uid and not p.pets[main_key].deployed and not p.pets.has(donors[i]) and p.pets[main_key].fusion_daily.used==i+1 and p.fusion_grass==0 and not p.inventory.has(Grass.REAL) and p.pets[main_key].total_stars==0 and BirthStars.effective(p.pets[main_key])>=5,"durable genuine consumed donor/ordinal and confirmed local (not original) stars"):done();return
		var a=select_pair(main_key,donors[5]);var blocked=ui.growth.fusion_preview(ui.profile,main_key,donors[5],"",true)
		if not ck(a!=null and not blocked.ok and blocked.code=="grass" and blocked.daily_used==5 and blocked.grass_cost==1 and blocked.grass_available==0 and not click("幻化"),"sixth genuinely refused without original grass"):done();return
		if not ck(click("返回探索"),"return actual map to earn and purchase grass"):done();return
	if not ck(open_vessel(),"original price directory reachable"):done();return
	var k=vessel();var m=k.model
	if not ck(m.grass_sig.length()==64 and m.grass_source_fresh(true) and m.catalog[Grass.REAL].price==12 and Grass.actual(ui.profile,ui.source)==0,"native actual original stock, price12 and source with no existing grass"):done();return
	var best=m.ledger(ui.profile,Immortal.Rest.now())
	if best.balance<12:
		if not ck(await wait_energy(12-int(best.balance)),"actual game-time earned coin"):done();return
		k.timer_btn.pressed.emit();await process_frame
	k.panel.find_child("ImmortalCatalogTab",true,false).pressed.emit()
	if not ck(select_good(k,Grass.REAL) and not k.pot_btn.disabled,"actual native grass in price interface and valid consumer"):done();return
	var before=disk().profile
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close()
	k.pot_btn.pressed.emit();await process_frame
	ck(disk().profile==before and not ui.profile.has(Immortal.GRASS_KEY),"actual failed purchase save keeps currency and all materials")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	k.pot_btn.pressed.emit();await process_frame
	var bought=disk().profile
	if not ck(bought.inventory[Grass.REAL]==1 and bought[Immortal.KEY].balance==before[Immortal.KEY].balance-12 and bought[Immortal.KEY].spent==before[Immortal.KEY].spent+12 and bought[Immortal.GRASS_KEY].count==1 and bought[Immortal.GRASS_KEY].used==0 and Grass.actual(bought,ui.source)==1 and bought.fusion_grass==0 and bought.pets==before.pets,"exact original paid12, one true physical item; no scalar copy or free fusion"):done();return
	k.close();await process_frame
	if only_pay:
		if not ck(await reload_world() and disk().profile[Immortal.GRASS_KEY]==bought[Immortal.GRASS_KEY] and Grass.actual(disk().profile,ui.source)==1,"cold payment and physical grass conserved"):done();return
		evidence={"price":12,"native":Grass.REAL,"actual_item":1,"legacy":0,"source":bought[Immortal.GRASS_KEY].source,"location":ProjectSettings.globalize_path(SLOT)}
		done();return
	var a=select_pair(main_key,donors[5]);var prev=ui.growth.fusion_preview(ui.profile,main_key,donors[5],"",true)
	if not ck(a!=null and prev.ok and prev.grass_cost==1 and prev.grass_available==1 and prev.grass_real==1 and prev.grass_legacy==0,"sixth actual eligible after one source physical grass purchase"):done();return
	var uid=bought.pets[main_key].birth6.uid
	var forged=bought.duplicate(true);forged["local_pet_offices"]={"schema":"kx.pet-offices/1","roles":{"130":{"key":donors[5],"uid":forged.pets[donors[5]].birth6.uid,"type":"402700"}}}
	ck(ui.growth.fusion_preview(forged,main_key,donors[5],"",true).code=="assigned","control assigned donor refused before any actual consumption")
	var slot_lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(click("幻化") and DirAccess.make_dir_absolute(slot_lock)==OK,"lock actual sixth confirmation write"):done();return
	click("确认消耗副宠并幻化");await process_frame;DirAccess.remove_absolute(slot_lock)
	if not ck(disk().profile==bought and ui.profile.inventory[Grass.REAL]==1 and ui.profile.pets.has(donors[5]),"failed sixth real confirmation does not consume original grass or donor"):done();return
	a=ui.body.get_child(0)
	if not ck(a.focus==main_key and click("幻化") and click("确认消耗副宠并幻化"),"actual sixth successful saved fusion"):done();return
	var after=disk().profile;var receipt=after[Immortal.GRASS_KEY]
	if not ck(after.pets[main_key].birth6.uid==uid and after.pets[main_key].fusion_daily.used==6 and not after.pets[main_key].deployed and not after.pets.has(donors[5]) and after.fusion_grass==0 and not after.inventory.has(Grass.REAL) and receipt.count==1 and receipt.used==1 and receipt.last_use.pet==uid and receipt.last_use.fusion_count==6 and receipt.last_use.quantity==1 and after[Immortal.KEY]==bought[Immortal.KEY] and Grass.actual(after,ui.source)==0,"actual sixth consumes exactly one true item+donor, not original wallet again, UID/legacy conserved"):done();return
	a=select_pair(main_key,donors[6]);var again=ui.growth.fusion_preview(ui.profile,main_key,donors[6],"",true)
	ck(a!=null and not again.ok and again.code=="grass" and again.daily_used==6 and not click("幻化"),"seventh blocked with no actual grass, no repeated grant")
	if not ck(click("返回探索") and await reload_world() and disk().profile[Immortal.GRASS_KEY]==receipt and disk().profile.pets[main_key].fusion_daily.used==6 and Grass.actual(disk().profile,ui.source)==0,"cold exact six fusions and spent grass count"):done();return
	evidence={"same_original_snow_uid":uid,"free":5,"paid_ordinal":6,"price":12,"actual_item_remaining":0,"legacy":0,"effective_local_stars":BirthStars.effective(after.pets[main_key]),"level":after.pets[main_key].level,"source":receipt.source,"location":ProjectSettings.globalize_path(SLOT)}
	done()
