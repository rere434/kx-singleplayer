extends SceneTree
## Integration test. Use full_loop.sh: never open a real player's profile.
## Headless: validates the GUI commands, data, resources and presentation events, not GPU output.
var ui
var outcomes: Dictionary={}
var evidence: Dictionary={}
var cues: Array=[]
var early_stop:=""
var asset_arg:=""
var extra:=""
const SLOT="user://slot-01.json"

func _initialize(): call_deferred("_run")

func check(key:String,ok:bool)->bool:
	outcomes[key]=ok
	if not ok: printerr("FULL_LOOP_FAIL ",key)
	return ok

func finish(reason:String=""):
	early_stop=reason
	if is_instance_valid(ui): ui.free();ui=null
	var all_ok:bool=not false in outcomes.values() and reason.is_empty()
	print("FULL_LOOP ",JSON.stringify({"ok":all_ok,"failure_stage":reason,"checks":outcomes,"evidence":evidence}))
	quit(0 if all_ok else 1)

func pick(list:OptionButton,id:String)->bool:
	for idx in list.item_count:
		if str(list.get_item_metadata(idx))==id and not list.is_item_disabled(idx):
			list.select(idx);list.item_selected.emit(idx);return true
	return false

func find_button(n:Node,prefix:String)->Button:
	if n is Button and n.text.begins_with(prefix) and not n.disabled and n.is_visible_in_tree():return n
	for c in n.get_children():
		var b=find_button(c,prefix)
		if b!=null:return b
	return null

func click(prefix:String)->bool:
	var b=find_button(ui.body,prefix)
	if b==null:return false
	b.pressed.emit()
	return true

func launch()->bool:
	var ps=load("res://app/main.tscn")
	if ps==null:return false
	ui=ps.instantiate()
	if not ui.has_method("enter_world"):return false
	root.add_child(ui)
	var start=Time.get_ticks_msec()
	while ui.scan_result.is_empty() and Time.get_ticks_msec()-start<45000:
		await process_frame
	evidence.scan_files=ui.scan_result.get("counts",{}).get("files",0)
	return ui.scan_result.get("ok",false) and ui.sim!=null and not ui.block_save

func same_pos(expected:Dictionary,current:Dictionary)->bool:
	return expected.map==current.map and int(expected.cell[0])==int(current.cell[0]) and int(expected.cell[1])==int(current.cell[1]) and int(expected.leader)==int(current.leader)

