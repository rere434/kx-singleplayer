extends Control
## Local desktop client. Source directories never supply executable scripts.
const Disk = preload("res://app/persistence.gd")
const FirstSteps = preload("res://app/first_steps.gd")
const ReturnBrief = preload("res://app/return_brief.gd")
const Catalog = preload("res://runtime/local_catalog.gd")
const SourcePrepare=preload("res://runtime/source_prepare.gd")
const SETTINGS = "user://connection.json"
# Selected exactly once at startup. This is a local-only launcher feature.
var active_slot:int=0
# Last exact bytes this instance read or durably wrote; no derivation from live mutable state.
var slot_revision:String=""
# Opt-in actual play entry: never creates a role, changes slots, or starts a demo implicitly.
var play_pending:=false
var SLOT:String:
	get:return Disk.slot_path(active_slot)
const JADE=Color("#a6d1aa")
const INK=Color("#102b29")
const GOLD=Color("#edd5a4")
const MIST=Color("#bfd2c6")
const WHITE=Color("#f2f4e7")
var source=""
var supplement=""
var prepare_cfg={}
var codex_path="user://kx_codex/catalog.json"
var training=false
var training_backup:Dictionary={}
var selection_mode="primary"
var scan_result={}
var entry_hint:Dictionary={}
var entry_detail:=""
var profile={}
var world_record={"id":"bamboo"}
var book
var growth
var sim
var screen=""
var log_text=""
var block_save=false
var xp_source_mismatch=false
var store_error=""
var scanning:Thread
var scan_job
var scan_generation:=0
var scan_requested:Dictionary={}
var scan_progress:Label
var scan_cancelled:=false
var header_tag:Label
var column:VBoxContainer
var body:HBoxContainer
var foot:Label
var directory:FileDialog
var pop:ConfirmationDialog
var world_view
var journey=preload("res://game/journey.gd").new()
var local_quest_index
var local_quest_root:=""
var journey_caption:Label
var journey_button:Button
var map_picker:OptionButton
var quest_tick:=0.
var last_journey_key=""
var battle_map_id=""
var field_catalog
var field_previous:Dictionary={}
# Parsed source identity/terrain is reused across park battles; every actual
# transfer/capture still rechecks its exact source hashes in the contract.
var school_park_source
var gather_session:Dictionary={} # Non-persistent interrupted raw work; no partial saved product.
const GatherInterruption=preload("res://game/gather_interruption.gd")
var field_label=""
var sparring_backup:Dictionary={}
var hunt_session:Dictionary={} # A source quest fight can never issue ordinary win/loot.
var bamboo_trial_session:Dictionary={} # Dedicated local milestones, never an ordinary payout.
var sparring_catalog
var taming_catalog
var sparring_root=""
var stage
var events_bar:Label
var action_list:OptionButton
var target_list:OptionButton
var auto_t:Timer
var automated=false
var local_auto_orders:Dictionary={}
var local_auto_capture:Dictionary={}
var auto_order_owner=""
var auto_round_ceiling:=0
const AutoOrders=preload("res://game/auto_orders.gd")
var local_auto_patrol
var local_boss_session:Dictionary={}
var practice_clock=preload("res://game/practice_clock.gd").new()
var immortal_clock=preload("res://game/immortal_clock.gd").new()
var person_achievement_service
var person_achievement_writing=false
var person_achievement_pending=false
var autoplay_test=false
var test_result={}
var job_kind=""
var version_tag="0.1"
var avatar_ids={"hero1":"player_0001","hero2":"player_0003","pet1":"monster_101","pet2":"monster_146","enemy1":"monster_469","enemy2":"monster_470"}
var session_notice=""
func cbox(bg:Color,border:Color=Color("#335149"),r:int=8)->StyleBoxFlat:
	var s=StyleBoxFlat.new(); s.bg_color=bg;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(r)
	s.content_margin_left=14;s.content_margin_right=14;s.content_margin_top=10;s.content_margin_bottom=10
	return s
# Long command lists stay usable at the minimum Windows client size.
func scroll_column(p:Control,spacing:int=8)->VBoxContainer:
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;p.add_child(scroll)
	var result=vbox(scroll,spacing);result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return result
func label(t:String,sz:int=17,col:Color=MIST)->Label:
	var q=Label.new();q.text=t;q.add_theme_color_override("font_color",col);q.add_theme_font_size_override("font_size",sz);q.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return q
func btn(t:String,cb:Callable,primary:bool=false)->Button:
	var b=Button.new();b.text=t;b.pressed.connect(cb);b.custom_minimum_size.y=42;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",cbox(Color("#315849") if primary else Color("#203e38"),Color("#849e75") if primary else Color("#416053")))
	b.add_theme_stylebox_override("hover",cbox(Color("#406557"),Color("#afbd8b")));b.add_theme_color_override("font_color",WHITE);return b
func margin(p:Node,px:int=18)->MarginContainer:
	var m=MarginContainer.new();for key in ["margin_left","margin_right","margin_top","margin_bottom"]: m.add_theme_constant_override(key,px)
	p.add_child(m);return m
func vbox(p:Node,spacing:int=10)->VBoxContainer:
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",spacing);p.add_child(v);return v
func panel(p:Node,width:int=0)->PanelContainer:
	var q=PanelContainer.new();q.add_theme_stylebox_override("panel",cbox(Color("#18332f")));q.size_flags_vertical=Control.SIZE_EXPAND_FILL
	if width>0:q.custom_minimum_size.x=width
	else:q.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.add_child(q);return q
func tell(t:String)->void:
	log_text=t
	if is_instance_valid(foot):foot.text=t
func forget_children(n:Node)->void:
	for q in n.get_children(): n.remove_child(q);q.queue_free()
func _ready()->void:
	preload("res://runtime/player_preferences.gd").initialize()
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_min_size(Vector2i(890,570))
	var fonts=SystemFont.new();fonts.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Source Han Sans CN","sans-serif"])
	var local_theme=Theme.new();local_theme.default_font=fonts;theme=local_theme
	var back=ColorRect.new();back.color=Color("#0c201e");add_child(back);back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m=margin(self,18);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column=vbox(m,11);var top=HBoxContainer.new();column.add_child(top);top.add_theme_constant_override("separation",16)
	var mark=label("開",34,GOLD);mark.custom_minimum_size.x=48;top.add_child(mark)
	var name=label("开心   /   单机行记",26,WHITE);name.size_flags_horizontal=Control.SIZE_EXPAND_FILL;top.add_child(name)
	var player_setup=btn("系统设置",open_player_settings);player_setup.name="OpenPlayerSettings";top.add_child(player_setup)
	header_tag=label("LOCAL  •  OFFLINE",13,JADE);header_tag.autowrap_mode=TextServer.AUTOWRAP_OFF;header_tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;header_tag.custom_minimum_size.x=156;top.add_child(header_tag)
	var line=HSeparator.new();column.add_child(line);body=HBoxContainer.new();body.add_theme_constant_override("separation",12);body.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(body)
	foot=label("本地优先　/　不登录，不联网，不改原资源",15,JADE);column.add_child(foot)
	directory=FileDialog.new();directory.file_mode=FileDialog.FILE_MODE_OPEN_DIR;directory.access=FileDialog.ACCESS_FILESYSTEM;directory.title="选择含 ani、c3、map、data、ini 的已导出资源根目录";directory.dir_selected.connect(choose_directory);add_child(directory)
	pop=ConfirmationDialog.new();add_child(pop)
	auto_t=Timer.new();auto_t.wait_time=.42;auto_t.timeout.connect(advance_auto);add_child(auto_t)
	var choose=Disk.select_slot(OS.get_cmdline_user_args(),OS.get_cmdline_args())
	if not choose.ok:
		block_save=true;screen="invalid_slot";store_error=choose.message
		header_tag.text="OFFLINE  /  档位未打开";body.add_child(label(store_error,19,GOLD));body.add_child(btn("退出",func():get_tree().quit(2)))
		printerr("KX_SLOT_INVALID: "+store_error)
		if DisplayServer.get_name()=="headless": get_tree().quit(2)
		return
	active_slot=choose.number
	play_pending=OS.get_cmdline_user_args().has("--play")
	var cfg=Disk.read_json(SETTINGS)
	if cfg.ok:
		source=str(cfg.value.get("root",""));supplement=str(cfg.value.get("supplement",""))
	var helper=Disk.read_json("user://prepare.local.json")
	if helper.ok:
		prepare_cfg=helper.value
		if str(prepare_cfg.get("root",""))==source:
			supplement=str(prepare_cfg.get("supplement_map",supplement))
	var override_path="user://rules.local.json";var cli_root=null;var cli_extra=null
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):cli_root=a.trim_prefix("--asset-root=")
		elif a.begins_with("--supplement-root="):cli_extra=a.trim_prefix("--supplement-root=")
		elif a.begins_with("--codex-index="):codex_path=a.trim_prefix("--codex-index=")
		elif a.begins_with("--rules-file="):override_path=a.trim_prefix("--rules-file=")
	if cli_root!=null and str(cli_root)!=source:
		source=str(cli_root);supplement=""
	if cli_extra!=null:supplement=str(cli_extra)
	var book_script=load("res://rules/rule_book.gd");var sim_script=load("res://game/battle_sim.gd");var pro_script=load("res://game/progression.gd")
	if book_script!=null and book_script.can_instantiate():
		book=book_script.new()
		var r:Dictionary=book.load_override_file(override_path) if FileAccess.file_exists(override_path) else book.setup()
		if not r.ok:store_error="开发参数无效，没有静默替换："+str(r.get("errors",[]));book=null
	if book!=null and sim_script!=null and sim_script.can_instantiate() and pro_script!=null and pro_script.can_instantiate():
		sim=sim_script.new();sim.setup(book);growth=pro_script.new();growth.setup(book);profile=growth.new_profile()
		var path_issue=Disk.slot_path_problem(SLOT)
		var load_slot=Disk.read_json(SLOT) if path_issue=="" else {"ok":false,"message":path_issue}
		if load_slot.ok:
			var v=Disk.unpack_slot(load_slot.value)
			if v.ok:profile=v.profile;world_record=v.world;slot_revision=str(load_slot.sha256)
			else:store_error=v.message;block_save=true
		elif not load_slot.get("absent",false):store_error=load_slot.message;block_save=true
		elif Disk.slot_artifacts(SLOT):store_error="检测到遗留的存档备份、临时写档或写入标记。已保留文件，不新建覆盖。";block_save=true
	else:
		if store_error.is_empty():store_error="玩法模块未完整加载，请运行完整版本。"
	home()
	if not source.is_empty():start_scan.call_deferred(source)
func open_directory(mode:String)->void:
	selection_mode=mode
	directory.title="选择地图补充包目录（可选）" if mode=="extra" else "选择已导出资源根目录"
	directory.popup_centered_ratio(.72)
func choose_directory(path:String)->void:
	if selection_mode=="extra":
		supplement=path;entry_hint={};entry_detail=""
		Disk.write_json(SETTINGS,{"root":source,"supplement":supplement})
		home();tell("已记住补充目录，下次进入地图时加载。")
	else:
		if path!=source:supplement=""
		start_scan(path)
func start_scan(path:String)->void:
	# Latest choice wins, without waiting on the UI thread for an older stage.
	scan_generation+=1;scan_cancelled=false
	scan_requested={"source":path,"generation":scan_generation}
	if scanning!=null:
		scan_job.cancel()
		source=path;scan_result={};entry_hint={};entry_detail=""
		home();tell("已改选目录；正在安全停止上次读取。")
		return
	_launch_scan()
func _launch_scan()->void:
	if scan_requested.is_empty():return
	var request=scan_requested;scan_requested={}
	source=str(request.source);training=false;scan_result={};entry_hint={};entry_detail="";field_catalog=null;sparring_catalog=null;taming_catalog=null;sparring_root="";local_quest_index=null;local_quest_root=""
	scan_job=SourcePrepare.new();scanning=Thread.new()
	var values:Dictionary=book.values.duplicate(true) if book!=null else {}
	var e=scanning.start(scan_job.run.bind(source,int(request.generation),values,book!=null,codex_path))
	if e!=OK:
		scanning=null;scan_job=null
		scan_result={"ok":false,"status":"scan_start_failed"}
		home();tell("不能启动后台读取："+error_string(e));return
	home();tell("正在后台只读准备资料；可取消或改选目录。")
func cancel_scan()->void:
	if scanning==null:return
	scan_generation+=1;scan_requested={};scan_cancelled=true;scan_job.cancel()
	scan_result={};entry_hint={};entry_detail=""
	tell("已取消，等待当前只读步骤安全结束；不会应用这次结果。")
	if is_instance_valid(scan_progress):scan_progress.text="已取消，正在安全结束…"
func _scan_joined(result:Variant)->void:
	# Joined first: worker-owned RefCounted objects may now be accessed by this main thread.
	if not scan_requested.is_empty():_launch_scan();return
	if scan_cancelled or not result is Dictionary or result.get("generation")!=scan_generation or result.get("source")!=source or result.get("cancelled",false):
		scan_result={"ok":false,"status":"cancelled"};entry_hint={};entry_detail="";home()
		tell("已停止本次读取，未应用原件、未改存档。可重新选择目录。");return
	if result.has("failure") or not result.get("scan") is Dictionary:
		scan_result={"ok":false,"status":"prepare_failed"};entry_hint={};entry_detail="";home();tell(str(result.get("failure","后台读取失败。")));return
	scan_result=result.scan
	if result.has("book"):
		book=result.book
		growth.setup(book);growth.initials=result.births;growth.birth_codex=result.codex_path
		sim.setup(book)
		book.attach_egg_source(source if scan_result.get("ok",false) else "",growth.initials)
	xp_source_mismatch=not preload("res://game/experience_progression.gd").source_matches(profile,book.experience_source)
	if scan_result.get("ok",false):
		Disk.write_json(SETTINGS,{"root":source,"supplement":supplement})
		tell("已索引 %d 个本地文件。可识别不等于已接玩法。" % int(scan_result.counts.files))
	else:tell("当前目录未能用作原资源根；请看左侧「下一步」。没有改动存档。")
	home()
	if play_pending:_resolve_play_entry()
var pact_poll=0.0
var pact_seen_events:Variant=null
var pact_seen_n=-1
var pact_due=0
func _pact_clock()->void:
	var pact=preload("res://game/pet_soul_pact.gd")
	var record=profile.get(pact.KEY)
	if not record is Dictionary or not record.get("events") is Array:return
	var events=record.events
	if not is_same(events,pact_seen_events) or events.size()!=pact_seen_n:
		pact_seen_events=events;pact_seen_n=events.size();pact_due=pact.next_due(profile)
	if pact_due<=0 or int(Time.get_unix_time_from_system())<pact_due:return
	if screen=="world":
		if not is_instance_valid(world_view):return
		var loc=world_view.state()
		if not loc.get("external",false) or loc.get("tour",true) or loc.get("engaged",true) or loc.get("sword_flying",true) or int(loc.get("steps_left",-1))!=0:return
		capture_world()
	# The schedule is only a wake hint. On actual expiry, settle replays and CAS-checks the full ledger.
	if pact.settle(profile,_commit_mode_candidate.bind(screen,source)):
		pact_seen_events=null;pact_seen_n=-1
func _process(_dt:float)->void:
	if profile.has("local_pet_soul_pact_v1") and not training and not block_save and scan_result.get("ok",false) and screen in ["world","pets","equipment","grocery"] and sparring_backup.is_empty() and hunt_session.is_empty():
		pact_poll+=_dt
		if pact_poll>=2.0:
			pact_poll=0.;_pact_clock()
	practice_clock.tick(self)
	immortal_clock.tick(self)
	if screen=="world" and is_instance_valid(world_view) and not training:
		quest_tick+=_dt
		if quest_tick>=0.18:
			quest_tick=0.
			var w=world_view.save_state();var k=JSON.stringify([w.map,w.cell])
			if k!=last_journey_key:last_journey_key=k;track_quest_position(w)
	if scanning!=null:
		if is_instance_valid(scan_progress):
			var status=scan_job.progress()
			var text="已取消，正在安全结束…" if scan_cancelled else ("正在停止上次读取，稍后检查新目录…" if not scan_requested.is_empty() else str(status.stage)+" · 后台读取")
			if scan_progress.text!=text:scan_progress.text=text
		if not scanning.is_alive():
			var x=scanning.wait_to_finish();scanning=null;scan_job=null
			_scan_joined(x)
func _resolve_play_entry()->void:
	if screen!="home" or scanning!=null:return
	if block_save or growth==null or sim==null:
		play_pending=false;tell(store_error if not store_error.is_empty() else "角色或本机规则不能读取。没有换档或覆盖。");return
	if not scan_result.get("ok",false) or int(scan_result.get("counts",{}).get("world_candidates",0))==0:
		tell("先选择包含原地图的资源目录，再继续旅程。没有建档。");return
	# One-shot: Back, rescanning, or returning from a battle must not reopen a role.
	play_pending=false
	if not Disk.slot_artifacts(SLOT):
		if scan_result.get("collisions",{}).has("map/map/bamboo.dmap") or not scan_result.get("paths",{}).has("map/map/bamboo.dmap"):
			tell("新人物需要有效的竹林出生地图 map/map/bamboo.dmap；可在资源台核对或更换目录。未建立档案。");return
		creation_page();return
	var brief:Dictionary=ReturnBrief.summary(profile,world_record,scan_result)
	if not FileAccess.file_exists(SLOT) or not brief.can_resume:
		tell(str(brief.hint) if not brief.can_resume else "这个档位仍有待恢复文件，不能自动开新角色。");return
	if not profile.has("created_role"):
		tell("此档是旧示范队，不是带门派的正式人物。可手动进图，或用另一个空档建角。未改档。");return
	var cell=world_record.get("cell")
	var map_id=world_record.get("map")
	if not map_id is String or map_id.is_empty() or not cell is Array or cell.size()!=2:
		tell("正式档没有完整的原图和格点记录；留在资源台检查，未自动推算出生点。");return
	for axis in cell:
		if not (axis is int or axis is float) or not is_finite(float(axis)) or float(axis)!=floorf(float(axis)) or float(axis)<0.0 or float(axis)>100000.0:
			tell("归档格点不是有效整数。没有截断坐标或改写存档。");return
	enter_world(true)
func capture_world()->void:
	if is_instance_valid(world_view):
		var data=world_view.save_state()
		if not data.is_empty():world_record=data
func shell(s:String):
	if screen=="world" and s!="world" and gather_session.get("state")=="ready":gather_session={}
	if s!="world" and s!="battle":gather_session={}
	capture_world()
	# Retire the old arena's pending presentation even when the next scene is
	# another battle (e.g. explicit next state in the nine-battle practice).
	auto_t.stop()
	if is_instance_valid(stage) and stage.has_method("invalidate_presentation"):stage.invalidate_presentation()
	if s!="battle":automated=false
	screen=s;world_view=null;stage=null;journey_caption=null;journey_button=null;map_picker=null;forget_children(body)
	header_tag.text="OFFLINE  /  "+{"home":"资源台","world":"探索","battle":"斗法","pets":"养成","report":"资源报告","capture":"捕兽与出征","equipment":"人物与背包","hero_points":"人物配点","market":"本机饰品铺","creation":"创建人物","school":"本门法术","alchemy":"本机炼丹","taming":"本机驯兽委托","sparring":"无奖演武","disaster_practice":"九战预演","roster_discovery":"本机物种","map_browser":"本机原图游览","codex":"幻兽宝典","content":"本机图鉴"}.get(s,s)
func open_player_settings()->void:
	if is_instance_valid(get_node_or_null("PlayerSettingsDialog")):return
	if screen=="battle" and is_instance_valid(stage):
		automated=false;auto_t.stop();auto_round_ceiling=0
		stage.get_node("BattleHUD").sync(sim.snapshot(),sim.actions(),automated)
	var panel=preload("res://app/player_settings_page.gd").new()
	add_child(panel);panel.setup(source)
	panel.applied.connect(func(prefs:Dictionary):
		if screen=="battle" and is_instance_valid(stage):stage.refresh_player_preferences(prefs)
		_resume_after_player_settings.call_deferred()
	)
	panel.canceled.connect(func():panel.queue_free();_resume_after_player_settings.call_deferred())
	panel.popup_centered()
func _resume_after_player_settings()->void:
	if screen=="battle" and is_instance_valid(stage):refresh_battle()
