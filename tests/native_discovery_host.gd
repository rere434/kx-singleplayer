extends "res://tests/sparring_play.gd"
func _page(n):
	if n.has_signal("duel_requested"):return n
	for child in n.get_children():
		var v=_page(child)
		if v!=null:return v
	return null
func _wait_idle(c)->bool:
	var until=Time.get_ticks_msec()+40000
	while c.phase in ["types","monsters","verify"] and Time.get_ticks_msec()<until:await process_frame
	return c.phase=="ready"
func run()->void:
	root.size=Vector2i(1280,760)
	var iso=OS.get_environment("KX_DISCOVERY_TMP").simplify_path()
	if not ck(iso.is_absolute_path() and iso.get_file().begins_with("kx-native-discovery-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(iso+"/") and not FileAccess.file_exists(SLOT),"fresh disposable test profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path() and await start_host(),"true host running"):finish();return
	ui.save();var before=FileAccess.get_file_as_bytes(SLOT);ui.home()
	var normal=ui.sim;var intact:Dictionary=ui.profile.duplicate(true)
	if not ck(click("自选演武 · 无奖励") and click("发现更多本机物种") and ui.screen=="roster_discovery","both real menu buttons"):finish();return
	var f=_page(ui.body)
	if not ck(f!=null and click("读取本机目录") and await _wait_idle(f.pool),"nonblocking index reaches ready"):finish();return
	for pair in [["101","841100"],["400","420100"]]:
		var row=-1;for i in f.groups.item_count:
			if str(f.groups.get_item_metadata(i))==pair[0]:row=i;break
		if not ck(row>=0,"listed "+str(pair[0])):finish();return
		f.groups.select(row);f.groups.item_selected.emit(row)
		if not ck(click("核验此组") and await _wait_idle(f.pool),"verify selected only "+str(pair[0])):finish();return
		f._refresh(true)
		if not ck(f.preview.visible and f.preview.unit_id=="monster_"+pair[0],"true 3d preview"):finish();return
		for j in f.variants.item_count:
			if str(f.variants.get_item_metadata(j))==pair[1]:f.variants.select(j);f.variants.item_selected.emit(j);break
		if not ck(click("设为第一席" if pair[0]=="101" else "设为第二席"),"actual seat action"):finish();return
	if not ck(click("开始无奖演武") and ui.screen=="battle" and ui.sim!=normal,"discovery handed alternate simulator to host"):finish();return
	ck(ui.sim.units.enemy1.source_type=="841100" and ui.sim.units.enemy2.source_type=="420100" and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2,"new variants and real native battle actors")
	var sound=ui.stage.sk_fx.audio; sound.watch_retirement()
	if not await auto_fight():finish();return
	ui.save();ck(ui.profile==intact and FileAccess.get_file_as_bytes(SLOT)==before,"discovery duel leaves disk and memory unchanged")
	var native=sound.retirement_probes();var native_count=native.size()
	var cached=sound._streams.values().map(func(s):return weakref(s));native.append_array(cached)
	ck(native_count>0,"real arena has traced native playback")
	ck(click("返回资源台") and ui.screen=="home" and ui.sim==normal,"host restores normal simulator")
	ck(not is_instance_valid(sound) or (sound.closed and sound._voices.is_empty() and sound._bgm==null and sound._streams.is_empty() and not sound.play("sound/M_Man_sword_Atk.wav")),"old sound ownership released immediately; late cues refused")
	# Wait only while our exact observed stream/playback weak references live. Fail if
	# still present, rather than sleeping a constant time to hide mixer leaks.
	var t0=Time.get_ticks_msec()
	while native.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-t0<3000:await process_frame
	ck(not native.any(func(w):return w.get_ref()!=null),"old arena native playback and audio resources actually retired")
	stations.append({"native_playbacks":native_count,"native_streams":cached.size(),"retired_ms":Time.get_ticks_msec()-t0})
	stations.append({"variants":["841100","420100"],"real_visual_ids":["monster_101","monster_400"],"result":"win","save_unchanged":true})
	finish()
