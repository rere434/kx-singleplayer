extends Node
## External WAV/OGG reader. No network, import, or copied media.
var source_root: String
var inventory: Dictionary = {}
var _bgm: AudioStreamPlayer
var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var muted := false
var last_ref := ""
var closed := true
# Weak diagnostics only: do not extend the lifetime of Godot resources. Retirement by
# the audio thread follows stop(); only this scene's own instances are observed.
var _probes: Array[WeakRef] = []
var _auditing := false

func watch_retirement() -> void:
	# Normal gameplay incurs no allocation per audio callback just for diagnostics.
	_auditing = true
	if is_instance_valid(_bgm): _record(_bgm)
	for v in _voices:
		if is_instance_valid(v): _record(v)

func _record(v: AudioStreamPlayer) -> void:
	if not _auditing or not v.playing or not v.has_stream_playback(): return
	_probes = _probes.filter(func(w): return w.get_ref() != null)
	_probes.append(weakref(v.get_stream_playback()))

func retirement_probes() -> Array[WeakRef]:
	var live: Array[WeakRef] = []
	for w in _probes:
		if w.get_ref() != null: live.append(w)
	return live

func _release(v: AudioStreamPlayer) -> void:
	if not is_instance_valid(v): return
	# A naturally finished source does not signal on stop(). Disconnect our BGM
	# and voice handlers before stop so no stale finish can re-enter the player.
	for link in v.finished.get_connections():
		var cb: Callable = link.callable
		if cb.get_object() == self: v.finished.disconnect(cb)
	v.stop()
	v.stream = null
	if not v.is_queued_for_deletion(): v.queue_free()

func _voice_finished(iid: int) -> void:
	var v=instance_from_id(iid)
	if not is_instance_valid(v) or not v in _voices: return
	_voices.erase(v)
	_release(v)

func _music_finished() -> void:
	if not closed and is_instance_valid(_bgm) and _bgm.stream != null and _bgm.is_inside_tree():
		_bgm.play()
		_record(_bgm)

# Action voices are scene-owned and independently retire; persistent BGM
# and cached source streams are not affected by a faster next command.
func retire_action_voices()->void:
	for v in _voices:_release(v)
	_voices.clear()

func presentation_span()->float:
	var secs=0.
	for v in _voices:
		if is_instance_valid(v) and v.playing and v.stream!=null:
			secs=maxf(secs,maxf(0.,v.stream.get_length()-v.get_playback_position()))
	return secs

func source_length(ref:String)->float:
	var stream=_stream(ref)
	return maxf(0.,stream.get_length()) if stream!=null else -1.

func shutdown() -> void:
	# Must be synchronous and idempotent; never stop a shared bus or sleep in the
	# frame loop. New arena instances own their separate players.
	closed = true
	_auditing = false
	for v in _voices: _release(v)
	_voices.clear()
	_release(_bgm)
	_bgm = null
	_streams.clear()
	inventory.clear()
	_probes.clear()
	last_ref = ""

func _exit_tree() -> void:
	shutdown()

func setup(asset_root: String, audio_index: Dictionary = {}) -> void:
	shutdown()
	closed = false
	source_root = asset_root.simplify_path()
	if source_root.is_empty(): return
	inventory = audio_index.duplicate()
	if inventory.is_empty():
		for sub in ["sound", "music"]:
			var dir := DirAccess.open(source_root.path_join(sub))
			if dir:
				for name in dir.get_files():
					if name.get_extension().to_lower() in ["wav","ogg"]:
						var ref := str(sub) + "/" + name
						inventory[ref.to_lower()] = ref

func _stream(ref: String) -> AudioStream:
	var key := ref.replace("\\", "/").to_lower()
	if not inventory.has(key):
		return null
	if _streams.has(key):
		return _streams[key]
	var rel := str(inventory[key]).replace("\\","/")
	# Never treat table values as arbitrary local filenames.
	if (not rel.begins_with("sound/") and not rel.begins_with("music/")) or rel.count("/") != 1 or rel.contains(".."):
		return null
	var fn := source_root.path_join(rel)
	if not FileAccess.file_exists(fn):
		return null
	var stream: AudioStream
	match fn.get_extension().to_lower():
		"wav": stream = AudioStreamWAV.load_from_file(fn)
		"ogg": stream = AudioStreamOggVorbis.load_from_file(fn)
	if stream != null:
		if _streams.size() >= 64:
			_streams.erase(_streams.keys()[0])
		_streams[key] = stream
	return stream

func play(ref: String, gain_db: float = -9.0) -> bool:
	if closed or not is_inside_tree(): return false
	var stream := _stream(ref)
	if stream == null:
		return false
	if _voices.size() >= 12:
		var oldest: AudioStreamPlayer = _voices.pop_front()
		_release(oldest)
	var v := AudioStreamPlayer.new()
	v.bus=preload("res://runtime/player_preferences.gd").bus_name("KXSound")
	add_child(v)
	_voices.append(v)
	v.stream = stream
	v.volume_db = -80.0 if muted else gain_db
	v.set_meta("gain_db", gain_db)
	v.finished.connect(_voice_finished.bind(v.get_instance_id()))
	v.play()
	_record(v)
	last_ref = ref
	return v.playing

func music(ref: String) -> bool:
	if ref.is_empty():
		_release(_bgm)
		_bgm = null
		return true
	if closed or not is_inside_tree(): return false
	var stream := _stream(ref)
	if not stream:
		return false
	if not is_instance_valid(_bgm):
		_bgm = AudioStreamPlayer.new()
		_bgm.bus=preload("res://runtime/player_preferences.gd").bus_name("KXMusic")
		add_child(_bgm)
		_bgm.finished.connect(_music_finished)
	elif _bgm.stream == stream and _bgm.playing:
		return true
	_bgm.stream = stream
	_bgm.volume_db = -80.0 if muted else -18.0
	_bgm.play()
	_record(_bgm)
	return _bgm.playing

func set_muted(flag: bool) -> void:
	muted = flag
	if is_instance_valid(_bgm):
		_bgm.volume_db = -80.0 if muted else -18.0
	for v in _voices:
		if is_instance_valid(v):
			v.volume_db = -80.0 if muted else float(v.get_meta("gain_db",-9))