func home()->void:
	if not training and preload("res://game/local_rebirth.gd").locked(profile):rebirth_page();return
	shell("home")
	if training:
		training=false
		if not training_backup.is_empty():
			profile=training_backup.profile;world_record=training_backup.world;training_backup={}

	var left=scroll_column(margin(panel(body),20),13);left.add_child(label("旅程  01",14,JADE));left.add_child(label("从本地资源出发",36,GOLD));left.add_child(label("下一步 · 单机辅助",15,JADE))
	var key=[source,str(world_record.get("map",world_record.get("id","bamboo"))),world_record.has("cell"),scan_result.get("status",""),scanning!=null]
	if entry_hint.get("key")!=key:
		entry_hint=FirstSteps.overview(source,scan_result,world_record,scanning!=null);entry_hint.key=key;entry_detail=""
	if scan_result.get("status")=="cancelled":entry_hint.text="已停止本次读取。重新选择或扫描目录后才可进入正式游戏。"
	var helper=label(str(entry_hint.text),17);helper.name="FirstStepHint";left.add_child(helper)
	for child in entry_hint.nested:
		var n=btn("检查子目录："+str(child),_select_nested_root.bind(source,str(child)));left.add_child(n)
	if entry_hint.detail:
		var check=btn("检查本次开局素材",_audit_entry);check.name="CheckFirstStep";left.add_child(check)
		if entry_detail!="":
			var detail=label(entry_detail,15);detail.name="FirstStepResult";left.add_child(detail)
	if entry_hint.action=="tour":
		left.add_child(btn("核验并游览这张原图",_open_entry_tour.bind(str(entry_hint.map))))
	left.add_child(HSeparator.new());left.add_child(label("当前资源目录",14,JADE));left.add_child(label(source if not source.is_empty() else "尚未选择。在资源目录中应能看到 c3、map、ani 等子目录。",17))
	var go=btn("选择资源目录…",func():open_directory("primary"),true);left.add_child(go)
	if scanning!=null:
		scan_progress=label("正在后台读取…",15,GOLD);scan_progress.name="SourcePrepareProgress";left.add_child(scan_progress)
		left.add_child(btn("取消本次读取",cancel_scan))
	if not source.is_empty():var rs=btn("重新扫描 / 资源已搬家",func():start_scan(source));rs.disabled=scanning!=null;left.add_child(rs)
	if scan_result.get("ok",false):
		left.add_child(btn("选择地图补充目录…" if supplement.is_empty() else "更换已选地图补充目录…",func():open_directory("extra")))
	var info="尚未读取实体文件" if scan_result.is_empty() else "目录版本 %s   /   %s 个已索引文件" % [scan_result.get("version","?"),scan_result.get("counts",{}).get("files",0)]
	if not scan_result.is_empty() and not scan_result.get("ok",false):info="这个目录还不能作为完整资源根。"
	left.add_child(label(info,15,JADE))
	var side=scroll_column(margin(panel(body,330),8),10);side.add_child(label("我的行囊",25,GOLD))
	side.add_child(label("单人本地档  %02d  /  06　·　单机辅助"%active_slot,15));side.add_child(label("等级 %d　/　金币 %d　/　胜场 %d"%[int(profile.get("level",0)),int(profile.get("gold",0)),int(profile.get("wins",0))]))
	if xp_source_mismatch:side.add_child(label("此档的原经验表不匹配。请选择原经验表相同的资源根；不会重算或覆盖已有XP。",15,Color("#f2b09e")))
	var has_map=scan_result.get("ok",false) and int(scan_result.get("counts",{}).get("world_candidates",0))>0
	var can_create=has_map and not training and not block_save and not Disk.slot_artifacts(SLOT) and ResourceLoader.exists("res://app/creation_page.gd")
	if can_create:side.add_child(btn("创建人物 · 选择原生幻兽",creation_page,true))
	var saved=FileAccess.file_exists(SLOT)
	var brief:Dictionary=ReturnBrief.summary(profile,world_record,scan_result)
	if saved and not block_save:
		side.add_child(label("上次旅程："+str(brief.hero)+" ｜ "+str(brief.map)+str(brief.position),15,GOLD))
		side.add_child(label(str(brief.hint),13,JADE))
	var enter=btn("进入地图 · 示范队（无本门修习）" if can_create else "进入地图　→",enter_world,not can_create);enter.disabled=not has_map or sim==null or block_save or xp_source_mismatch or (saved and not brief.can_resume);side.add_child(enter)
	if has_map and not block_save and not xp_source_mismatch and (not saved or brief.can_resume):
		side.add_child(btn("建角后查看原作新手引导" if can_create else "查看原作新手引导",open_newplayer_from_home))
	if can_create:side.add_child(label("想学门派技能，请创建人物。示范队的胜利也会保存并占用本档；它不能补选门派。",13,JADE))
	if scanning==null and not source.is_empty() and DirAccess.dir_exists_absolute(source) and ResourceLoader.exists("res://app/map_browser.gd"):
		side.add_child(btn("本机原图游览 · 不改存档",open_map_browser))
	if has_map and ResourceLoader.exists("res://app/source_arena_picker.gd") and ResourceLoader.exists("res://game/source_encounters.gd"):
		side.add_child(btn("自选演武 · 无奖励",sparring_page))
	if has_map and saved and not block_save and not xp_source_mismatch and preload("res://game/role_creation.gd").opening_mode(profile)=="adventure":
		side.add_child(btn("九战预演 · 无奖励",disaster_practice_page))
		side.add_child(btn("飞升 · 本机九阵晋升",formal_ascension_page))
		var earth=preload("res://game/ascension_authority.gd").effective_status(profile,source)
		if earth.ok and earth.rank>=19:side.add_child(btn("天仙 · 本机晋升",heaven_ascension_page))
		if earth.ok and earth.rank>=11:side.add_child(btn("主动历练 · 特殊属性",active_practice_page))
		if preload("res://game/local_rebirth.gd").failure(profile).ok:side.add_child(btn("兵解恢复 · 本机可选",rebirth_page))
	if scan_result.get("ok",false) and not has_map:
		side.add_child(label("只找到部分本机资料，未发现 map/map/*.dmap。可查图鉴，不能当作原图游玩。",14,JADE))
	if not has_map and scanning==null and sim!=null and not block_save:
		side.add_child(btn("体验原创练习场（无原素材）",start_training))
	var codex_btn=btn("幻兽宝典",codex);codex_btn.disabled=scanning!=null;side.add_child(codex_btn);var archive=btn("本机物品 / 技能图鉴",content_browser);archive.disabled=not scan_result.get("ok",false);side.add_child(archive);var report_btn=btn("资源诊断",report);report_btn.disabled=scanning!=null;side.add_child(report_btn);side.add_child(btn("单机参数 / 存档说明",show_rules))
	if not store_error.is_empty():side.add_child(label(store_error,14,Color("#f2b09e")))
func _select_nested_root(parent:String,child:String)->void:
	if screen!="home" or scanning!=null or source!=parent or not child in FirstSteps.child_roots(parent):return
	selection_mode="primary";choose_directory(parent.path_join(child))
func _open_entry_tour(id:String)->void:
	open_map_browser()
	if screen=="map_browser" and body.get_child_count()==1:
		var pg=body.get_child(0)
		if pg.has_method("focus_physical_map"):pg.focus_physical_map(id)
func _audit_entry()->void:
	if screen!="home" or scanning!=null or not entry_hint.get("detail",false):return
	var key=entry_hint.key.duplicate();var check=body.find_child("CheckFirstStep",true,false)
	if not check or check.disabled:return
	check.disabled=true;check.text="正在核对本机原件…"
	# Let the button repaint; never block home navigation on startup with a full battle audit.
	await get_tree().process_frame
	if screen!="home" or scanning!=null or entry_hint.get("key")!=key:return
	entry_detail=FirstSteps.audit(source,supplement,str(entry_hint.map),scan_result)
	home()
func open_map_browser()->void:
	if screen!="home" or training or scanning!=null or source.is_empty() or not DirAccess.dir_exists_absolute(source):return
	var script_path="res://app/map_browser.gd"
	if not ResourceLoader.exists(script_path):tell("本次未附原图游览模块，原角色与存档不变。");return
	var view=load(script_path)
	if view==null or not view.can_instantiate():tell("原图游览暂不能打开，未更改旅程。");return
	shell("map_browser");var pg=view.new();body.add_child(pg);pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL;pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(home);pg.setup(source,supplement)
func open_newplayer_from_home()->void:
	if screen!="home" or not scan_result.get("ok",false) or block_save:return
	# The guide is not consent to start a persistent unnamed sample party in an empty slot.
	if not Disk.slot_artifacts(SLOT):
		creation_page(true);return
	enter_world()
	_show_original_guide_here()
func _show_original_guide_here()->void:
	if screen!="world" or not is_instance_valid(world_view):return
	var j=world_view.find_child("QuestJournalHost",true,false)
	if j!=null and j.has_method("open_newplayer"):j.open_newplayer()
	else:tell("当前版本未安装新手原线资料页。")
func creation_page(guide_after:bool=false)->void:
	if screen!="home" or training or growth==null or block_save or not scan_result.get("ok",false) or Disk.slot_artifacts(SLOT):return
	var path="res://app/creation_page.gd"
	if not ResourceLoader.exists(path):tell("没有安装角色创建模块。");return
	var view=load(path)
	if view==null or not view.can_instantiate():tell("创建人物界面未能载入，没有写档。");return
	shell("creation");var wrap=vbox(margin(panel(body),6),4);var pg=view.new();wrap.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(home);pg.created.connect(func():
		enter_world()
		if guide_after:_show_original_guide_here()
	);pg.setup(source,growth,_create_first_profile.bind(source))
func _create_first_profile(candidate:Dictionary,where:Dictionary,selected_root:String)->Dictionary:
	if screen!="creation" or training or block_save or source!=selected_root or not scan_result.get("ok",false):return {"ok":false,"message":"创建时资源或页面已改变，没有存档。"}
	if not candidate.get("created_role") is Dictionary or not where.get("fresh_spawn",false) or where.get("leader") not in [0,1]:return {"ok":false,"message":"建档输入不完整，没有存档。"}
	# Perform the same terrain/collision install as play, before taking this save slot.
	# Detached control: does not instantiate the HUD, play music, write data, or load scripts from assets.
	var world_script=preload("res://world/kx_world.gd")
	var probe=world_script.new()
	if not supplement.is_empty():probe.set_supplement_root(supplement)
	var expected=str(where.get("map","bamboo"))
	var ok:bool=probe.setup(source,expected)
	var observed:Dictionary=probe.state();var born:Dictionary=probe.save_state()
	var has_ground:bool=ok and probe.has_viewable_source_terrain();probe.free()
	var map_id=str(born.get("map",""));var relative="map/map/"+map_id.to_lower()+".dmap"
	if not has_ground or not observed.get("external",false) or int(observed.get("reachable",0))<2 or int(observed.get("tile_present",0))<1 or not scan_result.get("paths",{}).has(relative) or scan_result.get("collisions",{}).has(relative):
		return {"ok":false,"message":"所选目录的出生地图、可走格或原图块不完整；没有建档。可返回更换资源目录后重试。"}
	born.leader=int(where.leader)
	var data=Disk.pack_slot(candidate,born,str(scan_result.get("version","")))
	if not Disk.unpack_slot(data).ok:return {"ok":false,"message":"角色存档校验不符。"}
	var result=Disk.write_first_slot(SLOT,data)
	if result.ok:
		profile=candidate.duplicate(true);world_record=born.duplicate(true);slot_revision=str(result.sha256);xp_source_mismatch=false
		local_auto_orders={};local_auto_capture={};auto_order_owner=""
	return result
func start_training()->void:
	if growth==null or block_save:return
	training_backup={"profile":profile.duplicate(true),"world":world_record.duplicate(true)}
	training=true;profile=growth.new_profile();world_record={}
	enter_world()
func content_browser()->void:
	shell("content")
	var box=vbox(margin(panel(body),10),8);var page=preload("res://app/content_browser.gd").new();box.add_child(page);page.setup(source)
	box.add_child(btn("返回资源台",home))
func codex()->void:
	shell("codex")
	var maincol=vbox(margin(panel(body),14),9)
	var atlas=preload("res://app/codex_page.gd").new();maincol.add_child(atlas);atlas.setup(codex_path,source)
	maincol.add_child(btn("返回资源台",home))
func show_rules()->void:
	pop.dialog_text="单机补充规则可在规则JSON或Godot .tres调整。同种单副宠的初始属性若较高，默认吸收正差的75%；有历史算例，舍入、多副宠及其他属性不视为已证。\n存档备份位于本机用户数据目录。\n"+OS.get_user_data_dir();pop.title="规则与存档";pop.get_cancel_button().hide();pop.popup_centered(Vector2i(600,280))
func report()->void:
	shell("report");var left=vbox(margin(panel(body),12),12);left.add_child(label("只读来源报告",30,GOLD));left.add_child(label("发现文件 ≠ 成功解析 ≠ 依赖齐全 ≠ 画面验收 ≠ 接入玩法。",19,JADE))
	var tabs=TabContainer.new();tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL;left.add_child(tabs)
	var Summary=preload("res://runtime/source_admission.gd");var admitted=Summary.build(scan_result,book)
	var readable=TextEdit.new();readable.name="玩法来源摘要";readable.editable=false;readable.text=Summary.human(admitted);readable.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;tabs.add_child(readable)
	var text_box=TextEdit.new();text_box.name="目录原始报告";text_box.editable=false;text_box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var small=scan_result.duplicate(false);small.erase("paths");small.erase("sample_paths");small.erase("collisions");var ds:Array=small.get("diagnostics",[]);small["diagnostics"]=ds.slice(0,12);small["source_admission"]=admitted;text_box.text=JSON.stringify(small,"  ");tabs.add_child(text_box)
	left.add_child(btn("返回",home))
func enter_world(exact_resume:bool=false)->void:
	if not training and preload("res://game/local_rebirth.gd").locked(profile):rebirth_page();return
	if not training and preload("res://game/school_park_state.gd").active(profile):
		if not preload("res://game/school_park_state.gd").allowed_world(profile,str(world_record.get("logical_arrival","")),str(world_record.get("map",""))):
			tell("本人后山日票与实际保存图域不符；不移人或覆盖旧档。");return
		exact_resume=true
	if not training and xp_source_mismatch:tell("此角色绑定的原经验表与所选目录不符；更换正确原目录后才可继续，未改档。");return
	if not training and (not scan_result.get("ok",false) or int(scan_result.get("counts",{}).get("world_candidates",0))==0):tell("当前没有已展开的原地图。");return
	shell("world");var wscript=load("res://world/kx_world.gd")
	if wscript==null or not wscript.can_instantiate():home();tell("地图模块缺失");return
	world_view=wscript.new();world_view.size_flags_horizontal=Control.SIZE_EXPAND_FILL;world_view.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(world_view)
	if not training and world_view.has_method("set_auxiliary_move_guard"):world_view.set_auxiliary_move_guard(func(_kind:String)->String:return "本机后山访问仅实际步行，先找护宠师返回师门。" if preload("res://game/school_park_state.gd").active(profile) else preload("res://game/cargo_movement.gd").reason(profile))
	if not training and world_view.has_method("set_travel_gate"):world_view.set_travel_gate(func(map_id:String)->bool:return not block_save and not preload("res://game/school_park_state.gd").active(profile) and FileAccess.file_exists(SLOT) and not preload("res://game/role_creation.gd").get_role(profile).is_empty() and journey.can_enter(map_id))
	if not training and world_view.has_method("set_travel_persist"):world_view.set_travel_persist(_persist_native_landing.bind(world_view,profile,source,SLOT))
	world_view.encounter_requested.connect(enter_battle);world_view.notice.connect(tell)
	if not training and world_view.has_signal("source_quest_requested"):
		world_view.source_quest_requested.connect(inspect_source_quest)
	if not supplement.is_empty() and not training:world_view.set_supplement_root(supplement)
	var initial_map=str(world_record.get("map",world_record.get("id","bamboo")))
	var hand_view={}
	if not training and profile.has("created_role"):
		hand_view=preload("res://game/iron_weapon.gd").new().checked_appearance(source,profile)
		world_view.set_actor_hands(source,hand_view.modes)
	var ok=world_view.setup("" if training else source, initial_map)
	if ok and not training and world_record.has("cell") and str(world_view.state().get("map",""))!=initial_map:
		world_view=null;home();tell("当前资源目录没有存档地图 "+initial_map+"；请换回含该图的目录，没有用另一张地图代替或覆盖存档。");return
	if not ok or (not training and str(world_view.state().get("map",""))=="fixture"):
		if is_instance_valid(world_view):world_view=null
		home();tell("目标地图未能读取：请检查 DMAP 版本或更换资源目录。没有用练习场替代原地图，也未覆盖存档。");return
	if ok and not training and world_record.get("fresh_spawn",false) and not world_record.has("cell"):
		var fresh=world_view.save_state()
		fresh.leader=world_record.get("leader",0)
		if world_view.restore_state(fresh):world_record=fresh
	if ok and world_record.has("cell") and not training:
		if not world_view.restore_state(world_record):
			if exact_resume:
				world_view=null;home();tell("当前素材不能恢复存档落点。已停在资源台，没有移动人物、换图或覆盖存档。");return
			tell("存档格点在当前目录中无效，已返回安全出生点。")
	world_view.resume_world()
	if not training and not block_save:
		world_view.set_ghoststep_provider(_ghoststep_world.bind(world_view,profile,source))
	if not training:
		var landscape=preload("res://world/region_music.gd").new();landscape.name="OriginalRegionMusic";world_view.add_child(landscape);landscape.setup(world_view,source)
		var ambience=preload("res://world/native_ambient.gd").new();ambience.name="OriginalMapAmbience";world_view.add_child(ambience);ambience.setup(world_view)
	last_journey_key=""
	if not training:
		var ok_j=journey.attach_profile(profile)
		if not ok_j.ok:tell(str(ok_j.message))
		journey.set_available(world_view.list_maps())
	world_view.map_changed.connect(func(_id):capture_world();last_journey_key="";sync_journey_ui();_record_achievements_here.call_deferred())
	var hud=preload("res://world/exploration_hud.gd").new()
	world_view.add_child(hud);world_view.set_fullscreen_hud(true);hud.setup(self,world_view)
	if not training and not block_save:
		if not is_instance_valid(local_auto_patrol):
			local_auto_patrol=preload("res://world/auto_patrol_controller.gd").new();add_child(local_auto_patrol);local_auto_patrol.setup(self)
		local_auto_patrol.attach(hud,world_view)
		var incense_host=preload("res://world/avoid_incense_host.gd").new();hud.add_child(incense_host);incense_host.setup(hud,world_view,self)
		var potion_host=preload("res://world/double_experience_host.gd").new();hud.add_child(potion_host);potion_host.setup(hud,world_view,self)
		var local_boss_host=preload("res://world/local_world_boss_host.gd").new();hud.add_child(local_boss_host);local_boss_host.setup(hud,world_view,self)
		var online_practice=preload("res://world/online_practice_host.gd").new();hud.add_child(online_practice);online_practice.setup(hud,world_view,self)
		var immortal_vessel=preload("res://world/immortal_vessel_host.gd").new();hud.add_child(immortal_vessel);immortal_vessel.setup(hud,world_view,self)
		var achievement_host=preload("res://world/person_achievements_host.gd").new();hud.add_child(achievement_host);achievement_host.setup(hud,world_view,self)
		_record_achievements_here.call_deferred()
	if not training and not block_save:
		var ranger=preload("res://app/field_taming_node.gd").new()
		world_view.add_child(ranger)
		ranger.setup(world_view,source,profile,growth.initials,_commit_field_cage.bind(ranger,world_view,profile,source,SLOT))
	# World is the canvas. Restore the desktop shell at the moment its world leaves the tree.
	var m=column.get_parent();var top=header_tag.get_parent();var divider=column.get_child(1)
	for k in ["margin_left","margin_right","margin_top","margin_bottom"]:m.add_theme_constant_override(k,0)
	top.hide();divider.hide();foot.hide()
	world_view.tree_exiting.connect(func():
		if is_instance_valid(m):
			for k in ["margin_left","margin_right","margin_top","margin_bottom"]:m.add_theme_constant_override(k,18)
		if is_instance_valid(top):top.show()
		if is_instance_valid(divider):divider.show()
		if is_instance_valid(foot):foot.show()
	)
	map_picker=hud.picker
	if not training:
		var merchant_path="res://world/merchant_host.gd"
		if world_view.has_method("set_merchant_host") and ResourceLoader.exists(merchant_path):
			var merchant_script=load(merchant_path)
			if merchant_script and merchant_script.can_instantiate():
				var merchant=merchant_script.new();world_view.add_child(merchant)
				merchant.setup(world_view,profile,source,_commit_world_shop.bind(world_view,profile,source,SLOT),book)
		if not block_save and not preload("res://game/role_creation.gd").get_role(profile).is_empty():
			var production=preload("res://world/native_production_host.gd").new();world_view.add_child(production)
			production.setup(world_view,profile,source,_commit_world_shop.bind(world_view,profile,source,SLOT))
		journey_caption=hud.qtext;journey_button=hud.qbutton;sync_journey_ui()
		# Independent task window indexes only local material; missing optional module never blocks walking.
		var journal_path="res://app/quest_journal_host.gd"
		if ResourceLoader.exists(journal_path):
			var journal_script=load(journal_path)
			if journal_script and journal_script.can_instantiate():
				var j=journal_script.new();j.name="QuestJournalHost";hud.native_track.add_child(j);j.story_level_step=int(book.values.level_xp);j.story_writer=func(candidate:Dictionary)->Dictionary:
					if training or block_save or not is_instance_valid(world_view):return {"ok":false,"message":"不允许写入"}
					capture_world();return _store_slot(candidate,world_record)
				if j.has_signal("hunt_start_requested"):j.hunt_start_requested.connect(hunt_start)
				j.depot_writer=_commit_world_shop.bind(world_view,profile,source,SLOT)
				j.setup(source,profile,world_view)
				if not training and not block_save:
					var trial=preload("res://quests/bamboo_trial/board.gd").new();world_view.add_child(trial);trial.setup(self,world_view,j)
				var survey=preload("res://quests/fieldlog/panel.gd").new();world_view.add_child(survey);survey.setup(self,world_view)
				var arrival=preload("res://app/arrival_guide.gd").new()
				world_view.add_child(arrival)
				arrival.setup(self,world_view,j)
				if j.has_method("attach_task_overview"):j.attach_task_overview(self)
	if not ok:tell("所选地图未完整加载，查看来源报告或选择其他地图。")
	elif not hand_view.is_empty() and not hand_view.ok:tell(str(hand_view.message)+" 未更改装备；探索可继续。")
	elif gather_session.get("state")=="ready":tell("采集战已胜并保存。留在原资源格，打开地图→挖矿与伐木，继续剩余工作或放弃。")

func _ghoststep_world(avatar:String,expected_world,expected_profile:Dictionary,expected_source:String)->int:
	if training or block_save or xp_source_mismatch or screen!="world" or not is_instance_valid(expected_world) or expected_world!=world_view or not is_same(profile,expected_profile) or source!=expected_source:return 0
	return preload("res://game/ghoststep.gd").active_pct(profile,book.combat_school_advanced.get(6),avatar)

func _persist_native_landing(destination:Dictionary,w,expected_profile:Dictionary,expected_root:String,expected_slot:String)->Dictionary:
	return _persist_landing_common(profile,destination,w,expected_profile,expected_root,expected_slot)

## Shared narrow quest bridge used ONLY as World._install_map's final commit
## after a real scene/terrain/target proof. It may alter exactly one named
## quest ledger (never money, skills, gear, pets, XP or other profile fields).
## The owning feature's validator must prove its exact NPC/witness, prior
## state, source/target and receipt; existing native landing is unchanged.
func _persist_validated_quest_landing(candidate:Dictionary,destination:Dictionary,w,expected_profile:Dictionary,expected_root:String,expected_slot:String,quest_key:String,validate_transition:Callable)->Dictionary:
	if quest_key not in ["native_tower_entry_v1","local_school_park_v1"] or not validate_transition.is_valid() or not is_instance_valid(w) or not is_instance_valid(world_view) or w!=world_view or w.is_queued_for_deletion() or not is_same(profile,expected_profile) or source!=expected_root or SLOT!=expected_slot or training or block_save or screen!="world":
		return {"ok":false,"message":"独立任务转场身份或已核事务写入器不符，未写。"}
	var recovery=preload("res://game/local_rebirth.gd")
	if recovery.locked(profile) or recovery.locked(candidate) or not candidate.has(quest_key):
		return {"ok":false,"message":"封存人物或缺唯一任务账，未转场。"}
	var compare=preload("res://quests/bamboo_trial/trial.gd")
	var a=profile.duplicate(true);var b=candidate.duplicate(true);a.erase(quest_key);b.erase(quest_key)
	if not compare.same_data(a,b) or compare.same_data(profile.get(quest_key),candidate.get(quest_key)):
		return {"ok":false,"message":"只允许本次指定任务账变化，其他人物、物品、经验均不得变化。"}
	var state=w.state();state["loaded_dmap_sha256"]=w._loaded_dmap
	var before=profile.duplicate(true);var chosen=candidate.duplicate(true);var landing=destination.duplicate(true)
	var verified=validate_transition.call(before.duplicate(true),chosen.duplicate(true),landing.duplicate(true),state.duplicate(true))
	if not verified is bool or not verified or not compare.same_data(profile,before):
		return {"ok":false,"message":"真实任务身份、原目标或拟入账标记未核/校验期间原档变化，未转场。"}
	return _persist_landing_common(chosen,landing,w,expected_profile,expected_root,expected_slot)

