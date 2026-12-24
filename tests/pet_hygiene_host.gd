extends "res://tests/ordinary_capture_host.gd"
const H=preload("res://game/pet_hygiene.gd")
const Bath=preload("res://game/roster_bath.gd")
const PJournal=preload("res://game/pet_journal.gd")
var seed="";var orig_sha="";var phase="boot";var proof={};var key="starter"
func finish():
	if phase!="complete" and failures.is_empty():failures.append("early "+phase)
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_HYGIENE_HOST ",JSON.stringify({"passed":passed,"errors":failures,"phase":phase,"proof":proof,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func put(path:String,value:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(value);f.close()
func press(b)->bool:
	if b==null or b.disabled or not b.is_visible_in_tree():return false
	b.pressed.emit();return true
func alchemy_page():
	if not click("幻兽与装备") or not click("装备与战利品") or not click("药鼎 · 炼丹"):return null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "model" in n and "recipe_scroll" in n:return n
	return null
func brew(pg,id:String)->bool:
	var ch=pg.choices[id];pg.recipe_scroll.ensure_control_visible(ch);ch.pressed.emit();await process_frame
	var old=ui.profile.duplicate(true);var credit=pg.model.remaining(old);var fee=pg.model.fee(id)
	if not ck(press(pg.request_btn) and press(pg.cancel) and ui.profile==old,"委托取消不扣费 "+id):return false
	if not ck(press(pg.request_btn) and press(pg.confirm) and pg.model.remaining(ui.profile)==credit-1 and ui.profile.gold==old.gold-fee,"实际既有胜场一次与费用 "+id):return false
	var rec=pg.model.recipes[id]
	for mat in rec.ingredients:
		var expected=int(old.inventory.get(mat,0))+(rec.ingredients.count(mat) if pg.model.HERBS.has(mat) else 0)
		if not ck(int(ui.profile.inventory.get(mat,0))==expected,"准确材料且不赠前丹 "+mat):return false
	old=ui.profile.duplicate(true);var file_sha=FileAccess.get_sha256(SLOT)
	if not ck(press(pg.brew_btn) and DirAccess.make_dir_absolute(ProjectSettings.globalize_path(SLOT)+".writing")==OK,"真实炼制写入锁 "+id):return false
	var attempted=press(pg.confirm);DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT)+".writing")
	if not ck(attempted and ui.profile==old and FileAccess.get_sha256(SLOT)==file_sha,"炼制写失败全不变 "+id):return false
	if not ck(press(pg.brew_btn) and press(pg.confirm),"真实原方确认 "+id):return false
	for mat in rec.ingredients:
		if not ck(int(ui.profile.inventory.get(mat,0))==int(old.inventory[mat])-rec.ingredients.count(mat),"只扣实际背包投料 "+mat):return false
	return ck(int(ui.profile.inventory.get(rec.product,0))==int(old.inventory.get(rec.product,0))+1 and disk().profile.inventory.get(rec.product)==ui.profile.inventory[rec.product],"实际炼得原药 "+rec.product)
func open_clean():
	if not click("捕兽与出征"):return null
	var pg
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "hatch_panel" in n:pg=n;break
	if pg==null:return null
	for i in pg.pet_picker.item_count:
		if str(pg.pet_picker.get_item_metadata(i))==key:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if pg.picked_pet!=key or not press(pg.care_button):return null
	var care=pg.care_popup
	for b in care.find_children("*","Button",true,false):
		if b.text=="清洁丹" and press(b):return care.hygiene_popup
	return null
func close_clean(w)->bool:
	var care=w.get_parent();w.close();await process_frame;care.close();await process_frame
	return click("返回探索")
func dirty(p:Dictionary)->int:
	var r=H.observe(p.pets[key]);return int(r.value) if r.ok and r.known else -1
func win(expected:int)->bool:
	var old=disk().profile;var uid=old.pets[key].birth6.uid
	if not ck(choose_map("southgate") and click("进入斗法") and not ui.field_previous.get("custom",false) and not ui.field_previous.get("drill",false),"actual native ordinary entry"):return false
	if not ck(await auto_win(),"actual ordinary timed win"):return false
	var next=disk().profile
	if not ck(int(next.wins)==int(old.wins)+1 and next.pets[key].birth6.uid==uid and dirty(next)==expected and H.observe(next.pets.captured_1).value==0,"same actual deployed UID only, reserve stays zero; new dirty "+str(expected)):return false
	var r=next.pets[key][H.FIELD];var j=next[PJournal.KEY].individuals[uid]
	if not ck(int(r.last_journal)==int(j.wins) and r.last_battle in next.claimed and int(r.added)-int(r.cleansed)==expected,"actual new receipt + journal and conserved dirty"):return false
	var before_sha=FileAccess.get_sha256(SLOT);ui.refresh_battle()
	if not ck(FileAccess.get_sha256(SLOT)==before_sha,"same old settled screen cannot add dirt twice"):return false
	proof["win"+str(r.events)]=r.duplicate(true)
	return click("返回地图")
