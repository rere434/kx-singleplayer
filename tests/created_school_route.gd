extends "res://tests/school_host.gd"
# Crosses explicit new-character creation AND school lessons; never edits profile, battle state or save bytes.
const D=preload("res://app/persistence.gd")
const HERO="岚舟";const PET="小海灯"
var mode="named";var proof={}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("CREATED_SCHOOL_ROUTE ",JSON.stringify({"case":mode,"passed":passed,"failures":failures,"observed":proof,"scope":"Linux headless; visible control signals, game timer advanced; not Win11, mouse or framebuffer"}));quit(0 if failures.is_empty() else 1)
func fresh_home()->bool:
	if is_instance_valid(ui):ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	return ui.screen=="home" and ui.scan_result.get("ok",false) and ui.scan_result.school_training.ok and not ui.block_save
func world_from_home()->bool:
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;return ui.screen=="world" and not ui.training
	return false
func scan_view(n:Node,fn:String):
	if n.get_script()!=null and n.get_script().resource_path.ends_with("/"+fn+".gd"):return n
	for child in n.get_children():
		var found=scan_view(child,fn)
		if found!=null:return found
	return null
func is_named(p:Dictionary)->bool:
	var r:Dictionary=p.get("created_role",{});var s=p.pets.get("starter",{})
	return r.get("name","")==HERO and r.get("school_name","")=="蓬莱" and int(r.get("school_id",-1))==2 and r.get("avatar")=="player_0003" and r.get("starter_type")=="402600" and s.get("name")==PET and s.get("type_id")=="402600" and s.get("avatar")=="monster_536" and s.get("field_slot")=="pet1"
func lessons()->bool:return click("幻兽与装备") and click("装备与战利品") and click("蓬莱法术")
func go_auto()->bool:
	if not ck(click("自动 / 手动") and ui.automated,"ordinary fight auto UI"):return false
	var turns=0;var until=Time.get_ticks_msec()+45000
	while ui.sim.result=="" and turns<600 and Time.get_ticks_msec()<until:
		ui.auto_t.timeout.emit();turns+=1;await process_frame
	proof["auto_actions"]=turns
	return ck(ui.sim.result=="win" and turns>0 and int(ui.profile.wins)==1 and int(ui.profile.gold)==72 and ui.sim.battle_id in ui.profile.claimed,"earned exactly 72 from first regular victory")
