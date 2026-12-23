extends SceneTree
# Example: godot --headless --path . --script res://tests/world_source.gd -- SOURCE_ROOT [earlier_bamboo_folder]
const World=preload("res://world/kx_world.gd")
var failures:Array=[]
var events:=0
func check(v:bool,s:String)->void:
	if not v:failures.append(s);printerr("FAIL ",s)
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var opts:=OS.get_cmdline_user_args()
	var w=World.new()
	w.size=Vector2(1000,700)
	w.set_avatar_enabled(false)
	root.add_child(w)
	check(w.setup(""),"CPU fixture")
	check(w.state().map=="fixture" and not w.state().external,"unmistakable synthetic label")
	w.encounter_requested.connect(func():events+=1)
	check(w.approach_encounter(),"E path")
	for i in 120:
		w._process(0.1)
		if events>0:break
	check(events==1,"one encounter fired after path")
	w.resume_world()
	for i in 5:w._process(0.1)
	check(events==1,"no automatic battle on return")
	var saved:Dictionary=w.save_state()
	w.setup("")
	check(not saved.has("source") and w.restore_state(saved) and w.state().cell==saved.cell,"restore position without path leak")
	check(not w.restore_state({"map":"fixture","cell":[-2,-2]}),"invalid saved cell refused")
	w.leader_next()
	var disk:Dictionary=JSON.parse_string(JSON.stringify(w.save_state()))
	w.leader_next()
	check(w.restore_state(disk) and w.state().avatar=="player_0003","JSON round trip preserves male leader (1.0)")
	disk.leader=0.5
	check(not w.restore_state(disk) and w.state().avatar=="player_0003","fractional leader rejected")
	disk.leader="0"
	check(not w.restore_state(disk),"string leader rejected")
	w.leader_next()
	check(not w.move_to_cell(Vector2i(-1000,-1000)),"off-grid blocked")
	if not opts.is_empty():
		check(w.setup(opts[0],"bamboo"),"direct raw root opens")
		var rows:Array=w.list_maps()
		check(rows.size()>=4,"maps dynamically enumerated")
		for id in ["bamboo","southgate","hou-pk01","5topure05-01"]:
			check(w.switch_map(id),"map "+id)
			var s:Dictionary=w.state()
			print("WORLD_STATS ",JSON.stringify(s))
			check(s.external and s.tile_present>30 and s.reachable>200,"actual tiles+collision "+id)
			check(s.map==id and s.tile_references>=s.tile_present,"reports "+id)
			check(w.approach_encounter(),"reaches encounter route "+id)
			for i in 360:
				w._process(0.1)
				if w.state().engaged:break
			check(w.state().engaged,"fires encounter "+id)
			check(not w.move_to_cell(Vector2i(-1,-1)),"offgrid blocked "+id)
			w.resume_world()
			if id=="bamboo":
				check(s.tile_references==120 and s.reachable==585,"known bamboo checks")
				var t:Texture2D=w._s.texture(w._m.layers[-1].files[60])
				check(t!=null and t.get_width()==128 and t.get_height()==128,"actual native DDS decoded")
		# Exercise actual world input handlers and the dynamically integrated C3
		# avatar, not only move_to_cell(). Headless does not verify its pixels.
		w.switch_map("bamboo")
		w.set_avatar_enabled(true)
		check(is_instance_valid(w._actor) and w._actor.action=="idle","real C3 configured at spawn")
		var cw=w.size*0.5+(w._xy(w._entry)-w._camera)*w._camera_scale()
		var click:=InputEventMouseButton.new();click.position=cw;click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
		w._gui_input(click)
		w._process(0.03)
		check(w.state().steps_left>0 and w._actor.action=="walk","click portal starts real walking clip")
		for i in 180:
			w._process(0.1)
			if w.state().engaged:break
		check(w.state().engaged and w._actor.action=="idle","clicked portal arrived, returned to idle")
		w.resume_world()
		var key:=InputEventKey.new();key.pressed=true;key.keycode=KEY_E
		w._unhandled_key_input(key)
		check(w.state().engaged,"real E handler triggers again on explicit request")
		w.resume_world()
		key.keycode=KEY_TAB
		w._unhandled_key_input(key)
		check(w.state().avatar=="player_0003" and w._actor.action=="idle","second actor source by Tab")
		key.keycode=KEY_M;w._unhandled_key_input(key)
		check(w._mini,"M toggles original minimap")
		var wheel:=InputEventMouseButton.new();wheel.button_index=MOUSE_BUTTON_WHEEL_UP;wheel.pressed=true
		var old_zoom:float=w.state().zoom
		w._gui_input(wheel)
		check(w.state().zoom>old_zoom,"wheel camera zoom")
		w.set_avatar_enabled(false)
		if opts.size()>1:
			w.set_supplement_root(opts[1])
			w.switch_map("bamboo")
			print("BAMBOO_SUPPLEMENT ",JSON.stringify(w.state()))
			check(w.state().tile_present==120 and w.state().supplement_files==60,"source-exact log for 60 companion DDS")
	if failures.is_empty():print("WORLD_PASS")
	else:print("WORLD_FAILURES ",failures)
	root.remove_child(w);w.free()
	quit(0 if failures.is_empty() else 1)
