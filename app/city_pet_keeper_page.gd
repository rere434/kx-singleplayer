extends VBoxContainer
signal back_requested
const Keeper=preload("res://game/city_pet_keeper.gd")
const Stars=preload("res://game/local_star_assessment.gd")
const Reader=preload("res://world/source_reader.gd")
var api=Keeper.new();var reader=Reader.new();var looks={};var faces={}
var profile={};var entry="";var writer:Callable
var cards:GridContainer;var carry:VBoxContainer;var note:Label;var page_label:Label;var count:Label
var go_back:Button;var prev:Button;var next:Button;var confirm:ConfirmationDialog
var store_buttons={};var take_buttons={};var marks={"deposit":{},"withdraw":{}}
var batch={};var token=0;var page_index=0
func label_at(parent,n:String)->Label:
	var l=Label.new();l.text=n;parent.add_child(l);return l
func btn(parent,n:String,cb:Callable)->Button:
	var b=Button.new();b.text=n;b.pressed.connect(cb);parent.add_child(b);return b
func setup(p:Dictionary,root_path:String,birth,kind:String,state:Dictionary,talk:bool,save_:Callable)->void:
	name="CityPetKeeper";profile=p;entry=kind;writer=save_;api.open(root_path,birth,state,talk)
	reader.open(root_path);faces=reader._ani("ani/EudemonFace.ani")
	var dup={}
	for l in reader._bytes("ini/EudemonType.ini",4*1024*1024).get_string_from_ascii().split("\n",false):
		var f=l.strip_edges().split("\t",true)
		if f.size()>80 and f[0].is_valid_int() and f[79].is_valid_int():
			if looks.has(f[0]) or dup.has(f[0]):dup[f[0]]=true;looks.erase(f[0])
			else:looks[f[0]]=str(int(f[79]))
	var band=HBoxContainer.new();add_child(band)
	var heading=label_at(band,"白大姐  ·  幻兽仓库");heading.add_theme_color_override("font_color",Color("#f9c69c"));heading.add_theme_font_size_override("font_size",23)
	var spacer=Control.new();spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL;band.add_child(spacer);go_back=btn(band,"返回",func():back_requested.emit())
	note=label_at(self,"");note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var columns=HBoxContainer.new();columns.add_theme_constant_override("separation",14);columns.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(columns)
	var left=frame(columns);var right=frame(columns);count=label_at(left,"");label_at(right,"随身幻兽  ·  选择寄存个体")
	cards=GridContainer.new();cards.columns=2;left.add_child(cards)
	var nav=HBoxContainer.new();left.add_child(nav);prev=btn(nav,"上一页",move_page.bind(-1));page_label=label_at(nav,"");next=btn(nav,"下一页",move_page.bind(1))
	batch["withdraw"]=btn(left,"取出所选（本机批量）",multi.bind("withdraw"))
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;right.add_child(sc)
	carry=VBoxContainer.new();carry.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(carry)
	batch["deposit"]=btn(right,"寄存所选（本机批量）",multi.bind("deposit"))
	confirm=ConfirmationDialog.new();confirm.title="确认转移这些个体？";add_child(confirm)
	confirm.confirmed.connect(do_commit);confirm.canceled.connect(cancel)
	refresh();note.text=("与仙隐城白大姐当面存取。" if entry=="npc" else ("本机测试柜台已显式开启，不是原版远程仓。" if api.access(entry) else "只读：仙隐城白大姐(301,235)处存取；这不是房屋仓。"))+" 每页10只，共30格，不自动存整队。"
func frame(parent)->VBoxContainer:
	var pan=PanelContainer.new();pan.size_flags_horizontal=Control.SIZE_EXPAND_FILL;pan.size_flags_vertical=Control.SIZE_EXPAND_FILL;parent.add_child(pan)
	var sb=StyleBoxFlat.new();sb.bg_color=Color("#38282b");sb.border_color=Color("#bb8a70");sb.set_border_width_all(2);sb.set_corner_radius_all(5);sb.content_margin_left=9;sb.content_margin_right=9;sb.content_margin_top=7;sb.content_margin_bottom=7;pan.add_theme_stylebox_override("panel",sb)
	var v=VBoxContainer.new();pan.add_child(v);return v
func move_page(delta:int):page_index=clampi(page_index+delta,0,2);refresh()
func portrait(q:Dictionary)->Texture2D:
	var face="face"+str(looks.get(str(q.get("type_id","")),""))
	var path=str(faces.get(face,""));if not path.begins_with("data/eudemonface/") or path.get_file()!=path.trim_prefix("data/eudemonface/"):return null
	return reader.texture(reader.locate(path))
func line(box,op:String,k:String,q:Dictionary):
	var row=HBoxContainer.new();box.add_child(row);row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var checked=CheckBox.new();row.add_child(checked);checked.set_pressed_no_signal(marks[op].has(k));checked.disabled=not api.access(entry) or not Keeper.config().get("allow_selected_batch",false)
	checked.toggled.connect(mark.bind(op,k))
	var texture=TextureRect.new();texture.custom_minimum_size=Vector2(32,32);texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;texture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;texture.texture=portrait(q);row.add_child(texture)
	var stars=Stars.effective(q);var l=label_at(row,"%s\nLv.%s  %s"%[q.get("name","?"),q.get("level","?"),str(stars)+"★" if stars>=0 else "未核星"]);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var a=q.get("birth6",{});var ident=str(a.get("uid","")) if a is Dictionary else "";l.tooltip_text="%s\n%s\n已记录的当前个体六维：%s"%[k,ident,str(a.get("current",{})) if a is Dictionary else "未核"]
	var b=btn(row,"存入" if op=="deposit" else "取出",ask.bind(op,[k]));b.disabled=not api.access(entry);b.tooltip_text=l.tooltip_text
	if op=="deposit":store_buttons[k]=b
	else:take_buttons[k]=b
func mark(v:bool,op:String,k:String):
	if v:marks[op][k]=true
	else:marks[op].erase(k)
func refresh():
	for box in [cards,carry]:
		for c in box.get_children():box.remove_child(c);c.queue_free()
	store_buttons.clear();take_buttons.clear();var data=Keeper.storage(profile)
	var pets=data.get("pets",{});var ids=pets.keys();ids.sort()
	count.text="幻兽仓  %d / 30"%pets.size();page_label.text=" %d / 3 "%(page_index+1);prev.disabled=page_index==0;next.disabled=page_index==2
	for pos in range(page_index*10,(page_index+1)*10):
		if pos<ids.size():line(cards,"withdraw",ids[pos],pets[ids[pos]])
		else:var l=label_at(cards,"  %02d    空位"%(pos+1));l.modulate=Color("#bd9e92");l.custom_minimum_size=Vector2(155,42)
	var keys_=profile.get("pets",{}).keys();keys_.sort()
	for k in keys_:
		if profile.pets[k] is Dictionary:line(carry,"deposit",k,profile.pets[k])
	for b in batch.values():b.disabled=not data.ok or not api.access(entry) or not Keeper.config().get("allow_selected_batch",false)
	if not data.ok:note.text=data.message
func multi(op:String):ask(op,marks[op].keys())
func ask(op:String,keys_:Array):
	var r=api.quote(profile,entry,op,keys_);note.text=r.message
	if r.ok:token=r.token;confirm.dialog_text=r.message;confirm.popup_centered()
func cancel():token=0;api.cancel()
func do_commit():
	var r=api.commit(profile,token,writer);token=0
	if r.ok:marks={"deposit":{},"withdraw":{}}
	refresh();note.text=r.message
