extends VBoxContainer
## Independent scene. The host handles navigation, sim and economy isolation.
signal start_requested(ids:Array)
signal pet_trial_requested(ids:Array)
var art_trial:Button
var art_ready=false
signal back_requested
signal discovery_requested
const Avatar=preload("res://units/unit_avatar.gd")
const GOLD=Color("#f8d694")
const MIST=Color("#d7d9c6")
const TEAL=Color("#b2e6d2")
const WARM=Color("#ffbe98")
class Stage extends Control:
	func _draw():
		var r=size;var mid=Vector2(r.x*.5,r.y*.78)
		draw_rect(Rect2(Vector2.ZERO,r),Color("#223c39"))
		for i in 3:
			var poly:=PackedVector2Array([Vector2(0,r.y)])
			for k in 19:
				var x=k*r.x/18.0
				poly.append(Vector2(x,r.y*(.33+i*.16+.07*sin(k*.7+i*.8)+.04*sin(k*1.91))))
			poly.append(r);draw_colored_polygon(poly,[Color("#29423f"),Color("#304c45"),Color("#385648")][i])
		for j in 2:
			var pts:=PackedVector2Array()
			for i in 65:
				var a:=TAU*i/64;var rad=minf(92.,r.x*.4)*(1.-j*.07)
				pts.append(mid+Vector2(cos(a)*rad,sin(a)*rad*.18))
			draw_polyline(pts,Color("#b1a875"),1.,true)
var catalog:RefCounted
var rows:Array=[]
var cards:Array=[]
var launch:Button
var status:Label
var note:Label
var _built:=false
func setup(k:RefCounted):
	catalog=k
	if _built:_populate()
func _ready():
	_build();_populate()
func _label(par:Control,t:String,n:int,col:Color,wrap:=false)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",n);l.add_theme_color_override("font_color",col)
	if wrap:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	par.add_child(l);return l
