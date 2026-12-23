extends SceneTree
const World=preload("res://world/kx_world.gd")
const Music=preload("res://world/region_music.gd")
var passed=0;var fail=[]
func ck(v:bool,n:String):
	if v:passed+=1
	else:fail.append(n);printerr(n)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():quit(2);return
	var src=args[0];var w=World.new();w.size=Vector2i(900,600);w.set_avatar_enabled(false);root.add_child(w)
	ck(w.setup(src,"bamboo"),"real bamboo");var m=Music.new();w.add_child(m);m.setup(w,src);m.update(w.state());var actual=m.section_count
	ck(actual>300 and m.domains.bamboo==["202"],"local GameMap and MusicRegion declarations observed")
	ck(m.player!=null and not m.player.playing and "原乐区" in m.reason,"no original region for bamboo: silence instead of guessed lively tune")
	var d=m.select("hou-pk01","",Vector2i(2,2));ck(d.ok and d.cue.names==["music/bgm-battle-boss.ogg"],"all seven domains agree on actual boss melody")
	ck(not m.select("hou-pk01","1000",Vector2i(2,2)).ok and not m.select("southgate","",Vector2i(2,2)).ok,"ambiguous and wrong logical map do not play")
	var sg=m.select("southgate","100",Vector2i(22,22));ck(sg.ok and sg.cue.names[0]=="music/bgm-title-southgate.ogg" and not m._existing(sg.cue.names[0]),"native requested title song not substituted by similarly named area track")
	ck(w.switch_map("5topure05-01"),"real cave");m.update(w.state());ck(not m.player.playing and m.expected=="music/bgm-area-grassland02.ogg","cave request #02 missing != available #01")
	ck(w.switch_map("hou-pk01"),"open real hou-pk field");m.update(w.state());ck(m.current=="music/bgm-battle-boss.ogg" and m.player.playing,"source OGG playing in actual world")
	var cap=AudioEffectCapture.new();cap.buffer_length=.24;AudioServer.add_bus_effect(0,cap)
	var peak=0.;var frames=0;var until=Time.get_ticks_msec()+3800
	while peak<.0003 and Time.get_ticks_msec()<until:
		await process_frame
		var buf=cap.get_buffer(cap.get_frames_available());frames+=buf.size()
		for a in buf:peak=maxf(peak,maxf(absf(a.x),absf(a.y)))
	ck(frames>0 and peak>.0003,"real nonzero field sound stream")
	var play_ref=weakref(m.player.get_stream_playback()) if m.player.playing else null;var track=weakref(m.player.stream) if m.player.stream!=null else null
	w.switch_map("bamboo");m.update(w.state());ck(not m.player.playing and m.player.stream==null and m.current=="","immediately leave old region and release owned stream")
	until=Time.get_ticks_msec()+2500
	while play_ref!=null and track!=null and (play_ref.get_ref()!=null or track.get_ref()!=null) and Time.get_ticks_msec()<until:await process_frame
	ck(play_ref!=null and track!=null and play_ref.get_ref()==null and track.get_ref()==null,"original audio thread retired old sound")
	ck(m._ref("music/../../bad.ogg")=="" and m._ref("music/other/script.gd")=="" and m._ref("https://example.invalid/file.ogg")=="","untrusted table values cannot route externally or execute")
	AudioServer.remove_bus_effect(0,0);w.free()
	print("FIELD_MUSIC ",JSON.stringify({"pass":passed,"fail":fail,"source_regions":actual,"frames":frames,"peak":peak}));quit(0 if fail.is_empty() else 1)
