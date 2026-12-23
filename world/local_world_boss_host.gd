extends Control
const Model=preload("res://game/local_world_boss.gd")
var h;var w;var app
var entry:Button
var card:PanelContainer
var title:Label
var start:Button
var decline:Button
var opened=false
var refresh_at=0
var ticket=""
func _ready():mouse_filter=MOUSE_FILTER_IGNORE
func setup(hud,world,host):
	name="LocalWorldBossHost";h=hud;w=world;app=host;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	entry=h._button("本机原Boss挑战",toggle);entry.name="OpenOriginalBoss";entry.tooltip_text="普通胜后本机触发；原Boss实体、独立可选挑战，不是已证原随机名单。";add_child(entry)
	h.resized.connect(layout);layout();refresh()
func layout():
	h._bounds(entry,h.size.x-254,h.size.y-195,239,28)
	if is_instance_valid(card):
		card.size=Vector2(minf(440,size.x-24),maxf(176,card.get_combined_minimum_size().y));card.position=(size-card.size)*.5
func refresh():
	var d=Model.ledger(app.profile);var t=d.get("ticket",{})
	entry.visible=not t.is_empty() and t.state in ["offered","engaged"]
	if entry.visible:
		entry.text="本机原Boss："+Model.NAME if t.map==w.state().map else "挑战在原触发地图："+str(t.map)
func toggle():
	if opened:close();return
	if not app._wild_slot_current() or w.state().steps_left!=0 or w.state().engaged or w.is_jumping():return
	var d=Model.ledger(app.profile);var t=d.get("ticket",{})
	if t.is_empty() or t.state not in ["offered","engaged"]:return
	if is_instance_valid(app.local_auto_patrol) and app.local_auto_patrol.active:app.local_auto_patrol.stop("主动查看本机原Boss")
	ticket=t.id;opened=true
	card=PanelContainer.new();card.name="OriginalBossOffer";card.mouse_filter=MOUSE_FILTER_STOP;card.z_index=105;card.add_theme_stylebox_override("panel",h._style(Color("#bd8855fa"),Color("#efd0a0"),8));add_child(card)
	var box=VBoxContainer.new();card.add_child(box);title=h._label(21,Color("#fff0c4"));title.text="本机原Boss挑战 · "+Model.NAME;box.add_child(title)
	var note=h._label(14,Color("#ffebba"));note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size=Vector2(365,76);note.text="已核原Boss25189与真实模型101。编排为本机原Boss＋当前野外原怪，非原随机刷点。\n胜利：人物经验%d，原小瓶双倍经验药水×1。"%int(t.reward);box.add_child(note)
	var row=HBoxContainer.new();box.add_child(row)
	start=h._button("挑战",func():app.begin_local_world_boss(ticket));start.name="ConfirmOriginalBoss";start.disabled=t.map!=w.state().map;row.add_child(start)
	decline=h._button("放弃本次",func():app.decline_local_world_boss(ticket);close();refresh());decline.name="DeclineOriginalBoss";row.add_child(decline);row.add_child(h._button("稍后",close))
	layout()
func close():
	opened=false
	if is_instance_valid(card):card.hide();card.queue_free()
	card=null
func _process(_dt):
	if Time.get_ticks_msec()<refresh_at:return
	refresh_at=Time.get_ticks_msec()+500;refresh()
func _input(ev:InputEvent):
	if opened and ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