func _persist_landing_common(candidate:Dictionary,destination:Dictionary,w,expected_profile:Dictionary,expected_root:String,expected_slot:String)->Dictionary:
	if training or block_save or screen!="world" or not scan_result.get("ok",false) or not is_instance_valid(w) or w!=world_view or w.is_queued_for_deletion() or not is_same(profile,expected_profile) or source!=expected_root or SLOT!=expected_slot:
		return {"ok":false,"message":"已离开该场景或人物档；转场未存入。"}
	var current_role=preload("res://game/role_creation.gd").get_role(profile)
	if current_role.is_empty() or not FileAccess.file_exists(SLOT):
		return {"ok":false,"message":"原路线仅开放给已建立的正式人物档；示范队不写该路。"}
	var write_issue=Disk.slot_path_problem(SLOT)
	if not write_issue.is_empty():return {"ok":false,"message":write_issue}
	var f=Disk.read_json(SLOT)
	if not f.ok:return {"ok":false,"message":"当前角色档读取失败，未覆盖。"}
	var disk=Disk.unpack_slot(f.value)
	var saved_role=preload("res://game/role_creation.gd").get_role(disk.get("profile",{})) if disk.ok else {}
	if saved_role.is_empty() or saved_role.name!=current_role.name or saved_role.avatar!=current_role.avatar or saved_role.starter_type!=current_role.starter_type or int(saved_role.school_id)!=int(current_role.school_id) or int(saved_role.leader)!=int(current_role.leader):
		return {"ok":false,"message":"当前档人物身份已变或损坏，未覆盖。"}
	var now=w.state()
	if not now.external or now.tour or now.engaged or now.steps_left!=0 or now.source!=source or not journey.can_enter(str(destination.get("map",""))):
		return {"ok":false,"message":"当前人物或目标不允许转场。"}
	var r=_store_slot(candidate,destination)
	if r.get("ok",false):
		if not is_same(profile,candidate):profile.assign(candidate)
		world_record=destination.duplicate(true)
	return r

func _commit_field_cage(candidate:Dictionary,marker,expected_world,expected_profile:Dictionary,expected_root:String,expected_slot:String)->Dictionary:
	if not is_instance_valid(marker) or marker.is_queued_for_deletion() or not is_instance_valid(expected_world) or not is_instance_valid(world_view) or marker.w!=expected_world or expected_world!=world_view or not marker.logic.at_place(expected_world.state()):
		return {"ok":false,"message":"已经离开驯宠位置，没有发宠或扣除物品。"}
	# The same atomic world save binds the exact scene, character object, slot and resource root.
	return _commit_world_shop(candidate,expected_world,expected_profile,expected_root,expected_slot)

func _commit_world_shop(candidate:Dictionary,expected_world,expected_profile:Dictionary,expected_root:String,expected_slot:String)->Dictionary:
	if training or block_save or screen!="world" or not scan_result.get("ok",false) or not is_instance_valid(expected_world) or not is_instance_valid(world_view) or expected_world!=world_view or expected_world.is_queued_for_deletion() or not is_same(profile,expected_profile) or source!=expected_root or SLOT!=expected_slot:return {"ok":false,"message":"已离开该商人或切换了人物／资源，交易未存入。"}
	var live=expected_world.state()
	if not live.get("external",false) or live.get("tour",false) or live.get("engaged",false) or int(live.get("steps_left",-1))!=0 or live.get("source","")!=source:return {"ok":false,"message":"人物不在原柜台，交易未存入。"}
	var pos=expected_world.save_state();var saved=_store_slot(candidate,pos)
	if saved.get("ok",false):world_record=pos.duplicate(true)
	return saved

func inspect_source_quest(logical_id:String,npc_id:String,source_cell:Vector2i)->void:
	if training or block_save or not is_instance_valid(world_view):return
	if logical_id=="1000" and npc_id=="4189" and source_cell==Vector2i(253,218) and preload("res://game/roster_bath.gd").at_npc(world_view.state(),world_view.can_talk_source_quest(false)):
		roster_bath_page("npc");return
	if logical_id=="1000" and npc_id=="1670" and source_cell==Vector2i(301,235) and preload("res://game/city_pet_keeper.gd").at_npc(world_view.state(),world_view.can_talk_source_quest(false)):
		city_pet_keeper_page("npc");return
	if logical_id=="1000" and npc_id=="4882" and source_cell==Vector2i(266,232) and world_view.can_talk_source_quest(false) and world_view.state().map=="centercity03" and preload("res://game/pet_classroom.gd").npc_identity(source):
		pet_classroom_page("npc");return
	var story_journal=world_view.find_child("QuestJournalHost",true,false)
	if story_journal!=null and is_instance_valid(story_journal.tower_entry) and story_journal.tower_entry.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.cultivation_followup) and story_journal.cultivation_followup.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.cultivation_story) and story_journal.cultivation_story.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.school_park) and story_journal.school_park.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.school_hearts) and story_journal.school_hearts.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.npc_dispatch) and story_journal.npc_dispatch.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.multi_hunt) and story_journal.multi_hunt.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.glowcat) and story_journal.glowcat.contact(logical_id,npc_id,source_cell):return
	if story_journal!=null and is_instance_valid(story_journal.bulk_quests) and story_journal.bulk_quests.from_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and story_journal.has_method("show_newplayer_here") and story_journal.show_newplayer_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and story_journal.has_method("show_local_route_here") and story_journal.show_local_route_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and story_journal.has_method("show_hunt_here") and story_journal.show_hunt_here(logical_id,npc_id,source_cell):return
	if story_journal!=null and story_journal.show_story_if_routed(logical_id,npc_id,source_cell):return
	if logical_id=="1000" and npc_id=="914" and source_cell==Vector2i(301,266) and preload("res://game/personal_item_depot.gd").onsite(world_view.state(),world_view.can_talk_source_quest(false)):
		if is_instance_valid(world_view.get_node_or_null("PersonalItemDepot")):return
		var depot=preload("res://app/personal_item_depot.gd").new();depot.visible=false;world_view.add_child(depot)
		if depot.setup(profile,source,world_view,_commit_world_shop.bind(world_view,profile,source,SLOT)):return
		depot.queue_free()
	var logic_script=load("res://game/source_quest.gd");var page_script=load("res://app/source_quest_page.gd")
	if logic_script==null or page_script==null:tell("原任务资料页不可用。");return
	if local_quest_index==null or local_quest_root!=source:
		local_quest_index=logic_script.new();local_quest_index.load_local(source);local_quest_root=source
	var popup=world_view.get_node_or_null("SourceQuestReadout")
	if popup==null:
		popup=page_script.new();popup.name="SourceQuestReadout";world_view.add_child(popup)
		if story_journal!=null:popup.changed.connect(func():story_journal._sync(true))
	popup.open_for(local_quest_index,profile,world_view,logical_id,npc_id,source_cell,_commit_world_shop.bind(world_view,profile,source,SLOT))
func pet_offices_page()->void:
	if screen!="world" or training or block_save or not scan_result.get("ok",false):return
	shell("pet_offices");var wrap=vbox(margin(panel(body),6),4);var page=preload("res://app/pet_offices_page.gd").new();wrap.add_child(page);page.size_flags_vertical=Control.SIZE_EXPAND_FILL
	page.back_requested.connect(enter_world);page.soul_requested.connect(open_shura_souls);page.setup(profile,book.pet_offices,source,_commit_mode_candidate.bind("pet_offices",source))
func open_shura_souls()->void:
	if screen!="pet_offices" or block_save or training or is_instance_valid(get_node_or_null("ShuraSoulExchange")):return
	var win=preload("res://app/shura_soul_exchange.gd").new();add_child(win)
	win.open(profile,world_record,source,book.values,_commit_mode_candidate.bind("pet_offices",source))
func capture_page(tab_index:int=0,individual:String="")->void:
	if training or block_save or not scan_result.get("ok",false):return
	var script=load("res://app/capture_page.gd")
	if script==null or not script.can_instantiate():tell("捕兽面板未载入，本地存档没有变化。");return
	shell("capture");var wrap=vbox(margin(panel(body),8),5)
	var page=script.new();wrap.add_child(page);page.size_flags_vertical=Control.SIZE_EXPAND_FILL;page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page.profile_changed.connect(save);page.back_requested.connect(enter_world);page.fusion_requested.connect(pet_page)
	if book!=null and "native_traits" in book and "traits" in page:page.traits=book.native_traits
	page.pet_arts=book.pet_arts;page.pet_core=book.pet_core
	page.birth_ledger=growth.initials;page.persist_profile=_commit_mode_candidate.bind("capture",source)
	page.egg_catalog=book.egg_catalog;page.feed_values=book.values
	page.setup(profile,source)
	if page.has_signal("taming_requested"):page.taming_requested.connect(taming_page)
	if tab_index in [1,2,3,4]:
		if individual!="":
			if tab_index==1:page.picked_cage=individual
			elif tab_index==2:page.picked_pet=individual
		page.select_tab(tab_index)
func _achievement_model():
	if source=="" or not scan_result.get("ok",false) or training or block_save:return null
	var Model=preload("res://game/person_achievements.gd")
	if person_achievement_service==null or person_achievement_service.root!=source or not person_achievement_service.fresh():
		person_achievement_service=Model.new()
		if not person_achievement_service.prepare(source):return null
	return person_achievement_service
func _achievement_domain(service,pos:Dictionary)->String:
	if is_instance_valid(world_view) and not world_view.is_queued_for_deletion() and screen=="world" and world_view.state().map==pos.get("map"):
		return service.real_domain(world_view)
	return ""
func _record_achievements_here():
	# Many existing menus persist a copy and merge their own candidate later. Observe after
	# that transaction completes, never add a record behind the menu's back during its save.
	person_achievement_pending=false
	if preload("res://game/local_rebirth.gd").locked(profile) or training or block_save or person_achievement_writing or not sparring_backup.is_empty() or not hunt_session.is_empty() or not _wild_slot_current():return
	var model=_achievement_model()
	if model==null or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	if screen=="world":capture_world()
	var domain=_achievement_domain(model,world_record)
	var observed=model.observe(profile,book,domain)
	if observed.is_empty() or preload("res://quests/bamboo_trial/trial.gd").same_data(profile.get(model.KEY,{}),observed):return
	var candidate=profile.duplicate(true);candidate[model.KEY]=observed
	person_achievement_writing=true
	var result=_store_slot(candidate,world_record)
	person_achievement_writing=false
	if result.get("ok",false):profile.clear();profile.merge(candidate,true)
func _store_slot(candidate:Dictionary,pos:Dictionary)->Dictionary:
	var Recovery=preload("res://game/local_rebirth.gd")
	var rebirth_transition=Recovery.locked(profile) or Recovery.locked(candidate)
	if rebirth_transition:
		if screen!="rebirth" and not (screen=="battle" and sparring_backup.has("rebirth_plan")):return {"ok":false,"message":"兵解当前前世封存，只能保存独立真胜或回复。"}
		if not Recovery.transition_ok(profile,candidate,source):return {"ok":false,"message":"兵解候选不是同一次真开始/新增一场真胜/只恢复合法失败门槛，未写。"}
	if sparring_backup.has("disaster_plan") or sparring_backup.has("advanced_immortal"):return {"ok":false,"message":"独立试炼只能保存本次合法战绩，不使用普通存档入口。"}
	if not preload("res://game/experience_progression.gd").source_matches(candidate,book.experience_source):return {"ok":false,"message":"源经验曲线身份不符，未保存。"}
	var r=Disk.write_json_if_sha(SLOT,Disk.pack_slot(candidate,pos,str(scan_result.get("version",""))),slot_revision)
	if r.get("ok",false):
		slot_revision=str(r.sha256)
		if not rebirth_transition and not person_achievement_writing and not person_achievement_pending and not training and not preload("res://game/role_creation.gd").get_role(candidate).is_empty():
			person_achievement_pending=true;_record_achievements_here.call_deferred()
	return r
func _commit_mode_candidate(candidate:Dictionary,expected_screen:String,expected_root:String)->Dictionary:
	if screen!=expected_screen or source!=expected_root or not scan_result.get("ok",false) or training or block_save:return {"ok":false,"message":"当前模式或资源目录已改变；没有写档。"}
	var drill=expected_screen=="battle" and field_previous.get("drill",false)
	if drill and (source!=field_previous.source or SLOT!=field_previous.slot or _wild_slot_sha()!=field_previous.slot_sha):return {"ok":false,"message":"练功期间存档在别处变动，没有覆盖。"}
	var paid=_store_slot(candidate,world_record)
	if drill and paid.ok:field_previous.slot_sha=_wild_slot_sha()
	return paid
func taming_page()->void:
	if screen!="capture" or training or block_save or not scan_result.get("ok",false) or not _points_valid_for_battle():return
	var path="res://app/taming_contract_page.gd";if not ResourceLoader.exists(path):tell("当前版本没有驯兽委托。");return
	var view=load(path);if view==null or not view.can_instantiate():tell("驯兽委托无法载入，未改档。");return
	shell("taming");var wrap=vbox(margin(panel(body),6),4);var pg=view.new();wrap.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(capture_page);pg.open_cages.connect(capture_page.bind(1))
	pg.profile_changed.connect(func():tell("驯兽委托变更已保存于本机。"))
	if taming_catalog==null and sparring_root==source and sparring_catalog!=null and sparring_catalog.rows.has("100110") and sparring_catalog.rows.has("401800"):
		taming_catalog=sparring_catalog
	pg.birth_ledger=growth.initials
	pg.setup(source,taming_catalog,book,profile,_commit_mode_candidate.bind("taming",source))
	if pg.logic._ready:taming_catalog=pg.logic.pool
func alchemy_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	var path="res://app/alchemy_page.gd";if not ResourceLoader.exists(path):tell("当前版本没有炼丹。");return
	var view=load(path);if view==null or not view.can_instantiate():tell("炼丹面板无法载入，没有扣钱或材料。");return
	shell("alchemy");var wrap=vbox(margin(panel(body),4),4);var pg=view.new();wrap.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.persist_profile=_commit_mode_candidate.bind("alchemy",source);pg.back_requested.connect(equipment_page);pg.changed.connect(func():tell("药材／炼丹变更已保存于本机。"));pg.setup(profile,source)
func hunt_start(quest)->void:
	if screen!="world" or not is_instance_valid(world_view) or training or block_save or not hunt_session.is_empty() or not sparring_backup.is_empty() or not scan_result.get("ok",false) or quest==null or not quest.has_method("begin"):return
	if not _points_valid_for_battle():return
	# N.B. game state is captured while this original map and target tile still exist.
	var source_state=world_view.state();source_state["loaded_dmap_sha256"]=world_view._loaded_dmap
	var r=quest.begin(book,profile,source_state,int(Time.get_unix_time_from_system())%2147483000)
	if not r.get("ok",false):tell(str(r.get("message","在正确地点受领后才可开战。")));return
	capture_world();hunt_session={"quest":quest,"previous":sim,"avatars":avatar_ids,"portrait":r.get("portrait"),"root":source,"settlement":{}}
	sim=r.sim;avatar_ids=r.avatars;shell("battle");battle_layout();tell(str(r.message))
func _finish_hunt()->void:
	if hunt_session.is_empty():return
	var q=hunt_session.quest
	var r=hunt_session.settlement
	if r.is_empty():
		r=q.settle(profile,sim,_commit_mode_candidate.bind("battle",hunt_session.root))
		if r.get("ok",false):hunt_session.settlement=r
	tell(str(r.get("message","未取得任务战收据。")))
	if not r.get("ok",false):
		var hud=stage.get_node("BattleHUD")
		if hud.ftr.get_node_or_null("RetryHuntReceipt")==null:
			var b=btn("重试保存委托进度",_finish_hunt);b.name="RetryHuntReceipt";hud.ftr.add_child(b)
	else:
		var b=stage.get_node("BattleHUD").ftr.get_node_or_null("RetryHuntReceipt");if b!=null:b.hide()
func select_world_map(id:String)->bool:
	if not training and preload("res://game/school_park_state.gd").active(profile):
		if is_instance_valid(world_view) and world_view.state().map==id:return true
		tell("本机后山日票尚有效，须实际向护宠师返回师门；不快捷换图。");return false
	if not training:
		var cargo=preload("res://game/cargo_movement.gd").reason(profile)
		if cargo!="":
			# Selecting the currently shown map is a harmless no-op; never
			# reset the character to its spawn while a loaded cart is present.
			if is_instance_valid(world_view) and world_view.state().map==id:return true
			tell("本机地图快捷切换不是原实体门。"+cargo);return false
	if not training and not journey.can_enter(id):tell(str(journey.entry_status(id).message));sync_journey_ui();return false
	var ok=world_view.switch_map(id)
	if ok:capture_world();last_journey_key="";sync_journey_ui()
	return ok
func sync_journey_ui()->void:
	if training or not is_instance_valid(world_view):return
	var q=journey.summary();var loc=world_view.save_state()
	if is_instance_valid(map_picker):
		for i in map_picker.item_count:
			var id=str(map_picker.get_item_metadata(i));map_picker.set_item_disabled(i,not journey.can_enter(id))
			if id==loc.map:map_picker.select(i)
	if world_view.has_method("set_quest_cell"):
		world_view.set_quest_cell(q.target_cell if q.status in ["seek","battle","ready"] and loc.map==q.current_map else null, str(q.stage_title))
	if is_instance_valid(journey_caption):
		journey_caption.text="原创委托 · 四境传笺\n"+str(q.message) if q.status!="idle" else "可选：一封竹简，四张原地图。"
	if is_instance_valid(journey_button):
		journey_button.text={"idle":"接取四境传笺","seek":"前往委托坐标","battle":"开始委托试炼","ready":"领取本站报酬","complete":"委托已完成"}.get(q.status,"委托不可用")
		journey_button.disabled=q.status in ["complete","unavailable"] or q.missing_map
func _journey_world_ok()->bool:
	if screen!="world" or training or block_save or not scan_result.get("ok",false) or not is_instance_valid(world_view):return false
	var st=world_view.state()
	return st.get("external",false) and not st.get("tour",true) and not st.get("engaged",false) and st.get("source","")==source
func _commit_journey_plan(plan:Dictionary)->bool:
	if not _journey_world_ok() or not plan.get("changed",false) or not plan.get("ok",false) or not plan.get("profile") is Dictionary:return false
	var pos=world_view.save_state();var saved=_store_slot(plan.profile,pos)
	if saved.get("ok",false):
		# Keep the same dictionary identity held by the journal, HUD and other systems.
		profile.assign(plan.profile);world_record=pos.duplicate(true)
		tell(str(plan.message));sync_journey_ui();return true
	tell("四境办理尚未保存；任务与报酬保持原样。"+str(saved.get("message",""))+" 可处理后按原按钮重试。");sync_journey_ui();return false
## Return whether an actual arrival was attempted, regardless of write success.
## That preserves the explicit failure/retry message while the player is at the cell.
func track_quest_position(w:Dictionary)->bool:
	if not _journey_world_ok() or journey.summary().status!="seek":return false
	var here=world_view.save_state()
	if here.get("map","")!=w.get("map","") or here.get("cell",[])!=w.get("cell",[]):return false
	var plan=journey.stage_world_action("arrive",str(here.map),here.cell)
	if not plan.get("changed",false):return false
	_commit_journey_plan(plan);return true
func journey_action()->void:
	if not _journey_world_ok():return
	var q=journey.summary();var r={}
	match q.status:
		"idle":
			r=journey.stage_world_action("start")
		"seek":
			if world_view.save_state().map!=q.current_map and not select_world_map(str(q.current_map)):return
			var dest=Vector2i(int(q.target_cell[0]),int(q.target_cell[1]))
			var moved=world_view.move_to_cell(dest)
			if not track_quest_position(world_view.save_state()):tell("已按可行走格寻路。" if moved else "当前无法到达目标格。");sync_journey_ui()
			return
		"battle":
			if world_view.save_state().map!=q.current_map:
				if not select_world_map(str(q.current_map)):return
			enter_battle(true);return
		"ready":
			r=journey.stage_world_action("claim")
		_:return
	if r.get("changed",false):_commit_journey_plan(r)
	else:tell(str(r.get("message","")));sync_journey_ui()
func formal_ascension_page()->void:
	if screen not in ["home","yuanying","formal_ascension"] or training or block_save or xp_source_mismatch or scanning!=null or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or not bamboo_trial_session.is_empty() or not field_previous.is_empty() or not local_boss_session.is_empty() or not _wild_slot_current():return
	if preload("res://game/role_creation.gd").opening_mode(profile)!="adventure":return
	shell("formal_ascension");header_tag.text="OFFLINE / 本机飞升"
	var wrap=vbox(margin(panel(body),8),4);var form=preload("res://app/disaster_ascension_page.gd").new();wrap.add_child(form);form.size_flags_vertical=Control.SIZE_EXPAND_FILL
	form.back_requested.connect(home);form.start_requested.connect(_start_formal_ascension.bind(form));form.ascend_requested.connect(_confirm_formal_ascension.bind(form));form.advanced_requested.connect(advanced_immortal_page);form.setup(source,profile)
var advanced_immortal_logic
func advanced_immortal_page():
	if screen not in ["home","formal_ascension","advanced_immortal","battle"] or training or block_save or xp_source_mismatch or scanning!=null or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or not bamboo_trial_session.is_empty() or not field_previous.is_empty() or not local_boss_session.is_empty() or not _wild_slot_current():return
	var Logic=preload("res://game/local_immortal_progression.gd")
	shell("advanced_immortal");header_tag.text="OFFLINE / 本机高级地仙"
	if advanced_immortal_logic==null or advanced_immortal_logic.source.root!=source or advanced_immortal_logic.cfg!=Logic.config() or not advanced_immortal_logic.source.current():
		advanced_immortal_logic=Logic.new()
		var pre=advanced_immortal_logic.prepare(source)
		if not pre.ok:
			var wrap=vbox(margin(panel(body),8),4);wrap.add_child(btn("返回资源台",home));tell(pre.message);return
	var wrap=vbox(margin(panel(body),8),4);var view=preload("res://app/advanced_immortal_page.gd").new();wrap.add_child(view);view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	view.back_requested.connect(func():
		shell("home");formal_ascension_page())
	view.refresh_requested.connect(advanced_immortal_page)
	view.heaven_requested.connect(heaven_ascension_page)
	view.fight_requested.connect(_start_advanced_immortal.bind(view))
	view.setup(advanced_immortal_logic,profile,_commit_mode_candidate.bind("advanced_immortal",source),growth.initials,advanced_immortal_logic.source.native_pool)
func _start_advanced_immortal(kind:String,view):
	if screen!="advanced_immortal" or not is_instance_valid(view) or view.is_queued_for_deletion() or view.model!=advanced_immortal_logic or training or block_save or xp_source_mismatch or not sparring_backup.is_empty() or not _wild_slot_current() or not _points_valid_for_battle():return
	var plan=advanced_immortal_logic;var r=plan.start_battle(book,profile,kind,int(Time.get_unix_time_from_system())%2000000000)
	if not r.ok:view.status.text=r.message;tell(r.message);return
	sparring_backup={"sim":sim,"avatars":avatar_ids,"advanced_immortal":plan,"root":source,"slot":SLOT,"slot_sha":_wild_slot_sha()}
	auto_t.stop();automated=false;sim=r.sim;avatar_ids=r.avatars
	shell("battle");battle_layout()
	for unit in sim.units.values():
		if unit.side=="enemy" and not stage.loaded.get(unit.id,false):
			exit_battle();tell("本机替代战未能真实呈现原敌身体；未提交材料/晋升。");return
	tell(r.message)
func _refresh_advanced_immortal_battle(hud):
	var plan=sparring_backup.advanced_immortal;var b=hud.ftr.get_node_or_null("AdvancedImmortalBattleClaim")
	if b==null:
		b=btn("保存本机真实战绩",_claim_advanced_immortal_battle);b.name="AdvancedImmortalBattleClaim";hud.ftr.add_child(b)
	b.visible=sim.result=="win" and not plan.settled;b.disabled=not b.visible or battle_presentation_blocked()
	header_tag.text="本机"+("收取原材料" if plan.live.kind=="collect" else "高级渡劫")
	hud.leave_btn.text="返回地仙进阶" if sim.result!="" else "放弃本次独立战斗"
	hud.leave_btn.tooltip_text="未保存真实胜利不会发材料或待飞升；普通奖励关闭。"
