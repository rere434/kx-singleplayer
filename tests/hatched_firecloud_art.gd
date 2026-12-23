extends "res://tests/penglai_ranks_host.gd"
# Genuine new game → ordinary wages → source egg → release → first ordinary battle
# without skills → individual paid lesson → cold start → actual target click and debuffs.
const H=preload("res://game/egg_hatch.gd")
const Arts=preload("res://game/pet_arts.gd")
const Journal=preload("res://game/pet_journal.gd")
const Cap=preload("res://game/capture_system.gd")
const FIRE="200110"
const EGG="10200110"
const SKILL="6101374"
func done():
	if is_instance_valid(ui):
		if ui.screen=="battle":ui.exit_battle()
		ui.free();ui=null
	print("HATCH_FIRECLOUD_ART ",JSON.stringify({"passed":passed,"failed":failures,"proof":proof,"scope":"Godot 4.6 Linux actual host controls, isolated slots; no original render/sound claim or Windows test"}));quit(0 if failures.is_empty() else 1)
func owned_slot(key:String)->String:
	for id in ["pet1","pet2"]:
		if ui.sim.units.get(id,{}).get("source_pet_id")==key:return id
	return ""
func choose_owned(page,key:String)->bool:
	for i in page.pet_picker.item_count:
		if str(page.pet_picker.get_item_metadata(i))!=key:continue
		page.pet_picker.select(i);page.pet_picker.item_selected.emit(i)
		return page.picked_pet==key
	return false
func choose_egg(panel)->bool:
	for i in panel.species_picker.item_count:
		var row=panel.species_picker.get_item_metadata(i)
		if row is Dictionary and row.get("type_id")==FIRE and row.get("egg")==EGG:
			panel.species_picker.select(i);panel.species_picker.item_selected.emit(i);return true
	return false
func wait_actor(id:String)->bool:
	for i in 80:
		if ui.sim.result!="":return false
		if not await active():continue
		if ui.sim.actor==id:return true
		if str(ui.sim.actor).begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame
		elif not click("防御"):return false
	return false
