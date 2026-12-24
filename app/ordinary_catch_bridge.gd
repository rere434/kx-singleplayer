extends Node
const AutoCap=preload("res://game/auto_capture_policy.gd")
const Orders=preload("res://game/auto_orders.gd")
var auto_attempts:=0
var h;var hud;var sys;var armed=false;var quoted="";var response={}
func setup(host,controls,backend):
	h=host;hud=controls;sys=backend;name="OrdinaryCapture"
	var tug=preload("res://app/capture_tug.gd").new();h.stage.add_child(tug);tug.setup(self,h.stage,h.source)
func valid_scope()->bool:
	var common=h.screen=="battle" and h.stage==hud.get_parent() and not h.training and h.sparring_backup.is_empty() and h.hunt_session.is_empty() and not h.field_previous.is_empty() and not h.journey.summary().battle_bound and h.sim==sys.sim and h.source==sys.source
	if not common:return false
	if sys.has_method("school_scope"):return h.field_previous.get("school_park",{}).get("ticket")==sys.school_scope()
	return not h.field_previous.get("custom",false)
func valid()->bool:return valid_scope() and not h.automated
func auto_catalog()->Dictionary:
	return AutoCap.catalog(sys) if valid_scope() and Orders.rules().get("enabled",false) else {}
func auto_capture(requested:Array)->Dictionary:
	if not valid_scope() or not h.automated or not Orders.rules().get("enabled",false) or h.battle_presentation_blocked() or hud.cast_lock:return {}
	var chosen=AutoCap.choose_slot(sys,requested,auto_attempts)
	if chosen=="":return {}
	# Same backend and the same current action ticket used for a real click.
	response=sys.attempt(chosen,sys.ticket())
	if response.get("ok",false):
		auto_attempts+=1;armed=false;quoted=""
	return response
func available()->bool:return valid() and not sys.choices().is_empty()
func choose():
	if not available() or h.battle_presentation_blocked() or hud.cast_lock:return
	hud.open_mode("catch");armed=true;quoted=sys.ticket();h.stage.show_legal_targets(sys.choices());h.stage.highlight_target("")
	var tug=h.stage.get_node_or_null("CaptureTug")
	var message="点选亮圈野宠或在名单中选择。"+("" if sys.has_method("quota_message") else "失败只花本回合，不扣物品。")
	if tug!=null and tug.available():message="点选亮圈野宠，或按住它往右下拖，松开尝试。Esc或往别处拖可取消。"
	if sys.has_method("quota_message"):message+=" "+sys.quota_message()
	h.tell(message)
	for id in sys.choices():
		var u:Dictionary=h.sim.units[id];hud.menu_button("%s  %s%%"%[u.name,str(float(sys.chance(u))/100.0)]+(" · 辅捕%.1f%%"%(float(sys.assist_bp())/100.) if sys.assist_bp()>0 else ""),aim.bind(id),"键盘备用，与点击场上同一目标相同")
	hud.layout()
func aim(id:String)->bool:
	if not armed or hud.modes!="catch":return false
	if not valid() or h.battle_presentation_blocked() or hud.cast_lock:return true
	if not id in sys.choices():h.tell("此目标不能收服；未消耗行动。");return true
	response=sys.attempt(id,quoted);h.handle_turn(response)
	if response.get("ok",false):armed=false;quoted=""
	return true