func _claim_advanced_immortal_battle():
	if screen!="battle" or not sparring_backup.has("advanced_immortal") or battle_presentation_blocked() or not _wild_slot_current() or training or block_save or xp_source_mismatch:return
	if source!=sparring_backup.root or SLOT!=sparring_backup.slot or sparring_backup.slot_sha!=_wild_slot_sha():tell("原档期间发生变化，未覆盖。");return
	var plan=sparring_backup.advanced_immortal;var q=plan.settle(profile)
	if not q.ok:tell(q.message);return
	if not preload("res://game/experience_progression.gd").source_matches(q.profile,book.experience_source):tell("原经验来源不符。");return
	var written=Disk.write_json_if_sha(SLOT,Disk.pack_slot(q.profile,world_record,str(scan_result.get("version",""))),slot_revision)
	if not written.ok:tell("本次真实胜利尚未保存，可重试。");return
	slot_revision=str(written.sha256);sparring_backup.slot_sha=_wild_slot_sha()
	profile.clear();profile.merge(q.profile,true);plan.confirm_saved();refresh_battle();tell(q.message)

var heaven_logic
func heaven_ascension_page()->void:
	if screen not in ["home","formal_ascension","advanced_immortal","heaven_ascension","heaven_later","golden_ascension","battle"] or training or block_save or xp_source_mismatch or scanning!=null or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or not bamboo_trial_session.is_empty() or not field_previous.is_empty() or not local_boss_session.is_empty() or not _wild_slot_current():return
	shell("heaven_ascension");header_tag.text="OFFLINE / 本机天仙"
	var L=preload("res://game/heaven_ascension.gd");var R=preload("res://game/heaven_ascension_record.gd")
	if heaven_logic==null or heaven_logic.root_path!=source or heaven_logic.cfg!=R.settings() or heaven_logic.state!="ready" or not heaven_logic.current():
		heaven_logic=L.new()
		var pre=heaven_logic.prepare(source)
		if not pre.ok:
			var wrap=vbox(margin(panel(body),8),4);wrap.add_child(btn("返回资源台",home));tell(pre.message);return
	var wrap=vbox(margin(panel(body),8),4);var view=preload("res://app/heaven_ascension_page.gd").new();wrap.add_child(view);view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	view.back_requested.connect(home);view.refresh_requested.connect(heaven_ascension_page);view.start_requested.connect(_start_heaven_ascension.bind(view));view.later_requested.connect(heaven_later_page);view.golden_requested.connect(golden_ascension_page)
	view.setup(heaven_logic,profile,_commit_mode_candidate.bind("heaven_ascension",source))
func _start_heaven_ascension(view)->void:
	if screen!="heaven_ascension" or not is_instance_valid(view) or view.is_queued_for_deletion() or view.model!=heaven_logic or training or block_save or xp_source_mismatch or not sparring_backup.is_empty() or not _wild_slot_current() or not _points_valid_for_battle():return
	var plan=heaven_logic;var r=plan.begin(book,profile,"practice",int(Time.get_unix_time_from_system())%2000000000)
	if not r.ok:view.status.text=r.message;tell(r.message);return
	sparring_backup={"sim":sim,"avatars":avatar_ids,"disaster_plan":plan,"heaven_formal":true,"root":source,"slot":SLOT,"slot_sha":_wild_slot_sha()}
	_show_disaster_wave(r)
var heaven_later_logic
func heaven_later_page()->void:
	if screen not in ["heaven_ascension","heaven_later","battle","home"] or training or block_save or xp_source_mismatch or scanning!=null or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or not bamboo_trial_session.is_empty() or not field_previous.is_empty() or not local_boss_session.is_empty() or not _wild_slot_current():return
	shell("heaven_later");header_tag.text="OFFLINE / 天仙后阶"
	var L=preload("res://game/heaven_later_ascension.gd");var R=preload("res://game/heaven_progress_record.gd")
	if heaven_later_logic==null or heaven_later_logic.root_path!=source or heaven_later_logic.cfg!=R.settings() or heaven_later_logic.state!="ready" or not heaven_later_logic.current():
		heaven_later_logic=L.new();var pre=heaven_later_logic.prepare(source)
		if not pre.ok:
			var box=vbox(margin(panel(body),8),4);box.add_child(btn("返回天仙",heaven_ascension_page));tell(pre.message);return
	var wrap=vbox(margin(panel(body),8),4);var view=preload("res://app/heaven_later_page.gd").new();wrap.add_child(view);view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	view.back_requested.connect(heaven_ascension_page);view.refresh_requested.connect(heaven_later_page);view.start_requested.connect(_start_heaven_later.bind(view))
	view.setup(heaven_later_logic,profile,_commit_mode_candidate.bind("heaven_later",source))
func _start_heaven_later(view)->void:
	if screen!="heaven_later" or not is_instance_valid(view) or view.is_queued_for_deletion() or view.model!=heaven_later_logic or training or block_save or xp_source_mismatch or not sparring_backup.is_empty() or not _wild_slot_current() or not _points_valid_for_battle():return
	var plan=heaven_later_logic;var r=plan.begin(book,profile,"practice",int(Time.get_unix_time_from_system())%2000000000)
	if not r.ok:view.status.text=r.message;tell(r.message);return
	sparring_backup={"sim":sim,"avatars":avatar_ids,"disaster_plan":plan,"heaven_formal":true,"heaven_later":true,"root":source,"slot":SLOT,"slot_sha":_wild_slot_sha()}
	_show_disaster_wave(r)
func rebirth_page()->void:
	var Recovery=preload("res://game/local_rebirth.gd")
	var locked=Recovery.locked(profile)
	if not locked and (screen not in ["home","rebirth"] or training or block_save or xp_source_mismatch or not sparring_backup.is_empty()):return
	if not locked and not Recovery.failure(profile).ok:home();return
	shell("rebirth");header_tag.text="OFFLINE / 本机兵解恢复"
	var wrap=vbox(margin(panel(body),8),4);var view=preload("res://app/local_rebirth_page.gd").new();wrap.add_child(view);view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	view.back_requested.connect(home);view.refresh_requested.connect(rebirth_page);view.config_requested.connect(show_rules);view.root_requested.connect(func():open_directory("primary"));view.battle_requested.connect(_start_rebirth_battle.bind(view))
	view.setup(profile,source,_commit_mode_candidate.bind("rebirth",source),not block_save and not xp_source_mismatch and scanning==null and scan_result.get("ok",false) and _wild_slot_current())
func _start_rebirth_battle(view)->void:
	if screen!="rebirth" or not is_instance_valid(view) or view.is_queued_for_deletion() or training or block_save or not sparring_backup.is_empty() or not _wild_slot_current():return
	var plan=preload("res://game/local_rebirth.gd").new();var r=plan.begin_battle(source,book,profile)
	if not r.ok:view.status.text=r.message;return
	sparring_backup={"sim":sim,"avatars":avatar_ids,"rebirth_plan":plan,"root":source,"slot":SLOT,"slot_sha":_wild_slot_sha()}
	auto_t.stop();automated=false;sim=r.sim;avatar_ids=r.avatars;shell("battle");battle_layout()
	for u in sim.units.values():
		if (u.side=="enemy" or u.id=="hero1") and not stage.loaded.get(u.id,false):
			exit_battle();tell("兵解战停止：原身体未真实显示，无独立经验。");return
	tell("独立兵解临时%d级。旧元婴、旧装备、旧宠及旧学课均不参战；真实获胜后方可保存独立经验。"%int(r.level))
func _refresh_rebirth_battle(hud)->void:
	var plan=sparring_backup.rebirth_plan
	# Label only; the actual settlement re-proves the full archived state.
	header_tag.text="本机兵解历练  /  临时%d级"%int(profile.get(plan.KEY,{}).get("active",{}).get("level",1))
	hud.leave_btn.text="返回兵解历练";hud.leave_btn.tooltip_text="未保存当前独立真胜即放弃本场经验，前世及此前已存真胜不变。"
	var b=hud.ftr.get_node_or_null("SaveRebirthBattle")
	if b==null:b=btn("保存本次真实历练经验",_settle_rebirth_battle);b.name="SaveRebirthBattle";hud.ftr.add_child(b)
	b.visible=sim.result=="win";b.disabled=not b.visible or plan.settled or battle_presentation_blocked()
	if plan.settled:hud.summary.text="本次真实独立经验已保存；不会发普通奖励。"
	elif sim.result=="lose":hud.summary.text="本轮独立兵解历练失败；无经验/奖励，返回可重试。"
func _settle_rebirth_battle()->void:
	if screen!="battle" or not sparring_backup.has("rebirth_plan") or battle_presentation_blocked() or not _wild_slot_current() or sparring_backup.slot_sha!=_wild_slot_sha() or sparring_backup.root!=source or sparring_backup.slot!=SLOT:return
	var plan=sparring_backup.rebirth_plan;var r=plan.win_candidate(profile)
	if not r.ok:tell(r.message);return
	var paid=_commit_mode_candidate(r.profile,"battle",source)
	if not paid.ok:tell("真实保存失败；可重试本次真胜，不重复发经验。");return
	profile.clear();profile.merge(r.profile,true);plan.settled=true;sparring_backup.slot_sha=_wild_slot_sha();refresh_battle();tell(r.message)
var active_practice_logic
func active_practice_page()->void:
	if screen not in ["home","active_practice"] or training or block_save or xp_source_mismatch or scanning!=null or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or not bamboo_trial_session.is_empty() or not field_previous.is_empty() or not local_boss_session.is_empty() or not _wild_slot_current():return
	shell("active_practice");header_tag.text="OFFLINE / 主动历练"
	var L=preload("res://game/active_practice.gd")
	if active_practice_logic==null or active_practice_logic.root!=source or not active_practice_logic.current(false):
		active_practice_logic=L.new();var pre=active_practice_logic.prepare(source)
		if not pre.ok:
			var box=vbox(margin(panel(body),8),4);box.add_child(btn("返回资源台",home));tell(pre.message);return
	var wrap=vbox(margin(panel(body),8),4);var view=preload("res://app/active_practice_page.gd").new();wrap.add_child(view);view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	view.back_requested.connect(home);view.refresh_requested.connect(active_practice_page);view.setup(active_practice_logic,profile,_commit_mode_candidate.bind("active_practice",source))
var golden_logic
func golden_ascension_page()->void:
	if screen not in ["heaven_ascension","golden_ascension","battle","home"] or training or block_save or xp_source_mismatch or scanning!=null or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or not bamboo_trial_session.is_empty() or not field_previous.is_empty() or not local_boss_session.is_empty() or not _wild_slot_current():return
	shell("golden_ascension");header_tag.text="OFFLINE / 本机金仙"
	var L=preload("res://game/golden_ascension.gd");var R=preload("res://game/golden_progress_record.gd")
	if golden_logic==null or golden_logic.root_path!=source or golden_logic.cfg!=R.settings() or golden_logic.state!="ready" or not golden_logic.current():
		golden_logic=L.new();var pre=golden_logic.prepare(source)
		if not pre.ok:
			var box=vbox(margin(panel(body),8),4);box.add_child(btn("返回天仙",heaven_ascension_page));tell(pre.message);return
	var wrap=vbox(margin(panel(body),8),4);var view=preload("res://app/golden_ascension_page.gd").new();wrap.add_child(view);view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	view.back_requested.connect(heaven_ascension_page);view.refresh_requested.connect(golden_ascension_page);view.start_requested.connect(_start_golden_ascension.bind(view))
	view.setup(golden_logic,profile,_commit_mode_candidate.bind("golden_ascension",source))
func _start_golden_ascension(view)->void:
	if screen!="golden_ascension" or not is_instance_valid(view) or view.is_queued_for_deletion() or view.model!=golden_logic or training or block_save or xp_source_mismatch or not sparring_backup.is_empty() or not _wild_slot_current() or not _points_valid_for_battle():return
	var plan=golden_logic;var r=plan.begin(book,profile,"practice",int(Time.get_unix_time_from_system())%2000000000)
	if not r.ok:view.status.text=r.message;tell(r.message);return
	sparring_backup={"sim":sim,"avatars":avatar_ids,"disaster_plan":plan,"heaven_formal":true,"golden_formal":true,"root":source,"slot":SLOT,"slot_sha":_wild_slot_sha()}
	_show_disaster_wave(r)
func _settle_heaven_ascension()->bool:
	if screen!="battle" or not sparring_backup.get("heaven_formal",false) or not sparring_backup.has("disaster_plan") or not _wild_slot_current() or training or block_save or xp_source_mismatch:return false
	if source!=sparring_backup.root or SLOT!=sparring_backup.slot or sparring_backup.slot_sha!=_wild_slot_sha():tell("原档或资源改变，不保存本机天仙。");return false
	var plan=sparring_backup.disaster_plan
	if plan.settled:return true
	var r=plan.candidate(profile)
	if not r.ok:tell(r.message);return false
	if not preload("res://game/experience_progression.gd").source_matches(r.profile,book.experience_source):return false
	var written=Disk.write_json_if_sha(SLOT,Disk.pack_slot(r.profile,world_record,str(scan_result.get("version",""))),slot_revision)
	if not written.ok:tell("真实本机九场尚未保存；现有原令及账不改，可重试。");return false
	slot_revision=str(written.sha256);sparring_backup.slot_sha=_wild_slot_sha()
	profile.clear();profile.merge(r.profile,true);plan.settled=true;tell(r.message);return true
func _refresh_heaven_ascension(hud)->void:
	var plan=sparring_backup.disaster_plan;var phase=plan.update_result();var grade_label="金仙" if sparring_backup.get("golden_formal",false) else "天仙"
	header_tag.text="本机%s替代 / %d / 9"%[grade_label,int(plan.index)+1]
	var next=hud.ftr.get_node_or_null("DisasterNextWave")
	if next==null:
		next=btn("下一战",_next_disaster_wave);next.name="DisasterNextWave";hud.ftr.add_child(next)
	next.visible=phase=="await_next";next.disabled=not next.visible or battle_presentation_blocked();next.text="确认进入第%d战"%(int(plan.index)+2)
	var saveb=hud.ftr.get_node_or_null("SaveHeavenPending")
	if saveb==null:
		saveb=btn("保存待天仙",func():
			if not battle_presentation_blocked() and _settle_heaven_ascension():_refresh_heaven_ascension(hud))
		saveb.name="SaveHeavenPending";hud.ftr.add_child(saveb)
	var fail=phase=="failed" and not plan.cfg.retry_on_defeat
	saveb.visible=(phase=="complete" or fail) and not plan.settled;saveb.disabled=not saveb.visible or battle_presentation_blocked()
	saveb.text="保存本机失败锁定（不晋升）" if fail else "保存待"+grade_label
	hud.leave_btn.text="返回"+grade_label if plan.settled or phase in ["failed","aborted"] else "退出本机"+grade_label+"九场"
	hud.summary.text="真实九胜 · 保存待"+grade_label if phase=="complete" and not plan.settled else "已保存本机待"+grade_label if phase=="complete" else "实际失败 · 无晋升资格" if phase=="failed" else "真实本机第%d场（非原%s编队）"%[int(plan.index)+1,grade_label]
	hud.summary.tooltip_text="无普通银、经验、胜场及GP奖励；已消费的实际原法宝保留，失败时未实现原转世/"+("三花金丹" if grade_label=="金仙" else "冰晶")+"，不授资格。"
	hud.layout()
func _start_formal_ascension(mode:String,form)->void:
	if screen!="formal_ascension" or not is_instance_valid(form) or form.is_queued_for_deletion() or training or block_save or xp_source_mismatch or not sparring_backup.is_empty() or not _wild_slot_current() or form.plan.root_path!=source or not _points_valid_for_battle():return
	var plan=form.plan;var r=plan.begin(book,profile,mode,int(Time.get_unix_time_from_system())%2000000000)
	if not r.ok:form.status.text=r.message;tell(r.message);return
	sparring_backup={"sim":sim,"avatars":avatar_ids,"disaster_plan":plan,"formal_ascension":true,"root":source,"slot":SLOT,"slot_sha":_wild_slot_sha()}
	_show_disaster_wave(r)
func _confirm_formal_ascension(form)->void:
	if screen!="formal_ascension" or not is_instance_valid(form) or form.is_queued_for_deletion() or not sparring_backup.is_empty() or not _wild_slot_current():return
	var result=preload("res://game/local_ascension.gd").ascend(profile,source)
	if not result.ok:form.status.text=result.message;tell(result.message);return
	var written=_commit_mode_candidate(result.profile,"formal_ascension",source)
	if not written.ok:form.status.text="尚未保存；原待飞升保留，可重试。";tell(str(written.message));return
	profile.clear();profile.merge(result.profile,true);formal_ascension_page();tell(result.message)
func _settle_formal_ascension()->bool:
	if screen!="battle" or not sparring_backup.get("formal_ascension",false) or not sparring_backup.has("disaster_plan") or not _wild_slot_current() or training or block_save or xp_source_mismatch:return false
	if source!=sparring_backup.root or SLOT!=sparring_backup.slot or sparring_backup.slot_sha!=_wild_slot_sha():tell("九阵期间源或档改变，不覆盖。");return false
	var plan=sparring_backup.disaster_plan
	if plan.settled:return true
	var result=plan.candidate(profile)
	if not result.ok:tell(result.message);return false
	# Sole durable transaction in this special mode. Do NOT unblock
	# ordinary _store_slot or any normal reward/medicine path.
	if not preload("res://game/experience_progression.gd").source_matches(result.profile,book.experience_source):tell("原经验曲线不符，未写晋升。");return false
	var written=Disk.write_json_if_sha(SLOT,Disk.pack_slot(result.profile,world_record,str(scan_result.get("version",""))),slot_revision)
	if not written.ok:tell("晋升记录尚未保存；真实九战结果保留，可重试。"+str(written.message));return false
	slot_revision=str(written.sha256);sparring_backup.slot_sha=_wild_slot_sha()
	profile.clear();profile.merge(result.profile,true);plan.settled=true;tell(result.message)
	return true
func _refresh_formal_ascension(hud)->void:
	var plan=sparring_backup.disaster_plan;var phase=plan.update_result()
	header_tag.text="本机晋升 / %d / 9"%(int(plan.index)+1)
	var next=hud.ftr.get_node_or_null("DisasterNextWave")
	if next==null:
		next=btn("下一战",_next_disaster_wave);next.name="DisasterNextWave";hud.ftr.add_child(next)
	next.visible=phase=="await_next";next.disabled=not next.visible or battle_presentation_blocked();next.text="确认进入第%d战"%(int(plan.index)+2)
	var save_btn=hud.ftr.get_node_or_null("SaveFormalAscension")
	if save_btn==null:
		save_btn=btn("保存待飞升",func():
			if not battle_presentation_blocked() and _settle_formal_ascension():_refresh_formal_ascension(hud))
		save_btn.name="SaveFormalAscension";hud.ftr.add_child(save_btn)
	var failure_lock=phase=="failed" and not bool(plan.asc_cfg.retry_on_defeat)
	save_btn.visible=(phase=="complete" or failure_lock) and not plan.settled;save_btn.disabled=not save_btn.visible or battle_presentation_blocked()
	save_btn.text="保存本机失败记录（不晋升）" if failure_lock else "保存待飞升"
	hud.leave_btn.text="返回资源台" if plan.settled or phase in ["failed","aborted"] else "退出本机九阵"
	hud.leave_btn.tooltip_text="未获并保存全部九胜则无待飞升；默认失败可重试。实际败战若配置禁重试须保存失败记录。"
	if phase=="await_next":hud.summary.text="第%d战实际胜利 · 下一战"%(int(plan.index)+1)
	elif phase=="complete":hud.summary.text="本机待飞升已保存" if plan.settled else "真实九胜 · 保存本机待飞升"
	elif phase=="failed":hud.summary.text="实际败战 · 无晋升资格"
	elif phase=="aborted":hud.summary.text="已停止 · 无晋升资格"
	else:hud.summary.text="第%d战 · 雷击%d%% · 本机晋升"%[int(plan.index)+1,int(plan.wave.get("percent",0))]
	hud.summary.tooltip_text="本机补充模式，不产生原服天劫/普通或任务结算；先保存待飞升，再返回明确确认本机仙阶11。"
	hud.layout()
func disaster_practice_page()->void:
	if screen!="home" or training or block_save or xp_source_mismatch or scanning!=null or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or not bamboo_trial_session.is_empty() or not field_previous.is_empty() or not local_boss_session.is_empty() or not _wild_slot_current():return
	if preload("res://game/role_creation.gd").opening_mode(profile)!="adventure":return
	shell("disaster_practice");var wrap=vbox(margin(panel(body),8),4);var form=preload("res://app/disaster_trial_page.gd").new();wrap.add_child(form)
	form.size_flags_vertical=Control.SIZE_EXPAND_FILL
	form.back_requested.connect(home);form.start_requested.connect(_start_disaster_practice.bind(form))
	form.setup(source,profile)
func _start_disaster_practice(mode:String,form)->void:
	if screen!="disaster_practice" or not is_instance_valid(form) or form.is_queued_for_deletion() or training or block_save or xp_source_mismatch or not sparring_backup.is_empty() or not _wild_slot_current() or form.plan.root_path!=source or not _points_valid_for_battle():return
	var plan=form.plan;var r=plan.begin(book,profile,mode,int(Time.get_unix_time_from_system())%2000000000)
	if not r.ok:form.status.text=r.message;tell(r.message);return
	sparring_backup={"sim":sim,"avatars":avatar_ids,"disaster_plan":plan,"root":source,"slot":SLOT,"slot_sha":_wild_slot_sha()}
	_show_disaster_wave(r)
func _show_disaster_wave(r:Dictionary)->void:
	auto_t.stop();automated=false;sim=r.sim;avatar_ids=r.avatars
	# The lightning was already resolved before the first action, not as a
	# fictitious original weapon/skill. Only show actual amount/KO receipts.
	sim.opening_events=r.events+sim.opening_events
	shell("battle");battle_layout()
	for u in sim.units.values():
		if u.side=="enemy" and not stage.loaded.get(u.id,false):
			sparring_backup.disaster_plan.state="aborted";exit_battle();tell("预演停止：实际敌方原模型未能呈现，不借其他身体。");return
	var total=0
	for item in r.losses:total+=int(item.loss)
	tell("%s %d/9：实际本轮雷击扣除%d生命（本机分配，无原雷特效）。%s"%[(("本机金仙替代" if sparring_backup.get("golden_formal",false) else "本机天仙替代") if sparring_backup.get("heaven_formal",false) else "本机晋升（原候选）" if r.mode=="original" else "本机晋升（原种替代）") if sparring_backup.get("formal_ascension",false) or sparring_backup.get("heaven_formal",false) else sparring_backup.disaster_plan.MODES[r.mode],int(r.index)+1,total,"本次失败。" if sparring_backup.disaster_plan.state=="failed" else ""])
