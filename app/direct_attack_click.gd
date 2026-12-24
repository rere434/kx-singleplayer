extends Node
## A short down/up gesture, not generic target_picked (also used by armed skills).
## Candidate state retains both actual combatants; a replacement on the same seat cannot inherit the click.
const BASE="res://rules/direct_attack_click.json"
const OVER="user://direct_attack_click.local.json"
const Role=preload("res://game/role_creation.gd")
var host;var arena;var hud;var config={}
var held={};var confirmed=0
static func options(overlay=null)->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=4 or p.get("schema")!="kx.direct-attack-click/1":return {}
	p.erase("schema");var q=overlay
	if q==null:
		q={}
		if FileAccess.file_exists(OVER):
			var f=FileAccess.open(OVER,FileAccess.READ)
			if f==null or f.get_length()>4096:return {}
			q=JSON.parse_string(f.get_as_text())
	if not q is Dictionary:return {}
	for k in q:
		if not p.has(k):return {}
		p[k]=q[k]
	return p if p.get("enabled") is bool and Role._exact_int(p.get("tap_slop_px"),1,16) and Role._exact_int(p.get("timeout_ms"),100,3000) else {}
func setup(h,a,b):
	host=h;arena=a;hud=b;config=options()
func cancel():
	held={}
func active()->bool:
	if not config.get("enabled",false) or not is_instance_valid(host) or not is_instance_valid(arena) or not is_instance_valid(hud) or host.screen!="battle" or host.stage!=arena or host.sim==null or host.automated or host.battle_presentation_blocked() or hud.cast_lock or hud.modes!="order" or host.sim.result!="" or host.sim.actor not in ["hero1","hero2","pet1","pet2"]:return false
	if is_instance_valid(hud.wild_capture) and hud.wild_capture.armed:return false
	var u=host.sim.units.get(host.sim.actor,{})
	if u.get("side")!="ally" or u.get("hp",0)<=0:return false
	for w in host.find_children("*","Window",true,false):
		if w.visible:return false
	return true
func event_allowed(ev:InputEventMouse)->bool:return not ev.alt_pressed and not ev.ctrl_pressed and not ev.meta_pressed and not ev.shift_pressed
func inside(at:Vector2)->bool:return is_instance_valid(arena) and Rect2(Vector2.ZERO,arena.size).has_point(at)
func begin(at:Vector2,external:bool)->bool:
	cancel()
	if not active() or not inside(at):return false
	var target=arena._target_at(at);var s=host.sim
	if target=="" or not target in s.targets("attack") or not s.actions().any(func(row):return row.id=="attack" and row.enabled):return false
	var u=s.units[target]
	if u.get("side")!="enemy" or u.get("hp",0)<=0:return false
	held={"id":target,"by":s.units[s.actor],"to":u,"actor":s.actor,"round":s.round_no,"pos":s.pos,"ticket":s.battle_id,"when":Time.get_ticks_msec(),"at":at,"external":external}
	return true
func legal_release(at:Vector2,id:String,external:bool)->bool:
	if held.is_empty() or not active() or held.external!=external or not inside(at) or at.distance_to(held.at)>float(config.tap_slop_px) or Time.get_ticks_msec()-held.when>int(config.timeout_ms) or arena._target_at(at)!=id or id!=held.id:return false
	var s=host.sim
	return held.ticket==s.battle_id and held.round==s.round_no and held.pos==s.pos and held.actor==s.actor and is_same(held.by,s.units.get(s.actor)) and is_same(held.to,s.units.get(id)) and id in s.targets("attack") and s.actions().any(func(row):return row.id=="attack" and row.enabled)
func finish(at:Vector2,id:String,external:bool)->bool:
	if not legal_release(at,id,external):cancel();return false
	var s=host.sim;var r=s.round_no;var pos=s.pos;var caster=s.actor
	cancel()
	# Use the ordinary registered actions / targets, combat sim, presentation and settlement; never deal a synthetic hit.
	host.pick_battle_command("attack")
	if hud.modes!="aim" or hud.chosen!="attack":return false
	host.on_arena_target(id)
	if s.result!="" or s.round_no!=r or s.pos!=pos or s.actor!=caster:confirmed+=1;return true
	return false
func capture_start(ev:InputEvent,tug):
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and ev.pressed and event_allowed(ev) and tug.mode=="order":begin(ev.position,true)
func capture_short(id:String,at:Vector2)->bool:return finish(at,id,true)
func capture_cancel():
	if held.get("external",false):cancel()
func process_capture_move(at:Vector2):
	if held.get("external",false) and (not inside(at) or at.distance_to(held.at)>float(config.tap_slop_px)):cancel()
func arena_event(ev:InputEvent)->bool:
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and ev.pressed and event_allowed(ev):return begin(ev.position,false)
	return false
func _input(ev:InputEvent):
	if held.is_empty() or not is_instance_valid(arena):return
	if held.external:
		if ev is InputEventKey and ev.pressed or ev is InputEventMouse and not event_allowed(ev):cancel()
		return
	if ev is InputEventKey and ev.pressed or ev is InputEventMouseButton and ev.pressed:
		cancel();return
	if ev is InputEventMouseMotion or ev is InputEventMouseButton and not ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		var at=arena.get_global_transform_with_canvas().affine_inverse()*ev.position
		if not event_allowed(ev) or not inside(at) or at.distance_to(held.at)>float(config.tap_slop_px):cancel();return
		if ev is InputEventMouseButton:
			var over=get_viewport().gui_get_hovered_control()
			if over!=null and over!=arena:cancel();return
			var id=str(held.id);finish(at,id,false);get_viewport().set_input_as_handled()
func _notification(n):
	if n in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_MOUSE_EXIT]:cancel()
