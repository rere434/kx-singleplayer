extends SceneTree
const World=preload("res://world/kx_world.gd")
const Amb=preload("res://world/native_ambient.gd")
func _initialize():call_deferred("run")
func run():
	var dir="";var extra="";var ids=[]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):dir=a.trim_prefix("--source=")
		if a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
		if a.begins_with("--maps="):for id in a.trim_prefix("--maps=").split(","):ids.append(id)
	if dir=="" or ids.is_empty():quit(2);return
	var w=World.new();w.set_avatar_enabled(false);root.add_child(w);w.set_supplement_root(extra)
	var report={};var sound=Amb.new();w.add_child(sound);var first=true
	for id in ids:
		var ok=w.setup(dir,id) if first else w.switch_map(id)
		if not ok or w._current_id!=id:report[id]={"map_ready":false};continue
		if first:sound.setup(w);first=false
		var item={"map_ready":true,"records":w._m.ambient.duplicate(true),"audio":sound.status.duplicate(true)}
		w.hide();await process_frame;item["stops_when_hidden"]=not sound.voice.playing and sound.voice.stream==null
		w.show();await process_frame;item["on_resume"]=sound.status.state
		report[id]=item
	w.free();await process_frame
	print("MAP_AMBIENT ",JSON.stringify(report));quit(0)
