extends Button
## Reusable grid/card Button. Caller owns original cached facts, the actual
## current binding, and the quote/commit action. Hover never calls a model.
## Right mouse is owned once on press; normal unbound controls stay unchanged.
const Card=preload("res://app/slot_detail_card.gd")

## A shop refresh may destroy the pressed Button before release. The short
## viewport-owned gate survives that rebuild and consumes only that owned
## right press's repeated input/release, retiring on release or focus loss.
class RightPressGate extends Node:
	const META_KEY=&"kx_bound_slot_right_press"
	var viewport_owner:Viewport
	var retired:=false
	func _ready()->void:
		process_mode=Node.PROCESS_MODE_ALWAYS
		set_process_input(true)
		var w=get_window()
		if is_instance_valid(w):w.focus_exited.connect(retire,CONNECT_ONE_SHOT)
	func _input(ev:InputEvent)->void:
		if retired or not ev is InputEventMouseButton or ev.button_index!=MOUSE_BUTTON_RIGHT:return
		if is_instance_valid(viewport_owner):viewport_owner.set_input_as_handled()
		if not ev.pressed:retire()
	func _remove_meta()->void:
		if is_instance_valid(viewport_owner) and viewport_owner.has_meta(META_KEY) and viewport_owner.get_meta(META_KEY)==self:
			viewport_owner.remove_meta(META_KEY)
	func retire()->void:
		if retired:return
		retired=true;set_process_input(false);_remove_meta()
		if not is_queued_for_deletion():queue_free()
	func _exit_tree()->void:_remove_meta()

var _detail_payload:Dictionary={}
var _slot_binding:Dictionary={}
var _right_action:=Callable()
var _binding_revision:=0
func _init()->void:gui_input.connect(dispatch_right)

## The payload and binding are snapshots of this current visible cell. On
## every refresh use bind_slot again (even empty). Must not pass a transaction
## from hover. right_action receives a copy of the stable caller-specified
## binding, then must recheck live ownership / id / uid / page and quote+commit.
func bind_slot(payload:Dictionary,binding:Dictionary={},right_action:Callable=Callable())->int:
	_detail_payload=payload.duplicate(true);_slot_binding=binding.duplicate(true)
	_right_action=right_action;_binding_revision+=1
	var t=str(_detail_payload.get("title",""))
	if t=="" and not _detail_payload.is_empty():t=str(_detail_payload.get("subtitle","物品详情"))
	tooltip_text=Card.safe_text(t,120)
	return _binding_revision
func clear_slot()->void:bind_slot({})
func binding_snapshot()->Dictionary:return _slot_binding.duplicate(true)
func binding_revision()->int:return _binding_revision
func detail_snapshot()->Dictionary:return _detail_payload.duplicate(true)

func _make_custom_tooltip(for_text:String)->Object:
	var data=_detail_payload.duplicate(true)
	if not data.get("icon") is Texture2D and icon!=null:data.icon=icon
	return Card.make(data,for_text,get_theme_default_font())

## Also the one callable event path for UI guards. Actual viewport GUI input
## dispatches this via the normal gui_input signal, not a separate test action.
func dispatch_right(ev:InputEvent)->bool:
	if not ev is InputEventMouseButton or ev.button_index!=MOUSE_BUTTON_RIGHT or not is_inside_tree():return false
	var vp=get_viewport()
	if vp==null:return false
	var current=vp.get_meta(RightPressGate.META_KEY) if vp.has_meta(RightPressGate.META_KEY) else null
	if current is RightPressGate and is_instance_valid(current) and not current.retired:
		accept_event()
		if not ev.pressed:current.retire()
		return true
	if not ev.pressed or _slot_binding.is_empty() or not _right_action.is_valid():return false
	# Accept before the action: it can synchronously rebuild the entire shelf.
	accept_event()
	var gate=RightPressGate.new();gate.name="BoundSlotRightPress";gate.viewport_owner=vp
	vp.set_meta(RightPressGate.META_KEY,gate);vp.add_child(gate)
	# A bound but disabled slot must not send its right press to the map.
	if disabled:return true
	var action=_right_action;var binding=_slot_binding.duplicate(true)
	action.call(binding)
	return true
