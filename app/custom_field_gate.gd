extends PanelContainer
## Normal-exploration-only, modeless source verifier. Captures only its own map/actor context and dies with that world.
const Plan=preload("res://game/custom_field.gd")
var host
var world
var plan
var id=""
var box
var status
var enter
var close_button
var title
func setup(h,w):
	name="CustomFieldGate";host=h;world=w;id=str(w.state().map)
	w.map_changed.connect(func(next_id):
		if next_id!=id:_close()
	)
	z_index=25;mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_CENTER);custom_minimum_size=Vector2(395,138);position=Vector2(maxf(0,(w.size.x-415)/2),maxf(0,(w.size.y-170)/2))
	box=VBoxContainer.new();add_child(box);box.add_theme_constant_override("separation",6)
	title=Label.new();title.text="玩家自编遭遇 · "+id;box.add_child(title)
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.custom_minimum_size=Vector2(370,48);box.add_child(status)
	var bar=HBoxContainer.new();box.add_child(bar)
	enter=Button.new();enter.name="ConfirmCustomField";enter.text="开始自编斗法";enter.disabled=true;enter.pressed.connect(_fight);bar.add_child(enter)
	close_button=Button.new();close_button.text="取消核验 / 返回探索";close_button.pressed.connect(_close);bar.add_child(close_button)
	plan=Plan.new()
	if not plan.start(h.source,h.supplement,id):status.text=plan.why;set_process(false);return
	status.text="正在核对本图真实地表与您选择的两个物种："+", ".join(plan.ids)
func _alive()->bool:
	return is_instance_valid(host) and host.screen=="world" and not host.training and not host.block_save and host.world_view==world and world.state().map==id and not world.state().get("tour",false)
func _process(_dt):
	if not _alive():_close();return
	if plan==null:return
	plan.step()
	if plan.phase=="ready":
		var names=[];for k in plan.ids:names.append(plan.pool.rows[k].name+" ["+k+"]")
		status.text=" / ".join(names)+"\n胜利按普通战结算。这是玩家自编组合，不是原服刷怪记录。";enter.disabled=false;set_process(false)
	elif plan.phase=="failed":status.text=plan.why;set_process(false)
	elif plan.phase=="index":status.text="解析本机物种表、怪物表的精确关联…"
	elif plan.phase=="models":status.text="校验双敌原模型、DDS及7项原动作…"
func _fight():
	if not _alive():_close();return
	if enter.disabled:return
	enter.disabled=true
	if not host.start_custom_field(plan):status.text=str(plan.why) if not str(plan.why).is_empty() else "当前不能开战；正常游戏不变。";set_process(false)
func _close():
	hide();queue_free()
