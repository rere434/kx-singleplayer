extends Window
## A checked shopping excursion, separate from the native story world and from its logical-domain save.
const Trip=preload("res://game/food_market_trip.gd")
const Visit=preload("res://world/food_market_visit_world.gd")
const Counter=preload("res://app/cooking_market_counter.gd")
var plan=Trip.new()
var w
var p:Dictionary
var slot_check:Callable
var persist:Callable
var source=""
var actor_reader:Callable
var visitor
var counter
var status=Label.new()
var go=Button.new()
var back=Button.new()
var walk=Button.new()
var trade=Button.new()
var field=MarginContainer.new()
var old_mode=Node.PROCESS_MODE_INHERIT
var frozen=false
var departure_failed=false
var ready_ui=false
func show_for(origin,profile:Dictionary,root_path:String,shop:String,session:Callable,writer:Callable)->bool:
	w=origin;p=profile;source=root_path;slot_check=session;persist=writer
	name="FoodMarketTrip";size=Vector2i(820,570);min_size=Vector2i(520,380);title="本机采购行程";transient=true;exclusive=true;process_mode=Node.PROCESS_MODE_ALWAYS
	var margin=MarginContainer.new();add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,10)
	var col=VBoxContainer.new();margin.add_child(col);field.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(field);col.add_child(status);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row=HBoxContainer.new();col.add_child(row)
	for b in [go,walk,trade,back]:row.add_child(b)
	go.text="确认出发";go.disabled=true;go.pressed.connect(depart)
	walk.text="步行到柜台";walk.hide();walk.pressed.connect(walk_to_shop)
	trade.text="交谈 [F]";trade.hide();trade.pressed.connect(open_counter)
	back.text="取消";back.pressed.connect(leave);close_requested.connect(leave)
	if not valid_session():plan.stop("人物已离开原存档，未出发。")
	else:plan.open(w,p,source,shop)
	status.text=plan.message;popup_centered_clamped(size,.93);return plan.phase=="checking"
func valid_session()->bool:return slot_check.is_valid() and bool(slot_check.call()) and persist.is_valid() and is_instance_valid(w) and not w.is_queued_for_deletion()
func _process(_dt):
	if plan.phase=="checking":
		plan.step();status.text=plan.message
		go.disabled=plan.phase!="prepared"
func depart():
	if plan.phase!="prepared":return
	if not valid_session() or not plan.ready_at(w,p) or not Trip.Sell.config().get("allow_procurement_trip",false):status.text="出发位置、原地表、存档或本机设置已变化，未出发。";go.disabled=true;return
	visitor=Visit.new();visitor.visible=false;field.add_child(visitor)
	if not visitor.bind_visit(plan,w,self):
		visitor.queue_free();status.text="无法装入选定原地图；留在原地。";return
	# This writes ONLY the existing lawful origin and unchanged profile so even an unclean exit resumes there.
	var record=persist.call(p.duplicate(true))
	if not record is Dictionary or not record.get("ok",false):
		visitor.queue_free();status.text="未能保存原出发点；没有出发、扣银或发货。";return
	old_mode=w.process_mode;w.process_mode=Node.PROCESS_MODE_DISABLED;frozen=true;plan.phase="away";visitor.set_merchant_host(self);visitor.show()
	go.hide();walk.show();trade.show();back.text="返回原地";status.text="%s · %s (%s,%s)　仅可步行、在真实柜台买货。退出游戏会读回原出发点。"%[plan.town.name,plan.seller.title,plan.seller.cell[0],plan.seller.cell[1]];visitor.grab_focus()
func blocked()->bool:return is_instance_valid(counter) and not counter.is_queued_for_deletion()
func walk_to_shop()->bool:
	return plan.phase=="away" and not blocked() and is_instance_valid(visitor) and visitor.move_to_cell(Trip.Travel.point(plan.seller.cell),false,true)
func open_counter()->bool:
	if plan.phase!="away" or blocked() or not valid_session() or not plan.origin_ok(w,p) or not plan.terrain_current() or not is_instance_valid(visitor):return false
	var row=plan.service.merchant_at(visitor,source)
	if row!=plan.seller:status.text="请先步行到所选原柜台的标记格，再按 F。";return false
	counter=Counter.new();counter.visible=false;add_child(counter);counter.setup(plan.service,p,visitor,source,row,_write_purchase);return true
func _write_purchase(candidate:Dictionary)->Dictionary:
	if not valid_session() or plan.phase!="away" or not blocked() or not Trip.Sell.config().get("allow_procurement_trip",false) or not plan.ready_at(w,p) or plan.service.merchant_at(visitor,source)!=plan.seller:return {"ok":false}
	# Never supply the visitor world/map/domain to the game save or quest callbacks.
	return persist.call(candidate)
func leave()->bool:
	if plan.phase=="away":
		if blocked():status.text="请先离开柜台。";return false
		# Save never points at the market. An external resource/slot change prevents authorizing a normal return.
		if not valid_session() or not plan.ready_at(w,p):
			status.text="原出发地或存档已变化，不能认证返程。可退出游戏并重新导入有效资源，已付费收据仍在原档。";return false
		plan.phase="returned"
	queue_free();return true
func _exit_tree():
	if frozen and is_instance_valid(w):w.process_mode=old_mode
	frozen=false
