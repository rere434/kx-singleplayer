extends Node
## One persistent session controller. All fights and rewards are the existing ordinary host.
const Incense=preload("res://game/avoid_incense.gd")
const Model=preload("res://game/local_autopatrol.gd")
const Role=preload("res://game/role_creation.gd")
var app
var w
var h
var button:BaseButton
var caption:Label
var battle_stop:Button
var mode=""
var plan
var identity_stamp=[]
var visited={}
var leg:=Vector2i(-1,-1)
var total_steps=0
var completed=0
var battle_id=""
var win_before=0
var result_at=-1
var active=false
var why=""
var step_delay=0.
var source_art={}
var observed_turn=[]
var last_turn_at=0
func setup(host):name="AutoPatrolController";app=host
func identity()->Array:
	var r=Role.get_role(app.profile)
	return [app.source,app.SLOT,r.get("name",""),r.get("school_id",0),r.get("avatar",""),r.get("starter_type","")]
func formal_world()->bool:
	return is_instance_valid(w) and not w.is_queued_for_deletion() and app.world_view==w and app.screen=="world" and not app.training and not app.block_save and app.scan_result.get("ok",false) and not Role.get_role(app.profile).is_empty() and FileAccess.file_exists(app.SLOT) and w.state().external and not w.state().tour and not w.state().engaged and not w.is_jumping() and w.is_processing()
func _window_busy()->bool:
	if not formal_world():return true
	var q=app.journey.summary()
	if w._mini or w._on_arrival or w._merchant_open() or q.status in ["battle","ready"] or q.get("battle_bound",false):return true
	var frame=w.get_window()
	if frame and frame.get_last_exclusive_window()!=null and frame.get_last_exclusive_window()!=frame:return true
	# A pending source dialogue, rest, market, or other independent overlay gets priority.
	for n in h.get_children():
		if n==button or n==caption:continue
		if n.get("opened")==true:return true
		if n.name=="ReturnScrollHost" and n.visible:return true
	var tm=w.get_node_or_null("FieldTamingMarker")
	return tm!=null and tm.box.visible
func attach(hud,world):
	h=hud;w=world
	if not formal_world():return
	for key in ["Fight_AutofightBG","Fight_AutofightPic","Fight_StartRunBtn","Fight_StopRunBtn"]:
		var ref=str(w._s._ani("ani/control.ani").get(key.to_lower(),""))
		source_art[key]=w._s.texture(w._s.locate(ref)) if ref.begins_with("data/interface/fight/") and ref.ends_with(".dds") else null
	# Use actual run/stop art. They are old small warm buttons, not a synthetic battlefield.
	button=TextureButton.new() if source_art.Fight_StartRunBtn!=null and source_art.Fight_StopRunBtn!=null else Button.new()
	button.name="NativeAutoPatrol";button.focus_mode=Control.FOCUS_NONE;h.add_child(button)
	if button is TextureButton:
		button.ignore_texture_size=true;button.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	else:button.text="开启跑位"
	button.pressed.connect(flip)
	caption=h._label(12,Color("#ffdf90"));caption.name="NativeAutoPatrolStatus";caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;h.add_child(caption)
	h.resized.connect(layout);w.map_changed.connect(_changed)
	if active and mode=="returning" and identity_stamp==identity() and w._current_id==plan.map:
		mode="walking";leg=Vector2i(-1,-1);visited={w._cell:true};step_delay=.3
	elif active:stop("已离开原巡逻场景")
	layout();refresh()
func layout():
	if not is_instance_valid(h) or not is_instance_valid(button):return
	# Original 3760 says under the top-right portrait. Place left of the task tracker and avoid breeder row.
	h._bounds(button,h.size.x-363,58,76,35);h._bounds(caption,h.size.x-280,58,89,55)
func refresh():
	if not is_instance_valid(button):return
	var good=formal_world() and Model.Patrol.valid_domain(w._current_id,w._arrival_domain)
	button.visible=good;caption.visible=good;button.disabled=not good
	if button is TextureButton:button.texture_normal=source_art.Fight_StopRunBtn if active else source_art.Fight_StartRunBtn
	else:button.text="停止跑位" if active else "开启跑位"
	button.tooltip_text="本机自动巡逻，真实走图后进入普通斗法。停止不自动用药复活。"
	caption.text=("已胜%d/%d\n脚格%d/%d"%[completed,plan.settings.max_battles,maxi(0,visited.size()-1),plan.settings.walk_steps]) if active else (why.left(28) if why!="" else "自动战斗\n本机自选")
func _changed(_map):
	if active:stop("地图变化，已停止跑位")
	refresh()
func flip():
	if active:stop("主动停止跑位");return
	if not formal_world() or _window_busy() or w.state().steps_left!=0:return
	var manual=h.get_node_or_null("LocalPatrol")
	if manual!=null and manual.enabled:
		if manual.busy:app.tell("先等待手动巡猎核验。");return
		manual.flip()
	plan=Model.new()
	if not plan.prepare(app,w):
		why=plan.why;app.tell(why);refresh();return
	var protection=Incense.guard(app.profile,app.source,plan.row.types)
	if protection.blocked:why=protection.message;app.tell(why);refresh();return
	if not plan.bag_ok(app.profile) or not app._wild_slot_current():
		why="本机背包达到停止上限或档位变化。";app.tell(why);refresh();return
	identity_stamp=identity();active=true;mode="walking";visited={w._cell:true};leg=Vector2i(-1,-1);completed=0;total_steps=0;step_delay=0.;why="";refresh();app.tell("已开启本机跑位；正常斗法及真实保存后继续，随时停止。")
