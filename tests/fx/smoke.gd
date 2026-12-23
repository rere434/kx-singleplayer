extends SceneTree
const FX = preload("res://fx/skill_fx.gd")
var failures := []
func check(ok: bool, meaning: String) -> void:
	if not ok: failures.append(meaning)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Pass -- external-source-root external-fx-cache [output.png]")
		quit(2)
		return
	var fx := FX.new()
	root.add_child(fx)
	var ready := fx.setup(args[0],args[1])
	check(ready,"cache")
	if not ready:
		print("FX_TEST missing cache")
		quit(1)
		return
	# 760023 and 600006 have different original target effects but share caster and audio.
	var capture_fx := AudioEffectCapture.new()
	capture_fx.buffer_length=0.5
	AudioServer.add_bus_effect(0,capture_fx)
	for id in [760023,600006]:
		fx.clear_fx()
		var before := fx.issued_fx
		var bs := fx.issued_sounds
		check(fx.play_skill(id,Vector2(220,235),Vector2(485,235)),"route")
		check(fx.issued_fx-before==2,"two source-bound nodes "+str(id))
		check(fx.issued_sounds-bs==1,"real skill sound "+str(id))
		var start_frames := []
		var moving := 0
		for entry in fx.active:
			var tex: Texture2D = entry.texture
			var atlas := tex.get_image()
			if not atlas:
				# Headless renderer may not support reading upload back. Test authored source pixels, too.
				atlas = Image.load_from_file(str(args[1]).path_join(entry.meta.src))
			check(atlas != null and not atlas.is_empty(),"decode")
			if atlas == null: continue
			# Multiple distinct raster frames contain alpha coverage. Not just successful path bindings.
			var g: Dictionary = entry.meta
			var cell := Vector2i(int(g.cellW),int(g.cellH))
			var n := int(g.extra.bestSample)
			var first := atlas.get_region(Rect2i(Vector2i.ZERO,cell))
			var peak := atlas.get_region(Rect2i(Vector2i(n%int(g.cols),floori(float(n)/float(g.cols)))*cell,cell))
			if first.get_data() != peak.get_data() and peak.get_used_rect().has_area():
				moving+=1
			start_frames.append(str(g.src))
		check(moving==2,"nonblank animated source frames "+str(id))
		print("FX_SKILL ",id," ",start_frames," moving=",moving," sound=",fx.audio.last_ref)
	# Test actual PCM samples reaching the mixer, before starting BGM.
	await create_timer(0.3).timeout
	var buf := capture_fx.get_buffer(capture_fx.get_frames_available())
	var peak_db := -120.0
	for sample in buf:
		peak_db = maxf(peak_db,linear_to_db(maxf(absf(sample.x),absf(sample.y))))
	check(peak_db > -75.0,"nonzero mixed skill audio before BGM")
	print("FX_AUDIO_MIX frames=",buf.size()," peak_db=",peak_db)
	AudioServer.remove_bus_effect(0,0)
	check(fx.audio.music("music/BGM-Battle-grassland.ogg"),"real BGM")
	check(not fx.audio.play("sound/not-a-real-file.wav"),"missing sound must not substitute")
	var known := fx.describe(100003)
	check(not known.is_empty(),"loaded 100003")
	var has_issue := false
	for g in known.get("groups",[]):
		if g.name=="magic_100003_3":
			has_issue=not fx.groups.get(g.name,{}).has("src")
	# A future complete external root may legitimately fill the missing group; surface coverage, don't reject.
	print("FX_COVERAGE ",fx.groups.size()," named groups; source target 100003 missing=",has_issue)
	if args.size()>2 and DisplayServer.get_name()!="headless":
		await create_timer(0.55).timeout
		await RenderingServer.frame_post_draw
		var capture := root.get_texture().get_image()
		check(capture!=null and capture.save_png(args[2])==OK,"frame capture")
	print("FX_TEST ",JSON.stringify({"passed":failures.is_empty(),"failures":failures,"launched_layers":fx.issued_fx,"playback_started":fx.issued_sounds,"audio_driver":AudioServer.get_driver_name(),"display":DisplayServer.get_name()}))
	fx.free()
	quit(0 if failures.is_empty() else 1)