func _run()->void:
	root.size=Vector2i(1280,800)
	var isolation=OS.get_environment("KX_FULL_TEST_PROFILE").simplify_path()
	var data_path=ProjectSettings.globalize_path(SLOT).simplify_path()
	if not check("isolated disposable profile",isolation.is_absolute_path() and isolation.get_file().begins_with("kx-full-") and data_path.begins_with(isolation+"/") and not FileAccess.file_exists(SLOT) and not FileAccess.file_exists("user://connection.json")):finish("refused nonempty or unsafe profile");return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):asset_arg=a.trim_prefix("--asset-root=")
		if a.begins_with("--supplement-root="):extra=a.trim_prefix("--supplement-root=")
	if not check("external root explicitly selected",asset_arg.is_absolute_path() and DirAccess.dir_exists_absolute(asset_arg)):finish("external root");return
	if not check("main scene process scan complete",await launch()):finish("initialization");return
	if not check("exploration screen",click("进入地图") and ui.screen=="world" and ui.world_view!=null):finish("world setup");return
	var w=ui.world_view
	var ws:Dictionary=w.state()
	evidence.map=ws.map;evidence.reachable=ws.reachable;evidence.map_tiles=ws.tile_present;evidence.map_tiles_referenced=ws.tile_references;evidence.supplement_files=ws.supplement_files
	check("real map grid and tiles",ws.external and ws.reachable>1 and ws.tile_present>0)
	if not extra.is_empty():check("supplement forwarded and in use",ws.supplement_root==extra and ws.supplement_files>0)
	var maps=w.list_maps()
	check("available maps listed",maps.size()>=2)
	var default_map=str(ws.map)
	var map_chooser:OptionButton=ui.map_picker
	check("player opens the map drawer before selecting",click("地图") and map_chooser!=null and map_chooser.is_visible_in_tree())
	var switched=false
	for row in maps:
		if row.id!=default_map and map_chooser!=null:
			switched=pick(map_chooser,row.id) and w.state().map==row.id
			break
	check("map selector switches and returns",switched and pick(map_chooser,default_map) and w.state().map==default_map)
	check("player closes the map drawer",click("×") and not map_chooser.is_visible_in_tree())
	var initial=str(w.state().avatar)
	var first_native:bool=w._actor!=null and w._actor.info().native
	w.leader_next()
	check("both native exploration avatars",first_native and initial=="player_0001" and w.state().avatar=="player_0003" and w._actor!=null and w._actor.info().native)
	var cell_start:Vector2i=w._cell
	var moving=false
	for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
		if w.move_to_cell(cell_start+d):moving=true;break
	var deadline=Time.get_ticks_msec()+5000
	while moving and w.state().steps_left>0 and Time.get_ticks_msec()<deadline: await process_frame
	var checkpoint:Dictionary=w.save_state()
	check("actual reachable route traversed",moving and w._cell!=cell_start and w.state().steps_left==0)
	evidence.departure=checkpoint
	if not check("battle screen",click("进入斗法") and ui.screen=="battle" and ui.stage!=null):finish("battle setup");return
	await process_frame
	await process_frame # Container gives the arena a selectable display rectangle.
	ui.sim.rng.seed=11223
	ui.auto_t.stop()
	var sim=ui.sim
	var stage=ui.stage
	var arena=stage.diagnostics()
	check("original battle geometry and music",arena.original_stage and arena.geometry.size()==2 and arena.bgm)
	check("two heroes two pets two enemies",arena.avatars.size()==6 and not false in arena.avatars.values() and sim.units.size()==6)
	var hp0=int(sim.units.hero1.max_hp);var mp0=int(sim.units.hero1.max_mp)
	var battle_id=str(sim.battle_id)
	var hud=stage.get_node("BattleHUD")
	check("source HUD and side layout",hud.ext_count>=6 and hud.skills_btn.has_meta("source_stem") and stage._foot("enemy1").x<stage._foot("hero1").x and stage._foot("enemy1").y<stage._foot("hero1").y)
	for i in 10:
		if sim.actor=="hero1":break
		if str(sim.actor).begins_with("enemy"):ui.advance_auto()
		else:
			await create_timer(.45).timeout
			if not click("防御"):break
		ui.auto_t.stop()
	await create_timer(.46).timeout
	var before_menu=sim.snapshot()
	var has_catch=hud.buttons["捕捉"].disabled
	var assist=click("辅助") and click("道具　·　随身药囊")
	if assist:
		assist=hud.medicine.window.visible and hud.medicine.rows.item_count==4 and hud.medicine.use_btn.disabled and hud.medicine.kit_btn.disabled
		hud.medicine.window.hide()
		assist=click("取消") and assist
	check("regular fight has empty first-entry medicine bag and cannot catch here",has_catch and assist)
	check("cancel menu does not advance",sim.snapshot()==before_menu)
	var open=click("法术");var picked_skill=false
	for skill in hud.menu.get_children():
		if skill.get_meta("skill_id","")=="760023" and skill.is_visible_in_tree():
			skill.pressed.emit();picked_skill=true;break
	check("native command armed and all legal units exposed",open and picked_skill and hud.chosen=="760023" and stage.legal==sim.targets("760023"))
	stage.target_picked.emit("hero1")
	check("friendly cannot be picked for enemy skill",sim.snapshot()==before_menu and hud.chosen=="760023")
	check("cancel aiming costs nothing",click("取消") and sim.snapshot()==before_menu and stage.legal.is_empty())
	if not check("legal selection via skill menu",sim.actor=="hero1" and click("指令列表") and ui.action_list.is_visible_in_tree() and pick(ui.action_list,"760023")):finish("skill menu");return
	var allowed=[]
	for i in ui.target_list.item_count:allowed.append(str(ui.target_list.get_item_metadata(i)))
	if not check("candidate targets are exactly two enemies",allowed.size()==2 and "enemy1" in allowed and "enemy2" in allowed and pick(ui.target_list,"enemy2")):finish("target selection");return
	check("menu selection highlights matching combatant",stage.selected=="enemy2")
	var click_actor=InputEventMouseButton.new()
	click_actor.button_index=MOUSE_BUTTON_LEFT;click_actor.pressed=true
	click_actor.position=stage._chest("enemy1")
	stage._gui_input(click_actor)
	evidence.hitbox={"size":str(stage.size),"at":str(click_actor.position),"selected":stage.selected,"picked":ui.target_list.get_item_metadata(ui.target_list.selected)}
	check("stage hitbox selects corresponding target in menu",stage.selected=="enemy1" and ui.target_list.get_item_metadata(ui.target_list.selected)=="enemy1")
	pick(ui.target_list,"enemy2")
	var h1=int(sim.units.enemy1.hp);var h2=int(sim.units.enemy2.hp)
	var mp=int(sim.units.hero1.mp);var cost=int(ui.book.catalog.skills["760023"].cost)
	var fx=stage.sk_fx
	cues.clear();fx.action_cue.connect(func(sk,phase,act):cues.append([sk,phase,act]))
	var show0=int(fx.issued_fx);var snd0=int(fx.issued_sounds)
	check("cancel list",click("取消"))
	check("open normal magic panel",click("法术"))
	for skill in hud.menu.get_children():
		if skill.get_meta("skill_id","")=="760023" and skill.is_visible_in_tree():skill.pressed.emit();break
	var hit_actor=InputEventMouseButton.new();hit_actor.button_index=MOUSE_BUTTON_LEFT;hit_actor.pressed=true;hit_actor.position=stage._chest("enemy2")
	stage._gui_input(hit_actor)
	check("cast via battlefield target and command hidden during execution",hud.cast_lock and not hud.sidebar.visible)

	ui.auto_t.stop()
	var route=fx.describe("760023")
	evidence.cast={"skill":"760023","target":"enemy2","cost":cost,"mp_before":mp,"mp_after":sim.units.hero1.mp,"enemy2_before":h2,"enemy2_after":sim.units.enemy2.hp,"enemy1_unchanged":int(sim.units.enemy1.hp)==h1}
	check("MP and selected target only",cost>0 and int(sim.units.hero1.mp)==mp-cost and int(sim.units.enemy2.hp)<h2 and int(sim.units.enemy1.hp)==h1)
	await create_timer(.28).timeout
	evidence.fx={"cues":cues.duplicate(true),"shown":fx.issued_fx-show0,"sounds":fx.issued_sounds-snd0,"groups":route.get("groups",[]),"audio":route.get("sounds",{}),"real_cache":arena.fx_ready}
	var groups=[]
	for g in route.get("groups",[]):groups.append(g.name)
	check("real source FX anchors and loaded WAV",arena.fx_ready and "100knife1_conjure" in groups and "100knife1_atk" in groups and ["760023","intone",903] in cues and ["760023","hit",320] in cues and fx.issued_fx-show0>=2 and fx.issued_sounds-snd0>=1)
	var before:Dictionary=ui.profile.duplicate(true)
	if not check("auto mode control",click("自动 / 手动") and ui.automated):finish("auto");return
	var turns=0
	while sim.result=="" and turns<160:
		ui.advance_auto();turns+=1
		await process_frame
	evidence.battle={"turns_after_manual":turns,"round":sim.round_no,"result":sim.result}
	if not check("victory",sim.result=="win"):finish("outcome");return
	var p:Dictionary=ui.profile
	var item=str(ui.book.values.reward_item)
	check("one reward gold item receipt and win",p.wins==before.wins+1 and p.gold==before.gold+ui.book.values.reward_gold and p.claimed.count(battle_id)==1 and p.inventory.get(item,0)==before.inventory.get(item,0)+1)
	evidence.reward={"gold":p.gold-before.gold,"xp":ui.book.values.reward_xp,"item":item,"count":p.inventory.get(item),"wins":p.wins}
	var after_win:Dictionary=p.duplicate(true)
	ui.refresh_battle()
	check("duplicate settlement has no effect",p==after_win)
	if not check("return map control",click("返回地图") and ui.screen=="world"):finish("return");return
	evidence.returned=ui.world_view.save_state()
	check("same map cell and leader",same_pos(checkpoint,ui.world_view.save_state()))
	if not check("pet page control",click("幻兽与装备") and ui.screen=="pets"):finish("pets");return
	var before_pet:Dictionary=p.duplicate(true);var preview=ui.growth.fusion_preview(p,"pet1","feed1")
	var reference:Dictionary=p.pets.pet1.attrs.duplicate(true)
	for attribute in reference:
		reference[attribute]=int(reference[attribute])+floori(maxf(0,float(p.pets.feed1.attrs[attribute])-float(reference[attribute]))*.75)
	evidence.fusion={"before":preview.get("before"),"gains":preview.get("gains"),"expected_after":reference}
	check("75% positive-delta preview is non-mutating",p==before_pet and preview.get("ok",false) and is_equal_approx(float(preview.rate),.75) and preview.after==reference)
	check("choose a real auxiliary and preview without consuming",click("选择 火云老道·副宠") and p==before_pet)
	check("arming the irreversible action does not consume",click("幻化") and p==before_pet)
	check("consumed only selected auxiliary",click("确认消耗副宠并幻化") and not p.pets.has("feed1") and p.pets.has("pet2") and p.pets.pet1.attrs==reference)
	check("battle loot can be equipped",click("装备与战利品") and click("佩戴") and p.equipped==item)
	evidence.equipped=item
	check("save and backup created",FileAccess.file_exists(SLOT) and FileAccess.file_exists(SLOT+".bak"))
	if not click("返回探索"):finish("pet return control");return
	check("manual save control",click("保存进度"))
	var text=FileAccess.get_file_as_string(SLOT)
	var disk=JSON.parse_string(text)
	if not check("valid logical save, no asset paths",disk is Dictionary and disk.get("format")=="kx.offline.save" and not text.contains(asset_arg)):finish("saved file");return
	check("disk contains actual last position and leader",same_pos(checkpoint,disk.world))
	var saved_snapshot=JSON.parse_string(JSON.stringify(p))
	ui.free();ui=null
	await process_frame
	if not check("fresh UI instance reindexes",await launch()):finish("fresh instance");return
	check("fresh instance loaded complete profile",JSON.parse_string(JSON.stringify(ui.profile))==saved_snapshot and ui.profile.equipped==item)
	if not click("进入地图"):finish("reload world control");return
	evidence.reloaded=ui.world_view.save_state()
	check("reload restored position and leader",same_pos(checkpoint,ui.world_view.save_state()))
	if not click("进入斗法"):finish("rebattle control");return
	var eq:Dictionary=ui.book.catalog.items[item]
	var expected_hp=hp0+int(eq.unAttrValueAdd_0)+roundi(hp0*int(eq.unAttrPercentAdd_0)*.01)
	var expected_mp=mp0+int(eq.unAttrValueAdd_1)+roundi(mp0*int(eq.unAttrPercentAdd_1)*.01)
	check("new battle reflects equipped stats and fused pet",ui.sim.battle_id!=battle_id and ui.sim.units.hero1.max_hp==expected_hp and ui.sim.units.hero1.max_mp==expected_mp and ui.sim.units.pet1.max_hp==reference.hp and ui.sim.units.pet1.atk==reference.atk)
	evidence.rebattle={"hero_hp_before":hp0,"hero_hp_after":ui.sim.units.hero1.max_hp,"hero_mp_before":mp0,"hero_mp_after":ui.sim.units.hero1.max_mp,"pet_hp":ui.sim.units.pet1.max_hp}
	finish()