func stop(message:String):
	if not active:return
	active=false;why=message;mode="";leg=Vector2i(-1,-1);result_at=-1
	# Normal enemy turns remain automatic as before, but do not take over the next owner turn.
	if app.screen=="battle" and app.sim!=null and app.sim.result=="" and app.automated:
		app.automated=false
		if is_instance_valid(app.stage):app.stage.get_node("BattleHUD").sync(app.sim.snapshot(),app.sim.actions(),false)
		if str(app.sim.actor).begins_with("enemy"):app.auto_t.start()
		else:app.auto_t.stop()
	if is_instance_valid(battle_stop):battle_stop.disabled=true
	app.tell("自动跑位停止："+message);refresh()
func _enter():
	var protection=Incense.guard(app.profile,app.source,plan.row.types)
	if protection.blocked:stop(protection.message);return
	if not formal_world() or _window_busy() or not plan.fresh(app,w) or not plan.bag_ok(app.profile) or not app._wild_slot_current():stop("原资料、档位、任务或背包发生变化");return
	if w.state().steps_left!=0 or not Model.Patrol.clear_site(w,w._cell,plan.reserved):stop("当前脚格不适合自动遇敌");return
	win_before=int(app.profile.wins);mode="starting";app.enter_battle(false)
	if app.screen!="battle" or app.field_previous.is_empty() or app.journey.summary().battle_bound or app.battle_map_id!=plan.map:stop("普通遭遇未能合法开始");return
	var snap=app.sim.snapshot();battle_id=str(snap.battle_id)
	if battle_id=="" or battle_id in app.profile.claimed:stop("新战票异常");return
	mode="battle";result_at=-1;observed_turn=[];last_turn_at=Time.get_ticks_msec()
	var hud=app.stage.get_node("BattleHUD")
	battle_stop=app.btn("停止跑位",func():stop("主动停止跑位"));battle_stop.name="StopAutomaticPatrol";hud.ftr.add_child(battle_stop)
	if source_art.get("Fight_StopRunBtn")!=null:battle_stop.icon=source_art.Fight_StopRunBtn;battle_stop.expand_icon=true
	app.toggle_auto()
func _walk(dt:float):
	if not formal_world() or _window_busy() or identity()!=identity_stamp or w._current_id!=plan.map:stop("场景、任务或人物状态变化");return
	if not plan.bag_ok(app.profile):stop("本机背包达到停止上限");return
	if leg.x>=0:
		if w.state().steps_left>0:
			if w._route_end!=leg:stop("手动路线接管")
			return
		if w._cell!=leg:stop("实际步行中断");return
		visited[leg]=true;total_steps+=1;leg=Vector2i(-1,-1);refresh()
		if visited.size()-1>=plan.settings.walk_steps:_enter();return
	elif w.state().steps_left>0:stop("已有其它寻路");return
	step_delay-=dt
	if step_delay>0:return
	var next=plan.next_cell(w,visited)
	if next.x<0:stop("没有更多安全可见脚格，请先移动至开阔练功地");return
	leg=next
	if not w.move_to_cell(leg,false,false):stop("合法相邻格无法实际到达")
func _battle_tick():
	if app.screen!="battle" or not is_instance_valid(app.stage) or app.sim==null or identity()!=identity_stamp:stop("战斗已切换");return
	var sim=app.sim
	if sim.battle_id!=battle_id:stop("当前战票已更换");return
	if sim.result=="":
		if not app.automated:stop("玩家切换手动战斗");return
		var turn=[sim.actor,sim.round_no,sim.pos]
		if turn!=observed_turn:observed_turn=turn;last_turn_at=Time.get_ticks_msec()
		elif Time.get_ticks_msec()-last_turn_at>30000:stop("普通战斗30秒未推进，等待本人处理");return
		# Do not automatically continue a life-loss route or use recovery items.
		for u in sim.units.values():
			if u.side=="ally" and str(u.id).begins_with("hero") and int(u.hp)<=0:stop("人物倒地，保留现场自行处理");return
		return
	if sim.result!="win":stop("遭遇战未胜，等待本人处理");return
	if result_at<0:result_at=Time.get_ticks_msec()
	if Time.get_ticks_msec()-result_at<int(plan.settings.win_display_seconds*1000):return
	if not battle_id in app.profile.claimed or int(app.profile.wins)!=win_before+1 or not app._wild_slot_current():
		if Time.get_ticks_msec()-result_at>2500:stop("胜利尚未真实保存，请本人重试结算")
		return
	completed+=1
	if completed>=plan.settings.max_battles:stop("达到本轮自动胜场上限");return
	if not plan.bag_ok(app.profile):stop("本机背包达到停止上限");return
	mode="returning";app.exit_battle()
	if app.screen!="world" or mode!="walking":stop("不能正常恢复原地图")
func _process(dt):
	if app==null:return
	if not active:
		# Button remains available on an eligible ordinary world.
		return
	if mode=="walking":_walk(dt)
	elif mode=="battle":_battle_tick()
func _input(ev:InputEvent):
	if not active:return
	if mode=="walking":
		if ev is InputEventMouseButton and ev.pressed:
			# Don't consume the dedicated button press; its own action stops.
			if is_instance_valid(button) and button.get_global_rect().has_point(ev.position):return
			stop("玩家接管地图操作")
		elif ev is InputEventKey and ev.pressed and not ev.echo:stop("玩家接管地图操作")
	elif mode=="battle" and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:stop("玩家接管战斗")
