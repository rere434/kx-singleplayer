extends Control
const Scroll=preload("res://game/return_scroll.gd")
const Role=preload("res://game/role_creation.gd")
const Cargo=preload("res://game/cargo_movement.gd")
var app;var w;var h
var own_role={}
var own_slot=""
var own_source=""
var id=""
var plan
var panel:PanelContainer
var desc:Label
var confirm:Button
var done=false
var pending=false
func setup(hud,world,owner,scroll_id:String):
	name="ReturnScrollHost";h=hud;w=world;app=owner;id=scroll_id;own_source=app.source;own_slot=app.SLOT;own_role=Role.get_role(app.profile).duplicate(true)
	mouse_filter=MOUSE_FILTER_STOP;set_anchors_and_offsets_preset(PRESET_FULL_RECT);z_index=97
	var shade=ColorRect.new();shade.color=Color(0.15,.08,.04,.25);shade.mouse_filter=MOUSE_FILTER_IGNORE;add_child(shade);shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",h._style(Color("#855535fa"),Color("#e1b77d"),7));add_child(panel)
	var v=VBoxContainer.new();panel.add_child(v)
	var row=HBoxContainer.new();v.add_child(row)
	var t=TextureRect.new();t.custom_minimum_size=Vector2(44,44);t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(t)
	var ref=w._s._ani("ani/itemminicon.ani").get("item"+id,"")
	if ref.begins_with("data/itemminicon/") and ref.ends_with(".dds"):t.texture=w._s.texture(w._s.locate(ref))
	var title=h._label(21,Color("#ffdd9d"));title.text="回城卷 · 仙隐城";title.size_flags_horizontal=SIZE_EXPAND_FILL;row.add_child(title)
	desc=h._label(15);desc.name="ScrollStatus";desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;desc.custom_minimum_size=Vector2(350,100);v.add_child(desc)
	var bar=HBoxContainer.new();v.add_child(bar)
	confirm=h._button("消耗回城卷 ×1",_confirm);confirm.name="ConfirmReturnScroll";confirm.disabled=true;bar.add_child(confirm)
	bar.add_child(h._button("取消，留在此处",close))
	h.resized.connect(_layout);panel.resized.connect(_layout);w.map_changed.connect(func(_map):close())
	plan=Scroll.new()
	if not context():desc.text="当前人物不能使用回城卷；没有消耗。";return
	var cargo_block=Cargo.reason(app.profile)
	if cargo_block!="":desc.text=cargo_block;_layout();return
	plan.discover(app.source,app.supplement);refresh();_layout()
func _layout():
	if is_instance_valid(panel):panel.size=Vector2(minf(435,size.x-30),maxf(180,panel.get_combined_minimum_size().y));panel.position=(size-panel.size)*.5
func context()->bool:
	return is_instance_valid(app) and is_instance_valid(w) and app.screen=="world" and app.world_view==w and not app.training and not app.block_save and app.source==own_source and app.SLOT==own_slot and Role.get_role(app.profile)==own_role and not own_role.is_empty() and w.state().external and not w.state().tour and not w.state().engaged and w.state().steps_left==0
func refresh():
	var cargo_block=Cargo.reason(app.profile)
	if cargo_block!="":desc.text=cargo_block;confirm.disabled=true;return
	var n=app.profile.get("inventory",{}).get(id,0)
	desc.text="持有此卷 ×%d\n目标：仙隐城域1000\n%s"%[int(n),plan.why]
	confirm.disabled=plan.phase!="ready" or not context() or not Role._exact_int(n,1,999999) or not plan.rows.has(id) or not w._available.has(plan.city) or not w._travel_allowed(plan.city) or (w.state().map==plan.city and w.state().known_travel_domain in ["",Scroll.DOMAIN])
	if plan.phase=="ready" and confirm.disabled:desc.text+="\n此处或当前角色不能再回城。"
func _commit(candidate:Dictionary,destination:Dictionary)->Dictionary:
	if not context() or not app._wild_slot_current() or destination.get("logical_arrival")!=Scroll.DOMAIN or destination.get("map")!=plan.city:return {"ok":false,"message":"角色档或目标已变，未扣卷。"}
	var q=plan.candidate(app.profile,id)
	if not q.ok or not preload("res://quests/bamboo_trial/trial.gd").same_data(q.profile,candidate):return {"ok":false,"message":"回城卷数量或原表已变。"}
	var saved=app._store_slot(candidate,destination)
	if saved.get("ok",false):
		app.profile.clear();app.profile.merge(candidate,true);app.world_record=destination.duplicate(true)
	return saved
func _confirm():
	if confirm.disabled or pending or done or not context():return
	var cargo_block=Cargo.reason(app.profile)
	if cargo_block!="":desc.text=cargo_block;confirm.disabled=true;return
	pending=true
	if not plan.dispatch(w,app.profile,id,_commit):
		pending=false;desc.text="回城写入或原图核对失败；不扣卷，仍在原地。";return
	done=true;app.tell("已使用原回城卷 ×1，实际回到仙隐城1000，本机安全落点。");close()
func close():
	hide();queue_free()
func _process(_dt):
	if not context():close();return
	if plan!=null and plan.phase=="checking":
		# Decode in bounded frame batches rather than blocking the world confirmation.
		if plan.terrain.phase=="checking":plan.terrain.step(6,4500)
		else:plan.finish_check();refresh()
func _input(ev:InputEvent):
	if not is_visible_in_tree():return
	if ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