func legacy()->void:
	if not ck(await world_from_home() and not ui.profile.has("created_role") and click("进入斗法"),"legacy first game skips optional role selection"):done();return
	if not ck("100003" in ui.sim.units.hero1.skills and "300077" in ui.sim.units.hero2.skills,"old showcase keeps its previous spell loadouts"):done();return
	if not await go_auto():done();return
	if not ck(click("返回地图") and not disk().profile.has("created_role") and not disk().profile.has(M.KEY),"earned and saved real previous-style slot without sect"):done();return
	var kept=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await fresh_home() and not click("创建人物 · 选择原生幻兽") and kept==FileAccess.get_file_as_bytes(SLOT),"cold legacy home offers no creation; slot bytes unchanged"):done();return
	if not ck(await world_from_home() and lessons(),"legacy slot still enters lessons by real menu"):done();return
	var pg=scan_view(ui.body,"school_training_page")
	ck(pg!=null and pg.who.text.contains("旧档") and pg.who.text.contains("旁听") and not ui.profile.has("created_role") and int(ui.profile.gold)==72,"legacy explicitly auditor, 72 retained no automatic overwrite")
	proof["actual_existing_slot_guard"]=true;done()
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-created-school-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not D.slot_artifacts(SLOT),"new isolated empty home, no real player slot touched"):done();return
	if not ck(await fresh_home() and int(ui.profile.gold)==0 and int(ui.profile.wins)==0,"resource hall with empty purse and no wins"):done();return
	if "--legacy-route" in OS.get_cmdline_user_args():mode="existing-legacy";await legacy();return
	if not ck(click("创建人物 · 选择原生幻兽") and ui.screen=="creation","new player takes actual create button"):done();return
	var form=scan_view(ui.body,"creation_page")
	if not ck(form!=null and click("蓬莱") and click("男修 · 0003") and form.model_ok and form.service.schools[2].type_id=="402600" and form.face.texture!=null,"original school table binds source species 402600 and real portrait; male fitted"):done();return
	form.name_input.text=HERO;form.name_input.text_changed.emit(HERO);form.nickname.text=PET;form.nickname.text_changed.emit(PET)
	if not ck(click("体验养宠") and click("核对创建信息") and form.why.text.contains(HERO) and form.why.text.contains(PET) and form.why.text.contains("蓬莱") and not D.slot_artifacts(SLOT),"named role and named pet preview without writing"):done();return
	if not ck(click("确认新建并保存"),"user confirms new profile"):done();return
	await process_frame;await process_frame
	if not ck(ui.screen=="world" and is_named(disk().profile) and ui.world_view.state().avatar=="player_0003" and not ui.profile.has(M.KEY),"birth survives save; male model mounted on actual map"):done();return
	var hud=ui.world_view.get_node("ExplorationHUD");if not ck(hud.status_names.hero==HERO and hud.status_names.pet==PET,"explore HUD shows new name and original starter nickname"):done();return
	if not ck(lessons(),"new character accesses real learning menu"):done();return
	var pg=scan_view(ui.body,"school_training_page")
	if not ck(pg!=null and pg.who.text.contains("蓬莱门人") and not pg.who.text.contains("旁听") and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and int(disk().profile.gold)==0,"member not auditor, no lessons for zero silver"):done();return
	if not ck(click("返回背包") and click("返回探索") and click("进入斗法") and ui.screen=="battle" and not ui.training and ui.sparring_backup.is_empty(),"normal battle entry, not practice or inert fixture"):done();return
	if not ck(ui.sim.units.hero1.name==HERO and ui.sim.units.pet1.source_type=="402600" and ui.stage.starter_faces.has("pet1") and ui.sim.units.pet1.name==PET and ui.sim.units.hero1.skills.is_empty(),"untrained Penglai starts with basic commands only; no Shushan/Luosha demo spells or borrowed heal"):done();return
	if not await go_auto():done();return
	if not ck(disk().profile.pets.starter.xp>0 and click("返回地图") and lessons(),"actual first victory grants starter individual experience; return to school"):done();return
	if not ck(click("治疗系") and preload("res://tests/school_ui_actions.gd").inspect(ui) and int(disk().profile.gold)==72 and preload("res://tests/school_ui_actions.gd").pay(ui) and int(disk().profile.gold)==60 and disk().profile[M.KEY].known.has("200022"),"genuine heal lesson receipt 72→60"):done();return
	if not ck(click("辅助系") and preload("res://tests/school_ui_actions.gd").inspect(ui) and int(disk().profile.gold)==60 and not disk().profile[M.KEY].known.has("200005"),"read-only selection retains funds and known spell list"):done();return
	if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and not preload("res://tests/school_ui_actions.gd").risk_open(ui) and int(disk().profile.gold)==40 and disk().profile[M.KEY].known.size()==2 and disk().profile[M.KEY].kind=="penglai","auxiliary lesson 60→40; two known as actual sect, no repeated charge"):done();return
	proof["identity"]=[HERO,"蓬莱","player_0003"];proof["starter"]=[PET,"402600","536"];proof["payments"]=[0,72,60,40]
	var saved_bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await fresh_home() and not click("创建人物 · 选择原生幻兽") and saved_bytes==FileAccess.get_file_as_bytes(SLOT) and is_named(ui.profile) and ui.profile[M.KEY].kind=="penglai" and int(ui.profile.gold)==40,"cold host re-opens same player with exact on-disk bytes, no new-player overwrite"):done();return
	if not ck(await world_from_home() and lessons(),"restored character can revisit the actual sect page"):done();return
	pg=scan_view(ui.body,"school_training_page")
	if not ck(pg!=null and pg.who.text.contains("蓬莱门人") and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and click("返回背包") and click("返回探索") and click("进入斗法"),"member badge survives cold start; known lesson cannot be charged again"):done();return
	proof["cold_combat"]={"role":ui.sim.units.hero1.name,"skin":ui.sim.units.hero1.source_appearance,"pet":ui.sim.units.pet1.name,"type":ui.sim.units.pet1.source_type,"hero1_known":ui.sim.units.hero1.skills,"companion":ui.sim.units.hero2.skills}
	if not ck(is_named(ui.profile) and int(ui.profile.wins)==1 and ui.sim.units.hero1.skills.size()==2 and ui.sim.units.hero1.name==HERO and ui.sim.units.hero1.source_appearance=="player_0003" and ui.sim.units.pet1.name==PET and "200005" in ui.sim.units.hero1.skills and "200022" in ui.sim.units.hero1.skills and not "200005" in ui.sim.units.hero2.skills,"named male, starter and two hero-one-only spells in genuine rematch"):done();return
	var cast=false
	for i in 50:
		if not await active():continue
		var who=str(ui.sim.actor)
		if who.begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame;continue
		if who!="hero1":
			if not click("防御"):break
			continue
		var mp0=int(ui.sim.units.hero1.mp);var bh=ui.stage.get_node("BattleHUD")
		if not ck(click("法术") and click("神兵护法　·　3 法力") and bh.chosen=="200005","male hero opens real spell selector and chooses his learned skill"):break
		ui.stage.target_picked.emit("hero2")
		var buffed=[];for id in ui.sim.units:
			if int(ui.sim.units[id].get("penglai_guardians",0))>0:buffed.append(id)
		cast=buffed.size()==2 and "hero2" in buffed and int(ui.sim.units.hero1.mp)==mp0-3
		proof["cast"]={"skill":"200005","caster":HERO,"mp_before":mp0,"mp_after":int(ui.sim.units.hero1.mp),"buffed":buffed};break
	if not ck(cast,"real selected spell consumes 3 MP and actually buffs two allies"):done();return
	if not ck(click("返回地图") and int(disk().profile.wins)==1 and int(disk().profile.gold)==40 and disk().profile[M.KEY].known.size()==2 and is_named(disk().profile),"leaving unfinished rematch preserves silver, learned spells and original pet"):done();return
	done()
