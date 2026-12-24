extends "res://tests/breeder_host.gd"
const M=preload("res://game/pet_master.gd")
const L=preload("res://game/pet_leveling.gd")
var step_="boot";var report={}
func done():
	if step_!="complete" and failures.is_empty():failures.append("incomplete:"+step_)
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_MASTER_HOST ",JSON.stringify({"passed":passed,"failures":failures,"where":step_,"actual":report}));quit(0 if failures.is_empty() else 1)
func master():
	if not equipment() or not press(ui.body.find_child("BreederOpen",true,false)):return null
	if not press(ui.body.find_child("PetMasterTab",true,false)):return null
	return ui.body.find_child("PetMasterPage",true,false)
func approve(pg,b)->bool:
	if not press(b) or not pg.conf.visible:return false
	pg.conf.confirmed.emit();pg.conf.hide();return true
func return_world(pg)->bool:
	pg.back_requested.emit()
	return ui.screen=="breeder" and click("返回人物装备") and click("返回探索")
func run():
	root.size=Vector2i(1280,760);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-pet-master-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh isolated slot"):done();return
	if not ck(await boot() and ui.screen=="creation","real ordinary creation"):done();return
	var f=form(ui.body);if f.chosen!=4:f.school_buttons[4].pressed.emit()
	if f.leader!=0:f.body_buttons[0].pressed.emit()
	f.name_input.text="竹境驯宠";f.name_input.text_changed.emit("竹境驯宠")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and not ui.profile.has(M.KEY) and not ui.profile.has(B.KEY),"zero assigned training and earned gold at birth"):done();return
	step_="join";var pg=master()
	if not ck(pg!=null and pg.join.visible and pg.join.disabled and M.source_ok(ui.source) and not M.source_ok("") and M.pct(M.state(ui.profile),M.rules())==0,"actual equipment cultivation -> Master tab; sources verified and fallback off"):done();return
	if not ck(not M.change(ui.profile,ui.source,"join",func(_n):return {"ok":true}).ok,"original job quest unresolved: no implicit free enrollment"):done();return
	var perm=FileAccess.open(M.OVER,FileAccess.WRITE);perm.store_string(JSON.stringify({"allow_local_enrollment":true}));perm.close();pg.refresh()
	var raw=FileAccess.get_sha256(SLOT);press(pg.join);pg.conf.canceled.emit();pg.conf.hide()
	if not ck(FileAccess.get_sha256(SLOT)==raw and not ui.profile.has(M.KEY),"cancel does not enroll"):done();return
	if not ck(approve(pg,pg.join) and pg.p.has(M.KEY) and not M.active(pg.p) and pg.p[M.KEY].level==1,"voluntary real enrollment does not enter training or give XP"):done();return
	if not ck(approve(pg,pg.enter) and M.active(ui.profile) and not B.active(ui.profile) and disk().profile[M.KEY].active,"separate confirmed training persisted"):done();return
	var unchanged=ui.profile.duplicate(true)
	if not ck(not B.change(ui.profile,true,func(_n):return {"ok":true}).ok and Compare.same_data(unchanged,ui.profile),"other specialization cannot steal active mode"):done();return
	if not ck(return_world(pg),"return from Master to original world"):done();return
	if not ck(await wait_until(func():return is_instance_valid(hud()) and hud().master_marker.visible and not hud().breeder_marker.visible,3000),"visible Master marker, not Breeder badge"):done();return
	var before=ui.profile.duplicate(true);var pkey="starter";var uid=before.pets[pkey].birth6.uid
	step_="training fight"
	if not ck(await timed_win(),"actual ordinary victory while Master training"):done();return
	var m=M.state(ui.profile);var r=ui.book.values
	if not ck(ui.profile.level==before.level and ui.profile.xp==before.xp and m.xp==int(r.reward_xp) and not ui.profile.has(B.KEY) and ui.profile.pets[pkey].birth6.uid==uid and ui.profile.pets[pkey].xp==int(r.pet_xp),"real base XP all goes once to Master; ordinary pet XP remains; keeper unrelated"):done();return
	if not ck(await wait_until(func():return hud().master_exit.visible,3000) and press(hud().master_exit),"original-style field exit"):done();return
	var d=ui.world_view.get_node_or_null("PetMasterExitConfirm");if not ck(d!=null and d.visible,"field exit requires clear confirmation"):done();return
	d.confirmed.emit();await process_frame
	if not ck(not M.active(ui.profile) and M.state(ui.profile).xp==m.xp,"exit preserves grade and XP"):done();return
	step_="unverified rate default";before=ui.profile.duplicate(true)
	if not ck(await timed_win() and ui.profile.xp==before.xp+int(r.reward_xp) and M.state(ui.profile)==m.merged({"active":false},true),"no rate evidence: default does not deduct any character XP"):done();return
	var o=FileAccess.open(M.OVER,FileAccess.WRITE);o.store_string(JSON.stringify({"use_offline_rates":true,"initial_pct":10,"levels_per_point":5,"max_pct":10}));o.close()
	step_="opt-in sharing";before=ui.profile.duplicate(true);var split=floori(float(r.reward_xp)*0.10);var plan=L.preview(before.pets[pkey],int(r.pet_xp)+split,r,before)
	if not ck(plan.ok and split>0 and await timed_win(),"third true ordinary win; explicit 10% local estimate, not official value"):done();return
	if not ck(ui.profile.xp==before.xp+int(r.reward_xp)-split and ui.profile.pets[pkey].level==plan.level and ui.profile.pets[pkey].xp==plan.xp and ui.profile.pets[pkey].birth6.uid==uid and M.state(ui.profile).xp==m.xp,"base XP conserved: owner reduced once, actual same participating pet gains precisely that part"):done();return
	var earned=disk().profile;report={"master_won":int(m.xp),"hero_base":int(r.reward_xp),"pet_normal":int(r.pet_xp),"local_share":split,"hero_third":int(r.reward_xp)-split,"same_pet_uid":uid,"gold_earned":earned.gold}
	step_="outside owner guards";var pet=ui.profile.pets[pkey];var choices=[pkey];var src=ui.source
	for place in ["classroom","city","home","camp"]:
		var alt=ui.profile.duplicate(true)
		if place=="classroom":alt.local_pet_classroom_v1={"active":{"other":{"pet":pet}}}
		if place=="city":alt.local_city_pet_keeper_v1={"v":1,"pets":{"other":pet}}
		if place=="home":alt.singleplayer_home={"pets":{"other":pet}}
		if place=="camp":alt.local_pet_barracks_v1={"stationed":{"other":{"pet":pet}}}
		var safe=M.share(alt,src,100,choices,{pkey:40},ui.growth.initials,r,{pkey:{"uid":uid,"type":pet.type_id,"avatar":pet.avatar}})
		if not ck(safe.ok and safe.sum==0 and safe.portions.is_empty(),"outside custody not paid "+place):done();return
	var sha=FileAccess.get_sha256(SLOT)
	if not ck(await boot() and ui.screen=="world" and FileAccess.get_sha256(SLOT)==sha and Compare.same_data(disk().profile,earned),"cold reboot of real saved character keeps XP, identity, profession, no replay"):done();return
	step_="complete";done()
