extends "res://tests/captured_individuals.gd"
## Genuine new character → normal income → bamboo marker → cage → lesson → deploy → manual cast.
const Arts=preload("res://game/pet_arts.gd")
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-pet-art-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"new isolated home"):finish();return
	if not ck(await launch_new() and ui.profile.has("created_role") and click("进入斗法") and click("自动 / 手动"),"real new named player with original starter enters ordinary world combat"):finish();return
	var played=0
	while ui.sim.result=="" and played<350:ui.auto_t.timeout.emit();played+=1;await process_frame
	if not ck(ui.sim.result=="win" and ui.profile.gold==72 and click("返回地图"),"earned actual ordinary fee"):finish();return
	await process_frame;await process_frame
	var w=ui.world_view;var field=w.get_node_or_null("FieldTamingMarker")
	if field!=null and w.has_method("state"):print("M16 walk state: ",str(w.state()), " marker ",field.tag.visible," button: ",field.tag.text)
	if not ck(field!=null and click("火云老道 · 前往驯宠"),"select actual bamboo encounter; ordinary route movement"):finish();return
	var walked=0
	while w.state().steps_left>0 and walked<200:w._process(.1);walked+=1
	await process_frame
	if not ck(w.state().cell==[25,22] and click("与火云老道相遇") and click("安抚火云老道") and click("安抚火云老道"),"meet at the correct cell and legally pacify original 101"):finish();return
	var tries=0
	while tries<20 and not ui.profile.has("bamboo_field_taming"):
		if not click("捕捉火云老道"):break
		tries+=1
	if not ck(ui.profile.has("bamboo_field_taming"),"actual capture roll, no forged record"):finish();return
	var key=field.latest.pet_id;var uid=disk().profile.capture.cages[key].pet.birth6.uid
	if not ck(click("离开委托") and click("捕兽与出征"),"return through native pet roster"):finish();return
	var cp=view(ui.body,"taming_requested");cp.select_tab(1)
	if not ck(click_access("放出") and click("查看储备 / 出征  →") and pick_pet(cp,key) and click("研习本宠神技") and cp.art_confirm.visible,"use cage and select the newly caught specific individual for a paid lesson"):finish();return
	cp.art_confirm.get_ok_button().pressed.emit();await process_frame
	ck(ui.profile.gold==36 and ui.profile.pets[key][Arts.KEY].skill_id=="6101374" and not ui.profile.pets.pet1.has(Arts.KEY) and ui.profile.pets[key].birth6.uid==uid,"expense only on acquired individual; existing same species did not learn; birth receipt unchanged")
	if not ck(pick_pet(cp,"starter") and click("召回到储备") and pick_pet(cp,key) and click("让它出征") and disk().profile.pets[key].deployed,"recall original starter, deploy trained capture"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"full process-style cold scene re-entry with saved formation"):finish();return
	var s=ui.sim;var slot=""
	for k in ["pet1","pet2"]:
		if s.units.has(k) and s.units[k].source_pet_id==key:slot=k
	if not ck(slot!="" and s.units[slot].skills.has("6101374") and not s.units["pet2" if slot=="pet1" else "pet1"].skills.has("6101374"),"only acquired individual has its trained ability in live ordinary battle"):finish();return
	var n=0
	while s.actor!=slot and s.result=="" and n<40:
		n+=1
		if s.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		else:click("防御")
		await process_frame
	if not ck(s.actor==slot and click("法术") and click("化骨伤筋　·　500 法力"),"personal roster member can choose the learned skill"):finish();return
	var m=s.units[slot].mp
	ui.stage.target_picked.emit("enemy1")
	ck(s.units[slot].mp==m-500 and int(s.units.enemy1.hg_turns)>0 and int(s.units.enemy2.hg_turns)>0 and s.units[slot].source_appearance=="monster_101","both targets affected; same fire daoist; -500 MP")
	ck(click("返回地图") and ui.profile.gold==36 and int(ui.profile.wins)==1,"aborted second ordinary battle awards nothing")
	measures={"type":"200110","caught_pet_id":key,"uid":uid,"fee":36,"capture_attempts":tries,"board_slot":slot,"first_fight_turns":played,"mp_before":m,"mp_after":m-500};finish()