func consume(id:String,want:int)->bool:
	var w=open_clean();if not ck(is_instance_valid(w) and w.service.items.size()==3 and w.service.check(ui.profile,key,id).ok,"actual chosen pet cleaning UI with native IDs"):return false
	var old=ui.profile.duplicate(true);var sha=FileAccess.get_sha256(SLOT)
	if not ck(press(w.buttons[id]) and press(w.cancel_btn) and ui.profile==old and sha==FileAccess.get_sha256(SLOT),"取消清洁丹不消费"):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(w.buttons[id]) and DirAccess.make_dir_absolute(lock)==OK,"真实服用写锁"):return false
	var did=press(w.approve);DirAccess.remove_absolute(lock)
	if not ck(did and ui.profile==old and sha==FileAccess.get_sha256(SLOT) and w.hint.text.contains("保存失败"),"写入失败不扣丹不改脏度"):return false
	if not ck(press(w.buttons[id]) and press(w.approve) and not press(w.approve),"真实服用仅一次"):return false
	var p=disk().profile
	if not ck(dirty(p)==want and int(p.inventory.get(id,0))==int(old.inventory[id])-1 and p.pets[key].birth6==old.pets[key].birth6 and p.pets[key].loyalty==old.pets[key].loyalty and p.pets.captured_1==old.pets.captured_1,"仅同UID脏度与实际一丹变化 "+id):return false
	proof[id]=p.pets[key][H.FIELD].duplicate(true)
	if want==0:
		if not ck(not w.service.check(p,key,id).ok and w.service.check(p,key,id).message.contains("焕然一新"),"0脏度拒绝继续服用"):return false
	return await close_clean(w)
func run():
	root.size=Vector2i(1280,810)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-hygiene-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated cold clone existing real bath slot"):finish();return
	orig_sha=FileAccess.get_sha256(seed);var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	put("user://interaction_policy.local.json",'{"confirm_ordinary":true}') # historical preview/cancel scenario
	put(H.OVER,'{"dirty_per_ordinary_win":1500}')
	put(Bath.OVER,'{"allow_offsite_test_counter":true,"original_coins_per_local_coin":100}')
	if not ck(await start_host() and dirty(ui.profile)==0 and Bath.last(ui.profile).n==1 and not ui.profile.pets[key].has(H.FIELD),"old actually paid v2 bath, no retroactive 15 wins"):finish();return
	phase="first"
	if not await win(1500):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==81 and pg.model.verified_herbs.size()==202 and not pg.choices.has("10203"),"real 81/202 alchemy, anomaly not a selectable formula"):finish();return
	if not await brew(pg,"10201") or not ck(click("返回背包") and click("返回探索"),"return after first real pill"):finish();return
	if not await consume("1100011",500):finish();return
	phase="second"
	if not await win(2000):finish();return
	pg=alchemy_page()
	if not ck(pg!=null,"reopen actual cauldron"):finish();return
	if not await brew(pg,"10201") or not await brew(pg,"10202") or not ck(click("返回背包") and click("返回探索"),"return after real second-grade pill"):finish();return
	if not await consume("1100012",0):finish();return
	phase="third"
	if not await win(1500):finish();return
	if not ck(click("幻兽与装备") and click("清洁 / 洗澡"),"actual existing roster bath entry"):finish();return
	var w=ui.body.get_node_or_null("RosterBathDialog");var old=disk().profile;var hist=Bath.last(old)
	if not ck(w!=null and w.api.anchor and not w.api.onsite and not w.action.disabled and hist.n==1,"original source verifies; isolated offsite 100:1 only"):finish();return
	if not ck(press(w.action) and w.token>0 and press(w.action),"actual paid second bath"):finish();return
	var now=disk().profile;var done=Bath.last(now)
	if not ck(done.ok and done.n==2 and done.history[0]==hist.history[0] and now.gold==old.gold-100 and dirty(now)==0 and H.observe(now.pets.captured_1).value==0 and now.pets[key][H.FIELD].pills==old.pets[key][H.FIELD].pills,"old real receipt preserved; second actual payment and clear, prior medication retained"):finish();return
	proof["bath"]=now.pets[key][H.FIELD].duplicate(true);proof["price_history"]=done.history
	w.dismiss();await process_frame
	phase="cold"
	var final_sha=FileAccess.get_sha256(SLOT)
	if not ck(await reload_host() and dirty(ui.profile)==0 and Bath.last(ui.profile).n==2 and ui.profile.pets[key][H.FIELD]==now.pets[key][H.FIELD],"real cold entry, same UID and medicine/paid history"):finish();return
	if not ck(orig_sha==FileAccess.get_sha256(seed),"original old actual seed unmodified"):finish();return
	phase="complete";finish()
