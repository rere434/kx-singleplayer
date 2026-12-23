extends SceneTree
## GUI control/scene integration test. Uses actual PNG/DDS/C3 when available via the external root; headless is NOT pixel verification.
## Use tests/journey_ui.sh, which refuses any pre-existing user data.
const SLOT="user://slot-01.json"
var ui
var failures:Array=[]
var passed:=0
var stations:Array=[]
var external:=""
func ck(ok:bool,detail:String)->bool:
	if ok:passed+=1
	else:failures.append(detail);printerr("JOURNEY_UI_FAIL ",detail)
	return ok
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("JOURNEY_UI_TEST ",JSON.stringify({"passed":passed,"failures":failures,"stations":stations,"headless":DisplayServer.get_name()=="headless"}))
	quit(0 if failures.is_empty() else 1)
func _initialize()->void:call_deferred("run")
func click(name_:String)->bool:
	if not is_instance_valid(ui):return false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text==name_ and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();return true
	return false
func map_index(map_id:String)->int:
	for i in ui.map_picker.item_count:
		if str(ui.map_picker.get_item_metadata(i))==map_id:return i
	return -1
func enabled_map(map_id:String)->bool:
	var i=map_index(map_id)
	return i>=0 and not ui.map_picker.is_item_disabled(i)
func pick_map(map_id:String)->bool:
	if not enabled_map(map_id):return false
	var i:=map_index(map_id)
	ui.map_picker.select(i);ui.map_picker.item_selected.emit(i)
	return str(ui.world_view.state().map)==map_id
func check_hud_contract()->void:
	var w=ui.world_view
	var hud=w.get_node_or_null("ExplorationHUD")
	if not ck(hud!=null and hud.is_visible_in_tree(),"playable HUD in full world"):return
	await process_frame;await process_frame
	ck(ui.column.get_parent().get_theme_constant("margin_left")==0 and not ui.foot.visible and not ui.header_tag.get_parent().visible and ui.body.get_child_count()==1,"world has no old shell margins/sidebar")
	ck(hud.get_rect().size.is_equal_approx(w.size) and w.size.x>=root.get_visible_rect().size.x-2,"world fills actual viewport")
	ck(hud.radar.position.x<w.size.x*.28 and hud.shelf.position.y>w.size.y*.84 and hud.names[0].position.x>w.size.x*.69,"reference corner anchors")
	ck(not hud.shelf.get_rect().intersects(hud.logs.get_rect()) and not hud.track.get_rect().intersects(hud.radar.get_rect()),"HUD interaction regions do not overlap")
	ck(hud.status_names.hero==ui.book.encounter.units[w._avatar_index].name and int(hud.status_names.deployed)==2 and hud.meter_labels[0].text.contains(str(ui.profile.xp)),"status reads profile instead of dummy HP")
	ck(hud.skin.has("Main_HeroBG") and hud.skin.has("Main_TaskBtn") and hud.skin.has("Main_MainBG1") and hud.pet_faces.get("200110")!=null,"resolved original ANI skins and verified pet portrait")
	ck(not hud.drawer.visible and click("地图") and hud.drawer.visible and w._mini and ui.map_picker.is_visible_in_tree(),"actual map button opens navigation + choices")
	ck(click("×") and not hud.drawer.visible and not w._mini,"actual map close restores scene")
	var old=w.state().avatar;w.leader_next();hud._refresh();ck(old!=w.state().avatar and hud.names[0].text.contains(ui.book.encounter.units[w._avatar_index].name),"swapping leader changes real HUD name")
	w.leader_next();hud._refresh()
