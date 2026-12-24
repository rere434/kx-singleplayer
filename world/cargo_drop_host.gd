extends Control
## Explicit local labels, since no verified original dropped-cart marker skin was recovered.
const Interaction=preload("res://app/interaction_policy.gd")
const Drop=preload("res://game/cargo_loss.gd")
const Raw=preload("res://game/raw_collection.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const R=preload("res://game/role_creation.gd")
var h;var w;var host
var own_slot="";var own_role={}
var open_list_btn:Button
var list_window:Window
var confirm:ConfirmationDialog
var markers={}
var active=[]
var map_proof={}
var observed_ledger
var observed_map=[]
var pending={}
var pickup_model
func context()->bool:
	return is_instance_valid(host) and is_instance_valid(w) and host.screen=="world" and host.world_view==w and not w.is_queued_for_deletion() and not host.training and not host.block_save and host.scan_result.get("ok",false) and host.SLOT==own_slot and R.get_role(host.profile)==own_role
func text_(p:Node,t:String,pt:int=14)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",pt);p.add_child(l);return l
func button_(p:Node,t:String,fn:Callable)->Button:
	var b=Button.new();b.text=t;b.focus_mode=Control.FOCUS_NONE;b.custom_minimum_size.y=28;b.add_theme_color_override("font_color",Color("#6d281a"))
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#ebbd86");skin.border_color=Color("#a75e41");skin.set_border_width_all(1);skin.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal",skin);b.pressed.connect(fn);p.add_child(b);return b
func setup(hud,world,app)->void:
	name="CargoDropHost";h=hud;w=world;host=app;own_slot=host.SLOT;own_role=R.get_role(host.profile).duplicate(true)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	open_list_btn=button_(self,"落货记录",show_list);open_list_btn.name="OpenCargoDropList";open_list_btn.hide()
	confirm=ConfirmationDialog.new();confirm.name="ConfirmCargoPickup";confirm.title="本机手动拾回运输货";confirm.ok_button_text="确认拾回";confirm.cancel_button_text="不拾";add_child(confirm)
	confirm.confirmed.connect(commit);confirm.canceled.connect(abandon)
	w.map_changed.connect(func(_id):observed_map=[];abandon();close_list())
	h.resized.connect(place_book);place_book()
func place_book():
	if not is_instance_valid(h) or not is_instance_valid(open_list_btn):return
	# Below existing minimap, separate from official HUD and associated map drawers.
	h._bounds(open_list_btn,h.radar.position.x,h.radar.position.y+h.radar.size.y+4,123,25)
func clear_markers():
	for k in markers:
		if is_instance_valid(markers[k]):markers[k].hide();markers[k].queue_free()
	markers.clear()
func map_key()->Array:
	return [w._current_id,w._arrival_domain,w._m.get("external",false),w._ref_count,w._ready_count,w._loaded_dmap,w.is_jumping(),w.flying()]
func rebuild():
	clear_markers();active=Drop.pending(host.profile);map_proof={};observed_map=map_key();observed_ledger=host.profile.get(Drop.KEY)
	open_list_btn.visible=not active.is_empty();open_list_btn.text="落货记录 %d"%active.size();place_book()
	if active.is_empty():return
	map_proof=Drop.world_proof(w,host.source,host.supplement,false)
	if map_proof.is_empty():return
	for d in active:
		if not Drop.matching(d,map_proof,false):continue
		var n=int(d.n);var mark=button_(self,"落货×%d"%Drop.cargo_units(d.cargo),request.bind(n));mark.name="CargoDrop"+str(n);mark.tooltip_text="本机原货落点 · 原图域"+d.domain+"；走到实际格点后点一次拾回。"
		markers[n]=mark
func _process(_dt):
	if not is_instance_valid(open_list_btn):return
	if not context():
		open_list_btn.hide();for n in markers:
			markers[n].hide()
		return
	var l=host.profile.get(Drop.KEY)
	if l==null and observed_ledger==null and active.is_empty():return
	if not is_same(l,observed_ledger) or observed_map!=map_key():rebuild()
	if active.is_empty():return
	open_list_btn.show()
	var stack={};var view=Rect2(Vector2.ZERO,h.size)
	for d in active:
		if not markers.has(int(d.n)):continue
		var pos_=Vector2i(int(d.cell[0]),int(d.cell[1]));var xy=w._plane.position+w._xy(pos_)*w._camera_scale()
		var idx=int(stack.get(pos_,0));stack[pos_]=idx+1
		var marker=markers[int(d.n)]
		h._bounds(marker,xy.x-64,xy.y-44-idx*29,128,27)
		marker.visible=view.intersects(Rect2(marker.position,marker.size))
func show_list():
	if not context():return
	rebuild()
	if is_instance_valid(list_window):list_window.queue_free()
	var win=Window.new();list_window=win;win.name="CargoDropList";win.title="本机运输落货记录";win.size=Vector2i(570,400);win.min_size=Vector2i(520,280);win.transient=true;add_child(win)
	var panel=PanelContainer.new();panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);win.add_child(panel)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#634736");skin.border_color=Color("#d2a76a");skin.set_border_width_all(2)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_content_margin(side,10)
	panel.add_theme_stylebox_override("panel",skin)
	var col=VBoxContainer.new();panel.add_child(col)
	text_(col,"原运输死亡掉落；同一角色可在实际原图格点自拾（单机规则）。不自动回收，不销毁。",14)
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(scroll);var inside=VBoxContainer.new();inside.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(inside)
	for d in active:
		var row=HBoxContainer.new();inside.add_child(row);var a=VBoxContainer.new();a.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(a)
		var qty=Drop.cargo_units(d.cargo);var parts=[]
		for k in d.cargo:parts.append(str(Raw.NAMES[k])+"×"+str(int(d.cargo[k])))
		text_(a,"%s · 域%s (%d,%d) · %d单位"%[d.map,d.domain,int(d.cell[0]),int(d.cell[1]),qty],15)
		text_(a,"、".join(parts),12)
		var b=button_(row,"前往 / 拾回",request.bind(int(d.n)));b.disabled=not Drop.matching(d,map_proof,false)
		if b.disabled:b.tooltip_text="需先通过已有地图路线抵达这张实际原逻辑图。"
	if active.is_empty():text_(inside,"目前没有尚待拾回的落货。")
	button_(col,"关闭",func():win.queue_free());win.close_requested.connect(func():win.queue_free());win.popup_centered()
