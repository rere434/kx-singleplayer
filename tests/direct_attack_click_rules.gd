extends SceneTree
const Click=preload("res://app/direct_attack_click.gd")
class MiniSim:
	var actor="hero1";var result="";var round_no=1;var pos=0;var battle_id="mouse-fixture"
	var units={"hero1":{"id":"hero1","side":"ally","hp":18},"enemy1":{"id":"enemy1","side":"enemy","hp":9},"enemy2":{"id":"enemy2","side":"enemy","hp":9}}
	func targets(_id):return ["enemy1","enemy2"]
	func actions():return [{"id":"attack","enabled":true}]
class Hud extends Node:
	var modes="order";var cast_lock=false;var chosen="";var wild_capture=null
class MiniHost extends Node:
	var sim=MiniSim.new();var screen="battle";var stage;var hud;var automated=false;var blocked=false;var hits=[]
	func battle_presentation_blocked():return blocked
	func pick_battle_command(k):hud.modes="aim";hud.chosen=k
	func on_arena_target(k):hits.append(k);sim.pos+=1;hud.modes="order";hud.chosen=""
class MiniArena extends Control:
	var driver
	func _target_at(pt:Vector2)->String:
		if Rect2(40,40,36,36).has_point(pt):return "enemy1"
		if Rect2(99,49,36,36).has_point(pt):return "enemy2"
		return ""
	func _gui_input(ev):
		if driver!=null and driver.arena_event(ev):accept_event()
func _initialize():call_deferred("go")
func event(pt:Vector2,action:int,shift=false):
	var ev
	if action==0:
		ev=InputEventMouseMotion.new();ev.position=pt;ev.global_position=pt
	else:
		ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=action>0;ev.position=pt;ev.global_position=pt;ev.shift_pressed=shift
	root.push_input(ev,true)
	await process_frame
func go():
	root.size=Vector2i(360,260);root.gui_disable_input=false;root.notify_mouse_entered()
	var h=MiniHost.new();root.add_child(h);var a=MiniArena.new();a.size=root.size;a.mouse_filter=Control.MOUSE_FILTER_STOP;h.add_child(a);h.stage=a
	var hud=Hud.new();h.add_child(hud);h.hud=hud;var d=Click.new();a.add_child(d);d.setup(h,a,hud);a.driver=d
	await process_frame;await process_frame
	var p=Vector2(55,52);var other=Vector2(110,60);var flags=[]
	await event(p,0);flags.append(h.hits.is_empty())
	await event(p,1);flags.append(not d.held.is_empty() and h.hits.is_empty())
	await event(p,-1);flags.append(h.hits==["enemy1"] and d.confirmed==1)
	await event(p,-1);flags.append(h.hits.size()==1)
	await event(p,1);await event(other,0);await event(p,0);await event(p,-1);flags.append(h.hits.size()==1)
	await event(p,1);await event(other,-1);flags.append(h.hits.size()==1)
	await event(p,1,true);await event(p,-1,true);flags.append(h.hits.size()==1)
	h.automated=true;await event(p,1);await event(p,-1);h.automated=false;flags.append(h.hits.size()==1)
	h.blocked=true;await event(p,1);await event(p,-1);h.blocked=false;flags.append(h.hits.size()==1)
	hud.modes="aim";await event(p,1);await event(p,-1);hud.modes="order";flags.append(h.hits.size()==1)
	await event(p,1);h.sim.units.enemy1=h.sim.units.enemy1.duplicate(true);await event(p,-1);flags.append(h.hits.size()==1)
	await event(p,1);h.sim.round_no+=1;await event(p,-1);flags.append(h.hits.size()==1)
	await event(p,1);await event(Vector2(390,300),-1);flags.append(h.hits.size()==1)
	await event(p,0);await event(p,1);d._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT);await event(p,-1);flags.append(h.hits.size()==1)
	flags.append(d.begin(p,true));d.process_capture_move(p+Vector2(24,32));flags.append(not d.capture_short("enemy1",p) and h.hits.size()==1)
	flags.append(d.begin(p,true) and d.capture_short("enemy1",p) and h.hits.size()==2)
	d.config.enabled=false;await event(p,1);await event(p,-1);flags.append(h.hits.size()==2)
	flags.append(Click.options({"tap_slop_px":18}).is_empty());flags.append(Click.options({"timeout_ms":0}).is_empty());flags.append(Click.options({"enabled":true}).enabled)
	var bad=[]
	for i in flags.size():
		if not flags[i]:bad.append(i)
	print("DIRECT_ATTACK_VIEWPORT ",JSON.stringify({"passed":flags.size()-bad.size(),"failures":bad,"hits":h.hits}));h.free();quit(0 if bad.is_empty() else 1)
