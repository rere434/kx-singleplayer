extends "res://tests/adventure_first_pet.gd"
const Yuan=preload("res://game/yuan_ying.gd")
const Dev=preload("res://game/yuanying_growth.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var trace={}
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("YUANYING_GROWTH_HOST ",JSON.stringify({"pass":passed,"fail":failures,"trace":trace}))
	quit(0 if failures.is_empty() else 1)
func hero_turn()->bool:
	var deadline=Time.get_ticks_msec()+60000
	while ui.sim.result=="" and Time.get_ticks_msec()<deadline:
		await process_frame
		var hud=ui.stage.get_node("BattleHUD")
		if ui.sim.actor=="hero1" and not hud.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud.cast_lock and not click("防御"):return false
	return false
func goto_yuan():
	if not click("人物与背包"):return null
	# Button's original graphical label may have text rendered transparent.
	if not click("元婴"):return null
	return view(ui.body,"back_requested") if ui.screen=="yuanying" else null
func current_panel():
	return view(ui.body,"back_requested")
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-yuan-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated new profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await new_adventure() and not ui.profile.has(Yuan.KEY) and Yuan.source_ok(external) and Yuan.policy().unlock_level==70,"real new adventure and default source gate 70"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT);var profile_before=disk().profile
	if not ck(not Yuan.quote(ui.profile,external).ok and not Yuan.quote(ui.profile,"").ok and FileAccess.get_file_as_bytes(SLOT)==raw,"Lv13 cannot activate at default 70"):finish();return
	var f=FileAccess.open(Yuan.OVERRIDE,FileAccess.WRITE)
	f.store_string(JSON.stringify({"unlock_level":13,"level_xp":10,"initial_level":12}));f.close()
	# Only an explicit isolated policy adjustment, not evidence level70 was earned here.
	ui.equipment_page()
	if not ck(click("元婴") and ui.screen=="yuanying","actual native equipment tab"):finish();return
	var panel=current_panel()
	if not ck(panel!=null and panel.native_skin and panel.awaken.text=="凝结元婴" and click("凝结元婴") and panel.confirm.visible,"native panel skin, real activation choice"):finish();return
	panel.confirm.get_cancel_button().pressed.emit();await process_frame
	ck(FileAccess.get_file_as_bytes(SLOT)==raw,"cancel changes nothing")
	click("凝结元婴");var q=panel.offer.duplicate(true)
	ck(not Yuan.commit(ui.profile,external,q,func(_c):return {"ok":false}).ok and not ui.profile.has(Yuan.KEY) and FileAccess.get_file_as_bytes(SLOT)==raw,"atomic writer refusal")
	panel.confirm.get_ok_button().pressed.emit();await process_frame;var first=disk().profile
	if not ck(first.has(Yuan.KEY) and first[Yuan.KEY].level==12 and first[Yuan.KEY].xp==0 and not Yuan.commit(ui.profile,external,q,func(_c):return {"ok":true}).ok,"unique activation saved"):finish();return
	var remainder=first.duplicate(true);remainder.erase(Yuan.KEY)
	remainder.erase("journey");profile_before.erase("journey")
	ck(Trial.same_data(remainder,profile_before),"no copied equipment or reward")
	if not ck(click("返回人物") and click("返回探索") and await reload_host() and click("进入斗法") and await hero_turn(),"cold ordinary gameplay"):finish();return
	var sim=ui.sim;var hero=sim.units.hero1.duplicate(true);var turn=sim.round_no;var pos=sim.pos
	var snapshot=sim.snapshot()
	var assisted=click("辅助")
	if not ck(snapshot.has("yuanying") and snapshot.yuanying.active=="hero" and assisted and click("元婴参战"),"actual switch in assist submenu"):finish();return
	var yuan=sim.units.hero1
	if not ck(sim.round_no==turn and sim.pos==pos and sim.actor=="hero1" and sim.yuan_active=="yuan" and yuan.source_appearance==Yuan.FACE and ui.stage.starter_faces.has("hero1") and not ui.stage.loaded.hero1 and hero.hp==sim.yuan_reserve.hp,"same initiative, genuine yuan portrait, no borrowed model, independent body"):finish();return
	var hp=yuan.hp;var mp=yuan.mp
	if not ck(click("辅助") and click("人物参战") and sim.units.hero1==hero and sim.yuan_reserve.hp==hp and sim.yuan_reserve.mp==mp and click("辅助") and click("元婴参战"),"reversible body change without free restoration"):finish();return
	if not ck(click("普攻"),"yuan can fight"):finish();return
	var before_hp=sim.units.enemy1.hp;step_target("enemy1")
	ck(sim.units.enemy1.hp<before_hp,"yuan basic attack actual HP")
	if not ck(await auto_win(),"ordinary win with yuan active"):finish();return
	var won=disk().profile;var base=int(ui.book.values.reward_xp)
	var side=sim.yuan_active;var hy=int(base*8/10) if side=="hero" else int(base/10);var yy=int(base*3/10) if side=="hero" else base
	trace={"hero":won.xp,"yuan":won[Yuan.KEY],"xp_base":base,"gold":won.gold,"body_at_settlement":side}
	if not ck(won[Yuan.KEY].level==12+int(yy/10) and won[Yuan.KEY].xp==yy%10 and won.xp==hy and won.gold==72 and won.wins==1,"official split matched actual survivor and real yuan level growth"):finish();return
	ck(not ui.growth.claim_reward(ui.profile,ui.sim.snapshot()).ok,"no repeated payout")
	if not ck(click("返回地图") and await reload_host() and Trial.same_data(ui.profile[Yuan.KEY],won[Yuan.KEY]),"cold restart keeps actual growth"):finish();return
	# Earned lvl13+, actual battle-produced item. Open the same panel, allocate ordinary points.
	var old_profile=ui.profile.duplicate(true);var base_rec=Yuan.status(old_profile).data;var cfg=Yuan.policy();var old_stat=Yuan.stats(base_rec,cfg)
	if not ck(won[Yuan.KEY].level>=13 and Dev.view(base_rec).remaining>=3 and int(won.inventory.get("110010",0))==1,"natural battle produces own level points and one eligible plain accessory"):finish();return
	ui.equipment_page()
	if not ck(click("元婴") and ui.screen=="yuanying","return actual panel"):finish();return
	var pg=current_panel()
	pg.increments[0].pressed.emit();pg.increments[2].pressed.emit();pg.increments[4].pressed.emit();pg.decrements[4].pressed.emit();pg.increments[1].pressed.emit()
	var raw_before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(Dev.sum(pg.points)==3 and int(pg.points.hp)==1 and int(pg.points.atk)==1 and int(pg.points.mp)==1 and click("确认配点"),"plus-minus pending and exact three points preview"):finish();return
	var quote2=pg.offer.duplicate(true);pg.confirm.get_cancel_button().pressed.emit();await process_frame
	ck(FileAccess.get_file_as_bytes(SLOT)==raw_before,"cancel leaves both points and inventory")
	var probe=ui.profile.duplicate(true)
	ck(not Yuan.development_commit(probe,external,quote2,func(_x):return {"ok":false}).ok and Trial.same_data(probe,ui.profile),"failed points write atomic")
	click("确认配点");pg.confirm.get_ok_button().pressed.emit();await process_frame
	var after_pts=Yuan.status(ui.profile).data
	if not ck(after_pts.development.points.hp==1 and after_pts.development.points.mp==1 and after_pts.development.points.atk==1 and not Yuan.development_commit(ui.profile,external,quote2,func(_x):return {"ok":true}).ok,"one committed allocation cannot replay"):finish();return
	var paid_stat=Yuan.stats(after_pts,cfg)
	ck(paid_stat.hp==old_stat.hp+18 and paid_stat.mp==old_stat.mp+8 and paid_stat.atk==old_stat.atk+4 and paid_stat.def==old_stat.def,"allocated actually changes expected stats")
	var facts=Dev.source_facts(external)
	var worn_copy=ui.profile.duplicate(true);Gear.change(worn_copy,"charm","110010")
	ck(not Dev.transfer_preview(worn_copy,Yuan.status(worn_copy).data,"charm","110010",facts).ok,"one real item already worn by hero cannot transfer")
	pg.slots.charm.pressed.emit();await process_frame
	if not ck(pg.gear_choice.visible and pg.gear_picker.item_count>=2,"actual verified charm selection opened"):finish();return
	for i in pg.gear_picker.item_count:
		if pg.gear_picker.get_item_metadata(i)=="110010":
			pg.gear_picker.select(i);pg.gear_picker.item_selected.emit(i)
	pg.gear_choice.get_ok_button().pressed.emit();await process_frame
	if not ck(pg.confirm.visible and pg.offer.get("kind")=="gear","physical transfer preview"):finish();return
	var qgear=pg.offer.duplicate(true);pg.confirm.get_ok_button().pressed.emit();await process_frame
	var equipped=disk().profile
	if not ck(int(equipped.inventory.get("110010",0))==0 and equipped[Yuan.KEY].development.slots.charm=="110010" and not Gear.owned(ui.profile,"110010") and not ui.growth.equip(ui.profile,"110010").ok and Trial.same_data(equipped.equipped,old_profile.equipped),"exact one item reserved, unavailable to primary hero"):finish();return
	var cur=Yuan.status(ui.profile).data
	var expected=Yuan.stats(cur,cfg,facts)
	ck(expected.mp==paid_stat.mp+roundi(paid_stat.mp*.04)+8 and not Yuan.development_commit(ui.profile,external,qgear,func(_c):return {"ok":true}).ok,"item uses actual 4 percent plus 8 MP, stale transfer rejected")
	if not ck(click("返回人物") and click("返回探索") and await reload_host(),"full allocation and gear persisted"):finish();return
	# Ordinary loss and temporary changes must not leave a mutated profile.
	if not ck(click("进入斗法") and await hero_turn(),"second ordinary fight"):finish();return
	var before=FileAccess.get_file_as_bytes(SLOT);var s=ui.sim
	ck(s.yuan_reserve.max_hp==expected.hp and s.yuan_reserve.max_mp==expected.mp and s.yuan_reserve.atk==expected.atk and s.yuan_reserve.def==expected.def and s.yuan_reserve.spd==expected.spd,"actual next ordinary reserve loads all five stats")
	var hero_before=s.units.hero1.duplicate(true);ck(click("辅助") and click("元婴参战") and s.units.hero1.max_hp==expected.hp and s.units.hero1.max_mp==expected.mp and s.units.hero1.atk==expected.atk and s.yuan_reserve==hero_before,"actual equipped and trained body replaces actor")
	trace.merge({"before_points":old_stat,"after_points":paid_stat,"after_gear":expected,"independent_item":"110010"})
	ck(click("返回地图") and FileAccess.get_file_as_bytes(SLOT)==before,"abandon gives no XP, no persistent HP loss")
	ui.equipment_page();click("元婴");pg=current_panel();pg.slots.charm.pressed.emit();await process_frame
	pg.gear_picker.select(0);pg.preview_gear_text();pg.gear_choice.get_ok_button().pressed.emit();await process_frame;pg.confirm.get_ok_button().pressed.emit();await process_frame
	ck(int(disk().profile.inventory.get("110010",0))==1 and disk().profile[Yuan.KEY].development.slots.is_empty(),"ordinary unequip returns exact one object")
	finish()
