extends "res://tests/adventure_first_pet.gd"
const Pref=preload("res://runtime/player_preferences.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("PLAYER_PREFERENCES_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func dialog():return ui.get_node_or_null("PlayerSettingsDialog")
func volume(name:String)->int:return AudioServer.get_bus_index(name)
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-player-prefs-host-") and not FileAccess.file_exists(SLOT) and not FileAccess.file_exists(Pref.FILE),"isolated pristine preference and slot"):finish();return
	if not ck(await new_adventure(),"actual original-resource new adventure and map"):finish();return
	# The normal new-map achievement and journey initialization commits in deferred calls.
	# Wait for those independently authorized entry receipts before taking a settings baseline.
	for _i in 10:await process_frame
	var stable=FileAccess.get_file_as_bytes(SLOT)
	var idx=volume(Pref.MUSIC);var snd=volume(Pref.SFX)
	if not ck(idx>=0 and snd>=0 and idx!=snd and not AudioServer.is_bus_mute(idx) and not AudioServer.is_bus_mute(snd),"two actual independent mixer buses initialized without default volume changes"):finish();return
	if not ck(click("系统设置"),"actual world system-settings original icon entry"):finish();return
	await process_frame
	var d=dialog()
	if not ck(is_instance_valid(d) and d.visible and d.original_skin and d.background.texture.get_size()==Vector2(376,366) and d.checks["2d"].disabled and d.checks.complex.disabled,"actual original peach SystemSetupBG and honestly disabled unimplemented settings"):finish();return
	if ResourceLoader.exists("res://fx/turn_presentation_policy.gd"):
		var mode=d.find_child("PresentationMode",true,false);var set_mode=d.find_child("ApplyPresentationMode",true,false)
		if not ck(mode!=null and set_mode!=null and mode.selected==0,"actual shared presentation setting reads saved native despite fast test override"):finish();return
		mode.select(1);set_mode.pressed.emit()
		if not ck(d.presentation.settings(false).mode=="fast","actual player settings writes shared fast mode"):finish();return
		mode.select(0);set_mode.pressed.emit()
		if not ck(d.presentation.settings(false).mode=="native" and FileAccess.get_file_as_bytes(SLOT)==stable,"native restored, separate visual mode did not touch formal save"):finish();return
	d.sliders.music.value=37;d.sliders.sound.value=0;d.checks.names.pressed.emit();d.checks.hints_no.pressed.emit();d.canceled.emit();await process_frame;await process_frame
	if not ck(not FileAccess.file_exists(Pref.FILE) and Pref.current()==Pref.defaults() and not AudioServer.is_bus_mute(snd) and FileAccess.get_file_as_bytes(SLOT)==stable,"cancel leaves config, mixer and formal slot unchanged"):finish();return
	click("系统设置");await process_frame;d=dialog()
	d.sliders.music.value=37;d.sliders.sound.value=0;d.checks.names.pressed.emit();d.checks.hints_no.pressed.emit();d.checks["1024x768"].pressed.emit()
	d.confirmed.emit();await process_frame;await process_frame
	var r=Pref.read()
	if not ck(r.ok and r.prefs.music==37 and r.prefs.sound==0 and not r.prefs.names and not r.prefs.battle_hint and Pref.window_size(r.prefs)==Vector2i(1024,768) and Pref.current()==r.prefs and AudioServer.is_bus_mute(snd) and absf(AudioServer.get_bus_volume_db(idx)-linear_to_db(.37))<.001 and FileAccess.get_file_as_bytes(SLOT)==stable,"actual settings confirmation applies real mixer and persistent preferences only"):finish();return
	var region=ui.world_view.get_node("OriginalRegionMusic");var daylight=ui.world_view.get_node("OriginalDaylight")
	if not ck(region.player.bus==Pref.MUSIC and daylight.sound.bus==Pref.SFX and daylight.music.bus==Pref.MUSIC and ui.world_view._jump_audio.bus==Pref.SFX,"real existing world region, daylight music and jump/sound independently routed"):finish();return
	var before=FileAccess.get_file_as_bytes(Pref.FILE);var copy=r.prefs.duplicate();copy.music=15;var lock=ProjectSettings.globalize_path(Pref.FILE)+".writing"
	DirAccess.make_dir_absolute(lock)
	ck(not Pref.save(copy).ok and FileAccess.get_file_as_bytes(Pref.FILE)==before and Pref.current()==r.prefs,"actual independent preference lock denies write and leaves real audio unchanged")
	DirAccess.remove_absolute(lock)
	copy.music=2.5
	ck(not Pref.validate(copy) and not Pref.save(copy).ok,"fractional value invalid before persistence")
	if not ck(click("进入斗法"),"actual original arena after setting screen"):finish();return
	await process_frame
	if not ck(not ui.stage.display_names and not ui.stage.display_battle_hint,"actual arena applies overhead-name and source-hint switches to live presentation"):finish();return
	var aud=ui.stage.sk_fx.audio
	if not ck(is_instance_valid(aud._bgm) and aud._bgm.bus==Pref.MUSIC and aud._bgm.stream!=null,"actual source battle music uses music bus"):finish();return
	if not ck(aud.play("sound/skill-xixue.wav") and not aud._voices.is_empty() and aud._voices.back().bus==Pref.SFX and AudioServer.is_bus_mute(snd),"actual original skill WAV decoded on independently muted sound bus"):finish();return
	var btn=ui.find_child("OpenPlayerSettings",true,false);btn.pressed.emit();await process_frame;d=dialog()
	d.sliders.music.value=0;d.sliders.sound.value=55;d.checks.names.pressed.emit();d.checks.hints_yes.pressed.emit();d.confirmed.emit();await process_frame
	if not ck(ui.stage.display_names and ui.stage.display_battle_hint and AudioServer.is_bus_mute(idx) and not AudioServer.is_bus_mute(snd) and absf(AudioServer.get_bus_volume_db(snd)-linear_to_db(.55))<.001 and aud._bgm.bus==Pref.MUSIC,"live battle switches existing players and real display flags, no scene reload"):finish();return
	if not ck(click("返回地图") and FileAccess.get_file_as_bytes(SLOT)==stable and await reload_host(),"no victory or save change; cold host reload reads actual preferences"):finish();return
	var end=Pref.current()
	if not ck(end.music==0 and end.sound==55 and end.names and end.battle_hint and AudioServer.is_bus_mute(idx) and not AudioServer.is_bus_mute(snd) and FileAccess.get_file_as_bytes(SLOT)==stable,"actual cold reload keeps independent applied preferences and exact formal save"):finish();return
	measures={"source_window":true,"music":end.music,"sound":end.sound,"window_headless":end.window,"formal_slot_unchanged":true};finish()