func _button(par:Control,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=32;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.pressed.connect(cb);par.add_child(b);return b
func _end():
	var fill=Control.new();fill.size_flags_horizontal=Control.SIZE_EXPAND_FILL;return fill
func _skin():
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#493e33");skin.border_color=Color("#927754");skin.set_border_width_all(1);skin.set_corner_radius_all(4);skin.content_margin_top=8;skin.content_margin_bottom=8;skin.content_margin_left=14;skin.content_margin_right=14;return skin
func _build():
	if _built:return
	_built=true;add_theme_constant_override("separation",6)
	var head=HBoxContainer.new();add_child(head)
	_label(head,"自选演武",23,GOLD);head.add_child(_end());_button(head,"发现更多本机物种",func(): discovery_requested.emit());_button(head,"返回",func(): back_requested.emit())
	note=_label(self,"从本机可显示的物种里选两位对手。演武不发奖励，也不改变宠物、任务或装备。",15,MIST,true)
	var strip=HBoxContainer.new();strip.add_theme_constant_override("separation",10);add_child(strip)
	for i in 2:
		var panel=PanelContainer.new();panel.size_flags_horizontal=SIZE_EXPAND_FILL;panel.add_theme_stylebox_override("panel",_skin());strip.add_child(panel)
		var v=VBoxContainer.new();v.add_theme_constant_override("separation",5);panel.add_child(v)
		var title=HBoxContainer.new();v.add_child(title);_label(title,["第一席","第二席"][i],17,GOLD);title.add_child(_end())
		var box=OptionButton.new();box.custom_minimum_size=Vector2(155,32);title.add_child(box)
		var st=Stage.new();st.custom_minimum_size=Vector2(175,165);st.clip_contents=true;st.mouse_filter=Control.MOUSE_FILTER_IGNORE;v.add_child(st)
		var av=Avatar.new();av.name="NativePreview";st.add_child(av)
		st.resized.connect(func():av.position=Vector2(st.size.x*.5,st.size.y*.78))
		var tag=_label(v,"",16,TEAL);var info=_label(v,"",13,MIST,true);var compat=_label(v,"",13,MIST,true)
		var btns=HBoxContainer.new();v.add_child(btns)
		var attack=_button(btns,"试动作",_act.bind(i,"attack"))
		var reset=_button(btns,"待机",_act.bind(i,"idle"))
		cards.append({"select":box,"native":av,"stage":st,"tag":tag,"info":info,"compat":compat,"attack":attack,"reset":reset,"row":{},"ready":false})
		box.item_selected.connect(func(_j):_choose(i))
	var footer=HBoxContainer.new();add_child(footer);launch=_button(footer,"开始演武",_go);art_trial=_button(footer,"借宠试神技",func():pet_trial_requested.emit(_ids()));art_trial.disabled=true;art_trial.tooltip_text="只在无奖演武借用火云老道与孙悟空，各有一级神技；不改变你的宠物或门派。";status=_label(footer,"",15,MIST);footer.add_child(_end())
	_label(self,"选择页和站位数值为单机设计；外观、贴图和动作读本机。地图上的「抓蛋宠区域」不是这里的刷怪表。",13,MIST,true)
func show_pet_trial(arts):
	art_ready=arts!=null and arts.rows.size()==2 and catalog!=null and catalog.rows.has("200110") and catalog.rows.has("211300")
	_refresh()
func _populate():
	if not _built:return
	rows=catalog.options() if catalog!=null and catalog.has_method("options") else []
	for i in 2:
		var box:OptionButton=cards[i].select
		box.clear()
		for t in rows:
			box.add_item(str(t.name));box.set_item_metadata(box.item_count-1,t.type_id)
		if box.item_count>0:box.select(mini(i,box.item_count-1))
		box.disabled=box.item_count<2
		_choose(i)
	_refresh()
func _choose(i:int):
	var c:Dictionary=cards[i];var box:OptionButton=c.select;var pos:=box.selected
	var a:Node2D=c.native;c.ready=false;c.row={};a.visible=false;c.attack.disabled=true;c.reset.disabled=true
	if pos<0 or pos>=rows.size():
		c.tag.text="无可用原物种";c.info.text="请选完整的本机客户端目录。";c.compat.text="";_refresh();return
	var t:Dictionary=rows[pos];c.row=t
	var ok:bool=a.configure(catalog.root_path,t.avatar,"idle");a.visible=ok;c.ready=ok;c.attack.disabled=not ok;c.reset.disabled=not ok
	if ok:a.set_height_px(100);a.set_facing(1 if i==0 else -1)
	a.position=Vector2(c.stage.size.x*.5,c.stage.size.y*.78)
	c.tag.text=str(t.name)+"　·　外观 "+str(t.look)
	c.info.text="物种 "+str(t.type_id)+"　/　"+str(t.actions.size())+" 种原动作　/　"+str(t.bones)+" 骨"
	var parts:Array=[]
	if t.shared_look>1:parts.append("此外观被 "+str(t.shared_look)+" 条物种记录共用")
	if t.missing.size()>0:parts.append("缺动作："+", ".join(t.missing))
	if t.practice_skill!="":parts.append("演武采用源表同号技能 "+t.practice_skill)
	else:parts.append("演武仅普攻；未确认原敌人技能")
	if not ok:parts=["加载原模型失败，不可开战"]
	c.compat.text="；".join(parts);_refresh()
func _act(idx:int,act:String):
	var c:Dictionary=cards[idx]
	if c.ready:c.native.set_action(act);c.native.reset_action()
func _ids()->Array:
	if cards.size()!=2 or not cards[0].ready or not cards[1].ready:return []
	return [cards[0].row.type_id,cards[1].row.type_id]
func _refresh():
	if launch==null:return
	var ids:=_ids();launch.disabled=ids.size()!=2 or ids[0]==ids[1]
	if art_trial!=null:art_trial.disabled=launch.disabled or not art_ready
	if rows.size()<2:status.text="未找到两种可用原物种。"
	elif ids.size()!=2:status.text="模型尚未就绪。"
	elif ids[0]==ids[1]:status.text="请选择不同的两种对手。"
	else:status.text="无掉落  ·  "+str(cards[0].row.name)+"　和　"+str(cards[1].row.name)
func _go():
	var ids:=_ids()
	if ids.size()==2 and ids[0]!=ids[1]:start_requested.emit(ids)
