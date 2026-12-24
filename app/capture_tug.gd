extends Node2D
## Optional original input path over the *existing* battle command. No second RNG, rewards or capturable IDs.
const Safe=preload("res://runtime/local_path.gd")
const Cursor=preload("res://app/capture_source_cursor.gd")
const CLUE="战斗中按住鼠标左键往右下拖动可以直接捕抓怪物。"
const GBK_HEX="d5bdb6b7d6d0b0b4d7a1caf3b1ead7f3bcfccdf9d3d2cfc2cdcfb6afbfc9d2d4d6b1bdd3b2b6d7a5b9d6ceefa1a3"
const CFG="res://rules/capture_tug.json"
const OVER="user://capture_tug.local.json"
static func valid_config(c:Dictionary)->bool:
	return c.size()==4 and c.get("enabled") is bool and preload("res://game/role_creation.gd")._exact_int(c.get("travel_permille"),25,120) and preload("res://game/role_creation.gd")._exact_int(c.get("axis_min_pct"),20,70) and preload("res://game/role_creation.gd")._exact_int(c.get("tap_slop_px"),2,12)
static func config()->Dictionary:
	var dir=DirAccess.open("user://");if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	var base=JSON.parse_string(FileAccess.get_file_as_string(CFG));if not base is Dictionary or not valid_config(base):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>2048:return {}
		var raw=f.get_as_text();var patch=JSON.parse_string(raw);if not patch is Dictionary or patch.is_empty():return {}
		for k in patch:
			if not base.has(k) or raw.count('"'+str(k)+'"')!=1:return {}
			base[k]=patch[k]
	return base if valid_config(base) else {}
var last_cursor_tick=-1;var cfg={};var bridge;var arena;var source_verified=false;var held="";var origin=Vector2.ZERO;var pos=Vector2.ZERO;var peak=0.;var mode="";var token="";var threshold=32.;var state="idle";var issue=0
func setup(b,a,path:String):
	bridge=b;arena=a;name="CaptureTug";z_index=24;cfg=config();source_verified=verify(path)
static func verify(path:String)->bool:
	var p=Safe.file(path,"ini/reminder.dat");if p=="":return false
	var f=FileAccess.open(p,FileAccess.READ);if f==null or f.get_length()>65536:return false
	var bytes=f.get_buffer(f.get_length());if bytes.has(0):return false
	var inside=false;var section=0;var list=[]
	for ln in bytes.get_string_from_ascii().split("\n",false):
		var l=ln.strip_edges()
		if l.begins_with("["):inside=l.to_lower()=="[reminder]";section+=1 if inside else 0
		elif inside and l.to_lower().begins_with("r10="):list.append(l.substr(4))
	return section==1 and list.size()==1 and list[0] in [GBK_HEX.hex_decode().get_string_from_ascii(),CLUE.to_utf8_buffer().get_string_from_ascii()]
func available()->bool:
	return source_verified and cfg.get("enabled",false) and is_instance_valid(arena) and is_instance_valid(bridge) and bridge.is_inside_tree() and bridge.valid() and not bridge.h.battle_presentation_blocked() and not bridge.hud.cast_lock and bridge.hud.modes in ["order","catch"]
func held_valid()->bool:
	return available() and held!="" and bridge.hud.modes==mode and bridge.sys.ticket()==token and held in bridge.sys.choices()
func strong(d:Vector2)->bool:
	# Source says down/right, not a specific destination tile, hold duration, or tug RNG.
	return d.x>=threshold*float(cfg.axis_min_pct)/100. and d.y>=threshold*float(cfg.axis_min_pct)/100. and d.length()>=threshold
func begin(at:Vector2)->bool:
	if held!="" or not available():return false
	var target=arena._target_at(at);if target=="" or target not in bridge.sys.choices():return false
	held=target;origin=at;pos=at;peak=0.;mode=bridge.hud.modes;token=bridge.sys.ticket();state="held";threshold=clampf(minf(arena.size.x,arena.size.y)*float(cfg.travel_permille)/1000.,16.,96.);queue_redraw();return true