func start_host()->bool:
	ui=load("res://app/main.tscn").instantiate()
	root.add_child(ui)
	var started:=Time.get_ticks_msec()
	var until:=started+120000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or ui.sim==null or ui.block_save:
		printerr("JOURNEY_HOST_RELOAD_FAIL ",JSON.stringify({"elapsed_ms":Time.get_ticks_msec()-started,"source_ok":ui.scan_result.get("ok",false),"running":ui.scanning!=null,"stage":ui.scan_job.progress().stage if ui.scanning!=null else "done","slot_locked":ui.block_save,"screen":ui.screen}));return false
	for b in ui.body.find_children("*","Button",true,false):
		if (b.text.begins_with("进入地图") or b.text.begins_with("以示范队进图")) and not b.disabled and b.is_visible_in_tree():
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world" and is_instance_valid(ui.map_picker)
	return false
func reload_host()->bool:
	ui.free();ui=null;await process_frame
	return await start_host()
func disk()->Dictionary:
	var o=JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	return o if o is Dictionary else {}
func run()->void:
	root.size=Vector2i(1280,800)
	var isolation=OS.get_environment("KX_JOURNEY_UI_HOME").simplify_path()
	var safe:bool=isolation.is_absolute_path() and isolation.get_file().begins_with("kx-quest-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(isolation+"/") and OS.get_environment("HOME").simplify_path()==isolation
	if not ck(safe and not FileAccess.file_exists(SLOT) and not FileAccess.file_exists("user://connection.json"),"refuse existing/unsafe profile"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path() and DirAccess.dir_exists_absolute(external),"explicit external root"):finish();return
	if not ck(await start_host(),"real host home to exploration"):finish();return
	await check_hud_contract()
	var ids=["bamboo","southgate","hou-pk01","5topure05-01"]
	ck(ui.journey.summary().status=="idle" and enabled_map(ids[3]),"not yet accepted free roam")
	if not ck(click("接取四境传笺") and ui.journey.summary().status=="seek","accept by button"):finish();return
	ck(disk().get("profile",{}).get("journey",{}).get("accepted",false),"accept saved")
	ck(not enabled_map(ids[1]) and not enabled_map(ids[3]) and not pick_map(ids[3]) and ui.world_view.state().map==ids[0],"locked picker")
	var total:int=ui.profile.gold;var items:int=ui.profile.inventory.get("110010",0);var wins:int=ui.profile.wins
	for i in ids.size():
		var q=ui.journey.summary()
		var id:String=ids[i]
		var cell:Array=q.target_cell
		if not ck(q.status=="seek" and q.current_map==id and enabled_map(id),"unlocked stage "+id):finish();return
		if i==2:ck(pick_map(id),"manually select already unlocked stage")
		if not ck(click("前往委托坐标") and ui.world_view.state().map==id,"travel button switches correctly "+id):finish();return
		var marker_label=ui.world_view.get_node_or_null("QuestMarker")
		ck(marker_label!=null and ui.world_view.state().quest_cell==cell and marker_label.get_theme_color("font_color").to_html(false)=="ffe19a","correct gold marker "+id)
		var deadline=Time.get_ticks_msec()+12000
		while ui.journey.summary().status=="seek" and Time.get_ticks_msec()<deadline:await process_frame
		var w=ui.world_view.state()
		if not ck(w.map==id and w.cell==cell and ui.journey.summary().status==("battle" if q.requires_battle else "ready"),"walked route in renderer loop "+id):finish();return
		ck(marker_label.is_visible_in_tree() and marker_label.text.contains(q.stage_title),"marker in view after movement "+id)
		var saved:Dictionary=disk().world
		ck(int(saved.cell[0])==int(cell[0]) and int(saved.cell[1])==int(cell[1]) and saved.map==id,"arrival persisted "+id+" "+JSON.stringify(saved))
		var n:int=0
		if q.requires_battle:
			if not ck(click("开始委托试炼") and ui.screen=="battle" and ui.journey.summary().battle_bound,"registered real trial "+id):finish();return
			if i==1:
				var gold0=ui.profile.gold
				var old_id=ui.sim.battle_id
				ck(click("返回地图") and ui.screen=="world" and ui.journey.summary().status=="battle" and ui.profile.gold==gold0,"leaving cannot pay")
				if not ck(click("开始委托试炼") and ui.sim.battle_id!=old_id,"new battle after returning"):finish();return
			var failed_lock=ProjectSettings.globalize_path(SLOT)+".writing"
			var preaward=ui.profile.duplicate(true);var on_disk_before=FileAccess.get_file_as_bytes(SLOT)
			if i==1 and not ck(DirAccess.make_dir_absolute(failed_lock)==OK,"inject write contention only within isolated test save"):finish();return
			if not ck(click("自动 / 手动") and ui.automated,"start auto UI "+id):finish();return
			var deadline2=Time.get_ticks_msec()+22000
			while ui.sim.result=="" and Time.get_ticks_msec()<deadline2:
				# Ordinary timer timeout signal, same connected handler as realtime. Never set outcome or mutate unit data.
				ui.auto_t.timeout.emit();n+=1;await process_frame
			if i==1:
				ck(ui.sim.result=="win" and ui.profile==preaward and FileAccess.get_file_as_bytes(SLOT)==on_disk_before,"failed ordinary save never credits silver, pets, or victory in memory or on disk")
				ck(ui.journey.summary().status=="battle" and ui.journey.summary().battle_bound,"failed write preserved actual quest battle token")
				ck(click("重试保存战利品") and ui.profile==preaward and ui.log_text.contains("还没存下"),"repeated failed write neither grants nor conceals problem")
				if not ck(DirAccess.remove_absolute(failed_lock)==OK and click("重试保存战利品"),"unblocked isolated save and retried same battle through button"):finish();return
				ck(ui.profile.wins==preaward.wins+1 and ui.profile.gold==preaward.gold+int(ui.book.values.reward_gold) and disk().profile.journey.won,"single successful retry saved normal reward and quest proof together")
			if not ck(ui.sim.result=="win" and ui.journey.summary().status=="ready" and n>0,"auto battle actually won "+id):finish();return
			var after_battle=ui.profile.duplicate(true);ui.refresh_battle()
			ck(ui.profile==after_battle and disk().profile.journey.won,"refresh cannot pay battle twice")
			if not ck(click("返回地图") and ui.journey.summary().status=="ready" and ui.world_view.state().quest_cell==cell,"battle returns to original quest position"):finish();return
		if i==1:
			if not ck(await reload_host(),"restart before station claim"):finish();return
			ck(ui.journey.summary().status=="ready" and ui.world_view.state().cell==cell,"unclaimed win survives restart")
		var old_gold=ui.profile.gold
		if not ck(click("领取本站报酬") and int(ui.profile.gold)==int(old_gold)+int(q.reward.gold),"received exact quest payout "+id):finish();return
		ck(not click("领取本站报酬") and int(ui.profile.gold)==int(old_gold)+int(q.reward.gold),"no duplicate claims "+id)
		ck(disk().profile.journey.receipts.size()==i+1 and ui.journey_caption.is_visible_in_tree(),"receipt and caption "+id)
		stations.append({"map":id,"cell":cell,"trial":q.requires_battle,"turns":n,"gold":q.reward.gold})
	ck(ui.journey.summary().status=="complete" and ui.journey_button.disabled and ui.journey_button.text=="委托已完成","completed control disabled")
	ck(ui.world_view.state().quest_cell.is_empty() and not ui.world_view.get_node("QuestMarker").visible,"finished marker removed")
	var got=JSON.parse_string(JSON.stringify(ui.profile))
	ck(int(got.gold)-total==235+2*int(ui.book.values.reward_gold) and int(got.wins)-wins==2 and int(got.inventory.get("110010",0))-items==1+2*int(str(ui.book.values.reward_item)=="110010"),"combined quest and normal rewards exact")
	if not ck(await reload_host(),"restart completed save"):finish();return
	ck(ui.journey.summary().status=="complete" and got==JSON.parse_string(JSON.stringify(ui.profile)),"completed profile exact on boot")
	ck(enabled_map(ids[0]) and enabled_map(ids[1]) and enabled_map(ids[2]) and enabled_map(ids[3]) and pick_map(ids[0]),"finished freely revisits all four")
	finish()
