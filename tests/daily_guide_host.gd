extends "res://tests/online_practice_host.gd"
const Guide=preload("res://game/daily_guide.gd")
const Balloon=preload("res://game/local_balloon.gd")
const Benefits=preload("res://game/blessing_experience.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("DAILY_GUIDE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func board():
	return ui.world_view.find_child("DailyGuideHost",true,false)
func open_board()->bool:
	if not click("今日推荐"):return false
	return board()!=null and board().opened
func map_load()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+180000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<t:await process_frame
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world"
	return false
func exact_hit(k)->bool:
	for b in k.field.drawn:
		if not k.model.popped.has(b.id) and b.kind==k.model.target and Rect2(35,45,730,426).has_point(b.p):
			var m=InputEventMouseButton.new();m.button_index=MOUSE_BUTTON_LEFT;m.pressed=true;m.position=b.p;k.field._gui_input(m);return true
	return false
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(h.get_file().begins_with("kx-daily-guide-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated actual previously earned formal source slot"):done();return
	var actual=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if not ck(actual.profile.wins>=6 and actual.profile[Practice.KEY].claimed==3 and not actual.profile.has(Balloon.KEY) and not actual.profile.has(Benefits.KEY),"M48 verified actual source curve, no today's reward yet"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000})
	write_opt(Practice.LOCAL,{"minute_seconds":600})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await map_load(),"cold load actual original map and named slot"):done();return
	var old=disk();var oldloc=ui.world_view.state().cell
	if not ck(open_board(),"actual new HUD today button"):print("BOARD_REASON ",board().model.error if board()!=null and board().model!=null else "no board");done();return
	var d=board();var m=d.model
	if not ck(m.rows.size()==48 and m.recommends.size()==20 and m.activities.size()==79 and m.balloon_source(),"all source 26+17+1+4 rows, 20 level ranges, 5 raid+74 activity"):done();return
	ck(m.rows.p18.Task_id==m.rows.t13.Task_id and m.rows.p18.Name!=m.rows.t13.Name and m.rows.t11.Task_id==m.rows.t12.Task_id and m.rows.t11.Type!=m.rows.t12.Type,"source collisions are distinct original section keys")
	var fake=ui.profile.duplicate(true);fake.level=19
	ck(not m.eligible(m.rows.F1,fake) and m.eligible(m.rows.F1,ui.profile) and not m.eligible(m.rows.p1,ui.profile),"original20 recommendation and real LuoCha not treated as old five school codes")
	var mon=Time.get_unix_time_from_datetime_string("2026-12-21T13:30:00")
	ck(Guide.scheduled(m.rows.t3,mon)=="原周表时段吻合" and Guide.scheduled(m.rows.t3,mon+86400*5)=="原星期不符" and Guide.scheduled(m.rows.t12,mon).begins_with("历史"),"verified schedule at Beijing timezone and old explicit dates never current")
	ck(d.balloon_note.text.contains("正式可用") and not d.balloon_btn.disabled and d.practice_note.text.contains("祝福有效"),"real live existing ballot and active practice status in original recommendation panel")
	for sz in [Vector2i(1280,800),Vector2i(900,570),Vector2i(720,480)]:
		root.size=sz
		for i in 5:await process_frame
		ck(Rect2(Vector2.ZERO,Vector2(sz)).encloses(d.panel.get_global_rect()),"real panel fits "+str(sz))
	root.size=Vector2i(1280,800);await process_frame
	d.tabs[1].pressed.emit();await process_frame
	var pos=d.source_keys.find("F1")
	if not ck(pos>=0 and not d.source_keys.has("p1"),"eligible original today table filters absent old LuoCha entries and displays F1"):done();return
	d.list.select(pos);d.list.item_selected.emit(pos)
	ck(not d.list_action.disabled and d.detail.text.contains("357,252"),"actual button for verified F1 exact old city cell")
	for i in d.source_keys.size():
		if d.source_keys[i]!="F1":
			d.list.select(i);d.list.item_selected.emit(i)
			ck(d.list_action.disabled and d.detail.text.contains("尚未接入"),"unsupported old task read-only");break
	d.tabs[2].pressed.emit();await process_frame
	ck(d.source_keys.size()==17 and d.source_keys.has("t12"),"actual old calendar shows all 17 rows")
	d.list.select(d.source_keys.find("t12"));d.list.item_selected.emit(d.source_keys.find("t12"))
	ck(d.detail.text.contains("历史") and d.detail.text.contains("不会"),"historic date explicitly nonlive")
	for n in d.body.get_children():
		if n is OptionButton:n.select(1);n.item_selected.emit(1);break
	ck(d.source_keys.size()==79 and d.detail.text.contains("原宣传奖励") and d.detail.text.contains("不可领取"),"actual 79 preview rows, no claim")
	d.tabs[3].pressed.emit();d.tabs[0].pressed.emit();await process_frame
	if not ck(disk()==old and ui.world_view.state().cell==oldloc,"all information tabs read-only and unchanged original position"):done();return
	# Original daily benefit taken through the current same practice host, not duplicate reward implementation.
	d.daily_btn.pressed.emit()
	if not ck(not d.opened and host().opened and not host().daily_btn.disabled,"board opens actual existing practice consumer for explicit daily claim"):done();return
	host().daily_btn.pressed.emit();await process_frame
	var granted=disk().profile
	if not ck(granted.has(Benefits.KEY) and int(granted[Benefits.KEY].end)-int(granted[Benefits.KEY].start)==3600,"actual current same daily receipt persisted"):done();return
	host().close()
	if not ck(open_board() and board().daily_note.text.contains("已领"),"board now reads actual existing day receipt"):done();return
	d=board();d.balloon_btn.pressed.emit();await process_frame
	var b=ui.world_view.get_node("ExplorationHUD").balloon_host
	if not ck(not d.opened and b.opened and not b.start_btn.disabled,"today board opens real original balloon consumer, no auto reward"):done();return
	ck(not disk().profile.has(Balloon.KEY),"viewing/start prompt no reservation")
	b.start_btn.pressed.emit();await process_frame
	if not ck(b.mode=="playing" and disk().profile[Balloon.KEY].state=="started","actual 1/day start receipt through original game"):done();return
	var start=Time.get_ticks_msec()
	while b.mode=="playing" and Time.get_ticks_msec()-start<35000:
		exact_hit(b);await process_frame
	if not ck(b.mode=="result" and b.model.correct>=20 and b.ended.ok and Time.get_ticks_msec()-start>=29000,"30 real seconds actual rendered hit gameplay settles"):done();return
	var after=disk().profile;var receipt=after[Balloon.KEY]
	if not ck(receipt.state=="finished" and receipt.xp>0 and after.wins==old.profile.wins and after.gold==old.profile.gold and after[Benefits.KEY]==granted[Benefits.KEY],"actual XP receipt only, no other duplicated rewards or currency"):done();return
	var pv=XP.preview(granted,"hero",int(granted.level),int(granted.xp),int(receipt.xp),int(ui.book.values.level_xp),int(b.model.settings.level_cap))
	ck(pv.ok and pv.level==after.level and pv.xp==after.xp,"actual same original interpreted source curve applied once")
	b.result_close.pressed.emit();await process_frame
	if not ck(open_board() and board().balloon_note.text.contains("今日已使用") and board().daily_note.text.contains("已领"),"reopened board reflects two actual independent daily receipts"):done();return
	board().close();ui.free();ui=null;await process_frame
	if not ck(await map_load() and open_board(),"actual cold reload stored daily activity menu"):done();return
	d=board()
	ck(d.balloon_note.text.contains("今日已使用") and d.daily_note.text.contains("已领") and disk().profile[Balloon.KEY]==receipt and disk().profile[Benefits.KEY]==granted[Benefits.KEY],"cold board derives exact reward and used day from actual ledger")
	d.balloon_btn.pressed.emit();await process_frame
	b=ui.world_view.get_node("ExplorationHUD").balloon_host
	ck(b.opened and b.start_btn.disabled and not b.practice_btn.disabled,"same board cannot regrant, practice separate")
	b.close()
	evidence={"rows":m.rows.size(),"advice":m.recommends.size(),"activities":m.activities.size(),"actual_xp":receipt.xp,"hits":receipt.correct,"day_zone_balloon":8,"day_zone_double":0,"day_redeemed":true,"map":oldloc,"original_skin_count":d.native_skin}
	done()