func close_list():
	if is_instance_valid(list_window):list_window.queue_free()
func abandon():
	pending={};if is_instance_valid(confirm):confirm.hide()
func request(number:int):
	abandon()
	if not context():return
	var ledger=Drop.inspect(host.profile)
	if ledger.is_empty() or number<1 or number>ledger.entries.size():return
	var d=ledger.entries[number-1]
	if d.state!="ground":host.tell("该落货已拾回。");return
	var proved=Drop.world_proof(w,host.source,host.supplement,false)
	if not Drop.matching(d,proved,false):host.tell("需实际原地图、原逻辑域和完整原地形。");return
	var cell=Vector2i(int(d.cell[0]),int(d.cell[1]))
	if not w.is_reachable_cell(cell):host.tell("原落货格当前不可达；地面原货不变。");return
	if not Compare.same_data(d.cell,proved.cell):
		if w.move_to_cell(cell,false,false):
			if is_instance_valid(list_window):list_window.queue_free()
			host.tell("走回该实际格后，再点地面落货标记拾回。")
		return
	if is_instance_valid(list_window):list_window.queue_free()
	proved=Drop.world_proof(w,host.source,host.supplement)
	if not Drop.matching(d,proved,true) or not host._wild_slot_current():host.tell("须停在实际原落货格；档位若变化不会拾。");return
	var raw
	var old=h.get_node_or_null("RawCollectionHost")
	if old!=null and old.model!=null and old.model.source==host.source and old.model.fresh():raw=old.model
	elif pickup_model!=null and pickup_model.source==host.source and pickup_model.fresh():raw=pickup_model
	else:
		raw=Raw.new()
		if not raw.prepare(host.source,true):host.tell("原采集资料无法核对，落货保持。");return
	pickup_model=raw
	var q=Drop.pickup(host.profile,number,proved,raw)
	if not q.ok:host.tell(q.message);return
	pending={"number":number,"before":host.profile.duplicate(true),"proof":proved,"raw":raw,"root":host.source,"slot":host.SLOT}
	var review=Interaction.review("none",0,["claim"])
	if review.confirm:confirm.dialog_text="拾回原格地面的%d单位实际原料到真实运输车？只领一次，不变成已加工成品。 "%int(q.units)+review.reason;confirm.popup_centered(Vector2i(460,200))
	else:commit()
func commit():
	if pending.is_empty():return
	var t=pending;pending={}
	if not is_instance_valid(host):return
	if not context() or host.source!=t.root or host.SLOT!=t.slot or not Compare.same_data(host.profile,t.before) or not host._wild_slot_current():host.tell("确认已失效，地面原货保留。");return
	var p=Drop.world_proof(w,host.source,host.supplement)
	if not Compare.same_data(p,t.proof):host.tell("原地图脚格或资料已变，地面原货保留。");return
	var q=Drop.pickup(host.profile,t.number,p,t.raw)
	if not q.ok:host.tell(q.message);return
	var saved=host._commit_world_shop(q.profile,w,host.profile,host.source,host.SLOT)
	if not saved.ok:host.tell("拾取写档失败，地面货及车载原样。");return
	host.profile.clear();host.profile.merge(q.profile,true);host.tell(q.message);rebuild()
