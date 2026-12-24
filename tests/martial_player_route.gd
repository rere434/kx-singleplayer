extends "res://tests/created_school_route.gd"
# Black-box release acceptance. Separate OS processes share only the save they earned via the game.
const RP="绛雪"
const RN="小绯"
var phase=""
var facts={}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("MARTIAL_PLAYER ",JSON.stringify({"phase":phase,"passed":passed,"failed":failures,"observed":facts}))
	quit(0 if failures.is_empty() else 1)
func labels()->String:
	var out=""
	for n in ui.body.find_children("*","Label",true,false):
		if n.is_visible_in_tree():out+=n.text+"\n"
	return out
func loaded()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var end=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<end:await process_frame
	return ui.screen=="home" and ui.scan_result.get("ok",false) and not ui.block_save
func school_access()->bool:
	return click("幻兽与装备") and click("装备与战利品") and not click("蜀山法术") and not click("蓬莱法术") and click("罗刹法术")
func select_lesson(txt:String)->bool:
	var pg=scan_view(ui.body,"martial_training_page")
	if pg==null:return false
	if not click(txt) and not pg.title.text.contains(txt):return false
	return pg.title.text.contains(txt)
func right_role(p:Dictionary)->bool:
	var r=p.get("created_role",{});var s=p.get("pets",{}).get("starter",{})
	return r.get("name")==RP and int(r.get("school_id",0))==6 and r.get("starter_type")=="312000" and r.get("avatar")=="player_0003" and s.get("name")==RN and s.get("avatar")=="monster_251"
func train_phase():
	if not ck(not D.slot_artifacts(SLOT) and click("创建人物 · 选择原生幻兽"),"enter creation from actually blank slot"):done();return
	var pg=scan_view(ui.body,"creation_page")
	if not ck(pg!=null and click("罗刹") and click("男修 · 0003") and pg.face.texture!=null,"select real school, body, native portrait"):done();return
	pg.name_input.text=RP;pg.name_input.text_changed.emit(RP);pg.nickname.text=RN;pg.nickname.text_changed.emit(RN)
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and right_role(disk().profile),"actual saved male Luosha and native pet"):done();return
	if not ck(int(ui.profile.gold)==0 and school_access() and select_lesson("绝命之刃") and not preload("res://tests/school_ui_actions.gd").can_buy(ui),"no other school controls/no charge for empty purse"):done();return
	if not ck(click("返回背包") and click("返回探索") and click("进入斗法") and not ui.training and ui.sparring_backup.is_empty() and ui.sim.units.hero1.skills.is_empty() and ui.sim.units.pet1.source_type=="312000","real ordinary fight with zero inherited player spells"):done();return
	if not await go_auto():done();return
	facts.earned=proof;facts.first_win_gold=int(disk().profile.gold);facts.level=int(disk().profile.level)
	if not ck(click("返回地图") and school_access() and select_lesson("幻雷之刃") and not preload("res://tests/school_ui_actions.gd").can_buy(ui),"prerequisite really blocks second lesson despite sufficient funds"):done();return
	if not ck(select_lesson("绝命之刃") and preload("res://tests/school_ui_actions.gd").inspect(ui) and disk().profile.gold==72,"read-only quote keeps money"):done();return
	if not ck(preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.gold==58 and disk().profile.martial_lessons.known.has("600008"),"72→58: first paid, persisted prerequisite"):done();return
	if not ck(select_lesson("幻雷之刃") and preload("res://tests/school_ui_actions.gd").pay(ui) and disk().profile.gold==34 and not preload("res://tests/school_ui_actions.gd").can_buy(ui),"58→34: second paid, no duplicate charge"):done();return
	if not ck(click("返回背包") and click("返回探索") and right_role(disk().profile) and disk().profile.wins==1 and disk().profile.martial_lessons.known.size()==2,"one win paid both local courses; no injected currency/levels"):done();return
	facts.payments=[0,72,58,34];facts.map=disk().world;done()
