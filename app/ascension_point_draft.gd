extends VBoxContainer
## Reuses actual validated point allowance + coefficient snapshot. Only the
## explicit final button requests allocation; no skill, rank or economy changes.
## Model status/preview+writer remain authoritative at commit.
var fields:Array=[]
var controls:Dictionary={}
var fill_buttons:Dictionary={}
var record:Dictionary={}
var profile:Dictionary={}
var before:Dictionary={}
var source_state:Dictionary={}
var status_fn:Callable
var submit_fn:Callable
var summary:Label
var confirm:Button
var clear:Button
var busy=false
var caption:String
var availability=0
var enabled=false
var row_labels={}
func label_(parent:Node,text:String)->Label:
	var l=Label.new();l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);return l
func setup(p:Dictionary,st:Dictionary,keys:Array,names:Dictionary,button_caption:String,button_name:String,status_cb:Callable,submit_cb:Callable)->void:
	name="AscensionPointDraft";fields=keys.duplicate();record=st.record.duplicate(true);profile=p;before=p.duplicate(true);source_state=st.duplicate(true);status_fn=status_cb;submit_fn=submit_cb
	availability=int(st.remaining);enabled=availability>0 and bool(st.config.get("enabled",false));caption=button_caption
	summary=label_(self,"")
	# No long disabled grid obstructing the next progression action when there
	# is no independent allowance. Keep a compact truthful count.
	var grid=GridContainer.new();grid.columns=4;grid.visible=availability>0;add_child(grid)
	for k in fields:
		label_(grid,str(names[k]));row_labels[k]=label_(grid,"")
		var n=SpinBox.new();n.min_value=0;n.max_value=availability;n.step=1;n.custom_minimum_size.x=84;n.editable=enabled;grid.add_child(n);controls[k]=n
		var all=Button.new();all.text="全加";all.custom_minimum_size.x=50;all.tooltip_text="把未分配的次数加入本项草案，不自动保存。";grid.add_child(all);fill_buttons[k]=all
		all.pressed.connect(_fill.bind(k));n.value_changed.connect(_changed)
	var actions=HBoxContainer.new();actions.visible=availability>0;add_child(actions)
	clear=Button.new();clear.name="ClearAscensionDraft";clear.text="撤回草案";clear.pressed.connect(_clear);actions.add_child(clear)
	confirm=Button.new();confirm.name=button_name;confirm.text=caption;confirm.custom_minimum_size.y=36;confirm.size_flags_horizontal=SIZE_EXPAND_FILL;confirm.pressed.connect(_apply);actions.add_child(confirm)
	_refresh()
func draft()->Dictionary:
	var out={}
	for k in fields:out[k]=int(controls[k].value)
	return out
func total()->int:
	var n=0
	for k in fields:n+=int(controls[k].value)
	return n
func _changed(_v:float)->void:
	if not busy:_refresh()
func _fill(k:String)->void:
	if not enabled or busy:return
	controls[k].value=int(controls[k].value)+maxi(0,availability-total())
func _clear()->void:
	busy=true
	for k in fields:controls[k].set_value_no_signal(0)
	busy=false;_refresh()
func _refresh()->void:
	busy=true
	var used=total();var left=maxi(0,availability-used)
	# Shared pool, not one independently spendable quota per field.
	for k in fields:
		var own=int(controls[k].value)
		controls[k].max_value=own+left
		fill_buttons[k].disabled=not enabled or left<=0
		row_labels[k].text="%d → %d 次（每次本机+%d）"%[int(record.points[k]),int(record.points[k])+own,int(record.coeff[k])]
	summary.text="本次草案 %d 次　确认后未分配 %d 次。已投入不可退回；不改变其他仙阶或元婴点。"%[used,left] if availability>0 else "当前独立次数已分配完毕。"
	if availability>0 and not enabled:summary.text="当前原规则或本机分配开关不可用；不修改已有次数。"
	confirm.disabled=not enabled or used<=0 or used>availability
	confirm.tooltip_text="%d 次独立属性确认，不可退回；由既有模型核实原次数和当前资格。"%used
	clear.disabled=used<=0
	busy=false
func _apply()->void:
	if busy or not enabled or confirm.disabled:return
	if profile!=before or not status_fn.is_valid() or not submit_fn.is_valid() or status_fn.call()!=source_state:
		summary.text="实际人物、原资格或本机参数已变化，请重新打开本页核对；未写档。";confirm.disabled=true;return
	var delta=draft()
	if total()<=0 or total()>availability:return
	busy=true
	# Caller uses the existing model's authoritative preview and CAS.
	submit_fn.call(delta,before.duplicate(true))
	busy=false