func _refresh_disaster_practice(hud)->void:
	if sparring_backup.get("heaven_formal",false):_refresh_heaven_ascension(hud);return
	if sparring_backup.get("formal_ascension",false):_refresh_formal_ascension(hud);return
	var plan=sparring_backup.disaster_plan;var phase=plan.update_result()
	header_tag.text="九战预演  /  %d / 9 · 无奖"%(int(plan.index)+1)
	var next=hud.ftr.get_node_or_null("DisasterNextWave")
	if next==null:
		next=btn("下一战",_next_disaster_wave);next.name="DisasterNextWave";hud.ftr.add_child(next)
	next.visible=phase=="await_next";next.disabled=not next.visible or battle_presentation_blocked()
	next.text="确认进入第%d战"%(int(plan.index)+2)
	hud.leave_btn.text="结束预演" if phase!="complete" else "返回资源台"
	hud.leave_btn.tooltip_text="结束本机预演；不改正式档、不计原渡劫机会、无奖励。"
	var count=int(plan.index)+1;var pct=int(plan.wave.get("percent",0))
	if phase=="await_next":hud.summary.text="第%d战胜利 · 请确认下一战"%count
	elif phase=="complete":hud.summary.text="九战预演完成 · 无奖励"
	elif phase=="failed":hud.summary.text="第%d战失败 · 预演结束"%count
	elif phase=="aborted":hud.summary.text="九战预演已停止"
	else:hud.summary.text="第%d战 · 雷击%d%% · 本机"%[count,pct]
	hud.summary.tooltip_text="只记录本场战局；正式修真/渡劫、待飞升、经验、装备、银两、胜利次数均未更改。"
	hud.layout()
func _next_disaster_wave()->void:
	if screen!="battle" or battle_presentation_blocked() or not sparring_backup.has("disaster_plan"):return
	var plan=sparring_backup.disaster_plan
	if source!=sparring_backup.root or SLOT!=sparring_backup.slot or sparring_backup.slot_sha!=_wild_slot_sha() or not _wild_slot_current():
		plan.state="aborted";_refresh_disaster_practice(stage.get_node("BattleHUD"));tell("正式档或资源在预演期间改变；已停止，未覆盖任何文件。");return
	var r=plan.advance()
	if not r.ok:_refresh_disaster_practice(stage.get_node("BattleHUD"));tell(r.message);return
	_show_disaster_wave(r)

func sparring_page()->void:
	if training or block_save or screen=="battle" or not scan_result.get("ok",false):return
	var path="res://game/source_encounters.gd";var view="res://app/source_arena_picker.gd"
	if not ResourceLoader.exists(path) or not ResourceLoader.exists(view):tell("未安装本机原种自选演武。");return
	var logic=load(path);var picker=load(view)
	if logic==null or not logic.can_instantiate() or picker==null or not picker.can_instantiate():tell("选敌模块无法载入。");return
	sparring_catalog=logic.new();sparring_catalog.load_local(source);sparring_root=source
	shell("sparring");var wrap=vbox(margin(panel(body),6),4);var form=picker.new();wrap.add_child(form)
	form.size_flags_vertical=Control.SIZE_EXPAND_FILL;form.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	form.back_requested.connect(home);form.start_requested.connect(sparring_start);form.pet_trial_requested.connect(sparring_start.bind(true))
	if form.has_signal("discovery_requested"):form.connect("discovery_requested",roster_discovery_page)
	form.obstacle_requested.connect(sparring_start.bind(false,true))
	form.setup(sparring_catalog);form.show_pet_trial(book.pet_arts)

func roster_discovery_page()->void:
	if screen!="sparring" or training or block_save or not scan_result.get("ok",false):return
	var view_path="res://app/native_roster_browser.gd"
	if not ResourceLoader.exists(view_path):tell("该版本没有扩展本机物种面板。");return
	var provision=load(view_path)
	if provision==null or not provision.can_instantiate():tell("物种面板无法载入。");return
	shell("roster_discovery");var wrap=vbox(margin(panel(body),6),4);var form=provision.new();wrap.add_child(form)
	form.size_flags_vertical=Control.SIZE_EXPAND_FILL;form.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	form.back_requested.connect(sparring_page);form.duel_requested.connect(discovered_duel);form.setup(source)
func discovered_duel(pool,ids:Array)->void:
	if screen!="roster_discovery" or root_changed_during_discovery(pool):tell("当前资源目录与所选对手不一致，未开战。");return
	sparring_catalog=pool;sparring_root=source;sparring_start(ids)
func root_changed_during_discovery(pool)->bool:
	return pool==null or not pool is RefCounted or not pool.has_method("make_battle") or str(pool.get("root_path")).simplify_path()!=source.simplify_path()
func sparring_start(ids:Array,pet_trial:bool=false,obstacle_trial:bool=false)->void:
	if not screen in ["sparring","roster_discovery"] or training or block_save or not sparring_backup.is_empty() or sparring_catalog==null or sparring_root!=source:return
	if not _points_valid_for_battle():return
	var seed_=int(Time.get_unix_time_from_system())%2147483000
	var chosen=preload("res://game/pet_art_trial.gd").make(sparring_catalog,book,profile,ids,seed_) if pet_trial and screen=="sparring" else sparring_catalog.make_battle(book,profile.duplicate(true),ids,seed_)
	if not chosen is Dictionary or not chosen.get("ok",false) or not chosen.has("sim") or not chosen.get("avatars") is Dictionary:
		tell(str(chosen.get("message","原种依赖不齐，不开战。")) if chosen is Dictionary else "演武初始化失败。");return
	if obstacle_trial:
		if screen!="sparring" or pet_trial or ids.size()!=2:return
		var obs=preload("res://game/field_obstacle.gd")
		var r=obs.place(chosen.sim,source,obs.options())
		if r.is_empty():tell("不能开破障演武：需有效原单格障碍、已知近战身体和可用中间格；亦请查看演武调参。");return
		chosen.sim.field_obstacle=r;chosen.label="破障演武 · %s（本机格标，非原外观）" % r.name
	sparring_backup={"sim":sim,"avatars":avatar_ids}
	sim=chosen.sim;avatar_ids=chosen.avatars
	shell("battle");battle_layout();tell(str(chosen.get("label","自选演武"))+" · 不计任务、胜场或装备奖励。")
func _points_valid_for_battle()->bool:
	if not training and profile.has("local_immortal_progress_v1") and not preload("res://game/ascension_authority.gd").effective_status(profile,source).ok:
		tell("已获高级地仙记录与当前来源不符，不静默降阶出战。");return false
	if not training and profile.has("local_heaven_attributes_v1") and not preload("res://game/heaven_points.gd").status(profile,source).ok:
		tell("天仙独立累计次数账异常；不静默修改。");return false
	if not training and profile.has("local_golden_attributes_v1") and not preload("res://game/golden_points.gd").status(profile,source).ok:
		tell("金仙独立累计次数账异常；不静默修改。");return false
	if not training and profile.has("local_active_practice_v1") and not preload("res://game/active_practice_record.gd").status(profile).ok:
		tell("独立真实主动历练点或日账异常；不静默覆盖/出战。");return false
	if not training and profile.has("local_immortal_attributes_v1") and not preload("res://game/immortal_points.gd").status(profile,source).ok:
		tell("独立仙阶分配记录异常，原档不变。");return false
	var additions=preload("res://game/addition_state.gd")
	if not training:
		var raw=profile.get("armor_worn_v1",{})
		if raw is Dictionary:
			for slot in book.armor.LABEL:
				var id=raw.get(slot,"")
				if id is String and id.length()==6 and id.right(1) in ["1","2","3","4"] and (book.armor.worn(profile,slot)!=id or not book.armor.catalog(id).row_current(id,true)):
					tell("防具品质佩戴记录缺原身份，不静默降品出战。");return false
	if not training and profile.has(preload("res://game/paired_reserve.gd").KEY):
		var pair_issue=preload("res://game/paired_reserve.gd").battle_issue(profile,book)
		if pair_issue!="":tell(pair_issue);return false
	if not training and profile.has(additions.KEY):
		var state=additions.inspect(profile)
		if state.is_empty():tell("追加个体账本异常，未改档或入战。");return false
		var seal_issue=preload("res://game/equipment_seal_smith.gd").battle_issue(profile,book,growth.initials)
		if not seal_issue.is_empty():tell(seal_issue);return false
		var refine_issue=preload("res://game/equipment_refine_smith.gd").battle_issue(profile,book)
		if not refine_issue.is_empty():tell(refine_issue);return false
		var dragon_issue=preload("res://game/equipment_dragon_smith.gd").battle_issue(profile,book)
		if not dragon_issue.is_empty():tell(dragon_issue);return false
		var attach_issue=preload("res://game/equipment_attach_smith.gd").battle_issue(profile,book)
		if not attach_issue.is_empty():tell(attach_issue);return false
		var high_issue=preload("res://game/equipment_high_add_smith.gd").battle_issue(profile,book)
		if not high_issue.is_empty():tell(high_issue);return false
		var gear=preload("res://game/accessory_catalog.gd")
		var equipped_ids=[]
		for slot in gear.SLOTS:
			var id=gear.worn(profile,slot)
			if id!="":equipped_ids.append(id)
		var armor_ids=[]
		var raw_armor=profile.get("armor_worn_v1",{})
		for slot in book.armor.LABEL:
			var id=book.armor.worn(profile,slot)
			if raw_armor is Dictionary and raw_armor.get(slot,"") is String and state.pieces.has(raw_armor.get(slot,"")) and raw_armor.get(slot,"")!=id:
				tell("已标记防具缺原穿戴资料，未开战或改档。");return false
			if id!="":armor_ids.append(id)
		equipped_ids.append_array(armor_ids)
		var main_hand=preload("res://game/iron_weapon.gd").hand(profile)
		var raw_hand=profile.get("singleplayer_right_hand","")
		if raw_hand is String and state.pieces.has(raw_hand) and main_hand!=raw_hand:
			tell("标记主手原身份未核，未改档或开战。");return false
		if main_hand not in ["","invalid"]:equipped_ids.append(main_hand)
		for id in equipped_ids:
			if not state.pieces.has(id):continue
			var piece=state.pieces[id];var is_armor=id in armor_ids;var is_weapon=id==main_hand
			var row=book.wear_source.row(id) if is_weapon else (book.armor.rows.get(id,{}) if is_armor else book.catalog.items.get(id,{}))
			if int(piece.rank)>0 or int(piece.points)>0:
				if not book.addition_source.item_current(id,true) or not book.addition_source.supports_piece(id,piece) or (is_armor and not book.addition_source.armor_rows.has(id)) or (is_weapon and not book.addition_source.weapon_rows.has(id)) or (not is_armor and not is_weapon and not row.has("addition_rows")) or book.addition_source.role_issue(profile,id,true)!="":
					tell("当前已佩戴的追加个体缺原谱，不静默取消属性。");return false
			if piece.has("socket"):
				if preload("res://game/socket_smith.gd").settings().is_empty():tell("宝石本机配置异常，未改档或开战。");return false
				if not book.socket_source.current(true) or not book.socket_source.item_current(id,true) or (not is_armor and not is_weapon and not row.has("socket_mana")) or not book.socket_source.piece_ok(id,piece):
					tell("当前已佩戴的开孔/镶嵌个体缺原谱，不静默取消属性。");return false
			if is_weapon and ((piece.has("socket") and not book.socket_source.weapon_source.equipped(profile,id,true)) or (piece.has("wear") and not book.wear_source.weapon_source.equipped(profile,id,true))):
				tell("实际主手个体原资料缺证，未开战。");return false
			if piece.has("wear") and (not book.wear_source.current(true) or not book.wear_source.item_current(id,true) or additions.wear_cap(row)<1 or int(piece.wear)>additions.wear_cap(row)):
				tell("已磨损标记件缺有效耐久原谱，未开战；未改档。");return false
	# Refresh the active hand for ordinary, practice and quest copies. Merely owning an item is not wearing it.
	book.iron_weapon_facts.clear()
	if not training:
		var hand=preload("res://game/iron_weapon.gd").new()
		var saved_hand=profile.get(hand.KEY,"")
		var school_weapon=preload("res://game/school_weapon.gd")
		if school_weapon.eligible(profile):
			var svc=school_weapon.new()
			if saved_hand!="":svc.load_catalog(source,profile,book.socket_source.weapon_source.grade_source)
			var state=svc.equipped_state(profile)
			if not state.ok:tell(str(state.message)+" 未开战、未改档。");return false
			if state.code=="equipped":book.iron_weapon_facts=svc.facts_for(svc.hand(profile)).duplicate(true)
		else:
			if saved_hand is String and hand.hand(profile) not in ["","invalid"]:hand.load_source(source,hand.candidate_look(profile),saved_hand,{},book.socket_source.weapon_source.grade_source)
			var state=hand.equipped_state(profile)
			if not state.ok:tell(str(state.message)+" 未开战、未改档。");return false
			if state.code=="equipped":book.iron_weapon_facts=hand.record.duplicate(true)
	if training or not profile.has("hero_training"):return true
	var x=book.hero_training.status(profile)
	if not x.ok:tell(str(x.message));return false
	return true
# Custom fields deliberately have a separate author-only action, never an automatic encounter circle.
func open_custom_field()->void:
	if training or block_save or screen!="world" or not is_instance_valid(world_view) or world_view.state().get("tour",true) or not scan_result.get("ok",false):return
	var prior=world_view.get_node_or_null("CustomFieldGate")
	if prior!=null and not prior.is_queued_for_deletion():return
	var panel_=preload("res://app/custom_field_gate.gd").new();world_view.add_child(panel_);panel_.setup(self,world_view)
func open_wild_drill(herb:bool=false)->void:
	if training or block_save or screen!="world" or not is_instance_valid(world_view) or world_view.state().get("tour",true) or not scan_result.get("ok",false) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	var prior=world_view.get_node_or_null("WildDrillGate")
	if prior!=null:return
	var panel_=preload("res://app/wild_drill_gate.gd").new();world_view.add_child(panel_);panel_.setup(self,world_view,herb)
func start_wild_drill(plan)->bool:
	return _start_configured_field(plan,true)
func start_custom_field(plan)->bool:
	return _start_configured_field(plan,false)
func _start_configured_field(plan,drill:bool)->bool:
	if preload("res://game/school_park_state.gd").active(profile):tell("后山仅用本机专属实际走路遭遇，不开启普通练功或自编遭遇。");return false
	if plan==null or sim==null or training or block_save or screen!="world" or not scan_result.get("ok",false) or not is_instance_valid(world_view) or world_view.state().get("tour",true):return false
	if not hunt_session.is_empty() or not sparring_backup.is_empty() or not field_previous.is_empty() or not _points_valid_for_battle():return false
	var here=world_view.save_state()
	if here.get("map","")=="" or not journey.can_enter(str(here.map)) or journey.summary().battle_bound:return false
	var gate=world_view.get_node_or_null("WildDrillGate" if drill else "CustomFieldGate")
	if gate==null or gate.plan!=plan or not gate.is_visible_in_tree():return false
	if drill and not gate.can_start():return false
	if drill and (gate.slot_sha!=_wild_slot_sha() or not _wild_slot_current()):
		plan.stop("角色档已变动或不可写，请重新打开本图练功。");return false
	var herb=drill and gate.is_herb
	if herb and not plan.authorize(profile):tell(plan.why);return false
	var old_book=sim.book
	var result=plan.make_battle(book,profile,sim,int(Time.get_unix_time_from_system())%2147483000,source,supplement,str(here.map),_battle_daylight())
	if not result.ok:tell(str(result.message));return false
	capture_world();battle_map_id=str(here.map)
	field_previous={"book":old_book,"avatars":avatar_ids,"custom":true,"drill":drill}
	if drill:
		field_previous.slot_sha=gate.slot_sha;field_previous.source=source;field_previous.slot=SLOT
	if herb:field_previous.herb_plan=plan
	avatar_ids=result.avatars;field_label=result.label
	if drill and not herb:sim.enable_yuanying(profile,source);sim.enable_god_power(profile,source)
	shell("battle");battle_layout();header_tag.text=("采药外勤" if herb else "本机练功" if drill else "玩家自编遭遇")+"  /  "+battle_map_id;tell(field_label+(" · 胜后付银取药，不发普通奖。" if herb else " · 普通战奖励，不是原服配置。"))
	return true
# Ignore walk coordinates: the initial formal save predates the default empty journey being attached in memory.
func _wild_slot_sha()->String:
	return "" if Disk.slot_path_problem(SLOT)!="" or not FileAccess.file_exists(SLOT) else FileAccess.get_sha256(SLOT)
func _wild_slot_current()->bool:
	if not FileAccess.file_exists(SLOT) or Disk.slot_path_problem(SLOT)!="":return false
	var f=Disk.read_json(SLOT)
	if not f.ok:return false
	var raw=Disk.unpack_slot(f.value)
	if not raw.get("ok",false):return false
	var expected=profile.duplicate()
	if not raw.profile.has("journey") and expected.has("journey") and journey.summary().status=="idle":expected.erase("journey")
	return preload("res://quests/bamboo_trial/trial.gd").same_data(raw.profile,expected)
func start_gather_encounter(raw_host,ticket:Dictionary)->bool:
	if screen!="world" or training or block_save or not is_instance_valid(world_view) or not is_instance_valid(raw_host) or raw_host!=world_view.get_node_or_null("ExplorationHUD/RawCollectionHost") or not gather_session.is_empty() or ticket.get("state")!="pending" or journey.summary().get("battle_bound",false):return false
	if not raw_host.context() or not raw_host.loaded or raw_host.task!="gather" or not raw_host._at(raw_host.worker) or not raw_host._ground_current() or not _wild_slot_current() or not GatherInterruption.match_(ticket,profile,world_view,raw_host.model,source,supplement,SLOT,raw_host._site(),raw_host.selected):return false
	gather_session=ticket.duplicate(true)
	enter_battle(false)
	if screen=="battle" and gather_session.get("state") in ["battle","ready"]:return true
	gather_session={};return false
func _battle_daylight()->Dictionary:
	if not is_instance_valid(world_view):return {}
	var node=world_view.get_node_or_null("OriginalDaylight")
	return node.battle_snapshot() if node!=null and node.has_method("battle_snapshot") else {}
## Called only by the journal's real manual-step signal. One saved ticket
## precedes switching to a genuine battle simulator; failed disk CAS changes
## neither counters/pity nor character position nor arena.
func _start_school_park(host,request:Dictionary)->bool:
	var State=preload("res://game/school_park_state.gd")
	var R=State.R
	if training or block_save or xp_source_mismatch or screen!="world" or not is_instance_valid(world_view) or not is_instance_valid(host) or host!=world_view.find_child("OriginalSchoolPark",true,false) or not host.alive() or host.scanning or not preload("res://quests/bamboo_trial/trial.gd").same_data(host.queued,request) or not _wild_slot_current() or not scan_result.get("ok",false) or not field_previous.is_empty() or not gather_session.is_empty() or not hunt_session.is_empty() or not sparring_backup.is_empty() or not bamboo_trial_session.is_empty() or not local_boss_session.is_empty() or journey.summary().battle_bound:return false
	var w=world_view;var st=w.state();var d=State.state(profile)
	if d.is_empty() or not State.allowed_world(profile,str(st.get("known_travel_domain","")),str(st.get("map",""))) or not host.rules.normal(w,d.visit.domain) or st.get("cell")!=request.get("cell") or host.rules.source.root!=source or not _points_valid_for_battle():return false
	var t=R.Rest.now();var q=request.get("plan",{})
	var r=preload("res://game/school_park_encounter.gd").make(book,profile,host.rules.source,q,t)
	if not r.ok:tell(r.message);return false
	# Verify real runtime Avatar loading as well as the source file contract.
	# This refuses a renderer failure before publishing the day's encounter
	# ticket or replacing the existing world. Never borrow a placeholder.
	var checked={}
	for u in r.sim.units.values():
		if u.side!="enemy":continue
		var appearance=str(u.source_appearance)
		if checked.has(appearance):continue
		var probe=preload("res://units/unit_avatar.gd").new();probe.hide();w.add_child(probe)
		var real=probe.configure(source,appearance,"idle","demo")
		if real:
			for clip in (["walk","run","attack","hit","ko"] if r.native else ["attack","hit","ko"]):
				if not probe.set_action(clip):real=false;break
		probe.free()
		if not real:tell("后山实际原敌身体/动作未能载入；未开始战斗，不计日票。");return false
		checked[appearance]=true
	var c=State.begin_battle(profile,t,host.rules.source.policy,q,str(r.sim.battle_id))
	if not c.ok:tell(c.message);return false
	var backend=null
	if r.native:
		backend=preload("res://game/school_park_capture.gd").new()
		if not backend.setup(host.rules.source,growth.initials,r.sim,c.profile,_commit_mode_candidate.bind("battle",source)):tell("本人原生宠实际捕捉入口未绑定，本次不生成战票。");return false
	var saved=_commit_world_shop(c.profile,w,profile,source,SLOT)
	if not saved.ok:tell("本机后山实际战票未保存；未开启战斗。");return false
	profile.assign(c.profile)
	if backend!=null:backend.profile=profile
	field_previous={"book":sim.book,"avatars":avatar_ids,"custom":true,"school_park":{"ticket":c.ticket,"id":str(r.sim.battle_id),"backend":backend,"native":r.native,"source":source,"slot":SLOT}}
	avatar_ids=r.avatars;sim=r.sim;field_label=r.label;battle_map_id=str(st.map)
	sim.enable_yuanying(profile,source);sim.enable_god_power(profile,source)
	preload("res://game/frontback.gd").enable(sim,profile,source)
	preload("res://game/weapon_exchange.gd").enable(sim,profile,source)
	shell("battle");battle_layout()
	for u in sim.units.values():
		if u.side=="enemy" and not stage.loaded.get(u.id,false):
			# A source move/renderer failure after an already saved start:
			# close that real ticket, no capture and no replacement body.
			field_previous.school_park.backend=null
			var hud=stage.get_node_or_null("BattleHUD")
			if hud!=null and is_instance_valid(hud.wild_capture):hud.wild_capture.queue_free();hud.wild_capture=null
			exit_battle();tell("真实战场未呈现原敌体，已拒捕；已存战票保留。");return false
	header_tag.text="后山捕宠 / 本机专属遭遇";tell(r.label+" · 本场不发普通胜场、掉落或金钱；实际入笼另存。")
	return true

func _finish_school_park_battle(result:String)->bool:
	var q=field_previous.get("school_park",{})
	if q.is_empty() or screen!="battle" or q.id!=str(sim.battle_id) or q.source!=source or q.slot!=SLOT:return false
	var State=preload("res://game/school_park_state.gd")
	var d=State.state(profile)
	if d.is_empty() or not State.active(profile) or d.visit.battle.get("ticket")!=q.ticket:return false
	var x=State.finish(profile,State.R.Rest.now(),q.id,result)
	if not x.ok:tell(x.message);return false
	if not x.get("unchanged",false):
		var saved=_commit_mode_candidate(x.profile,"battle",source)
		if not saved.ok:tell("实际后山战票尚未保存结算；已入笼保持，返回按钮可重试。");return false
		profile.assign(x.profile)
	tell("本机后山实际战票已封："+result+"；未发普通胜场、原料、银两或经验。")
	return true

