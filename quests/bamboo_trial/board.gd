extends Node
## Original mission journal surface, explicitly local challenge.
const Trial=preload("res://quests/bamboo_trial/trial.gd")
var host
var world
var plan
var journal
var source_skin
var window:Window
var plate:Control
var launch:Button
var approach:Button
var fight:Button
var threshold:Label
var description:Label
var detail:Label
var conditions:Label
var prize:Label
var phases:Array=[]
var selected_status={}
var last_error=""
var guide_policy={}
var guide_stamp:Array=[]
var paint_clock:=0.
func _place(n:Control,x:float,y:float,w:float,h:float):
	plate.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func _label(t:String,x:int,y:int,w:int,h:int,font_:int=15)->Label:
	var n=Label.new();n.text=t;n.add_theme_font_size_override("font_size",font_);n.add_theme_color_override("font_color",Color("#402516"));n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_place(n,x,y,w,h);return n
func _button(t:String,x:int,y:int,w:int,h:int,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.accessibility_name=t;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.add_theme_font_size_override("font_size",16)
	for k in ["normal","hover","pressed","disabled"]:
		var a=StyleBoxFlat.new();a.bg_color=Color("#f5c991") if k!="disabled" else Color("#baab94");a.border_color=Color("#936345");a.set_border_width_all(1);a.set_corner_radius_all(5);b.add_theme_stylebox_override(k,a);b.add_theme_color_override("font_color" if k=="normal" else "font_"+k+"_color",Color("#402516"))
	_place(b,x,y,w,h);b.pressed.connect(cb);return b
func _tile(stem:String,x:int,y:int,w:int,h:int)->bool:
	var tx=source_skin.image(stem)
	if tx==null:return false
	var n=TextureRect.new();n.texture=tx;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_SCALE;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;_place(n,x,y,w,h);return true
func setup(h,w,j):
	name="BambooTrialJournal";host=h;world=w;journal=j;source_skin=j.skin
	launch=j.page._button("竹境试炼",294,8,138,27,open);launch.name="OpenBambooTrial";launch.tooltip_text="原创单机关底；不是官网副本重现。"
	launch.add_theme_font_size_override("font_size",14)
	window=Window.new();window.name="BambooTrialWindow";window.title="单机·竹境试炼";window.visible=false;window.borderless=true;window.exclusive=true;window.transient=true;window.unresizable=false;window.size=Vector2i(676,503);window.min_size=Vector2i(338,252);window.content_scale_size=Vector2i(676,503);window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	add_child(window);window.close_requested.connect(window.hide);window.window_input.connect(func(e):
		if e is InputEventKey and e.pressed and not e.echo and (e.keycode==KEY_ESCAPE or (e.keycode==KEY_Q and e.alt_pressed)):window.hide())
	plate=Control.new();window.add_child(plate);plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg=ColorRect.new();bg.color=Color("#cd9f6a");bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;_place(bg,0,0,676,503)
	window.set_meta("original_skin",_tile("missionbg1",15,0,647,458));_tile("missionbg2",661,0,15,458)
	_label("单机·竹境试炼",46,7,225,28,19)
	threshold=_label("完成常规胜利",50,65,210,36,16)
	for i in 2:phases.append(_label("",50,124+i*101,206,78,17))
	_label("两场独立战斗\n可以在前阵后暂停养成",50,340,210,54,14)
	_label("◆  试炼目标",284,50,337,26,17);description=_label("",285,80,341,80,15)
	_label("◆  当前挑战",284,169,337,28,17);detail=_label("",285,198,341,82,15)
	_label("◆  首次通关奖励（单机）",284,287,337,28,17);prize=_label("",285,317,340,78,15)
	approach=_button("前往试炼格",281,412,110,32,_go);approach.name="BambooTrialApproach"
	fight=_button("挑战本阵",399,412,148,32,_fight);fight.name="BambooTrialFight"
	_button("关闭",563,413,69,30,window.hide)
	conditions=_label("",15,458,640,42,14)
	world.map_changed.connect(func(_id):window.hide())
func _alive()->bool:
	return is_instance_valid(host) and is_instance_valid(world) and not world.is_queued_for_deletion() and host.world_view==world and host.screen=="world" and not host.training and not host.block_save and host.scan_result.get("ok",false)
func _policy_stamp()->Array:
	var out=[]
	for path in ["res://rules/bamboo_trial.json","user://bamboo_trial.local.json"]:
		var f=FileAccess.open(path,FileAccess.READ) if FileAccess.file_exists(path) else null
		out.append([FileAccess.get_modified_time(path), f.get_length() if f!=null else -1])
	return out
func guide_state()->Dictionary:
	if not is_instance_valid(host):return {"ok":false,"message":"人物未就绪。"}
	var stamp=_policy_stamp()
	if guide_policy.is_empty() or guide_stamp!=stamp:
		guide_stamp=stamp;guide_policy=Trial.read_policy()
	return Trial.guide_state(host.profile,guide_policy.values) if guide_policy.ok else guide_policy.duplicate(true)
func open():
	if not _alive():return
	journal.page.hide();last_error="";guide_policy={};guide_stamp=[];plan=Trial.new();plan.prepare(host.source)
	paint()
	var usable=world.get_viewport().get_visible_rect().size
	var k=minf(1.,minf((usable.x-14.)/676.,(usable.y-14.)/503.))
	var target=Vector2i(maxi(338,roundi(676*k)),maxi(252,roundi(503*k)))
	window.popup(Rect2i(Vector2i(8,maxi(7,int(usable.y)-target.y-8)),target))
func _process(dt):
	if is_instance_valid(window) and window.visible:
		if not _alive():window.hide();return
		paint_clock+=dt
		if paint_clock>=0.25:paint_clock=0.;paint()
func paint():
	if plan==null:return
	var st=plan.status(host.profile);selected_status=st
	var at=int(st.get("stage",0))
	threshold.text="开启条件：常规获胜 %d / %d"%[int(st.get("wins",0)),int(st.get("min_wins",0))] if st.ok else "开启条件未能核实"
	for i in 2:
		var s=Trial.PHASES[i];var state="已通过" if at>i else ("当前" if at==i else "未解锁")
		phases[i].text="%s  %s\n%s / %s\n%s"%[state,s.title,s.foes[0].name,s.foes[1].name,str(s.cell)]
	description.text="本机原创两阵试炼。按顺序击退前哨，再挑战树妖首领；原物种身份已核，不是原服刷怪或掉落。"
	prize.text=("%d 银两 · 人物经验%d\n天雷护腕×1（原装备，Lv15）\n只在本档两阵通关时发一次。"%[int(plan.policy.rewards.first_silver),int(plan.policy.rewards.first_xp)]) if not plan.policy.is_empty() else "当前配置无法核对，未开放奖励。"
	var go_ok=false;var ready=false
	if st.ok and not st.complete:
		var s=Trial.PHASES[at];var local=plan.policy.get("stages",{}).get(s.key,{})
		detail.text="%s · %s\n%s / %s\n本机强度%d%%"%[s.title,str(s.cell),s.foes[0].name,s.foes[1].name,int(local.get("percent",0))]
		if at==1 and int(local.get("wood_guard_percent",0))>0:detail.text+=" · 木甲抗直伤%d%%，杀酋长解除。"%int(local.wood_guard_percent)
		var ws=world.state();go_ok=st.eligible and st.ready and plan.location_ok(ws,at,false) and world.is_reachable_cell(Vector2i(s.cell[0],s.cell[1]))
		ready=go_ok and plan.location_ok(ws,at)
	else:detail.text="两阵均完成，不再领取。" if st.get("complete",false) else "当前不能开启。"
	approach.disabled=not go_ok or ready;fight.disabled=not ready
	conditions.text=str(st.message)
	if st.ok and st.eligible and not st.complete and st.ready and not go_ok:conditions.text="请选择竹林并确认图格可达，再打开试炼。"
	if go_ok:conditions.text="本人已到指定格，可挑战。" if ready else "点前往，等人物走到并停下后，再开本页挑战。"
	if last_error!="":conditions.text=last_error
func _go():
	if not _alive() or not window.visible or approach.disabled:return
	var s=Trial.PHASES[int(selected_status.stage)].cell
	if world.move_to_cell(Vector2i(s[0],s[1])):window.hide();host.tell("正步行到竹境试炼："+str(s)+"；抵达后再打开任务簿。")
func _fight():
	if not _alive() or not window.visible or fight.disabled:return
	last_error=""
	if not host.start_bamboo_trial(self):last_error=conditions.text
