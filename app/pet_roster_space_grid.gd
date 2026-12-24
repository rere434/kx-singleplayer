extends VBoxContainer
## Two nine-cell rows below the first echelon, as in the guide. These unlock
## permanent roster storage only, never extra combat seats or deputy/summon rights.
signal finished(result:Dictionary)
const Space=preload("res://game/pet_roster_space.gd")
var p={};var limit=24;var writer:Callable
var slots:Array[Button]=[];var note:Label;var dialog:ConfirmationDialog;var ticket={}
func _ready():
	for tier in 2:
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",1);add_child(row)
		var lab=Label.new();lab.text="二" if tier==0 else "三";lab.tooltip_text="第%s梯队·随身空间"%lab.text;row.add_child(lab)
		for i in 9:
			var b=Button.new();row.add_child(b);b.custom_minimum_size=Vector2(23,21);b.add_theme_font_size_override("font_size",10)
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.pressed.connect(select.bind(tier*9+i));slots.append(b)
	note=Label.new();note.add_theme_font_size_override("font_size",11);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(note)
	dialog=ConfirmationDialog.new();dialog.title="开启幻兽空间";dialog.ok_button_text="确定";dialog.cancel_button_text="取消";dialog.confirmed.connect(commit);dialog.canceled.connect(func():ticket={});add_child(dialog)
func bind_model(model:Dictionary,legacy:int,write:Callable,v:Dictionary):
	p=model;limit=legacy;writer=write
	if slots.size()!=18:return
	for i in 18:
		var b=slots[i];b.text=str(i%9+1);b.disabled=not v.ok
		if not v.ok:b.tooltip_text=v.message;continue
		var opened=i<int(v.opened);var current=i==int(v.opened);var level=int(v.levels[i]);var enabled=current and int(v.level)>=level
		b.modulate=Color("#edca86") if opened else (Color("#f8ae65") if enabled else Color("#aaa49c"));b.tooltip_text=Space.slot_name(i)+" · "+("已开" if opened else "人物%d级，按序免费开启"%level)
		b.accessibility_name=b.tooltip_text
	if not v.ok:note.text=v.message;return
	note.text="原随身格 %d/18 已登记，不是出战位。"%int(v.opened)
	if v.legacy:note.text+=" 旧容量保底 %d。"%int(v.state.floor)
	if v.current_over>0:note.text+=" 现有超额宠保留；未腾出空间前暂停领取。"
func select(index:int):
	ticket={};var q=Space.preview(p,limit,index)
	if not q.ok:note.text=q.message;return
	ticket=q;dialog.dialog_text=q.message;dialog.popup_centered()
func commit():
	var q=ticket;ticket={}
	var r=Space.confirm(p,limit,q,writer);note.text=r.message;finished.emit(r)