func enter_battle(as_quest:bool=false)->void:
	if not training and preload("res://game/school_park_state.gd").active(profile):tell("请在本人真实后山图实际步行触发专属遭遇，不走普通斗法入口。");return
	if xp_source_mismatch and not training:tell("原经验表与此档不符，未保存。");return
	if screen=="world" and is_instance_valid(world_view) and (world_view.is_jumping() or world_view.flying()):tell("在空中，请落地后再进入斗法。");return
	if sim==null or screen!="world" or not is_instance_valid(world_view):return
	if not training and screen=="world" and is_instance_valid(world_view) and world_view.has_method("has_local_encounter") and not world_view.has_local_encounter():
		tell("此图只作原地形游览；没有已配置的普通遭遇。");return
	if not _points_valid_for_battle():return
	capture_world();battle_map_id=str(world_record.get("map",""))
	if not training and world_record.has("cell"):
		if track_quest_position(world_record) and as_quest and journey.summary().status=="seek":return
	var seed_=int(Time.get_unix_time_from_system())%2147483000
	if training:
		if as_quest:return
		field_label="";sim.start(profile,seed_)
	else:
		if block_save or source.is_empty() or not field_previous.is_empty():return
		if as_quest:
			var q=journey.summary()
			if q.status!="battle" or q.battle_bound or q.current_map!=battle_map_id or world_record.get("cell",[])!=q.target_cell:tell("先抵达委托坐标，再从任务面板开始试炼。");return
		if field_catalog==null or field_catalog.root_path!=source:
			field_catalog=preload("res://game/field_encounters.gd").new();var loaded=field_catalog.load_local(source)
			if not loaded.ok:tell(str(loaded.message));field_catalog=null;return
		var previous_book=sim.book
		var r=field_catalog.make_battle(book,profile,battle_map_id,seed_,as_quest,sim,_battle_daylight())
		if not r.ok:tell(str(r.message));return
		if as_quest:
			var bound=journey.begin_battle(battle_map_id,r.sim.snapshot())
			if not bound.ok:sim.setup(previous_book);tell(str(bound.message));return
		field_previous={"book":previous_book,"avatars":avatar_ids};avatar_ids=r.avatars;field_label=str(r.label)
		if not as_quest:
			sim.enable_yuanying(profile,source);sim.enable_god_power(profile,source)
			preload("res://game/frontback.gd").enable(sim,profile,source)
			var actual_cargo=preload("res://game/cargo_movement.gd").status(profile)
			if actual_cargo.ok and actual_cargo.loaded:
				var cargo_entry=preload("res://game/cargo_loss.gd").capture(profile,world_view,source,supplement,sim.snapshot(),int(sim.book.values.max_rounds))
				if not cargo_entry.is_empty():field_previous["cargo_death_entry"]=cargo_entry
			preload("res://game/weapon_exchange.gd").enable(sim,profile,source)
			if gather_session.get("state")=="pending" and GatherInterruption.bind(gather_session,sim.snapshot()):field_previous["gather_token"]=gather_session.token
	shell("battle");battle_layout()
	if not field_label.is_empty():header_tag.text=("单机委托试炼" if as_quest else "本机普通遭遇")+"  /  "+str(field_catalog.MAPS.get(battle_map_id,""))
	tell(("采集遭遇 · 原工作已暂停，胜利且保存后可续 · " if not gather_session.is_empty() else "")+(field_label+" · " if not field_label.is_empty() else "")+"选择技能，再选择目标。普通结算用本地规则。")
func start_bamboo_trial(board)->bool:
	if screen!="world" or training or block_save or not is_instance_valid(world_view) or not is_instance_valid(board) or board!=world_view.get_node_or_null("BambooTrialJournal") or not board.window.visible or not scan_result.get("ok",false) or not FileAccess.file_exists(SLOT):return false
	if not bamboo_trial_session.is_empty() or not hunt_session.is_empty() or not sparring_backup.is_empty() or not field_previous.is_empty() or journey.summary().battle_bound or not journey.can_enter("bamboo"):return false
	if not _points_valid_for_battle():return false
	var plan=board.plan
	if plan==null or plan.root_path!=source:return false
	var r=plan.begin(book,profile,world_view.state(),int(Time.get_unix_time_from_system())%2147483000)
	if not r.ok:board.conditions.text=r.message;tell(str(r.message));return false
	capture_world();bamboo_trial_session={"plan":plan,"previous":sim,"avatars":avatar_ids,"root":source,"slot":SLOT,"profile":profile,"settlement":{}}
	sim=r.sim;avatar_ids=r.avatars
	board.window.hide();shell("battle");battle_layout();header_tag.text="单机竹境试炼  /  "+str(r.phase+1)+" / 2";tell(str(r.label)+" · 本地独立关卡，不发普通斗法奖。")
	return true
func _commit_trial(candidate:Dictionary)->Dictionary:
	if bamboo_trial_session.is_empty() or screen!="battle" or training or block_save or source!=bamboo_trial_session.root or SLOT!=bamboo_trial_session.slot or not is_same(profile,bamboo_trial_session.profile):return {"ok":false}
	var role=preload("res://game/role_creation.gd").get_role(profile)
	var raw=Disk.read_json(SLOT)
	if not raw.ok:return {"ok":false}
	var decoded=Disk.unpack_slot(raw.value)
	if not decoded.ok or role.is_empty() or preload("res://game/role_creation.gd").get_role(decoded.profile)!=role or not preload("res://quests/bamboo_trial/trial.gd").same_data(decoded.profile.get("bamboo_trial_v1"),profile.get("bamboo_trial_v1")):return {"ok":false}
	for key in ["gold","xp","level","inventory","pets","claimed","wins"]:
		if not preload("res://quests/bamboo_trial/trial.gd").same_data(decoded.profile.get(key),profile.get(key)):return {"ok":false}
	return _commit_mode_candidate(candidate,"battle",bamboo_trial_session.root)
func _finish_bamboo_trial()->void:
	var r=bamboo_trial_session.settlement
	if r.is_empty():
		r=bamboo_trial_session.plan.settle(profile,sim,_commit_trial)
		if r.get("ok",false):bamboo_trial_session.settlement=r
	var hud=stage.get_node("BattleHUD");var retry=hud.ftr.get_node_or_null("RetryTrialReceipt")
	if not r.get("ok",false):
		if retry==null:
			retry=btn("重试保存试炼成果",_finish_bamboo_trial);retry.name="RetryTrialReceipt";hud.ftr.add_child(retry)
		retry.show();hud.leave_btn.text="放弃本次未保存成果"
	else:
		if retry!=null:retry.hide()
		hud.leave_btn.text="返回试炼点"
	tell(str(r.get("message","试炼未保存。")))
func begin_local_world_boss(ticket:String)->void:
	if screen!="world" or training or block_save or xp_source_mismatch or not is_instance_valid(world_view) or not _wild_slot_current() or not _points_valid_for_battle() or not field_previous.is_empty() or not local_boss_session.is_empty() or journey.summary().battle_bound:return
	if world_view.state().steps_left!=0 or world_view.state().engaged or world_view.is_jumping() or not world_view.has_local_encounter():return
	var Model=preload("res://game/local_world_boss.gd")
	var plan=Model.new()
	if not plan.prepare(source):tell(plan.why);return
	var record=Model.ledger(profile)
	if record.is_empty() or record.ticket.get("id")!=ticket:return
	if field_catalog==null or field_catalog.root_path!=source:
		var fields=preload("res://game/field_encounters.gd").new();var checked=fields.load_local(source)
		if not checked.ok:tell(checked.message);return
		field_catalog=fields
	capture_world();var target=str(world_record.get("map",""))
	var q=plan.battle(book,profile,field_catalog,target)
	if not q.ok:tell(q.message);return
	var saved=_commit_world_shop(q.profile,world_view,profile,source,SLOT)
	if not saved.ok:tell("独立挑战未存入，原机会保留。");return
	profile.clear();profile.merge(q.profile,true)
	local_boss_session={"plan":plan,"id":ticket,"previous":sim,"avatars":avatar_ids,"settled":false}
	if is_instance_valid(local_auto_patrol) and local_auto_patrol.active:local_auto_patrol.stop("主动挑战原Boss")
	sim=q.sim;avatar_ids=q.avatars;battle_map_id=target;shell("battle");battle_layout();tell("本机原Boss挑战：烟魔老道＋现图原怪，单机编排，不是已证原刷点。")
func decline_local_world_boss(ticket:String)->void:
	if screen!="world" or training or block_save or not is_instance_valid(world_view) or not _wild_slot_current():return
	var q=preload("res://game/local_world_boss.gd").abandon(profile,ticket)
	if not q.ok:tell(q.message);return
	var saved=_commit_world_shop(q.profile,world_view,profile,source,SLOT)
	if saved.ok:profile.clear();profile.merge(q.profile,true);tell("已放弃此本机原Boss机会。")
func _finish_local_world_boss()->void:
	if local_boss_session.is_empty() or sim==null:return
	var hud=stage.get_node("BattleHUD")
	if sim.result!="win":tell("独立Boss挑战未胜，不发奖。");return
	if local_boss_session.settled:tell("本次Boss奖励已存，不重复。");return
	var q=local_boss_session.plan.settle(profile,sim.snapshot(),local_boss_session.id,int(book.values.level_xp))
	if not q.ok:tell(q.message);return
	var r=_commit_mode_candidate(q.profile,"battle",source)
	var retry=hud.ftr.get_node_or_null("RetryOriginalBoss")
	if not r.ok:
		if retry==null:retry=btn("重试领取Boss奖励",_finish_local_world_boss);retry.name="RetryOriginalBoss";hud.ftr.add_child(retry)
		retry.show();tell("本次独立胜利还未保存；没有重复发放。");return
	profile.clear();profile.merge(q.profile,true);local_boss_session.settled=true
	if retry!=null:retry.hide()
	hud.leave_btn.text="返回地图";tell(q.message)
func battle_layout()->void:
	forget_children(body)
	var scene_script=load("res://app/arena.gd");stage=scene_script.new();stage.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stage.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(stage)
	if prepare_cfg.get("root","")==source and not OS.has_environment("KX_FX_CACHE"):
		stage.set_meta("prepared_fx_cache",str(prepare_cfg.get("fx_cache","")))
	if not hunt_session.is_empty() and hunt_session.portrait is Texture2D:stage.set_meta("hunt_portrait",hunt_session.portrait)
	# Only the ordinary field battle uses the optional, interruptible source-entry transition.
	stage.set_meta("source_entry",not training and not field_previous.is_empty() and not field_previous.get("custom",false) and hunt_session.is_empty() and sparring_backup.is_empty() and not journey.summary().battle_bound)
	# Use the actual map for standard encounters and verified walk-to-point drills.
	# No-map exercise, author custom encounter, exhibition or hunt does not inherit stale maps.
	if not training and not field_previous.is_empty() and (not field_previous.get("custom",false) or field_previous.get("drill",false)) and hunt_session.is_empty() and sparring_backup.is_empty():
		stage.set_meta("battle_scenery_world",battle_map_id)
	if not local_boss_session.is_empty():stage.set_meta("battle_scenery_world",battle_map_id)
	stage.setup("" if training else source,avatar_ids,sim.snapshot())
	if stage.has_signal("target_picked"):stage.target_picked.connect(on_arena_target)
	var hud=preload("res://app/battle_hud.gd").new();stage.add_child(hud);hud.setup("" if training else source);hud.skill_key_owner=self
	hud.bind_presentation(stage)
	var basic_click=preload("res://app/direct_attack_click.gd").new();basic_click.name="DirectAttackClick";stage.add_child(basic_click);basic_click.setup(self,stage,hud)
	var current_stage=stage
	stage.presentation_opened.connect(func(_epoch):
		if screen!="battle" or stage!=current_stage:return
		var wave=stage.get_node("BattleHUD").ftr.get_node_or_null("DisasterNextWave")
		if is_instance_valid(wave):wave.disabled=not wave.visible
		var rebirth_button=stage.get_node("BattleHUD").ftr.get_node_or_null("SaveRebirthBattle")
		if is_instance_valid(rebirth_button) and sparring_backup.has("rebirth_plan"):rebirth_button.disabled=not rebirth_button.visible or sparring_backup.rebirth_plan.settled)
	auto_round_ceiling=0
	var role=preload("res://game/role_creation.gd").get_role(profile)
	var owner=JSON.stringify([source,SLOT,role.get("name",""),role.get("avatar",""),role.get("school_id",0)])
	if owner!=auto_order_owner:local_auto_orders={};local_auto_capture={};auto_order_owner=owner
	if not sparring_backup.has("rebirth_plan") and not role.is_empty() and not training and AutoOrders.rules().get("enabled",false):
		sim.auto_orders=local_auto_orders.duplicate(true)
		hud.change_auto_orders.connect(_open_auto_orders)
	if not sim.vital_snapshot.is_empty():
		var vitals_clock=preload("res://app/vital_battle_clock.gd").new();stage.add_child(vitals_clock);vitals_clock.attach(self,stage,hud)
	hud.yuan_swap=swap_yuanying
	if hud.has_method("bind_medicine"):hud.bind_medicine(self)
	if field_previous.has("school_park"):
		var native=field_previous.school_park.get("backend")
		if native!=null and field_previous.school_park.id==str(sim.battle_id):
			hud.wild_capture=preload("res://app/ordinary_catch_bridge.gd").new();hud.add_child(hud.wild_capture);hud.wild_capture.setup(self,hud,native)
			var cursor=preload("res://app/capture_source_cursor.gd").new();hud.add_child(cursor);cursor.setup(hud,source)
	if not training and not block_save and not field_previous.is_empty() and not field_previous.get("custom",false) and sparring_backup.is_empty() and hunt_session.is_empty() and not journey.summary().battle_bound and field_catalog!=null:
		var wild=preload("res://game/ordinary_capture.gd").new()
		if wild.setup(source,field_catalog.registry,battle_map_id,growth.initials,sim,profile,_commit_mode_candidate.bind("battle",source)):
			hud.wild_capture=preload("res://app/ordinary_catch_bridge.gd").new();hud.add_child(hud.wild_capture);hud.wild_capture.setup(self,hud,wild)
			var cursor=preload("res://app/capture_source_cursor.gd").new();hud.add_child(cursor);cursor.setup(hud,source)
		var rotation=preload("res://game/pet_relief.gd").new()
		if rotation.prepare(sim,profile,field_catalog.registry):
			sim.relief=rotation
			var selector=preload("res://app/pet_relief_picker.gd").new();selector.name="PetReliefPicker";hud.add_child(selector);selector.setup(self,hud)
	if not training and not block_save and field_previous.get("drill",false) and not field_previous.has("herb_plan") and hunt_session.is_empty() and sparring_backup.is_empty() and bamboo_trial_session.is_empty() and not journey.summary().battle_bound and preload("res://game/pet_relief.gd").has_reserves(profile):
		# Verified walk-to-point drills (two or three enemies) support only the same owned pets as ordinary battle.
		var drill_registry=preload("res://game/source_encounters.gd").new();drill_registry.load_local(source)
		var drill_rotation=preload("res://game/pet_relief.gd").new()
		if drill_rotation.prepare(sim,profile,drill_registry):
			sim.relief=drill_rotation
			var drill_picker=preload("res://app/pet_relief_picker.gd").new();drill_picker.name="PetReliefPicker";hud.add_child(drill_picker);drill_picker.setup(self,hud)
	if not bamboo_trial_session.is_empty():
		var trial_rotation=preload("res://game/pet_relief.gd").new()
		if trial_rotation.prepare(sim,profile,bamboo_trial_session.plan.pool):
			sim.relief=trial_rotation
			var trial_picker=preload("res://app/pet_relief_picker.gd").new();trial_picker.name="PetReliefPicker";hud.add_child(trial_picker);trial_picker.setup(self,hud)
		hud.leave_btn.text="返回试炼点";hud.leave_btn.tooltip_text="离开未完成的挑战无奖励；前阵已存成果保留。"
	if not hunt_session.is_empty():hud.leave_btn.text="返回猎场";hud.leave_btn.tooltip_text="放弃未结束的任务战并回到原格；不会发放普通奖励。"
	if not sparring_backup.is_empty():hud.leave_btn.text="返回资源台";hud.leave_btn.tooltip_text="结束演武，返回选择资源的主界面。不会更改存档或发奖励。"
	action_list=hud.skill_picker;target_list=hud.target_picker;events_bar=hud.summary
	action_list.item_selected.connect(func(_i):update_targets())
	target_list.item_selected.connect(aim_target)
	hud.choose.connect(pick_battle_command);hud.submit.connect(take_turn);hud.change_auto.connect(toggle_auto);hud.leave.connect(exit_battle)
	hud.cancelled.connect(func():sim.protect_offer={};stage.show_legal_targets([]);stage.highlight_target(""))
	refresh_battle()
	if sparring_backup.has("disaster_plan"):
		var e=sim.take_opening_events()
		if not e.is_empty():_present_opening(e)
	elif not sim.opening_summary.is_empty():
		var note=str(sim.opening_summary.message)
		# This is an actual resolved passive report and real HP deltas, not
		# an invented original shooting animation or fake active spell.
		var e=sim.take_opening_events()
		if not e.is_empty():_present_opening(e)
		if sim.result=="":
			hud.summary.text=(hud.summary.text+" · " if sim.local_boss_armor_pct>0 else "")+note
			hud.summary.tooltip_text="原开场被动；当前命中数为可配置本机近似，未核原演出。"

func _player_settings_modal()->bool:
	var panel_=get_node_or_null("PlayerSettingsDialog")
	return is_instance_valid(panel_) and bool(panel_.visible)

func battle_presentation_blocked()->bool:
	return screen=="battle" and is_instance_valid(stage) and (stage.presentation_blocked() or _player_settings_modal())

func _schedule_battle_auto()->void:
	auto_t.stop()
	if screen!="battle" or sim==null or not is_instance_valid(stage) or sim.result!="" or _player_settings_modal():return
	if not automated and not str(sim.actor).begins_with("enemy"):return
	# If a timer fires in the same frame as the last source cue, the next
	# advance rechecks this exact stage gate; never bypass it.
	auto_t.start(maxf(.05,stage.presentation_remaining()) if stage.presentation_blocked() else .42)

func _present_opening(events:Array)->void:
	var r=stage.present_turn(events)
	if r.get("ok",false):stage.get_node("BattleHUD").performing(float(r.hold))
	_schedule_battle_auto()

func pick_battle_command(id:String)->void:
	if screen!="battle" or not is_instance_valid(stage) or battle_presentation_blocked() or automated or sim.result!="" or str(sim.actor).begins_with("enemy"):return
	for i in action_list.item_count:
		if str(action_list.get_item_metadata(i))==id and not action_list.is_item_disabled(i):
			action_list.select(i);action_list.call("refresh_selected_detail");update_targets()
			if id in ["defend","switch_pos","change_weapon"]:take_turn();return
			if id=="protect":preload("res://game/active_protect.gd").offer(sim)
			var hud=stage.get_node("BattleHUD");hud.arm(id);stage.show_legal_targets(sim.targets(id));stage.highlight_target("")
			tell("点击本机亮框中的实际空地格，陷阱仅在敌人近身普攻路径踏入时触发。" if id in ["501224","501225"] else "点击有亮框的合法目标，或取消。");return
func swap_yuanying()->void:
	if screen!="battle" or training or block_save or automated or not is_instance_valid(stage) or sim==null:return
	var hud=stage.get_node("BattleHUD")
	if battle_presentation_blocked() or hud.cast_lock:return
	var obstacle=sim.yuan_switch_obstacle()
	if obstacle!="":tell(obstacle);return
	if not sim.switch_yuanying():return
	refresh_battle();tell(sim.last_message+" · 不消耗行动回合。")

func _strike_field_obstacle(b:Button)->void:
	if screen!="battle" or sparring_backup.is_empty() or sim==null or sim.field_obstacle.is_empty() or not is_instance_valid(stage) or b!=stage.get_node("BattleHUD").ftr.get_node_or_null("StrikeFieldObstacle") or battle_presentation_blocked() or automated or sim.actor.begins_with("enemy") or stage.get_node("BattleHUD").modes!="order":return
	handle_turn(sim.Obst.strike(sim,str(b.get_meta("offer",""))))
func refresh_battle()->void:
	var snap:Dictionary=sim.snapshot()
	var expired_auto=automated and auto_round_ceiling>0 and sim.round_no>=auto_round_ceiling
	if expired_auto:automated=false;auto_t.stop();auto_round_ceiling=0
	var display_notes:Dictionary={};var opts=sim.actions(display_notes)
	var hud=stage.get_node("BattleHUD");hud.sync(snap,opts,automated,true,display_notes);stage.show_legal_targets([])
	if not bamboo_trial_session.is_empty() and sim.local_boss_armor_pct>0 and snap.result=="":
		hud.summary.text="木甲 −%d%%直伤 · 击退酋长解除（单机）"%sim.local_boss_armor_pct if sim.wood_guard_active() else "单机木甲已解除 · 集火树妖"
		hud.summary.tooltip_text="本机编排的首领机制；只降低即时直接伤害，不减独立流血。非官网技能。"
	stage.update_state(snap)
	if not sim.field_obstacle.is_empty():
		var b=hud.ftr.get_node_or_null("StrikeFieldObstacle")
		if b==null:
			b=Button.new();b.name="StrikeFieldObstacle";hud.ftr.add_child(b)
			b.pressed.connect(func():_strike_field_obstacle(b))
		b.text="击破%s %d/%d" % [sim.field_obstacle.name,sim.field_obstacle.hp,sim.field_obstacle.max_hp]
		b.tooltip_text="已知近战者前有障碍时可攻击本格，使用一次行动；障碍不给奖励。"
		b.set_meta("offer",sim.Obst.token(sim));b.disabled=automated or sim.actor.begins_with("enemy") or not sim.Obst.can_strike(sim)
	if sparring_backup.has("disaster_plan"):_refresh_disaster_practice(hud)
	if sparring_backup.has("advanced_immortal"):_refresh_advanced_immortal_battle(hud)
	if sparring_backup.has("rebirth_plan"):_refresh_rebirth_battle(hud)
	hud.clear_list_details();action_list.clear();target_list.clear()
	if str(snap.result)!="":
		automated=false;auto_t.stop();var result_text="战斗结束："+str(snap.result)
		if field_previous.has("school_park"):_finish_school_park_battle("win" if snap.result=="win" else "loss");return
		if not local_boss_session.is_empty():_finish_local_world_boss();return
		if not bamboo_trial_session.is_empty():_finish_bamboo_trial();return
		if not hunt_session.is_empty():_finish_hunt();return
		if not sparring_backup.is_empty():
			if sparring_backup.has("rebirth_plan"):
				tell("独立兵解战：%s；%s，无普通奖励。"%[str(sim.result),"独立经验已真实保存" if sparring_backup.rebirth_plan.settled else "胜利后保存独立经验" if sim.result=="win" else "失败可重试"]);return
			if sparring_backup.has("advanced_immortal"):
				tell("本机独立晋升战："+str(sim.result)+"；无普通奖励。"+("真实胜利已保存。" if sparring_backup.advanced_immortal.settled else "胜利后请保存本机战绩。"));return
			if sparring_backup.has("disaster_plan"):
				var dp=sparring_backup.disaster_plan
				if sparring_backup.get("heaven_formal",false):
					tell("独立本机%s完成%d/9；%s，无普通奖。"%["金仙" if sparring_backup.get("golden_formal",false) else "天仙",dp.completed,"真实待飞升已保存" if dp.settled else "按当前九场提示操作"]);return
				if sparring_backup.get("formal_ascension",false):
					tell("本机晋升：完成%d/9战；%s。无普通奖励。"%[dp.completed,"已保存" if dp.settled else "请按本机晋升提示操作"]);return
				tell("九战预演：完成%d/9战；%s。未发奖励、未写正式档。"%[dp.completed,"确认下一战" if dp.state=="await_next" else "本次结束"]);return
			tell("自选演武结束："+str(snap.result)+"；未发奖励，未改变存档或任务。");return
		if snap.result=="win":
			if training:
				var reward=growth.claim_reward(profile,snap);tell(result_text+"　"+str(reward.get("message",""))+"（仅练习，不写真实档）")
			else:_save_ordinary_win(snap,hud)
			return
		if not training:
			if gather_session.get("battle_id")==snap.get("battle_id"):gather_session={}
			var cargo_note=_save_cargo_death(snap,hud)
			if cargo_note!="":result_text+=" · "+cargo_note
			journey.on_battle_result(battle_map_id,snap)
		tell(result_text);return
	for a in opts:
		var i=action_list.item_count;action_list.add_item("%s   ·   %s MP%s"%[a.name,a.cost,(" / %d GP"%int(a.gp_cost)) if int(a.get("gp_cost",0))>0 else ""]);action_list.set_item_metadata(i,str(a.id));action_list.set_item_disabled(i,not a.enabled);hud.bind_list_skill(i,a)
	update_targets()
	if expired_auto:tell("自定义自动指令达到本机回合上限，已恢复手动。")
	_schedule_battle_auto()
