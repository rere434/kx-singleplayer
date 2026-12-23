extends VBoxContainer
## Voluntary offline contract, never the ordinary encounter or generic sparring settlement.
signal back_requested
signal open_cages
signal profile_changed
var birth_ledger
var issuer=preload("res://game/pet_acquisition.gd").new()
const Service=preload("res://game/taming_contracts.gd")
const Quick=preload("res://game/source_encounters.gd")
const Arena=preload("res://app/arena.gd")
const Avatar=preload("res://units/unit_avatar.gd")
var logic=Service.new()
var message="";var attached=false;var source="";var chosen="100110";var selected_move="attack"
var actor_view;var field;var action_list:OptionButton;var target_list:OptionButton;var stage
var auto:Timer;var status:Label;var turn:Label;var btn_do:Button;var btn_auto:Button
var go_btn:Button;var claim_btn:Button;var proof_btn:Button
var _stage_release_ok=true
func _ready():
	if auto==null:
		auto=Timer.new();auto.wait_time=.68;auto.timeout.connect(_step_auto);add_child(auto)
	if attached:_home()
func setup(root:String,catalog,book,profile:Dictionary,commit_candidate:Callable)->Dictionary:
	source=root;var c=catalog
	if c==null or str(c.root_path).simplify_path()!=source.simplify_path():
		c=Quick.new();c.load_local(source)
	issuer.setup(root,birth_ledger);logic.birth_issuer=issuer
	var r=logic.setup(root,c,book,profile,commit_candidate);attached=true;message=r.message
	if is_inside_tree():_home()
	return r
