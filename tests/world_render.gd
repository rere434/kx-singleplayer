extends SceneTree
## Local visual comparisons only. Third argument must be an existing external dir.
## Do not commit resulting images. Usage: godot ... -- ROOT SUPPLEMENT_OR_DASH OUT
const World=preload("res://world/kx_world.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var o:=OS.get_cmdline_user_args()
	if o.size()<3 or not DirAccess.dir_exists_absolute(o[2]):
		printerr("Expected SOURCE_ROOT SUPPLEMENT_OR_DASH EXISTING_EXTERNAL_OUTPUT_DIR");quit(2);return
	var w=World.new()
	w.size=Vector2(1000,700)
	root.add_child(w)
	w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if o[1]!="-":w.set_supplement_root(o[1])
	if not w.setup(o[0],"bamboo"):quit(3);return
	for row in w.list_maps():
		var id:String=row.id
		if not w.switch_map(id):quit(3);return
		for i in 3:await process_frame
		await RenderingServer.frame_post_draw
		var im:Image=root.get_texture().get_image()
		if im==null or im.is_empty():quit(5);return
		var err:=im.save_png(o[2].path_join("world_"+id+".png"))
		if err!=OK:quit(6);return
		print("WORLD_RENDER ",id," ",im.get_size()," avatar=",w._actor.get("action") if w._actor else "indicator")
	print("WORLD_RENDER_PASS")
	quit(0)