func _save_cargo_death(snap:Dictionary,hud:Control)->String:
	if training or screen!="battle" or field_previous.is_empty() or field_previous.get("custom",false) or field_previous.get("drill",false) or field_previous.has("herb_plan") or journey.summary().battle_bound:return ""
	var entry=field_previous.get("cargo_death_entry",{})
	var api=preload("res://game/cargo_loss.gd")
	if entry.is_empty() or not api.actual_death(profile,snap,int(entry.get("max_rounds",0))):return ""
	var retry=hud.ftr.get_node_or_null("RetryCargoDeath")
	var verdict=api.stage(profile,snap,entry,source,supplement,world_record) if _wild_slot_current() else {"ok":false,"message":"真实档位或存档锁已变，原货保留。"}
	if verdict.ok and verdict.get("changed",false):
		var saved=_commit_mode_candidate(verdict.profile,"battle",source)
		if saved.ok:
			profile.clear();profile.merge(verdict.profile,true)
		else:verdict={"ok":false,"message":"落货写入失败；原车载仍完整，可重试。"}
	if not verdict.ok:
		if retry==null:
			retry=btn("重试登记落货",func():refresh_battle());retry.name="RetryCargoDeath";hud.ftr.add_child(retry)
		retry.show()
	else:
		if retry!=null:retry.hide()
	return str(verdict.get("message",""))
func _save_ordinary_win(snap:Dictionary,hud:Control)->void:
	if training or screen!="battle" or not bamboo_trial_session.is_empty() or not hunt_session.is_empty() or not sparring_backup.is_empty():return
	if snap.get("result")!="win" or str(snap.get("battle_id","")).is_empty():return
	var retry=hud.ftr.get_node_or_null("RetryOrdinaryReward")
	if field_previous.has("herb_plan"):
		_finish_herb_win(snap,hud);return
	if snap.battle_id in profile.claimed:
		GatherInterruption.won(gather_session,profile,snap,field_previous)
		if retry!=null:retry.hide()
		tell("本场胜利已结算，不会重复发放。");return
	# Verified local-map drill uses ordinary settlement, unlike freely authored encounters.
	var ordinary_field=not field_previous.is_empty() and (not field_previous.get("custom",false) or field_previous.get("drill",false)) and not journey.summary().battle_bound
	if ordinary_field and not field_previous.has("rest_finished_at"):field_previous.rest_finished_at=preload("res://game/local_rest.gd").now()
	var candidate=profile.duplicate(true);var loot=growth.claim_reward(candidate,snap,ordinary_field,int(field_previous.get("rest_finished_at",-1)))
	if not loot.get("ok",false):
		if ordinary_field and (preload("res://game/breeder_policy.gd").active(profile) or preload("res://game/pet_master.gd").active(profile)):
			if retry==null:retry=btn("重试保存战利品",func():refresh_battle());retry.name="RetryOrdinaryReward";hud.ftr.add_child(retry)
			retry.show();hud.leave_btn.text="放弃本次未保存奖励"
		tell(str(loot.get("message","奖励资料无效；没有写档。")));return
	# Real ordinary/native drill win only; part of the same reward write, no extra items or XP.
	preload("res://game/disaster_readiness.gd").stage_win(profile,candidate,snap,ordinary_field,int(book.values.reward_xp))
	var quest_won=false if field_previous.get("custom",false) else journey.stage_bound_win(candidate,battle_map_id,snap)
	if journey.summary().battle_bound and not quest_won:
		if retry==null:
			retry=btn("重试保存战利品",func():refresh_battle());retry.name="RetryOrdinaryReward";hud.ftr.add_child(retry)
		retry.show();hud.leave_btn.text="放弃本次未保存奖励"
		tell("绑定的四境战票未能与当前任务核对；普通战利品和任务进度都未写入。");return
	preload("res://quests/fieldlog/route.gd").bind_win(profile,candidate,battle_map_id,snap,not field_previous.is_empty() and not field_previous.get("custom",false) and not journey.summary().battle_bound)
	var boss_offer=preload("res://game/local_world_boss.gd").offer(profile,candidate,snap,source,battle_map_id,ordinary_field and not field_previous.get("custom",false) and not field_previous.get("drill",false),field_catalog)
	var spirit_award=preload("res://game/local_spirit_shop.gd").stage_win(profile,candidate,snap,source,ordinary_field and not field_previous.get("custom",false) and not field_previous.get("drill",false),int(field_previous.get("rest_finished_at",-1)))
	var crystal_award=preload("res://game/immortal_vessel.gd").stage_win(profile,candidate,snap,source,ordinary_field and not field_previous.get("custom",false) and not field_previous.get("drill",false),preload("res://game/local_rest.gd").now())
	var gp_award=preload("res://game/god_power.gd").stage(profile,candidate,snap,source,ordinary_field)
	if not gp_award.ok:
		if retry==null:
			retry=btn("重试保存战利品",func():refresh_battle());retry.name="RetryOrdinaryReward";hud.ftr.add_child(retry)
		retry.show();hud.leave_btn.text="放弃本次未保存奖励";tell(gp_award.message);return
	preload("res://game/pet_hygiene.gd").stage(profile,candidate,snap,source,growth.initials,ordinary_field and not field_previous.get("custom",false) and not field_previous.get("drill",false))
	var saved=_commit_mode_candidate(candidate,"battle",source)
	if not saved.get("ok",false):
		if retry==null:
			retry=btn("重试保存战利品",func():refresh_battle());retry.name="RetryOrdinaryReward";hud.ftr.add_child(retry)
		retry.show();hud.leave_btn.text="放弃本次未保存奖励"
		tell("战斗已赢，但战利品还没存下；没有扣发或登记获胜。"+str(saved.get("message",""))+" 修好后可在本页重试。");return
	profile.clear();profile.merge(candidate,true)
	GatherInterruption.won(gather_session,profile,snap,field_previous)
	if quest_won:journey.abandon_battle()
	if retry!=null:retry.hide()
	hud.leave_btn.text="返回地图"
	if int(loot.get("breeder_xp",0))>0 and hud.ftr.get_node_or_null("BreederReward")==null:
		var mark=HBoxContainer.new();mark.name="BreederReward";hud.ftr.add_child(mark)
		var tex=preload("res://app/breeder_art.gd").frame(source,"BattleBalance_BimaWenIco",2,"data/interface/battlebalance/nurserygovernessico.dds")
		if tex!=null:
			var pic=TextureRect.new();pic.texture=tex;pic.custom_minimum_size=Vector2(24,24);pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.mouse_filter=Control.MOUSE_FILTER_IGNORE;mark.add_child(pic)
		mark.add_child(label("保育员 +%d"%int(loot.breeder_xp),13,GOLD))
	tell("战斗胜利，已保存："+str(loot.get("message",""))+(" · "+str(gp_award.message) if gp_award.get("changed",false) else "")+(" · 出现本机原Boss挑战机会，回地图可选择。" if boss_offer else "")+(" · 本机灵石 +%d"%spirit_award if spirit_award>0 else "")+(" · 炼妖瓶妖晶 +%d"%crystal_award if crystal_award>0 else ""))
func _finish_herb_win(snap:Dictionary,hud:Control)->void:
	var plan=field_previous.herb_plan
	if plan.settled:tell("本场采药已保存，不重复领取。");return
	var r=plan.stage_harvest(profile,snap)
	var retry=hud.ftr.get_node_or_null("RetryHerbReward")
	if not r.ok:tell(str(r.message));return
	var saved=_commit_mode_candidate(r.profile,"battle",source)
	if not saved.ok:
		if retry==null:
			retry=btn("重试保存药材",func():refresh_battle());retry.name="RetryHerbReward";hud.ftr.add_child(retry)
		retry.show();tell("药材尚未存盘，银、物、次数不变，可重试。"+str(saved.get("message","")));return
	profile.clear();profile.merge(r.profile,true);plan.settled=true
	if retry!=null:retry.hide()
	tell(str(r.message))
func update_targets()->void:
	target_list.clear()
	if action_list.selected<0:return
	var id=str(action_list.get_item_metadata(action_list.selected));var snap=sim.snapshot()
	for t in sim.targets(id):
		var name=str(t)
		if name.begins_with("cell:"):
			var tile=preload("res://game/trap_grid.gd").coords(name);name="空地格 %d,%d"%[tile.x,tile.y]
		for u in snap.units:
			if u.id==t:name=u.name;break
		target_list.add_item(name);target_list.set_item_metadata(target_list.item_count-1,str(t))
	aim_target(target_list.selected)
func aim_target(i:int)->void:
	if is_instance_valid(stage) and stage.has_method("highlight_target"):
		stage.highlight_target(str(target_list.get_item_metadata(i)) if i>=0 and i<target_list.item_count else "")
func on_arena_target(id:String)->void:
	if screen!="battle" or not is_instance_valid(stage) or battle_presentation_blocked():return
	var hud=stage.get_node("BattleHUD")
	if is_instance_valid(hud.wild_capture) and hud.wild_capture.aim(id):return
	if hud.cast_lock or automated or str(sim.snapshot().result)!="" or str(sim.snapshot().actor).begins_with("enemy"):return
	for i in target_list.item_count:
		if str(target_list.get_item_metadata(i))==id:
			target_list.select(i);aim_target(i)
			if hud.modes=="aim" and hud.chosen==str(action_list.get_item_metadata(action_list.selected)):take_turn()
			return
	# Invalid target leaves the command armed; highlighting never makes it legal.
	aim_target(target_list.selected)
func take_turn()->void:
	if screen!="battle" or not is_instance_valid(stage) or battle_presentation_blocked() or automated or str(sim.snapshot().result)!="" or str(sim.snapshot().actor).begins_with("enemy"):return
	if action_list.selected<0 or target_list.selected<0:return
	var cmd=str(action_list.get_item_metadata(action_list.selected));var dest=str(target_list.get_item_metadata(target_list.selected))
	var memory=stage.get_node("BattleHUD").spell_history;var record=memory.candidate(sim,cmd,dest)
	var resolution=sim.act(cmd,dest);memory.remember(record,resolution);handle_turn(resolution)
func _open_auto_orders()->void:
	if sparring_backup.has("rebirth_plan"):tell("临时兵解体只使用独立基本动作，不读取前世自定义指令。");return
	if screen!="battle" or sim==null or sim.result!="" or training or not AutoOrders.rules().get("enabled",false):return
	if not is_instance_valid(stage) or battle_presentation_blocked() or stage.get_node("BattleHUD").cast_lock:return
	automated=false;auto_t.stop();auto_round_ceiling=0
	var current_sim=sim
	var dialog=preload("res://app/auto_orders_page.gd").new()
	stage.add_child(dialog);var bridge=stage.get_node("BattleHUD").wild_capture
	var catalog=bridge.auto_catalog() if is_instance_valid(bridge) else {}
	var map_key=str(bridge.sys.map_id) if not catalog.is_empty() else ""
	dialog.setup(source,sim,local_auto_orders,catalog,local_auto_capture.get(map_key,[]))
	dialog.capture_applied.connect(func(proposed:Array):
		if screen=="battle" and sim==current_sim and not map_key.is_empty() and is_instance_valid(bridge):
			local_auto_capture[map_key]=preload("res://game/auto_capture_policy.gd").allowed(bridge.sys,proposed)
	)
	dialog.applied.connect(func(proposed:Dictionary):
		if screen=="battle" and sim==current_sim:
			for u in sim.units.values():local_auto_orders.erase(AutoOrders.actor_key(u))
			local_auto_orders.merge(AutoOrders.clean(sim,proposed),true)
			sim.auto_orders=local_auto_orders.duplicate(true)
	)
	dialog.confirmed.connect(func():
		dialog.queue_free()
		if screen=="battle" and sim==current_sim:refresh_battle()
	)
	dialog.canceled.connect(func():
		dialog.queue_free()
		if screen=="battle" and sim==current_sim:refresh_battle()
	)
	dialog.popup_centered(Vector2i(500,480))
func toggle_auto()->void:
	if screen!="battle" or sim.result!="" or _player_settings_modal():return
	automated=not automated;auto_round_ceiling=0
	var capture_selected=false
	var bridge=stage.get_node("BattleHUD").wild_capture
	if is_instance_valid(bridge):capture_selected=not preload("res://game/auto_capture_policy.gd").allowed(bridge.sys,local_auto_capture.get(bridge.sys.map_id,[])).is_empty()
	if automated and (not AutoOrders.clean(sim,sim.auto_orders).is_empty() or capture_selected):
		auto_round_ceiling=sim.round_no+int(AutoOrders.rules().get("round_limit",25))
	tell("自动战斗" if automated else "手动战斗")
	stage.show_legal_targets([]);stage.get_node("BattleHUD").sync(sim.snapshot(),sim.actions(),automated)
	_schedule_battle_auto()
func advance_auto()->void:
	auto_t.stop()
	if screen!="battle" or sim==null or not is_instance_valid(stage) or str(sim.snapshot().result)!="":return
	if not automated and not str(sim.snapshot().actor).begins_with("enemy"):return
	if battle_presentation_blocked():_schedule_battle_auto();return
	if automated:
		var bridge=stage.get_node("BattleHUD").wild_capture
		if is_instance_valid(bridge):
			var cap=bridge.auto_capture(local_auto_capture.get(bridge.sys.map_id,[]))
			if not cap.is_empty():
				if cap.get("ok",false):handle_turn(cap)
				else:
					automated=false;auto_round_ceiling=0;tell(str(cap.get("message","自动捕捉未完成，已暂停。")));refresh_battle()
				return
	handle_turn(sim.auto_step())
func handle_turn(res:Dictionary)->void:
	if not res.get("ok",false):tell(str(res.get("message","行动无效")));return
	if screen!="battle" or not is_instance_valid(stage):return
	stage.get_node("BattleHUD").spell_history.observe(sim,res.get("events",[]))
	# This receives an ALREADY committed result. All user-facing command
	# paths guard before calling the simulator. A direct external test of
	# the pure simulator may still deliver a precommitted result: retire
	# stale visual callbacks and show its actual state, never roll back HP.
	if stage.presentation_blocked():
		push_warning("Precommitted simulator result supplied while visual gate active; retiring prior presentation.")
		stage.invalidate_presentation()
	auto_t.stop()
	var r=stage.present_turn(res.get("events",[]))
	if r.get("ok",false):stage.get_node("BattleHUD").performing(float(r.hold))
	var note=str(r.get("config_note",""))
	tell(str(res.get("message","行动已结算"))+(" · "+note if not note.is_empty() else ""));refresh_battle()
func exit_battle()->void:
	if screen!="battle":return
	if field_previous.has("school_park"):
		var status="left" if sim.result=="" else ("win" if sim.result=="win" else "loss")
		if not _finish_school_park_battle(status):return
		auto_t.stop();automated=false;sim.setup(field_previous.book);avatar_ids=field_previous.avatars;field_previous={};field_label="";enter_world(true);return
	if gather_session.get("state")!="ready":gather_session={}
	if not local_boss_session.is_empty():
		if not local_boss_session.settled:
			var q=preload("res://game/local_world_boss.gd").abandon(profile,local_boss_session.id)
			if not q.ok:tell(q.message);return
			var saved=_commit_mode_candidate(q.profile,"battle",source)
			if not saved.ok:tell("放弃尚未保存，可重试。");return
			profile.clear();profile.merge(q.profile,true)
		auto_t.stop();automated=false;sim=local_boss_session.previous;avatar_ids=local_boss_session.avatars;local_boss_session={};enter_world();return
	if not bamboo_trial_session.is_empty():
		auto_t.stop();automated=false;bamboo_trial_session.plan.cancel();sim=bamboo_trial_session.previous;avatar_ids=bamboo_trial_session.avatars;bamboo_trial_session={};enter_world();return
	if not hunt_session.is_empty():
		auto_t.stop();automated=false;hunt_session.quest.cancel();sim=hunt_session.previous;avatar_ids=hunt_session.avatars;hunt_session={};enter_world();return
	if not sparring_backup.is_empty():
		if sparring_backup.has("rebirth_plan"):
			auto_t.stop();automated=false;sim=sparring_backup.sim;avatar_ids=sparring_backup.avatars;sparring_backup={};rebirth_page();return
		if sparring_backup.has("advanced_immortal"):
			sparring_backup.advanced_immortal.cancel();auto_t.stop();automated=false;sim=sparring_backup.sim;avatar_ids=sparring_backup.avatars;sparring_backup={};advanced_immortal_page();return
		if sparring_backup.has("disaster_plan"):
			var dp=sparring_backup.disaster_plan
			if sparring_backup.get("heaven_formal",false):
				if dp.state=="failed" and not dp.cfg.retry_on_defeat and not dp.settled and not _settle_heaven_ascension():return
				var later=sparring_backup.get("heaven_later",false);var golden=sparring_backup.get("golden_formal",false)
				dp.cancel();auto_t.stop();automated=false;sim=sparring_backup.sim;avatar_ids=sparring_backup.avatars;sparring_backup={}
				if golden:golden_ascension_page()
				elif later:heaven_later_page()
				else:heaven_ascension_page()
				return
			if sparring_backup.get("formal_ascension",false) and dp.state=="failed" and not dp.asc_cfg.retry_on_defeat and not dp.settled and not _settle_formal_ascension():return
			dp.cancel()
		auto_t.stop();automated=false;sim=sparring_backup.sim;avatar_ids=sparring_backup.avatars;sparring_backup={};home();return
	if not training:journey.abandon_battle()
	if not field_previous.is_empty():sim.setup(field_previous.book);avatar_ids=field_previous.avatars;field_previous={};field_label=""
	enter_world()
func save()->void:
	if not training and preload("res://game/local_rebirth.gd").locked(profile):tell("兵解前世封存，仅独立真胜及回复事务保存。");return
	if xp_source_mismatch and not training:tell("原经验表与此档不符，未保存。");return
	if screen=="world" and is_instance_valid(world_view) and world_view.is_jumping():tell("跳跃中，请落地后保存进度。");return
	if not local_boss_session.is_empty():tell("独立Boss仅保存机会/真实胜利票据，不保存中途战斗。");return
	if not bamboo_trial_session.is_empty():tell("竹境试炼只写已核实阶段，不写普通奖励。");return
	if not hunt_session.is_empty():tell("猎场只写已核实的委托进度，不写普通奖励。");return
	if not sparring_backup.is_empty():tell("自选演武进度不会写入真实存档。");return
	capture_world()
	if training:tell("原创练习场不写真实进度。");return
	if block_save or profile.is_empty():tell("存档锁定，先处理版本或错误。");return
	var r=_store_slot(profile,world_record);tell("已保存本机进度" if r.ok else str(r.message))