func _lab(parent:Control,t:String,fs:int,col:Color,wrap:bool=false)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",col);if wrap:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l);return l
func _btn(parent:Control,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=32;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.pressed.connect(cb);parent.add_child(b);return b
func _spacer(n:Control):
	var h=Control.new();h.size_flags_horizontal=SIZE_EXPAND_FILL;n.add_child(h)
func _clear():
	if auto!=null:auto.stop()
	if is_instance_valid(stage):stage.invalidate_presentation()
	for ch in get_children():
		if ch==auto:continue
		remove_child(ch);ch.queue_free()
	actor_view=null;stage=null;field=null;proof_btn=null;btn_do=null;claim_btn=null
func _back():logic.leave();back_requested.emit()
func _home():
	_clear();var head=HBoxContainer.new();add_child(head);_lab(head,"本机驯兽委托",22,Color("#f0cf99"));_spacer(head);_btn(head,"打开牢笼",func():open_cages.emit());_btn(head,"返回",_back)
	_lab(self,"挑战并打赢一场，胜场先存档；收服后先入笼，取出才能出征。每种仅一次，不发普通斗法奖励。",15,Color("#cddbc9"),true)
	var line=HBoxContainer.new();line.add_theme_constant_override("separation",8);add_child(line)
	for id in Service.TYPE_LOOK:
		var b=_btn(line,("海狮" if id=="100110" else "酋长")+"委托",_pick.bind(id));b.disabled=id==chosen
	var pad=PanelContainer.new();pad.custom_minimum_size=Vector2(290,153);var style=StyleBoxFlat.new();style.bg_color=Color("#24413b");style.border_color=Color("#9d8e67");style.set_border_width_all(1);pad.add_theme_stylebox_override("panel",style);add_child(pad)
	field=Control.new();field.clip_contents=true;pad.add_child(field)
	if logic.table.has(chosen):
		var cfg:Dictionary=logic.table[chosen];actor_view=Avatar.new();field.add_child(actor_view)
		if actor_view.configure(source,"monster_"+str(cfg.look),"idle"):
			actor_view.set_height_px(106);field.resized.connect(_actor_layout);_actor_layout()
		else:actor_view.hide()
		var details="原物种 "+chosen+"  ·  原外观 "+cfg.look+"  ·  源术法同号：绝命撕咬 6101360"
		_lab(self,cfg.name+"　"+["（可挑战）","（已胜待领）","（已收服）"][maxi(0,["new","won","claimed"].find(logic.state(chosen)))],20,Color("#efe1b1"));_lab(self,details,14,Color("#bce0bd"),true)
		_lab(self,"官网同名蛋宠乐园："+cfg.home+"。本机委托提供 "+str(int(cfg.local.level))+" 级伙伴，属性、技能配给与胜后收服规则为单机设定，不代表原服直接掉宠。",14,Color("#c7d2ca"),true)
	else:_lab(self,str(logic.unavailable.get(chosen,"本机原资料或存档接口不齐，未开放。")),14,Color("#ffbf9a"),true)
	var acts=HBoxContainer.new();acts.add_theme_constant_override("separation",9);add_child(acts);go_btn=_btn(acts,"开始委托战",_start);claim_btn=_btn(acts,"收服入笼",_claim)
	go_btn.disabled=not logic._ready or logic.state(chosen)!="new";claim_btn.disabled=not logic._ready or logic.state(chosen)!="won"
	status=_lab(self,message,15,Color("#efc88c"),true)
func _actor_layout():
	if is_instance_valid(actor_view) and is_instance_valid(field):actor_view.position=Vector2(field.size.x*.5,field.size.y*.89)
func _pick(id:String):chosen=id;message="";_home()
func _claim():
	var r=logic.claim(chosen);message=r.message
	if r.ok:profile_changed.emit()
	_home()
func _start():
	var r=logic.start(chosen,int(Time.get_ticks_usec()));message=r.message
	if not r.ok:_home();return
	_battle()
func _battle():
	_clear();var bar=HBoxContainer.new();add_child(bar);_lab(bar,"驯兽试战："+str(logic.table[chosen].name),20,Color("#efd596"));_spacer(bar);_btn(bar,"退出本场",_leave)
	stage=Arena.new();stage.custom_minimum_size.y=195;stage.size_flags_vertical=SIZE_EXPAND_FILL;stage.size_flags_horizontal=SIZE_EXPAND_FILL;add_child(stage);stage.setup(source,logic.avatars,logic.sim.snapshot())
	stage.presentation_opened.connect(func(_epoch):_sync_taming_lock())
	turn=_lab(self,"",15,Color("#b4e6cf"),true);var h=HBoxContainer.new();h.add_theme_constant_override("separation",6);add_child(h)
	action_list=OptionButton.new();action_list.custom_minimum_size.x=134;h.add_child(action_list);action_list.item_selected.connect(_choose_action)
	target_list=OptionButton.new();target_list.custom_minimum_size.x=108;h.add_child(target_list)
	btn_do=_btn(h,"执行行动",_do);btn_auto=_btn(h,"自动作战",_toggle);proof_btn=_btn(h,"保存胜场",_proof);proof_btn.hide()
	status=_lab(self,message,14,Color("#e6cc9b"),true);_refresh_turn()
func _refresh_turn():
	var s=logic.sim
	if not is_instance_valid(s) or not is_instance_valid(stage):return
	stage.update_state(s.snapshot());action_list.clear();target_list.clear()
	if s.result!="":
		auto.stop();btn_auto.disabled=true;btn_do.disabled=true;action_list.disabled=true;target_list.disabled=true;proof_btn.visible=s.result=="win";proof_btn.disabled=stage.presentation_blocked();turn.text="胜利！可保存这场委托结果。" if s.result=="win" else "此战未胜，不发宠。可退出重试。";return
	var enemy=s.units[s.actor].side=="enemy"
	turn.text="第 %d 回合　当前：%s%s"%[int(s.round_no),str(s.units[s.actor].name),"（敌方）" if enemy else ""]
	if enemy:
		action_list.disabled=true;target_list.disabled=true;btn_do.text="推进敌方行动";_sync_taming_lock();return
	btn_do.text="执行行动";btn_do.disabled=false;action_list.disabled=false;target_list.disabled=false
	for a in s.actions():
		action_list.add_item(str(a.name));var idx=action_list.item_count-1;action_list.set_item_metadata(idx,a.id);action_list.set_item_disabled(idx,not a.enabled)
	if action_list.item_count>0:action_list.select(0);_choose_action(0)
	_sync_taming_lock()
func _sync_taming_lock():
	if not is_instance_valid(stage) or not is_instance_valid(logic.sim) or not is_instance_valid(btn_do):return
	var done=logic.sim.result!=""
	var blocked=stage.presentation_blocked()
	var enemy=not done and logic.sim.units[logic.sim.actor].side=="enemy"
	btn_do.disabled=done or blocked or not auto.is_stopped()
	action_list.disabled=done or enemy or blocked or not auto.is_stopped()
	target_list.disabled=action_list.disabled
	if is_instance_valid(proof_btn):proof_btn.disabled=blocked
func _choose_action(i:int):
	if i<0 or not is_instance_valid(logic.sim):return
	selected_move=str(action_list.get_item_metadata(i));target_list.clear()
	for id in logic.sim.targets(selected_move):
		target_list.add_item(logic.sim.units[id].name);target_list.set_item_metadata(target_list.item_count-1,id)
func _pass(r:Dictionary):
	if r.get("ok",false):
		if r.has("events"):stage.present_turn(r.events)
		message=str(r.get("message",logic.sim.last_message))
	else:message=str(r.get("message","操作未生效"))
	status.text=message;_refresh_turn()
	if not auto.is_stopped() and logic.sim.result=="":_arm_taming_timer()
func _arm_taming_timer():
	if is_instance_valid(stage):auto.start(maxf(.05,stage.presentation_remaining()) if stage.presentation_blocked() else .68)
func _do():
	if not is_instance_valid(logic.sim) or not is_instance_valid(stage) or stage.presentation_blocked() or not auto.is_stopped() or logic.sim.result!="":return
	if logic.sim.units[logic.sim.actor].side=="enemy":_step_auto();return
	if target_list.selected>=0:_pass(logic.sim.act(selected_move,str(target_list.get_item_metadata(target_list.selected))))
func _step_auto():
	if not is_instance_valid(logic.sim) or not is_instance_valid(stage) or logic.sim.result!="":return
	if stage.presentation_blocked():
		if not auto.is_stopped():_arm_taming_timer()
		return
	_pass(logic.sim.auto_step())
func _toggle():
	if not is_instance_valid(stage) or not is_instance_valid(logic.sim) or logic.sim.result!="":return
	if auto.is_stopped():
		_arm_taming_timer();btn_auto.text="暂停自动";_step_auto()
	else:auto.stop();btn_auto.text="自动作战"
	_sync_taming_lock()
func _proof():
	if not is_instance_valid(stage) or stage.presentation_blocked():return
	var r=logic.record_win();message=r.message
	if r.ok:profile_changed.emit();_home()
	else:status.text=message
func _leave():logic.leave();message="已退出试战；未登记的场次不发宠。";_home()
func _exit_tree():if auto!=null:auto.stop()
