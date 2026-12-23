extends Control
## Marker and context window only. Walk the real terrain; no menu pays the reward.
const Field=preload("res://game/field_taming.gd")
const Avatar=preload("res://units/unit_avatar.gd")
var logic=Field.new();var w;var profile={};var writer:Callable;var actor;var tag=Button.new()
var box=PanelContainer.new();var middle=CenterContainer.new();var summary=Label.new();var response=Label.new()
var pacify=Button.new();var attempt=Button.new();var close=Button.new()
var formal=false;var cfg_done=false;var loc="";var births;var latest={}
func setup(world,root_path:String,p:Dictionary,ledger,commit:Callable):
	w=world;loc=root_path;profile=p;births=ledger;writer=commit
	formal=ledger!=null and p.get("pet_individual_schema")==ledger.SCHEMA and not Field.Role.get_role(p).is_empty()
	w.map_changed.connect(func(_id):logic.cancel();box.hide();tag.hide();latest={})
	name="FieldTamingMarker";mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tag.name="BambooTrack";tag.focus_mode=Control.FOCUS_NONE;add_child(tag);tag.hide();tag.pressed.connect(approach)
	tag.tooltip_text="单机委托原种10022；本人走到竹林(25,22)才可打开，不占用场景传送或NPC按键。"
	middle.name="FieldTamingCenter";middle.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(middle);middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT);middle.anchor_bottom=0.52 # Keep both real actors visible during the choice.
	middle.add_child(box);box.name="FieldTamingWindow";box.hide()
	var style=StyleBoxFlat.new();style.bg_color=Color("#342b22f7");style.border_color=Color("#cd986b");style.set_border_width_all(2);style.set_corner_radius_all(7)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:style.set_content_margin(side,12)
	box.add_theme_stylebox_override("panel",style)
	var stack=VBoxContainer.new();box.add_child(stack)
	var title=Label.new();title.text="竹林野外驯宠  ·  火云老道";title.add_theme_font_size_override("font_size",21);title.modulate=Color("#ffdd99");stack.add_child(title)
	var subtitle=Label.new();subtitle.text="单机委托 · 不是原服刷新点或普通遭遇的捕捉资格";subtitle.modulate=Color("#e1c5a8");stack.add_child(subtitle)
	stack.add_child(summary);stack.add_child(response);response.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;response.custom_minimum_size=Vector2(350,40)
	var buttons=HBoxContainer.new();stack.add_child(buttons)
	for item in [[pacify,"安抚火云老道","pacify"],[attempt,"捕捉火云老道","catch"],[close,"离开委托","leave"]]:
		item[0].text=item[1];buttons.add_child(item[0]);item[0].pressed.connect(interact.bind(item[2]))
	_refresh()
func _process(_dt:float):_refresh()
func _exit_tree():
	if is_instance_valid(actor) and not actor.is_queued_for_deletion():actor.queue_free()
func _refresh():
	if not is_instance_valid(w) or w._m.is_empty() or not formal:return
	if profile.has(Field.Key) and not cfg_done:return
	if not cfg_done and w._current_id=="bamboo":cfg_done=true;logic.setup(loc,births)
	if not cfg_done:return
	# Avoid rebuilding world.state() (allocates several arrays) every frame when this is another map.
	var ok=w._current_id=="bamboo" and logic.map_ok(w.state()) and w.is_reachable_cell(Field.Cell) and w.is_reachable_cell(Field.Animal) and not profile.has(Field.Key)
	if not ok:
		tag.hide()
		if box.visible and (latest.get("code")!="caught" or not logic.map_ok(w.state())):box.hide()
		if logic.active:logic.cancel()
		if is_instance_valid(actor):actor.hide()
		return
	if not is_instance_valid(actor) or actor.is_queued_for_deletion():
		actor=Avatar.new();w._plane.add_child(actor)
		if not actor.configure(loc,"monster_101","idle"):
			actor.queue_free();logic.source_ready=false;tag.hide();return
		actor.set_height_px(70);actor.position=w._xy(Field.Animal)
	actor.show()
	var pos=w._plane.transform*w._xy(Field.Animal)
	pos.y-=76*w._camera_scale()
	tag.text="与火云老道相遇" if logic.at_place(w.state()) else "火云老道 · 前往驯宠"
	tag.reset_size();tag.position=Vector2(pos.x-tag.size.x*.5,pos.y-tag.size.y)
	tag.visible=not box.visible and Rect2(Vector2.ZERO,w.size).intersects(tag.get_rect()) and not w._mini
	if box.visible and not logic.at_place(w.state()) and latest.get("code")!="caught":logic.cancel();box.hide()
func approach():
	if not is_instance_valid(w) or not logic.map_ok(w.state()) or not logic.eligible(profile) or not w.is_reachable_cell(Field.Cell) or not w.is_reachable_cell(Field.Animal):return
	if not logic.at_place(w.state()):
		if w.move_to_cell(Field.Cell):w.notice.emit("正前往竹林(25,22)。到格后再次点击火云老道。")
		return
	if not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.unit_id!="monster_101":return
	latest=logic.begin(w.state(),profile,"10022");if not latest.ok:return
	box.show();paint();_refresh()
func interact(kind:String):
	if not box.visible:return
	if kind=="leave":logic.cancel();box.hide();_refresh();return
	var t=w.state()
	if not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.unit_id!="monster_101":logic.cancel();box.hide();return
	latest=logic.turn(t,profile,kind,writer);paint();_refresh()
func paint():
	var finished=latest.get("code")=="caught"
	summary.text="竹林 (25,22) · 物种200110｜本地成功率 %d%% · 已安抚 %d/%d"%[roundi(logic.chance()/100.),logic.pacified,int(logic.cfg.get("max_pacify",0))]
	if finished:summary.text="已保存入笼｜打开「捕兽与出征 → 牢笼」可查看出生值并放出。"
	response.text=str(latest.get("message",""))
	pacify.disabled=finished or logic.pacified>=int(logic.cfg.get("max_pacify",0));attempt.disabled=finished