func move_to(at:Vector2):
	if held=="":return
	if not held_valid() or not Rect2(Vector2.ZERO,arena.size).has_point(at):clear("cancelled");return
	var tap=arena.get_node_or_null("DirectAttackClick")
	if tap!=null:tap.process_capture_move(at)
	pos=at;var d=at-origin;peak=maxf(peak,d.length());state="release" if strong(d) else "drag" if peak>float(cfg.tap_slop_px) else "held";queue_redraw()
func release(at:Vector2,modified:=false):
	if held=="":return
	move_to(at);if held=="":return
	var id=held;var prev=mode;var is_tap=peak<=float(cfg.get("tap_slop_px",5)) and arena._target_at(at)==id;var accepted=strong(pos-origin)
	clear("released" if accepted or is_tap else "cancelled")
	if is_tap and prev=="order":
		var short_click=arena.get_node_or_null("DirectAttackClick")
		if short_click!=null:
			if modified:short_click.capture_cancel()
			elif short_click.capture_short(id,at):return
		arena.target_picked.emit(id);return
	if not accepted and not (is_tap and prev=="catch"):return
	if prev=="order":bridge.choose()
	if bridge.armed and bridge.hud.modes=="catch" and id in bridge.sys.choices():issue+=1;bridge.aim(id)
func clear(reason:String):
	if reason!="released" and is_instance_valid(arena):
		var tap=arena.get_node_or_null("DirectAttackClick")
		if tap!=null:tap.capture_cancel()
	held="";token="";mode="";peak=0.;state=reason;queue_redraw()
func arena_event(ev:InputEvent)->bool:
	if ev is InputEventMouseButton:
		if ev.button_index==MOUSE_BUTTON_RIGHT and ev.pressed and held!="":clear("cancelled");return true
		if ev.button_index!=MOUSE_BUTTON_LEFT:return false
		if ev.pressed:return begin(ev.position)
		if held!="":release(ev.position,ev.alt_pressed or ev.meta_pressed or ev.ctrl_pressed or ev.shift_pressed);return true
	elif ev is InputEventMouseMotion and held!="":move_to(ev.position);return true
	return false
func _input(ev:InputEvent):
	# A press begins only in _gui_input. While held, release can land over the side panel or outside.
	if held=="" or not is_instance_valid(arena):return
	if ev is InputEventKey and ev.pressed and ev.keycode==KEY_ESCAPE:clear("cancelled");get_viewport().set_input_as_handled();return
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_RIGHT and ev.pressed:clear("cancelled");get_viewport().set_input_as_handled();return
	if ev is InputEventMouseMotion or (ev is InputEventMouseButton and not ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT):
		var local=arena.get_global_transform_with_canvas().affine_inverse()*ev.position
		if ev is InputEventMouseMotion:move_to(local)
		else:
			var over=get_viewport().gui_get_hovered_control()
			if over!=null and over!=arena:clear("cancelled")
			else:release(local,ev.alt_pressed or ev.meta_pressed or ev.ctrl_pressed or ev.shift_pressed)
		get_viewport().set_input_as_handled()
func _process(_dt):
	if held=="":return
	if not held_valid():clear("cancelled");return
	var tick=int(Time.get_ticks_msec()/120)%3
	if peak>float(cfg.tap_slop_px) and last_cursor_tick!=tick:last_cursor_tick=tick;queue_redraw()
func _notification(n:int):
	if held!="" and (n in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_MOUSE_EXIT] or (n==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree())):clear("cancelled")
func _draw():
	if held=="" or peak<=float(cfg.get("tap_slop_px",5)) or not is_instance_valid(arena):return
	var from:Vector2=arena._chest(held);var good=strong(pos-origin);var c=Color("#eec069") if good else Color("#e0cc9d")
	# Thin line is local gesture feedback, not a reconstructed mesh or a real horse carriage.
	draw_line(from,pos,Color(0.12,0.09,0.07,0.8),3.,true);draw_line(from,pos,c,1.,true)
	var cur=bridge.hud.get_node_or_null("CaptureSourceCursor")
	if cur!=null and cur.sprites.size()==3:draw_texture(cur.sprites[int(Time.get_ticks_msec()/120)%3],pos-Cursor.HOT)
	else:draw_arc(pos,5,0,TAU,16,c,1.3,true)
