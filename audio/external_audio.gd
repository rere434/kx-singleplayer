extends Node
## External WAV/OGG reader. No network, import, or copied media.
var source_root: String
var inventory: Dictionary = {}
var _bgm: AudioStreamPlayer
var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var muted := false
var last_ref := ""

func setup(asset_root: String, audio_index: Dictionary = {}) -> void:
	source_root = asset_root.path_join("").simplify_path()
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
	var stream := _stream(ref)
	if stream == null:
		return false
	if _voices.size() >= 12:
		var oldest: AudioStreamPlayer = _voices.pop_front()
		oldest.stop()
		oldest.queue_free()
	var v := AudioStreamPlayer.new()
	add_child(v)
	_voices.append(v)
	v.stream = stream
	v.volume_db = -80.0 if muted else gain_db
	v.set_meta("gain_db", gain_db)
	v.finished.connect(func(): _voices.erase(v); v.queue_free())
	v.play()
	last_ref = ref
	return v.playing

func music(ref: String) -> bool:
	if ref.is_empty():
		if is_instance_valid(_bgm):
			_bgm.stop()
		return true
	var stream := _stream(ref)
	if not stream:
		return false
	if not is_instance_valid(_bgm):
		_bgm = AudioStreamPlayer.new()
		add_child(_bgm)
		_bgm.finished.connect(func(): _bgm.play())
	elif _bgm.stream == stream and _bgm.playing:
		return true
	_bgm.stream = stream
	_bgm.volume_db = -80.0 if muted else -18.0
	_bgm.play()
	return _bgm.playing

func set_muted(flag: bool) -> void:
	muted = flag
	if is_instance_valid(_bgm):
		_bgm.volume_db = -80.0 if muted else -18.0
	for v in _voices:
		if is_instance_valid(v):
			v.volume_db = -80.0 if muted else float(v.get_meta("gain_db",-9))
