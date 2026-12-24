extends Node
## Visual-only map environment. The original map RGB modulates terrain plus depth-plane, not HUD.
const Light=preload("res://world/daylight_catalog.gd")
var world
var model=Light.new()
var live={}
var pulse=0.
var initialized=false
var config_root=""
var old_map=""
var old_band=""
var sound:AudioStreamPlayer
var music:AudioStreamPlayer
var exact_bgm=""
var tried_bgm=""
var audio_note=""
var last_cue=""
func setup(w):
	world=w;name="OriginalDaylight";sound=AudioStreamPlayer.new();sound.bus=preload("res://runtime/player_preferences.gd").bus_name("KXSound");add_child(sound);music=AudioStreamPlayer.new();music.bus=preload("res://runtime/player_preferences.gd").bus_name("KXMusic");add_child(music)
	w.map_changed.connect(func(_map):refresh())
func configure(source:String):
	config_root=source;model=Light.new();initialized=model.open(source);live={};old_map="";old_band="";last_cue="";audio_note="";tried_bgm=""
	sound.stop();sound.stream=null;_release_bgm()
	if initialized:
		sound.volume_db=float(model.settings.sound_gain_db);music.volume_db=float(model.settings.sound_gain_db)
	refresh()
func _region_override(v:bool):
	if not is_instance_valid(world):return
	var region=world.get_node_or_null("OriginalRegionMusic")
	if region!=null and region.has_method("set_daylight_override"):region.set_daylight_override(v)
func _release_bgm():
	if is_instance_valid(music):music.stop();music.stream=null
	exact_bgm="";_region_override(false)
func now_seconds()->float:
	return float(Time.get_ticks_msec())/1000. if model.settings.get("clock_mode","wall")=="session" else Time.get_unix_time_from_system()
func refresh():
	if not is_instance_valid(world):return
	var w=world.state()
	var bound=model.bound(w) if initialized and config_root==str(w.source) else {"ok":false,"message":model.why}
	var phase=model.phase_at(now_seconds()) if bound.ok else {}
	var color=model.tint(bound,phase) if bound.ok else Color.WHITE
	world._apply_daylight(color)
	if not bound.ok or bound.record.switch==0 or phase.is_empty():
		if exact_bgm!="":_release_bgm()
		sound.stop();sound.stream=null;old_map="";old_band="";last_cue="";audio_note="";tried_bgm=""
		live={"enabled":false,"phase":"","label":"","color":color.to_html(false),"message":"该原域不切换昼夜。" if bound.ok and bound.record.switch==0 else bound.get("message","尚未核原光照。"),"ids":bound.get("ids",[]),"domain":bound.get("domain","")}
		return
	var map_key=str(w.map)+"|"+str(bound.domain)+"|"+",".join(bound.ids)
	var band=str(phase.band);var transitioned=old_map==map_key and old_band!="" and old_band!=band
	var same_scene=old_map==map_key
	var asset=model.audio_asset(bound,phase)
	if not same_scene or transitioned:
		tried_bgm="";sound.stop();sound.stream=null
		if transitioned and asset.get("kind","")=="wav" and asset.get("present",false):
			var wav=AudioStreamWAV.load_from_file(asset.path)
			if wav!=null:sound.stream=wav;sound.play();last_cue=asset.rel
		if not same_scene:last_cue=""
		audio_note="" if asset.is_empty() else ("原昼夜音源："+str(asset.rel) if asset.get("present",false) else "本机缺原昼夜音源："+str(asset.rel if asset.rel!="" else asset.token))
	# Some original locations explicitly name phase music. Only release region music when
	# that exact OGG actually loaded, and restore region rules on leaving or missing file.
	var regional=world.get_node_or_null("OriginalRegionMusic")
	var region_enabled=regional==null or regional.enabled
	if asset.get("kind","")=="ogg" and asset.get("present",false) and model.settings.phase_bgm_enabled and region_enabled:
		if exact_bgm!=asset.rel and tried_bgm!=asset.rel:
			tried_bgm=asset.rel
			_release_bgm();var ogg=AudioStreamOggVorbis.load_from_file(asset.path)
			if ogg!=null:
				ogg.loop=true;music.stream=ogg;music.play();exact_bgm=asset.rel
			else:audio_note="原昼夜音乐解码失败："+str(asset.rel)
		_region_override(exact_bgm!="")
	elif exact_bgm!="":_release_bgm()
	old_map=map_key;old_band=band
	live={"enabled":true,"phase":phase.phase,"label":phase.label,"progress":phase.progress,"seconds_left":phase.left,"cycle":model.cycle(),"color":color.to_html(false),"ids":bound.ids,"domain":bound.domain,"argb":bound.record.raw.duplicate(true),"band":band,"audio_expected":asset.get("rel",""),"audio_present":asset.get("present",false),"audio_note":audio_note,"played":last_cue,"phase_bgm":exact_bgm,"clock":model.settings.clock_mode}
func _process(dt):
	pulse-=dt
	if pulse<=0:pulse=.3;refresh()
# Separate gameplay admission: require a currently bound original map
# domain with a real day/night switch. No inference from tint or time alone.
func battle_snapshot()->Dictionary:
	if not is_instance_valid(world) or not initialized or config_root!=str(world.state().get("source","")):return {}
	var state=world.state();var bound=model.bound(state)
	if not bound.get("ok",false) or bound.record.switch!=1:return {}
	var phase=model.phase_at(now_seconds())
	if phase.is_empty():return {}
	return {"schema":"kx.battle-day-band/1","map":str(state.map),"phase":phase.phase,"band":phase.band,"clock":str(model.settings.clock_mode),"ids":bound.ids.duplicate(),"domain":str(bound.domain)}
func summary()->Dictionary:return live.duplicate(true)
func _exit_tree():
	if is_instance_valid(sound):sound.stop();sound.stream=null
	if is_instance_valid(music):music.stop();music.stream=null
