extends Window
## Original right-click heart package. No map transfer or remote trade.
signal changed(message:String)
const S=preload("res://quests/school_hearts/source.gd")
const K=preload("res://quests/school_hearts/contract.gd")
var profile:Dictionary
var writer:Callable
var source
var worker:Thread
var q={}
var note:Label
var action:Button
func _exit_tree():
	if worker!=null:worker.wait_to_finish();worker=null
func load_source(r:String,s:int):
	var x=S.new();x.root=r;x.active=s;x.policy=S.config()
	if not x.policy.is_empty() and x.policy.enabled:x.source_ok=x.read_rows()
	return x
func open(p:Dictionary,r:String,sink:Callable):
	profile=p;writer=sink;name="SchoolHeartPackUse";title="五行蛋宠之心礼包";size=Vector2i(444,190);transient=true;exclusive=true
	close_requested.connect(queue_free)
	var base=VBoxContainer.new();add_child(base);base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);base.add_theme_constant_override("separation",12)
	note=Label.new();note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size.y=110;note.text="核对原礼包及本人任务签发，未消费。";base.add_child(note)
	var row=HBoxContainer.new();base.add_child(row);action=Button.new();action.name="SchoolHeartPackConfirm";action.text="确认使用1包";action.disabled=true;row.add_child(action);action.pressed.connect(commit)
	var cancel=Button.new();cancel.text="取消";row.add_child(cancel);cancel.pressed.connect(queue_free);cancel.grab_focus();popup_centered()
	var job=load_source.bind(r,K.H.school(p))
	if OS.has_feature("web") and not OS.has_feature("threads"):call_deferred("single",job)
	else:
		worker=Thread.new();if worker.start(job)!=OK:worker=null;call_deferred("single",job)
func single(job:Callable):finish(job.call())
func finish(s):source=s;q=K.pack_quote(profile,s);note.text=q.message;action.disabled=not q.ok
func _process(_dt:float):
	if worker!=null and not worker.is_alive():var t=worker.wait_to_finish();worker=null;finish(t)
func commit():
	if q.is_empty() or not writer.is_valid():return
	var result=K.pack_open(profile,source,q)
	if not result.ok:note.text=result.message;action.disabled=true;return
	var save=writer.call(result.profile)
	if not save is Dictionary or not save.get("ok",false):note.text="保存失败，保留原包；没有取得五心。";return
	profile.assign(result.profile);changed.emit(result.message);queue_free()
