extends Control
## Entirely transient flight. Saves only the last physically reachable, legal cell under the traveller.
const Art=preload("res://app/breeder_art.gd")
const Source=preload("res://world/sword_flight_catalog.gd")
var data=Source.new();var h;var w;var hud;var button;var veil=Control.new();var note=Label.new();var land=Button.new()
var trail:Array[Vector2]=[]
var active=false;var expires=0;var next_flight=0;var proof={};var last_reason="";var target=Vector2i(-1,-1);var safe=Vector2i(-1,-1);var elapsed=0.;var last_cell=Vector2i(-1,-1);var blocked_crossed=0;var returning=false
func setup(app,world,bar):
	h=app;w=world;hud=bar;name="SwordFlight";mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	data.load_from(w);button=Art.control(w._root,"Main_GrikFlyBtn","data/interface/main/grikflybtn","御剑 [F8]");add_child(button);button.size=Vector2(48,28);button.pressed.connect(toggle);button.tooltip_text="蜀山御剑飞行 [F8]（先装备宝剑）"
	add_child(veil);veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);veil.mouse_filter=MOUSE_FILTER_STOP;veil.gui_input.connect(pointer);veil.hide()
	veil.add_child(note);note.mouse_filter=MOUSE_FILTER_IGNORE;note.add_theme_constant_override("outline_size",4);note.position=Vector2(20,56);veil.add_child(land);land.text="落地 [F8]";land.position=Vector2(20,82);land.pressed.connect(toggle)
	resized.connect(place);place()
func place():
	if is_instance_valid(button):button.position=Vector2(maxf(10,size.x-163),116)
func reject(s:String)->bool:
	last_reason=s;w.notice.emit(s);return false
func toggle()->bool:
	if active:return finish(false)
	if h.screen!="world" or not is_instance_valid(w) or h.world_view!=w:return false
	if Time.get_ticks_msec()<next_flight:return reject("稍后可再次御剑。")
	if (is_instance_valid(hud.field_keys) and hud.field_keys.win.visible) or (is_instance_valid(hud.emotes) and hud.emotes.win.visible) or hud.drawer.visible:return reject("请先关闭当前窗口。")
	var d=data.ready(h,w);if not d.ok:return reject(d.why)
	if not w._actor.play_source_action(760):return reject("原剑姿未播放，不起飞。")
	trail.clear();active=true;proof=d;safe=w._cell;last_cell=w._cell;blocked_crossed=0;elapsed=0.;returning=false;target=Vector2i(-1,-1);expires=Time.get_ticks_msec()+int(d.duration)*1000
	w._occupied=true;w._actor.playing=false;w._actor.inspect_frame(0);move_to_front();veil.show();last_reason="已御剑。";w.notice.emit(last_reason);caption();return true
func caption():
	note.text="御剑飞行 · %d 秒  |  点击地图移动；原可走格按 F8 落地%s"%[maxi(0,ceili((expires-Time.get_ticks_msec())/1000.)),"  ·  聚气耗尽，正在返回最近安全格" if returning else ""]
func pointer(e:InputEvent):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		set_target(w._inverse(w._camera+(e.position-size*.5)/w._camera_scale()));veil.accept_event()
func path_known(c:Vector2i)->bool:
	var from:Vector2=w._feet;var to:Vector2=w._xy(c)
	if not data.tile(w,c):return false
	var n=ceili(from.distance_to(to)/8.)
	for i in range(1,n+1):
		var at=from.lerp(to,i/float(n))
		if not data.tile(w,w._inverse(at)) or not data.ground.known_ground(w,at):return false
	return true
func set_target(c:Vector2i)->bool:
	if not active or returning:return false
	if not path_known(c):return reject("不飞入图外或缺少原地面的区域。")
	target=c;return true
func finish(forced:bool)->bool:
	if not active:return false
	var at:Vector2i=w._inverse(w._feet)
	if not forced and (not w._valid(at) or not data.tile(w,at)):return reject("当前位置不能落地；请飞到可走地面。")
	var dest=safe if forced else at
	w._cell=dest;w._feet=w._xy(dest);w._occupied=false;w._walk=false;w._actor.set_action("idle");w._actor.playing=true;w._actor.set_facing(w._face)
	active=false;returning=false;target=Vector2i(-1,-1);veil.hide();next_flight=Time.get_ticks_msec()+int(data.cfg.cooldown_seconds)*1000;w._update_view();last_reason="已在原可通行格落地。";w.notice.emit(last_reason);return true
func step(dt:float):
	if not active:return
	if Time.get_ticks_msec()>=expires and not returning:
		returning=true;target=Vector2i(-1,-1)
	if not returning and target.x<0:
		var vec=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		vec+=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
		if vec.length_squared()>.01:
			var at:Vector2=w._feet+vec.normalized()*48.;set_target(w._inverse(at))
	var t=clampf(dt,0.,.15);elapsed+=t
	if returning:
		var budget=float(data.cfg.speed_px_s)*t
		while budget>0:
			var fallback:Vector2=trail[-1] if not trail.is_empty() else w._xy(safe)
			var dist:float=w._feet.distance_to(fallback)
			w._feet=w._feet.move_toward(fallback,budget);budget-=dist
			if not w._feet.is_equal_approx(fallback):break
			if trail.is_empty():finish(true);return
			trail.pop_back()
	elif target.x>=0:
		var dest:Vector2=w._xy(target);var distance=float(data.cfg.speed_px_s)*t
		var pos:Vector2=w._feet.move_toward(dest,distance);var delta=pos-w._feet
		if absf(delta.x)>.1:w._face=1 if delta.x>0 else -1
		var prev:Vector2=w._feet;w._feet=pos
		var curr:Vector2i=w._inverse(pos)
		if curr!=last_cell and not w._valid(curr):blocked_crossed+=1
		last_cell=curr
		# Only advance the recovery anchor when the cell beneath has a valid centre and its terrain is present.
		if w._valid(curr) and data.tile(w,curr):safe=curr;trail.clear()
		elif trail.is_empty() or trail[-1].distance_to(prev)>=4.:
			trail.append(prev)
			if trail.size()>=65536:returning=true;target=Vector2i(-1,-1)
		if pos.is_equal_approx(dest):
			target=Vector2i(-1,-1)
			if returning:finish(true);return
	w._actor.set_facing(w._face)
	var frame=posmod(int(elapsed*w._actor.FPS),proof.pose.frames)
	if frame!=w._actor._last_frame:w._actor._apply_frame(frame)
	caption();w._update_view()