func hatch_journal(page,key:String)->bool:
	return page.journal_view.get("individuals",[]).any(func(r):
		return r.key==key and r.type==FIRE and r.verified and r.acq.get("route")=="local_egg_hatch" and r.acq.get("egg_item")==EGG and Journal.route_text(r).contains("非野捕"))
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-fire-hatch-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not D.slot_artifacts(SLOT),"new isolated slot"):done();return
	# Test-only shorter wait, no currency/skill/attribute overrides.
	var f=FileAccess.open(H.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"seconds":2}));f.close()
	if not ck(await fresh_home() and click("创建人物 · 选择原生幻兽") and click("禅宗") and click("男修 · 0003"),"real named creation"):done();return
	var form=scan_view(ui.body,"creation_page");form.name_input.text="火云行者";form.name_input.text_changed.emit("火云行者")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and int(ui.profile.gold)==0,"starts empty; real creation save"):done();return
	if not await fight_win():done();return
	if not ck(int(ui.profile.gold)==72 and int(ui.profile.wins)==1,"earned first ordinary purse"):done();return
	var before_capture=Cap.new().ledger(ui.profile).duplicate(true)
	var original_arts={}
	for k in ui.profile.pets:original_arts[k]=ui.profile.pets[k].get(Arts.KEY,{}).duplicate(true)
	if not ck(click("捕兽与出征") and click("孵化所"),"real map pet page→hatch tab"):done();return
	var page=scan_view(ui.body,"capture_page");var panel=page.hatch_panel
	var setup_deadline=Time.get_ticks_msec()+30000
	while (panel.service.panel_loading or panel.service.index.pool.phase=="verify") and Time.get_ticks_msec()<setup_deadline:await process_frame
	if not ck(choose_egg(panel) and click("核对购蛋") and click("确认购蛋") and int(ui.profile.gold)==32,"exact fire egg selected via UI; 40 silver spent"):done();return
	var job:Dictionary=ui.profile.egg_hatch.job.duplicate(true);var key=str(job.get("id",""))
	if not ck(job.pet.type_id==FIRE and job.pet.avatar=="monster_101" and job.pet.birth6.acquired.egg_item_id==EGG and not job.pet.has(Arts.KEY) and Cap.new().ledger(ui.profile)==before_capture,"paid source egg has unique birth; no learned gift or wild capture"):done();return
	if not ck(click("返回探索") and await fresh_home() and await world_from_home() and ui.profile.egg_hatch.job==JSON.parse_string(JSON.stringify(job)) and click("捕兽与出征") and click("孵化所"),"cold start preserves pending egg exactly"):done();return
	page=scan_view(ui.body,"capture_page");panel=page.hatch_panel
	setup_deadline=Time.get_ticks_msec()+30000
	while (panel.service.panel_loading or panel.service.index.pool.phase=="verify") and Time.get_ticks_msec()<setup_deadline:await process_frame
	var deadline=Time.get_ticks_msec()+7000
	while panel.service.remaining()>0 and Time.get_ticks_msec()<deadline:await process_frame
	panel.refresh()
	if not ck(click("领取火云老道") and ui.profile.pets.has(key) and page.picked_pet==key and page.tab_idx==2 and ui.profile.egg_hatch.job.is_empty(),"claim one genuine roster individual after incubation"):done();return
	var birth:Dictionary=ui.profile.pets[key].birth6.duplicate(true)
	print("HATCH_ORIGIN ",JSON.stringify({"birth_equal":birth==JSON.parse_string(JSON.stringify(job.pet.birth6)),"capture_equal":Cap.new().ledger(ui.profile)==before_capture,"journal_match":hatch_journal(page,key)}))
	if not ck(birth==JSON.parse_string(JSON.stringify(job.pet.birth6)) and int(ui.profile.gold)==32 and Cap.new().ledger(ui.profile)==before_capture and hatch_journal(page,key),"exact birth record and independent non-captured history"):done();return
	var offer=page.pet_arts.offer(ui.profile,key)
	if not ck(not offer.ok and offer.message.contains("36") and not click("研习本宠神技"),"insufficient balance does not allow lesson"):done();return
	var party=page.system.field_party(ui.profile)
	if party.size()>=2:
		if not ck(choose_owned(page,str(party[0].id)) and click("召回到储备"),"recall prior occupant by actual selection"):done();return
		if page.btn_recall.text=="仍要召回":
			if not ck(click("仍要召回"),"confirm recall warning"):done();return
	if not ck(choose_owned(page,key) and click("让它出征") and ui.profile.pets[key].deployed and click("返回探索"),"earned pet explicitly deployed to free seat"):done();return
	if not ck(await fresh_home() and await world_from_home() and click("进入斗法"),"cold ordinary battle before tuition"):done();return
	var who=owned_slot(key)
	if not ck(who!="" and ui.stage.loaded[who] and ui.stage.actors[who].unit_id=="monster_101" and ui.sim.units[who].source_type==FIRE and ui.sim.units[who].skills.is_empty(),"untrained birth uses true actor, no borrowed sample spell"):done();return
	if not ck(click("自动 / 手动"),"second ordinary fight uses real automatic command"):done();return
	var used_basic=false;var second_steps=0
	while ui.sim.result=="" and second_steps<700:
		var actor=str(ui.sim.actor);ui.auto_t.timeout.emit();second_steps+=1;await process_frame
		if actor==who and ui.sim.last_message.contains("普攻"):used_basic=true
	if not ck(ui.sim.result=="win" and int(ui.profile.gold)==104 and int(ui.profile.wins)==2 and click("返回地图"),"second ordinary victory funds lesson; no test money"):done();return
	# Source skill menu still absent on own unit before tuition; all native combat above used actual engine.
	if not ck(click("捕兽与出征") and click("出征"),"open real deployed-pet roster after victory"):done();return
	page=scan_view(ui.body,"capture_page")
	if not ck(choose_owned(page,key) and hatch_journal(page,key) and page.journal_view.individuals.any(func(r):return r.key==key and r.entered and r.wins>=1) and click("研习本宠神技") and page.art_confirm.visible and page.art_confirm.dialog_text.contains("不赋予飞升"),"hatched individual recorded in battle; own skill lesson shown"):done();return
	page.art_confirm.get_cancel_button().pressed.emit();await process_frame
	if not ck(int(ui.profile.gold)==104 and not ui.profile.pets[key].has(Arts.KEY) and click("研习本宠神技"),"cancel lesson leaves all money unchanged"):done();return
	page.art_confirm.get_ok_button().pressed.emit();await process_frame
	var stamp=ui.profile.pets[key].get(Arts.KEY,{})
	if not ck(int(ui.profile.gold)==68 and stamp.get("skill_id")==SKILL and stamp.get("type_id")==FIRE and stamp.get("level")==1 and not click("研习本宠神技"),"one 36-silver real lesson, repeat disabled"):done();return
	var intact=ui.profile.pets[key].birth6==birth and Cap.new().ledger(ui.profile)==before_capture
	for k in original_arts:intact=intact and ui.profile.pets[k].get(Arts.KEY,{})==original_arts[k]
	if not ck(intact and disk().profile.pets[key][Arts.KEY]==JSON.parse_string(JSON.stringify(stamp)),"birth and all previous individual lessons/catches unchanged"):done();return
	if not ck(click("返回探索") and await fresh_home() and await world_from_home() and ui.profile.pets[key].birth6==birth and ui.profile.pets[key][Arts.KEY]==JSON.parse_string(JSON.stringify(stamp)) and click("进入斗法"),"restart persists lesson and real born/deployed identity"):done();return
	who=owned_slot(key);var s=ui.sim
	if not ck(who!="" and s.units[who].skills==[SKILL] and s.units[who].source_appearance=="monster_101" and await wait_actor(who),"actual entrusted pet turn; only its true learned spell"):done();return
	stamp=JSON.parse_string(JSON.stringify(stamp))
	var hp=[s.units.enemy1.hp,s.units.enemy2.hp];var mp:int=s.units[who].mp;var fx=ui.stage.sk_fx
	var old_clip=int(ui.stage.clips[who]);var old_sound=fx.issued_sounds;var old_fx=fx.issued_fx
	var route=fx.describe(SKILL,1)
	if not ck(not route.is_empty() and route.actions.uAtkAction=="950" and route.sounds.is_empty() and route.groups.map(func(x):return x.name)==["conjure-devil","conjure_normal"],"source route on this actual hatched unit; two named original groups and NULL sounds"):done();return
	if not ck(ui.stage.get_node("BattleHUD").command_art.lookup(SKILL,0)!=null and ui.stage.get_node("BattleHUD").command_art.lookup(SKILL,1)!=null,"real original normal and disabled skill icons"):done();return
	if not ck(mp>=500 and click("法术") and click("化骨伤筋　·　500 法力") and ui.stage.get_node("BattleHUD").chosen==SKILL,"real board lists source 500 MP"):done();return
	ui.stage.target_picked.emit("enemy2");ui.auto_t.stop()
	if not ck(s.units[who].mp==mp-500 and s.units.enemy1.hg_turns==2 and s.units.enemy2.hg_turns==2 and hp==[s.units.enemy1.hp,s.units.enemy2.hp],"selected cast affects both with source 2 turns, no direct damage, exactly -500"):done();return
	if not ck(not ui.stage.actors[who].has_source_action(950) and int(ui.stage.clips[who])==old_clip and ui.stage.toast.contains("950") and ui.stage.toast.contains("缺2组") and fx.issued_sounds==old_sound and fx.issued_fx==old_fx,"real supplied sample lacks own 950 and both named groups; no fake clip, sound, or visual substitute"):done();return
	# Let the real stage tween materialize the status labels, not a fabricated damage event.
	var stop=Time.get_ticks_msec()+600
	while ui.stage.tips.filter(func(x):return x.text.contains("易伤")).size()<2 and Time.get_ticks_msec()<stop:await process_frame
	var tips=ui.stage.tips.filter(func(x):return x.text.contains("易伤"))
	if not ck(tips.size()==2 and tips.map(func(x):return x.id).has("enemy1") and tips.map(func(x):return x.id).has("enemy2"),"visible labels originate in actual selected cast and cover just the two enemies"):done();return
	if not ck(click("返回地图") and ui.profile.gold==68 and ui.profile.wins==2 and Cap.new().ledger(ui.profile)==before_capture and ui.profile.pets[key][Arts.KEY]==JSON.parse_string(JSON.stringify(stamp)),"exit partial fight without extra reward, wild capture or change to training"):done();return
	proof={"type":FIRE,"egg":EGG,"uid":birth.uid,"key":key,"purse":[72,32,104,68],"battle_slot":who,"cast_mp":[mp,mp-500],"effect":"2 enemies, +10% incoming for 2 turns, 0 direct damage","second_fight_actions":second_steps,"source_action_absent":950,"missing_effect_groups":["conjure-devil","conjure_normal"],"source_sound_refs":[],"capture_state_unchanged":true}
	done()
