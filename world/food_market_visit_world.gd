extends "res://world/kx_world.gd"
## No native arrival, encounter, source gate, journal or story controller attached here.
var trip
var window
func bind_visit(route,origin,dialog)->bool:
	trip=route;window=dialog;_root=route.source;_extra=route.supplement;_available=PackedStringArray([route.town.physical])
	_avatar_enabled=origin._avatar_enabled;_avatar_index=origin._avatar_index;_actor_keys=origin._actor_keys.duplicate()
	if origin._formal_appearance:set_actor_hands(_root,origin._right_hand_modes)
	if is_instance_valid(_daylight):_daylight.configure(_root)
	if not _install_map(route.town.physical,route.landing,"",route.destination.raw.duplicate(true),Callable(),route.destination.reader):return false
	set_fullscreen_hud(true);_poi_button.hide();_poi_talk.hide();return not is_instance_valid(sword_flight)
func market_visitor_domain()->String:return str(trip.seller.domain) if trip!=null and trip.phase=="away" and is_instance_valid(window) and window.visible else ""
func market_visitor_shop()->String:return str(trip.seller.id) if market_visitor_domain()!="" else ""
func has_local_encounter()->bool:return false
func approach_encounter()->bool:return false
func jump_to_cell(_goal:Vector2i)->bool:return false
func use_source_gate()->bool:return false
func prepare_source_gate(_l:String,_k:String)->bool:return false
func navigate_source_quest(_l:String,_n:String,_c:Vector2i)->bool:return false
func can_talk_source_quest(_allow:bool=true)->bool:return false
func source_shop_dialogue(_l:String,_n:String,_c:Vector2i)->bool:return false
func open_poi_view()->void:pass
func request_source_quest()->bool:return is_instance_valid(window) and window.open_counter()
func _unhandled_key_input(ev:InputEvent)->void:
	if not is_visible_in_tree() or not ev is InputEventKey or ev.echo or not ev.pressed or _merchant_open():return
	if ev.keycode==KEY_F:request_source_quest();get_viewport().set_input_as_handled()
func _draw()->void:
	super._draw()
	if trip and trip.phase=="away" and not _m.is_empty():
		var foot=_plane.position+_xy(Vector2i(int(trip.seller.cell[0]),int(trip.seller.cell[1])))*_camera_scale()
		draw_circle(foot,7,Color("#f4c562"));draw_string(ThemeDB.fallback_font,foot+Vector2(9,-7),trip.seller.title,-1,-1,15,Color("#ffefbb"))