func equipment_page(purchased_id:String="")->void:
	shell("equipment")
	if not training and not block_save and sparring_backup.is_empty() and hunt_session.is_empty() and scan_result.get("ok",false):
		var matured=preload("res://game/equipment_binding_smith.gd").settle_due(profile,source,book,_commit_mode_candidate.bind("equipment",source))
		if matured.get("changed",false) or not matured.get("ok",true):tell(str(matured.get("message","")))
	var container=vbox(margin(panel(body),3),3)
	var page=preload("res://app/equipment_page.gd").new();container.add_child(page);page.training_preview=training
	page.size_flags_vertical=Control.SIZE_EXPAND_FILL;page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if not training and not block_save and sparring_backup.is_empty() and hunt_session.is_empty() and scan_result.get("ok",false):page.iron_save=_commit_mode_candidate.bind("equipment",source);page.material_open=_equipment_material_shortcut;page.return_scroll_open=_return_scroll;page.incense_open=_use_incense;page.potion_open=_use_double_potion;page.bless_open=_use_practice_bless;page.vessel_open=_use_immortal_vessel;page.cook_bun_open=_cook_xp_dialog
	page.breeder_allowed=not training and not block_save and scan_result.get("ok",false) and sparring_backup.is_empty() and hunt_session.is_empty() and preload("res://game/breeder_policy.gd").eligible(profile)
	page.breeder_requested.connect(breeder_page)
	page.profile_changed.connect(save);page.back_requested.connect(pet_page);page.binding_requested.connect(binding_page);page.setup(profile,growth,source,int(world_record.get("leader",0)))
	if not training and not block_save and scan_result.get("ok",false):
		page.yuan_open=yuanying_page
		page.attach_yuanying_tab()
		page.profession_open=profession_page;page.attach_profession_tab()
		if page.iron_save.is_valid() and not preload("res://game/role_creation.gd").get_role(profile).is_empty():page.attach_appearance_tab(appearance_page)

	if purchased_id!="":page.show_purchase(purchased_id)
	# The shortcut section has a real clipped viewport and an explicit height;
	# wrapped rows may never draw over the original equipment scroll area.
	var action_view=ScrollContainer.new();action_view.name="EquipmentActionsViewport";action_view.custom_minimum_size.y=140
	action_view.size_flags_horizontal=Control.SIZE_EXPAND_FILL;action_view.clip_contents=true;container.add_child(action_view)
	var actions=preload("res://app/equipment_action_grid.gd").new();action_view.add_child(actions);actions.add_child(btn("返回幻化炉",pet_page));actions.add_child(btn("返回探索",enter_world))
	if not training and not block_save and scan_result.get("ok",false) and not preload("res://game/role_creation.gd").get_role(profile).is_empty():actions.add_child(btn("副职业 · 烹饪",profession_page))
	if not training and scan_result.get("ok",false) and ResourceLoader.exists("res://app/jewelry_shop_page.gd"):
		actions.add_child(btn("饰品铺 · 单机试营业",jewelry_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("杂货商 · 战斗补给",grocery_page))
	if not training and not block_save and scan_result.get("ok",false) and not preload("res://game/role_creation.gd").get_role(profile).is_empty():actions.add_child(btn("灵石商店",spirit_page))
	if page.iron_save.is_valid() and not preload("res://game/role_creation.gd").get_role(profile).is_empty():actions.add_child(btn("经验值球 · 本机补给",page.open_body_expball))
	if page.iron_save.is_valid() and not preload("res://game/role_creation.gd").get_role(profile).is_empty():
		var temporary=btn("临时上限丹",page.open_vital_draughts);temporary.tooltip_text="人物／元婴／本人幻兽的生命、法力上限、敏捷及直接攻防丹（临时）";actions.add_child(temporary)
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("防具商 · 鞋与腰带",armor_page))
	if not training and not block_save and scan_result.get("ok",false) and ResourceLoader.exists("res://app/equipment_forge_page.gd"):actions.add_child(btn("等级锻造 · 装备升阶",equipment_forge_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("品质改良 · 装备",quality_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("圣兽魔晶 · 提炼装备",crystal_refinery_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备追加 · 补天石",addition_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备封印 · 幻兽",seal_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备灵气 · 融合",nimbus_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备绑定 · 原符",binding_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("千锤百炼 · 精炼",refine_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("千锤百炼 · 传承",inherit_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("千锤百炼 · 附灵",attach_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("高级追加 · 灰熊神工",high_add_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备兑换 · 鲁小班",convert_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备降级 · 童小灵",downgrade_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备龙魂 · 镶嵌融合",dragon_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("宝石镶嵌 · 首孔",socket_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("宝石工匠 · 融合",gem_fusion_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("装备修理 · 耐久",repair_page))
	if not training and not block_save and scan_result.get("ok",false):actions.add_child(btn("服装商 · 门派衣服",robe_page))

	if not training and not block_save and ResourceLoader.exists("res://app/hero_points_page.gd"):
		actions.add_child(btn("人物配点",hero_points_page))
	if not training and not block_save and scan_result.get("ok",false) and ResourceLoader.exists("res://app/alchemy_page.gd"):
		actions.add_child(btn("药鼎 · 炼丹",alchemy_page))

	if not training and not block_save and scan_result.get("ok",false):
		var deck:Dictionary=ReturnBrief.school(profile)
		if deck.path!="" and ResourceLoader.exists(deck.path):actions.add_child(btn(deck.label,school_page))
		elif deck.id>0:actions.add_child(label(str(deck.kind)+"本门法术尚未接入；不授予别派法术。",14))
	actions.request_fit()
func _cook_xp_dialog(mode:String,cuisine:int=2)->void:
	if mode not in ["bun","legacy"] or screen not in ["equipment","profession"] or training or block_save or not scan_result.get("ok",false) or not _wild_slot_current() or get_node_or_null("CuisineXpDialog")!=null:return
	var d=preload("res://app/cuisine_xp_dialog.gd").new();add_child(d);d.setup(self,mode,cuisine)
func _use_immortal_vessel()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	enter_world(true)
	if screen!="world" or not is_instance_valid(world_view):return
	var h=world_view.find_child("ImmortalVesselHost",true,false)
	if h!=null:h.open(true)
func _open_practice()->void:
	if screen!="world" or not is_instance_valid(world_view):return
	var h=world_view.find_child("OnlinePracticeHost",true,false)
	if h!=null:h.open()
func _use_practice_bless(id:String)->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	enter_world(true)
	if screen!="world" or not is_instance_valid(world_view):return
	var h=world_view.find_child("OnlinePracticeHost",true,false)
	if h!=null:h.open(id)
func _use_double_potion(id:String=preload("res://game/double_experience_potion.gd").ID)->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	enter_world(true)
	if screen!="world" or not is_instance_valid(world_view):return
	var pg=world_view.find_child("DoubleExperienceHost",true,false)
	if pg!=null:pg.dialog(id)
func _use_incense()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	enter_world(true)
	if screen!="world" or not is_instance_valid(world_view):return
	var h=world_view.find_child("AvoidIncenseHost",true,false)
	if h!=null:h.dialog("use")
func _return_scroll(id:String)->void:
	if preload("res://game/school_park_state.gd").active(profile):tell("后山日票尚有效，请实际向护宠师返校，不使用回城卷。");return
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	var cargo_block=preload("res://game/cargo_movement.gd").reason(profile)
	if cargo_block!="":tell(cargo_block);return
	# Enter the actual saved exploration without substituting an invalid origin. All use happens there.
	enter_world(true)
	if screen!="world" or not is_instance_valid(world_view):return
	var h=world_view.get_node_or_null("ExplorationHUD")
	if h==null:return
	var k=preload("res://world/return_scroll_host.gd").new();h.add_child(k);k.setup(h,world_view,self,id)
func profession_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	shell("profession");header_tag.text="OFFLINE  /  副职业"
	var pg=preload("res://app/profession_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(equipment_page);pg.cook_requested.connect(_profession_cook);pg.hall_requested.connect(_profession_hall);pg.xp_requested.connect(_cook_xp_dialog);pg.setup(profile,source,supplement,str(world_record.get("map","")))
func _profession_cook(id:String)->void:
	if screen!="profession" or training or block_save:return
	enter_world(true)
	if screen!="world" or not is_instance_valid(world_view):return
	var k=world_view.get_node_or_null("ExplorationHUD/CookingHost")
	if k!=null:k.open_recipe(id)
func _profession_hall()->void:
	if screen!="profession" or training or block_save:return
	enter_world(true)
	if screen!="world" or not is_instance_valid(world_view):return
	var k=world_view.get_node_or_null("ExplorationHUD/CookingHallHost")
	if k!=null:k.show_hall()
func breeder_page()->void:
	if screen not in ["equipment","pet_master"] or training or block_save or book==null or not scan_result.get("ok",false) or not preload("res://game/breeder_policy.gd").eligible(profile):return
	shell("breeder");header_tag.text="OFFLINE  /  修行·保育员"
	var wrap=vbox(margin(panel(body),4),4);var page=preload("res://app/breeder_page.gd").new();page.name="BreederPage";wrap.add_child(page)
	page.back_requested.connect(equipment_page);page.master_requested.connect(pet_master_page);page.changed.connect(func():tell("保育员状态已保存于本机。"))
	page.setup(profile,source,int(book.values.level_xp),_commit_mode_candidate.bind("breeder",source))
func pet_master_page()->void:
	if screen!="breeder" or training or block_save or book==null or not scan_result.get("ok",false):return
	shell("pet_master");header_tag.text="修行  /  养宠大师"
	var pg=preload("res://app/pet_master_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(breeder_page);pg.setup(profile,source,int(book.values.level_xp),_commit_mode_candidate.bind("pet_master",source))
func request_pet_master_exit()->void:
	var B=preload("res://game/pet_master.gd")
	if screen!="world" or training or block_save or not scan_result.get("ok",false) or not is_instance_valid(world_view) or world_view.state().get("engaged",false) or not B.active(profile):return
	if world_view.get_node_or_null("PetMasterExitConfirm")!=null:return
	var w=world_view;var root=source;var saved_slot=SLOT;var p=profile
	var d=ConfirmationDialog.new();d.name="PetMasterExitConfirm";d.title="退出养宠大师"
	d.dialog_text="退出后普通斗法恢复人物经验；已取得大师等级和经验保留。"
	d.ok_button_text="确认退出";d.cancel_button_text="取消";w.add_child(d)
	d.confirmed.connect(func():
		if screen=="world" and world_view==w and source==root and SLOT==saved_slot and is_same(p,profile) and not training and not block_save:
			capture_world();var r=B.change(profile,source,"exit",_commit_mode_candidate.bind("world",root));tell(str(r.message))
		d.queue_free()
	)
	d.canceled.connect(d.queue_free);d.close_requested.connect(d.queue_free)
	d.popup_centered(Vector2i(410,170))
func request_breeder_exit()->void:
	var B=preload("res://game/breeder_policy.gd")
	if screen!="world" or training or block_save or not scan_result.get("ok",false) or not is_instance_valid(world_view) or world_view.state().get("engaged",false) or not B.active(profile):return
	if world_view.get_node_or_null("BreederExitConfirm")!=null:return
	var w=world_view;var root=source;var saved_slot=SLOT;var p=profile
	var d=ConfirmationDialog.new();d.name="BreederExitConfirm";d.title="退出保育员"
	d.dialog_text="退出后普通斗法恢复人物经验；已取得保育员等级与已购蛋均保留。"
	d.ok_button_text="确认退出";d.cancel_button_text="取消";w.add_child(d)
	d.confirmed.connect(func():
		if screen=="world" and world_view==w and source==root and SLOT==saved_slot and is_same(p,profile) and not training and not block_save:
			capture_world();var r=B.change(profile,false,_commit_mode_candidate.bind("world",root));tell(str(r.message))
		d.queue_free()
	)
	d.canceled.connect(d.queue_free);d.close_requested.connect(d.queue_free)
	d.popup_centered(Vector2i(410,170))
func yuanying_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("yuanying");header_tag.text="元婴 · 修真"
	var pg=preload("res://app/yuanying_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(equipment_page);pg.ascension_requested.connect(formal_ascension_page);pg.setup(profile,source,_commit_mode_candidate.bind("yuanying",source))
func school_page()->void:
	if screen not in ["equipment","world"] or training or block_save or book==null or not scan_result.get("ok",false):return
	var from_world=screen=="world"
	var deck:Dictionary=ReturnBrief.school(profile)
	if from_world and (not is_instance_valid(world_view) or deck.id<=0 or world_view.state().get("engaged",false)):return
	var path=str(deck.path)
	if path.is_empty() or not ResourceLoader.exists(path):return
	var view=load(path)
	if view==null or not view.can_instantiate():tell("不能载入本门学技面板。");return
	shell("school");header_tag.text="OFFLINE  /  "+str(deck.label);var wrap=vbox(margin(panel(body),4),4);var pg=view.new();wrap.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.return_caption="返回探索" if from_world else "返回背包";pg.persist_profile=_commit_mode_candidate.bind("school",source);pg.back_requested.connect(enter_world if from_world else equipment_page);pg.changed.connect(func():tell("本机学技记录已保存。"));pg.setup(profile,source)
func appearance_page()->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	shell("appearance");header_tag.text="形象设计"
	var pg=preload("res://app/appearance_design_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.persist_profile=_commit_mode_candidate.bind("appearance",source);pg.back_requested.connect(equipment_page)
	var role=preload("res://game/role_creation.gd").get_role(profile)
	pg.setup(profile,source,preload("res://game/iron_weapon.gd").actor_visual(profile,book.iron_weapon_facts,str(role.avatar)))
func hero_points_page()->void:
	if training or block_save or book==null or not scan_result.get("ok",false):return
	var view=load("res://app/hero_points_page.gd");if view==null or not view.can_instantiate():tell("人物配点界面尚不能载入。");return
	shell("hero_points");var wrap=vbox(margin(panel(body),4),4);var pg=view.new();wrap.add_child(pg)
	pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(equipment_page);pg.applied.connect(func():tell("第一主角配点已保存。"))
	pg.setup(book.hero_training,profile,func(candidate:Dictionary)->Dictionary:
		if training or block_save:return {"ok":false,"message":"当前模式不可写入。"}
		return _store_slot(candidate,world_record),source)
func repair_page()->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("repair");header_tag.text="装备修理"
	var pg=preload("res://app/repair_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("repair",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source)

func socket_page()->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("socket");header_tag.text="宝石开孔与镶嵌"
	var pg=preload("res://app/socket_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("socket",source);pg.back_requested.connect(equipment_page);pg.fusion_requested.connect(gem_fusion_page);pg.setup(profile,source)

func gem_fusion_page()->void:
	if screen not in ["equipment","socket"] or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("gem_fusion");header_tag.text="宝石工匠"
	var pg=preload("res://app/gem_fusion_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("gem_fusion",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book.socket_source)
func high_add_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("equipment_high_add");var pg=preload("res://app/equipment_high_add_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_high_add",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func attach_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("equipment_attach");var pg=preload("res://app/equipment_attach_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_attach",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func dragon_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("equipment_dragon");var pg=preload("res://app/equipment_dragon_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_dragon",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func inherit_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("equipment_inherit");var pg=preload("res://app/equipment_inherit_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_inherit",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func refine_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("equipment_refine");var pg=preload("res://app/equipment_refine_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_refine",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func binding_page(symbol_id:String="")->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	shell("equipment_binding");var pg=preload("res://app/equipment_binding_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_binding",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book,symbol_id)
func nimbus_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("equipment_nimbus");var pg=preload("res://app/equipment_nimbus_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_nimbus",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func seal_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false):return
	shell("equipment_seal");var pg=preload("res://app/equipment_seal_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_seal",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book,growth.initials)
func downgrade_page()->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("equipment_downgrade");var pg=preload("res://app/equipment_downgrade_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_downgrade",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func convert_page()->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("equipment_convert");var pg=preload("res://app/equipment_convert_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("equipment_convert",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func _equipment_material_shortcut(id:String)->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	var a=preload("res://game/addition_state.gd")
	if not a.number(profile.get("inventory",{}).get(id,0),1,999999):return
	if a.pack_rank(id)>0 or id==a.STONE:
		if not a.valid_material(profile,a.inspect(profile)):tell("原补天石分级凭据异常；未进入使用。");return
		if a.pack_rank(id)>0 and not book.addition_source.tier_current(a.pack_rank(id)):tell("该级原礼包资料未核；请保留实物。");return
		addition_page(id)
	elif id==a.REFINE_STONE:refine_page()
	elif id in [a.DRILL,a.DRILL2]:socket_page()
func addition_page(picked_material:String="")->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("addition");header_tag.text="装备追加"
	var pg=preload("res://app/addition_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("addition",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book.addition_source)
	if picked_material!="":
		var a=preload("res://game/addition_state.gd");var grade=int(a.pack_rank(picked_material))
		if picked_material==a.STONE:
			var owned_grades=[]
			for rank in range(1,12):
				if a.material_quantity(a.inspect(profile),"stones",rank)>0:owned_grades.append(rank)
			if owned_grades.size()==1:grade=owned_grades[0]
		if grade>0:
			for i in pg.material_picker.item_count:
				if int(pg.material_picker.get_item_metadata(i))==grade:pg.material_picker.select(i);pg.select_material(i);break


func crystal_refinery_page()->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("crystal_refinery");header_tag.text="圣兽魔晶提炼"
	var pg=preload("res://app/crystal_refinery_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("crystal_refinery",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func quality_page()->void:
	if screen!="equipment" or training or block_save or not sparring_backup.is_empty() or not hunt_session.is_empty() or not scan_result.get("ok",false):return
	shell("quality");header_tag.text="装备品质改良"
	var pg=preload("res://app/quality_page.gd").new();var box=vbox(margin(panel(body),5),4);box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("quality",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book.quality_source,book.socket_source,book)

func equipment_forge_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	shell("forge");header_tag.text="OFFLINE  /  等级锻造大师";var box=vbox(margin(panel(body),5),4);var pg=preload("res://app/equipment_forge_page.gd").new();box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("forge",source);pg.back_requested.connect(equipment_page);pg.setup(profile,source,book)
func armor_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	shell("armor");header_tag.text="OFFLINE  /  防具商";var box=vbox(margin(panel(body),5),4);var pg=preload("res://app/armor_shop_page.gd").new();pg.name="ArmorShop";box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("armor",source);pg.back_requested.connect(func():equipment_page(pg.last_bought));pg.setup(profile,source)
func robe_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	shell("robe");header_tag.text="OFFLINE  /  服装商";var box=vbox(margin(panel(body),5),4);var pg=preload("res://app/robe_shop_page.gd").new();pg.name="RobeShop";box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("robe",source);pg.back_requested.connect(func():equipment_page(pg.last_bought));pg.setup(profile,source)
func spirit_page()->void:
	if screen not in ["world","equipment"] or training or block_save or not scan_result.get("ok",false) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	var from_world=screen=="world"
	if from_world:
		if not _wild_slot_current() or not is_instance_valid(world_view) or world_view.state().engaged or world_view.state().steps_left>0 or world_view.is_jumping():return
		if is_instance_valid(local_auto_patrol) and local_auto_patrol.active:local_auto_patrol.stop("打开本机商城")
	shell("spirit");header_tag.text="OFFLINE  /  灵石商店"
	var pg=preload("res://app/spirit_shop_page.gd").new();body.add_child(pg)
	pg.back_requested.connect(enter_world if from_world else func():equipment_page(pg.last_bought))
	pg.setup(profile,source,book,_commit_mode_candidate.bind("spirit",source),growth.initials)
func grocery_page()->void:
	if screen!="equipment" or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	shell("grocery");header_tag.text="OFFLINE  /  杂货商";var box=vbox(margin(panel(body),5),4);var pg=preload("res://app/grocery_shop_page.gd").new();pg.name="GroceryShop";box.add_child(pg)
	pg.persist_profile=_commit_mode_candidate.bind("grocery",source);pg.back_requested.connect(func():equipment_page(pg.last_bought));pg.setup(profile,source)

func jewelry_page()->void:
	if training or block_save or not scan_result.get("ok",false):return
	var path="res://app/jewelry_shop_page.gd"
	if not ResourceLoader.exists(path):tell("本版本没有安装饰品铺。");return
	var mod=load(path)
	if mod==null or not mod.can_instantiate():tell("饰品铺未载入，不会扣除银两。");return
	shell("market");var box=vbox(margin(panel(body),5),4);var pg=mod.new();box.add_child(pg)
	pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.persist_profile=_commit_mode_candidate.bind("market",source)
	pg.changed.connect(func():tell("本机交易或穿戴已写入存档。"));pg.back_requested.connect(func():equipment_page(pg.last_bought));pg.setup(profile,source)

func pet_paradise_page()->void:
	if screen not in ["pets","pet_classroom","pet_barracks","pet_expedition","pet_forging","pet_stone"] or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	shell("pet_paradise");header_tag.text="OFFLINE  /  幻兽乐园"
	var pg=preload("res://app/pet_paradise_page.gd").new();body.add_child(pg)
	pg.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pg.persist_profile=_commit_mode_candidate.bind("pet_paradise",source)
	pg.back_requested.connect(pet_page);pg.fusion_requested.connect(pet_page);pg.classroom_requested.connect(pet_classroom_page.bind("remote"));pg.barracks_requested.connect(pet_barracks_page.bind("remote"));pg.expedition_requested.connect(pet_expedition_page.bind("remote"));pg.forging_requested.connect(pet_forging_page);pg.stone_requested.connect(pet_stone_page);pg.setup(profile,source)

func roster_bath_page(entry:String)->void:
	if training or block_save or not scan_result.get("ok",false) or not hunt_session.is_empty() or not sparring_backup.is_empty() or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	if body.get_node_or_null("RosterBathDialog")!=null:return
	var state={};var talk=false;var scene=screen;var root_path=source;var original=profile
	if entry=="npc" and screen=="world" and is_instance_valid(world_view):
		state=world_view.state();talk=world_view.can_talk_source_quest(false)
		if not preload("res://game/roster_bath.gd").at_npc(state,talk):return
	elif entry=="menu" and screen=="pets":entry="offsite"
	else:return
	var pg=preload("res://app/roster_bath_dialog.gd").new();body.add_child(pg)
	var pay=func(d):
		if not is_instance_valid(pg) or pg.is_queued_for_deletion() or not pg.visible or not is_same(profile,original):return {"ok":false}
		if entry=="npc" and (not is_instance_valid(world_view) or not preload("res://game/roster_bath.gd").at_npc(world_view.state(),world_view.can_talk_source_quest(false))):return {"ok":false}
		return _commit_mode_candidate(d,scene,root_path)
	pg.setup(profile,source,growth.initials,entry,state,talk,pay)

func city_pet_keeper_page(entry:String)->void:
	if training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty() or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	var state={};var talk=false;var back=Callable(self,"pet_page")
	if entry=="npc" and screen=="world" and is_instance_valid(world_view):
		state=world_view.state();talk=world_view.can_talk_source_quest(false)
		if not preload("res://game/city_pet_keeper.gd").at_npc(state,talk) or not preload("res://game/city_pet_keeper.gd").npc_identity(source):return
		back=Callable(self,"enter_world")
	elif entry=="menu" and screen=="pets":entry="offsite"
	else:return
	shell("city_pet_keeper");header_tag.text="仙隐城  /  幻兽仓库"
	var pg=preload("res://app/city_pet_keeper_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(back);pg.setup(profile,source,growth.initials,entry,state,talk,_commit_mode_candidate.bind("city_pet_keeper",source))

func pet_classroom_page(entry:String)->void:
	if training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	var allow=false
	var back=Callable(self,"pet_page")
	if entry=="remote" and screen=="pet_paradise":
		var hub=preload("res://game/pet_paradise.gd").shared(source)
		if not hub.can_open(profile,"2").ok:return
		allow=true;back=Callable(self,"pet_paradise_page")
	elif entry=="npc" and screen=="world":
		var state=world_view.state() if is_instance_valid(world_view) else {}
		if state.get("map")!="centercity03" or state.get("poi_domain")!="1000" or state.get("poi_npc_id")!="4882" or state.get("poi_cell")!=[266,232] or not world_view.can_talk_source_quest(false) or not preload("res://game/pet_classroom.gd").npc_identity(source):return
		allow=true;back=Callable(self,"enter_world")
	elif entry=="manage" and screen=="pets" and profile.has("local_pet_classroom_v1"):pass
	else:return
	shell("pet_classroom");header_tag.text="OFFLINE  /  幻兽学堂"
	var pg=preload("res://app/pet_classroom_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.persist_profile=_commit_mode_candidate.bind("pet_classroom",source);pg.back_requested.connect(back);pg.setup(profile,source,growth.initials,allow)

func pet_barracks_page(entry:String)->void:
	if training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	var allowed=false;var back=Callable(self,"pet_page")
	if screen=="pet_paradise" and entry=="remote":
		var hub=preload("res://game/pet_paradise.gd").shared(source)
		if not hub.can_open(profile,"6").ok:return
		allowed=true;back=Callable(self,"pet_paradise_page")
	elif screen=="pets" and entry=="manage" and profile.has("local_pet_barracks_v1"):pass
	else:return
	shell("pet_barracks");header_tag.text="OFFLINE  /  幻兽兵营"
	var pg=preload("res://app/pet_barracks_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.persist_profile=_commit_mode_candidate.bind("pet_barracks",source);pg.back_requested.connect(back);pg.setup(profile,source,growth.initials,allowed)

func pet_expedition_page(entry:String)->void:
	if training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	var allowed=false;var back=Callable(self,"pet_page")
	if screen=="pet_paradise" and entry=="remote":
		var hub=preload("res://game/pet_paradise.gd").shared(source)
		if not hub.can_open(profile,"7").ok:return
		allowed=true;back=Callable(self,"pet_paradise_page")
	elif screen=="pets" and entry=="manage" and profile.has("local_pet_expedition_v1"):pass
	else:return
	shell("pet_expedition");header_tag.text="OFFLINE  /  秘境探索"
	var pg=preload("res://app/pet_expedition_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.persist_profile=_commit_mode_candidate.bind("pet_expedition",source);pg.back_requested.connect(back);pg.setup(profile,source,growth.initials,allowed)

func pet_forging_page()->void:
	if screen!="pet_paradise" or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	var hub=preload("res://game/pet_paradise.gd").shared(source)
	if not hub.can_open(profile,"5").ok:return
	shell("pet_forging");header_tag.text="OFFLINE  /  幻兽锻造坊"
	var pg=preload("res://app/pet_forging_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(pet_paradise_page);pg.setup(profile,source,hub,_commit_mode_candidate.bind("pet_forging",source))

func pet_stone_page()->void:
	if screen!="pet_paradise" or training or block_save or not scan_result.get("ok",false) or not sparring_backup.is_empty() or not hunt_session.is_empty():return
	var hub=preload("res://game/pet_paradise.gd").shared(source)
	if not hub.can_open(profile,"3").ok:return
	shell("pet_stone");header_tag.text="OFFLINE  /  幻兽飞升台"
	var pg=preload("res://app/pet_stone_page.gd").new();body.add_child(pg);pg.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pg.back_requested.connect(pet_paradise_page);pg.setup(profile,source,hub,_commit_mode_candidate.bind("pet_stone",source))

func pet_page()->void:
	shell("pets")
	var altar=preload("res://app/fusion_altar.gd").new();body.add_child(altar);altar.setup(self)

func _exit_tree()->void:
	if scanning!=null:
		scan_job.cancel();scanning.wait_to_finish();scanning=null;scan_job=null
