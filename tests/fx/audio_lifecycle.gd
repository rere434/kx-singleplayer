extends SceneTree
## Scene-owner teardown + resource retirement; no sleep inserted to hide lingering sounds.
const Bus=preload("res://audio/external_audio.gd")
const SWORD="sound/M_Man_sword_Atk.wav"
const MUSIC="music/BGM-Battle-grassland.ogg"
var passes=0
var fails=[]
func check(v:bool,s:String):
	if v:passes+=1
	else:fails.append(s);printerr("AUDIO_CLOSE_FAIL ",s)
func inside(refs:Array)->int:
	var live=0
	for w in refs:
		if w.get_ref()!=null:live+=1
	return live
func until_retired(refs:Array)->int:
	var t=Time.get_ticks_msec()
	while inside(refs)>0 and Time.get_ticks_msec()-t<3000:await process_frame
	return Time.get_ticks_msec()-t
func _initialize():call_deferred("go")
func go():
	var args=OS.get_cmdline_user_args()
	if args.is_empty():quit(2);return
	var capture=AudioEffectCapture.new();capture.buffer_length=.25;AudioServer.add_bus_effect(0,capture)
	var old=Bus.new();root.add_child(old);old.setup(args[0]);old.watch_retirement()
	check(old.music(MUSIC),"BGM starts")
	for i in 19:check(old.play(SWORD),"real short stream "+str(i))
	check(old._voices.size()==12,"bounded live players, even on one game tick")
	var probes=old.retirement_probes();check(probes.size()>=13,"weak references observe native playbacks including evicted voices")
	var old_wave=weakref(old._voices[0].stream);var old_track=weakref(old._bgm.stream)
	old.shutdown();old.shutdown()
	check(old.closed and old._voices.is_empty() and old._bgm==null and old._streams.is_empty(),"idempotent immediate ownership release")
	check(not old.play(SWORD) and not old.music(MUSIC),"no late old scene sound")
	for v in old.get_children():
		if v is AudioStreamPlayer:check(not v.playing and v.stream==null,"even queued old players disconnected and empty")
	root.remove_child(old);old.free()
	# Do not wait between arenas. Start new one before the old audio-thread quantum ends.
	var next=Bus.new();root.add_child(next);next.setup(args[0]);next.watch_retirement()
	check(next.music(MUSIC) and next.play(SWORD),"new scene's BGM and SFX immediately start")
	next.music("");check(next._bgm==null and next._voices.size()==1 and next._voices[0].playing,"stop BGM does not stop new scene's short sound")
	var retired=await until_retired(probes+[old_wave,old_track]);check(inside(probes+[old_wave,old_track])==0,"old voices AND old WAV/OGG resources actually expired")
	capture.clear_buffer()
	check(next.play(SWORD),"fresh SFX still works after old streams retire")
	var peak=0.0;var frames=0;var deadline=Time.get_ticks_msec()+1400
	while peak<.002 and Time.get_ticks_msec()<deadline:
		await process_frame
		var b=capture.get_buffer(capture.get_frames_available());frames+=b.size()
		for v in b:peak=maxf(peak,maxf(absf(v.x),absf(v.y)))
	check(peak>.002 and frames>0,"second arena emits measured nonzero PCM after first retired")
	var more=next.retirement_probes();root.remove_child(next)
	check(next.closed and next._streams.is_empty() and next._voices.is_empty(),"implicit tree detachment also releases, no explicit shutdown required")
	next.free();var retired2=await until_retired(more);check(inside(more)==0,"native playback refs from second arena retired")
	AudioServer.remove_bus_effect(0,0)
	print("AUDIO_CLOSE ",JSON.stringify({"passed":passes,"fails":fails,"old_probes":probes.size(),"old_released_ms":retired,"new_released_ms":retired2,"captured_frames":frames,"fresh_peak":peak,"driver":AudioServer.get_driver_name()}))
	quit(0 if fails.is_empty() else 1)
