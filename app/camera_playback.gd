extends Window
## Explicit in-battle replay of the scenery. Never owns a combat clock, fighter, or save.
const Track=preload("res://fx/source_camera_track.gd")
var db=Track.new()
var pane:SubViewport
var spatial:Node3D
var cam:Camera3D
var info:Label
var clock_line:Label
var chooser:OptionButton
var state={}
var elapsed:=0.0
var playing:=false
var tmp_scene_count:=0
var ready_source:=false
var extra_choices:Array=[]
func _ready():
	title="原战场镜头 · 本机回看";transient=true;exclusive=true;visible=false;size=Vector2i(600,395);min_size=Vector2i(400,285);close_requested.connect(_close)
	var bg=ColorRect.new();bg.color=Color("#152124");add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v=VBoxContainer.new();bg.add_child(v);v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bar=HBoxContainer.new();v.add_child(bar)
	chooser=OptionButton.new();chooser.custom_minimum_size.x=173;chooser.fit_to_longest_item=false;chooser.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.add_child(chooser)
	for t in ["入场 · 路线一","入场 · 路线二","御剑术 · 发招","御剑术 · 受击"]:chooser.add_item(t)
	chooser.item_selected.connect(start)
	for caption in ["重播","返回战斗"]:
		var b=Button.new();b.text=caption;bar.add_child(b)
		b.pressed.connect(replay if caption=="重播" else _close)
	var view=SubViewportContainer.new();view.stretch=true;view.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(view)
	pane=SubViewport.new();pane.own_world_3d=true;pane.render_target_update_mode=SubViewport.UPDATE_DISABLED;view.add_child(pane)
	spatial=Node3D.new();pane.add_child(spatial);cam=Camera3D.new();cam.near=1;cam.far=15000;spatial.add_child(cam);cam.current=true
	clock_line=Label.new();v.add_child(clock_line);info=Label.new();info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_child(info)
func inspect(path:String,stage,actions:Array=[])->void:
	_close();ready_source=false
	for c in spatial.get_children():
		if c!=cam:spatial.remove_child(c);c.queue_free()
	tmp_scene_count=0
	if is_instance_valid(stage) and is_instance_valid(stage.arena_vp) and stage.arena_vp.get_child_count()==1:
		for item in stage.arena_vp.get_child(0).get_children():
			if item is MeshInstance3D and item.mesh!=null and item.material_override!=null:
				var copy=MeshInstance3D.new();copy.mesh=item.mesh;copy.material_override=item.material_override;copy.transform=item.transform;spatial.add_child(copy);tmp_scene_count+=1
	var r=db.open(path);ready_source=r.ok and tmp_scene_count==2
	chooser.clear();extra_choices.clear()
	for t in ["入场 · 路线一","入场 · 路线二","御剑术 · 发招（源）","御剑术 · 受击（源）"]:chooser.add_item(t)
	if r.ok:
		extra_choices=db.skill_choices(actions)
		for c in extra_choices:
			var label="%s %d阶 · 原列%d/分支%d"%[c.name,c.rank,c.source_phase,c.source_variant]
			if not c.ok:label+="（缺/歧义）"
			elif not c.castable_now:label+="（当前不可施）"
			chooser.add_item(label)
		# A raw source file preview is separate from a skill/variant binding.
		# Exact table-listed files only; never resolves an ambiguous mapping.
		for path_ in db.raw_files():
			extra_choices.append({"raw_file":path_})
			chooser.add_item("原EC文件 · "+str(path_).get_file()+"（非技能绑定）")
	chooser.select(0);popup_centered_clamped(Vector2i(680,450),.9)
	if not ready_source:spatial.visible=false;pane.render_target_update_mode=SubViewport.UPDATE_ONCE;clock_line.text="未播放";info.text=r.why if not r.ok else "当前原战场的两层模型或贴图不全，不用代用品。";return
	start(0)
func start(i:int):
	if not ready_source:return
	if i<0 or i>=4+extra_choices.size():return
	if i<4:state=db.pick(i)
	else:
		var c=extra_choices[i-4]
		state=db.raw_file(str(c.raw_file)) if c.has("raw_file") else db.skill_route(c.id,c.rank,c.source_phase,c.source_variant)
	elapsed=0.;playing=false
	if not state.ok:pane.render_target_update_mode=SubViewport.UPDATE_DISABLED;clock_line.text="本项没有播放";info.text=state.why;spatial.visible=false;pane.render_target_update_mode=SubViewport.UPDATE_ONCE;return
	spatial.visible=true;info.text="只回看当前战场的原模型、贴图和镜头采样；不演算人物站位。投影方式为单机解释，不会花法力或推进回合。"
	if state.get("source_raw_file",false):info.text="单独原文件："+str(state.path)+"；不是原技能/分支绑定。\n"+info.text
	if state.has("skill_id"):info.text="%s 第%d阶 · %s · %s · 原分支%d\n"%[state.skill_id,state.rank,state.source_field,state.route,state.source_variant]+info.text
	pose(0.);playing=state.ms>0
	pane.render_target_update_mode=SubViewport.UPDATE_ALWAYS if playing else SubViewport.UPDATE_ONCE
func pose(ms:float):
	var a=Track.at(state.frames,ms)
	cam.fov=a.lens
	var d:Vector3=a.focus-a.eye
	cam.look_at_from_position(a.eye,a.focus,Vector3.FORWARD if absf(d.normalized().dot(Vector3.UP))>.999 else Vector3.UP)
	clock_line.text="%s  ·  %d 帧  ·  %.2f / %.2f 秒"%[str(state.path).get_file(),state.frames.size(),ms/1000.,state.ms/1000.]
func replay():start(chooser.selected)
func _process(dt):
	if not visible or not playing:return
	elapsed=minf(elapsed+dt*1000.,state.ms);pose(elapsed)
	if elapsed>=state.ms:playing=false;pane.render_target_update_mode=SubViewport.UPDATE_ONCE
func _close():
	playing=false;hide()
	if is_instance_valid(pane):pane.render_target_update_mode=SubViewport.UPDATE_DISABLED
