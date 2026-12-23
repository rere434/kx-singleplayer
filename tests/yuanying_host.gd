extends "res://tests/adventure_first_pet.gd"
const Yuan=preload("res://game/yuan_ying.gd")
var trace={}
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("YUANYING_HOST ",JSON.stringify({"pass":passed,"fail":failures,"trace":trace}))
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
func pg():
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
	f.store_string(JSON.stringify({"unlock_level":13,"level_xp":10}));f.close()
	# Only an explicit isolated policy adjustment, not evidence level70 was earned here.
	ui.equipment_page()
	if not ck(click("元婴") and ui.screen=="yuanying","actual native equipment tab"):finish();return
	var panel=pg()
	if not ck(panel!=null and panel.native_skin and panel.awaken.text=="凝结元婴" and click("凝结元婴") and panel.confirm.visible,"native panel skin, real activation choice"):finish();return
	panel.confirm.get_cancel_button().pressed.emit();await process_frame
	ck(FileAccess.get_file_as_bytes(SLOT)==raw,"cancel changes nothing")
	click("凝结元婴");var q=panel.offer.duplicate(true)
	ck(not Yuan.commit(ui.profile,external,q,func(_c):return {"ok":false}).ok and not ui.profile.has(Yuan.KEY) and FileAccess.get_file_as_bytes(SLOT)==raw,"atomic writer refusal")
	panel.confirm.get_ok_button().pressed.emit();await process_frame;var first=disk().profile
	if not ck(first.has(Yuan.KEY) and first[Yuan.KEY].level==1 and first[Yuan.KEY].xp==0 and not Yuan.commit(ui.profile,external,q,func(_c):return {"ok":true}).ok,"unique activation saved"):finish();return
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
	if not ck(won[Yuan.KEY].level==1+int(yy/10) and won[Yuan.KEY].xp==yy%10 and won.xp==hy and won.gold==72 and won.wins==1,"official split matched actual survivor and real yuan level growth"):finish();return
	ck(not ui.growth.claim_reward(ui.profile,ui.sim.snapshot()).ok,"no repeated payout")
	if not ck(click("返回地图") and await reload_host() and Trial.same_data(ui.profile[Yuan.KEY],won[Yuan.KEY]),"cold restart keeps actual growth"):finish();return
	# Ordinary loss and temporary changes must not leave a mutated profile.
	if not ck(click("进入斗法") and await hero_turn(),"second ordinary fight"):finish();return
	var before=FileAccess.get_file_as_bytes(SLOT);var s=ui.sim
	ck(s.yuan_reserve.max_hp>hp or won[Yuan.KEY].level==1,"new level changes independent stats")
	ck(click("辅助") and click("元婴参战") and click("返回地图") and FileAccess.get_file_as_bytes(SLOT)==before,"abandon gives no XP, no persistent HP loss")
	finish()