func cast_phase():
	var saved=FileAccess.get_file_as_bytes(SLOT)
	var real=disk();var texts=labels();var xy=real.world.cell
	if not ck(right_role(real.profile) and int(real.profile.wins)==1 and int(real.profile.gold)==34 and not click("创建人物 · 选择原生幻兽"),"real game starts from earlier earned slot, cannot overwrite"):done();return
	if not ck(texts.contains(RP) and texts.contains("罗刹") and texts.contains("竹林") and texts.contains("(%d,%d)"%[int(xy[0]),int(xy[1])]) and texts.contains("探索"),"visible homepage identifies character, actual source map/cell and next activity"):done();return
	facts.home_summary=texts.split("上次旅程：")[-1].split("\n")[0]
	var entered=await world_from_home();var got=ui.world_view.save_state().cell if entered else []
	facts.resume={"entered":entered,"actual":got,"saved":xy,"slot_untouched":saved==FileAccess.get_file_as_bytes(SLOT)}
	if not ck(entered and got.size()==2 and int(got[0])==int(xy[0]) and int(got[1])==int(xy[1]) and facts.resume.slot_untouched,"resume actual earlier map/cell without altering slot at entry"):done();return
	if phase=="recovered":done();return
	if not ck(school_access() and select_lesson("幻雷之刃") and scan_view(ui.body,"martial_training_page").who.text.contains("罗刹门人") and not preload("res://tests/school_ui_actions.gd").can_buy(ui) and click("返回背包") and click("返回探索") and click("进入斗法"),"physical restart retains school, payment, already-known skill and ordinary battle"):done();return
	var known=ui.sim.units.hero1.skills;var fx=ui.stage.sk_fx
	if not ck(known.size()==2 and "600005" in known and "600008" in known and not "200005" in known and ui.sim.units.hero1.name==RP and ui.sim.units.pet1.name==RN and fx!=null,"rematch carries only own learned spells, correct family and pet"):done();return
	var cast=false
	for i in 55:
		if not await active():continue
		var actor=ui.sim.actor
		if str(actor).begins_with("enemy"):ui.auto_t.timeout.emit();await process_frame;continue
		if actor!="hero1":
			if not click("防御"):break
			continue
		var a=ui.sim.units;var hp0=[int(a.enemy1.hp),int(a.enemy2.hp)];var mp0=int(a.hero1.mp)
		if not ck(click("法术") and click("幻雷之刃　·　15 法力") and ui.stage.get_node("BattleHUD").chosen=="600005","player selects learned level-13 attack from actual HUD"):break
		var nfx=int(fx.issued_fx);var snd=int(fx.issued_sounds);var groups={};var anchors={};var validtex=true
		ui.stage.target_picked.emit("enemy1")
		var hp1=[int(a.enemy1.hp),int(a.enemy2.hp)]
		if not ck(hp0[0]>hp1[0] and hp0[1]>hp1[1] and int(a.hero1.mp)==mp0-15,"one targeted choice damages both actual enemies, costs 15 MP"):break
		var tick=Time.get_ticks_msec()+3200
		while Time.get_ticks_msec()<tick:
			for layer in fx.active:
				if str(layer.skill_id)!="600005":continue
				groups[layer.source_group]=true
				if layer.anchor_kind=="target":anchors[str(layer.pos)]=true
				if layer.texture==null or layer.texture.get_size().x<1:validtex=false
			await process_frame
		facts.cast={"spell":"600005","enemy_hp_before":hp0,"enemy_hp_after":hp1,"mana_before":mp0,"mana_after":int(a.hero1.mp),"original_groups":groups.keys(),"target_positions":anchors.keys(),"engine_fx_dispatched":int(fx.issued_fx)-nfx,"source_sound_dispatched":int(fx.issued_sounds)-snd}
		cast=validtex and groups.has("100knife1_conjure") and groups.has("100knife1_atk") and anchors.size()==2 and int(fx.issued_sounds)>snd
		break
	if not ck(cast,"actual battle activates original caster atlas, hit atlas at two positions and real source sound (not screenshots/human-ear)"):done();return
	if not ck(click("返回地图") and right_role(disk().profile) and int(disk().profile.gold)==34 and disk().profile.wins==1,"leave unfinished rematch without extra reward or losing identity"):done();return
	done()
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path();phase=OS.get_environment("KX_ROUTE_PHASE")
	if not ck(home.get_file().begins_with("kx-martial-player-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and phase in ["earn","replay","missing","recovered"],"isolated user directory and explicit phase"):done();return
	var old=FileAccess.get_file_as_bytes(SLOT) if FileAccess.file_exists(SLOT) else PackedByteArray()
	if not ck(await loaded(),"resource-table scan completed on real main scene"):done();return
	if phase=="earn":await train_phase();return
	if phase=="missing":
		var t=labels()
		if not ck(right_role(disk().profile) and t.contains(RP) and t.contains("map/map/bamboo.dmap") and t.contains("切回") and not click("进入地图　→") and not click("创建人物 · 选择原生幻兽") and FileAccess.get_file_as_bytes(SLOT)==old,"wrong root may list another map but offers no false resume and never changes earned slot"):done();return
		done();return
	await cast_phase()
