extends Node
## Actual original city processing counter, never a substitute remote shop.
const Native=preload("res://game/native_production_counter.gd")
const Raw=preload("res://game/raw_collection.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var world
var profile:Dictionary
var source=""
var writer:Callable
var facts=Native.new()
var raw
var pane:Window
var title_:Label
var result:Label
var meter:ProgressBar
var start_btn:Button
var cancel_btn:Button
var row={}
var job={}
var started=0
func setup(w,p:Dictionary,root:String,write:Callable):
	name="NativeProductionHost";world=w;profile=p;source=root;writer=write
	w.map_changed.connect(func(_id):close())
	w.visibility_changed.connect(func():if not w.is_visible_in_tree():close())
func _exit_tree():writer=Callable();job={}
func blocked()->bool:return is_instance_valid(pane) and pane.visible
func _ensure()->bool:
	if facts.source!=source or not facts.fresh(false):return facts.prepare(source)
	return not facts.facts.is_empty()
func verified_marker(domain:String,id:String,cell:Vector2i)->bool:
	if domain!=Native.DOMAIN or not Native.SPECS.has(id) or not is_instance_valid(world) or not _ensure():return false
	return facts.mark(source,domain,id,cell,str(world.state().get("map","")))
func offer()->bool:
	if blocked():return true
	if not writer.is_valid() or not is_instance_valid(world) or world.is_queued_for_deletion() or Native.visitor(world):return false
	if is_instance_valid(world._merchant) and world._merchant.blocked():return false
	var s=world.state()
	if not Native.maybe_here(world,s) or not _ensure():return false
	var found=facts.at(world,source,true)
	if found.is_empty():return false
	row=found;job={}
	if raw==null or raw.source!=source or not raw.fresh():
		raw=Raw.new()
		if not raw.prepare(source,true):world.notice.emit("原生产资料未齐："+raw.reason+"；未加工。");return true
	_open();return true
func _label(v:VBoxContainer,txt:String,size_:int=15)->Label:
	var l=Label.new();l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.text=txt;l.add_theme_font_size_override("font_size",size_);v.add_child(l);return l
func _button(v:HBoxContainer,txt:String,n:String,fn:Callable)->Button:
	var b=Button.new();b.text=txt;b.name=n;b.pressed.connect(fn);v.add_child(b);return b
func _open():
	pane=Window.new();pane.name="OriginalProductionCounter";pane.title=str(row.name)+" · "+str(row.section);pane.transient=true;pane.exclusive=true;pane.min_size=Vector2i(320,200);add_child(pane);pane.close_requested.connect(close)
	var m=MarginContainer.new();pane.add_child(m);m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left","top","right","bottom"]:m.add_theme_constant_override("margin_"+k,12)
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",8);m.add_child(v)
	_label(v,str(row.name)+"　｜　"+str(row.section),22)
	_label(v,"5670 原地图域1000　原导航(%d,%d) · NPC%s。仅加工此类真实车载，不另发奖励。原模型/服务器队列未复原。"%[row.cell[0],row.cell[1],row.id],13)
	title_=_label(v,"",15);title_.custom_minimum_size=Vector2(320,50)
	meter=ProgressBar.new();meter.name="NativeProcessProgress";meter.max_value=100;meter.show_percentage=true;v.add_child(meter)
	result=_label(v,"",13);result.custom_minimum_size=Vector2(320,44)
	var actions=HBoxContainer.new();v.add_child(actions)
	start_btn=_button(actions,"开始加工","BeginNativeProcessing",start)
	cancel_btn=_button(actions,"取消加工","CancelNativeProcessing",cancel)
	_button(actions,"离开","LeaveNativeProcessing",close)
	_refresh();pane.popup_centered_clamped(Vector2i(520,310),.9)
func _refresh():
	if not is_instance_valid(pane):return
	var parts=Native.amount(raw,profile,int(row.kind));var names=[]
	for id in parts:names.append(str(raw.raw[id].name)+"×"+str(int(parts[id])))
	var ledger=raw.ledger(profile);var total=raw.cargo_total(ledger);var own=0
	for n in parts.values():own+=int(n)
	title_.text=("待加工："+ "、".join(names) if not names.is_empty() else "没有此类待加工原料。")+"\n其它原料保留：%d 单位；工作时长 %.1f 秒（本机关联现有加工参数）。"%[total-own,float(raw.settings.process_seconds)]
	start_btn.disabled=not job.is_empty() or parts.is_empty() or ledger.is_empty()
	cancel_btn.disabled=job.is_empty()
func _still_light()->bool:
	if not blocked() or not is_instance_valid(world) or world.is_queued_for_deletion() or not world.is_visible_in_tree() or Native.visitor(world):return false
	var s=world.state()
	return Native.maybe_here(world,s) and s.get("map")==row.physical and s.get("source")==source and Compare.same_data(s.get("cell"),row.foot) and s.get("tile_present")==s.get("tile_references") and s.get("tile_references",0)>0
func start():
	if not _still_light() or not job.is_empty():return
	var q=facts.begin(raw,profile,world,source,row)
	if not q.ok:result.text=q.message;_refresh();return
	job=q;started=Time.get_ticks_msec();meter.value=0;result.text=q.message+" 开始本机计时；移动、离开或离线不发成品。";_refresh()
func cancel():
	if job.is_empty():return
	job={};meter.value=0;result.text="已取消，原车载不动，不发成品。";_refresh()
func close():
	job={};row={}
	if is_instance_valid(pane):pane.hide();pane.queue_free()
	pane=null
func _process(_dt):
	if job.is_empty():return
	if not _still_light():close();return
	var elapsed=Time.get_ticks_msec()-started;meter.value=clampf(float(elapsed)*100./maxf(1.,float(job.ms)),0.,100.)
	if elapsed<int(job.ms):return
	var current=job;job={}
	var q=facts.finish(raw,profile,world,source,current)
	if not q.ok:meter.value=0;result.text=q.message;_refresh();return
	var saved=writer.call(q.profile) if writer.is_valid() else {"ok":false}
	if not saved is Dictionary or not saved.get("ok",false):meter.value=0;result.text="写入失败，原货保留。"+str(saved.get("message","") if saved is Dictionary else "");_refresh();return
	profile.clear();profile.merge(q.profile,true);result.text=q.message;world.notice.emit(q.message);meter.value=100;_refresh()
