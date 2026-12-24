extends ScrollContainer
## Original screenshot references: 2-column recipe list, cuisines and cooker-grade filter.
## CookHost remains the sole economic interaction.
signal back_requested
signal cook_requested(id:String)
signal hall_requested
signal xp_requested(mode:String,cuisine:int)
const Cook=preload("res://game/cooking.gd")
const Hall=preload("res://game/cooking_hall.gd")
const Reader=preload("res://world/source_reader.gd")
var p:Dictionary
var model=Cook.new()
var reader=Reader.new()
var icons={}
var cuisine:=2
var required:=1
var page:=0
var selected=""
var catalog:Array=[]
var cards:GridContainer
var stat:Label
var counter:Label
var detail:Label
var cooking:Button
var prev:Button
var next:Button
var legacy:Button
var bun:Button
var cuisine_buttons:Dictionary={}
var grade_buttons:Dictionary={}
func box(bg:Color,edge:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(2);s.set_corner_radius_all(5)
	for k in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:s.set_content_margin(k,4)
	return s
func txt(t:String,px:int=14,dark:bool=true)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",Color("#632b20") if dark else Color("#fff2bb"));return l
func button(t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.add_theme_color_override("font_color",Color("#6d2818"));b.add_theme_color_override("font_hover_color",Color("#652416"));b.add_theme_stylebox_override("normal",box(Color("#efc189"),Color("#a85c38")));b.add_theme_stylebox_override("hover",box(Color("#ffe19a"),Color("#ae5b3b")));b.pressed.connect(cb);b.focus_mode=FOCUS_NONE;return b
func setup(profile:Dictionary,source:String,supplement:String,world_map:String):
	name="ProfessionPage";p=profile;reader.open(source);size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;var center=CenterContainer.new();center.size_flags_horizontal=SIZE_EXPAND_FILL;center.size_flags_vertical=SIZE_EXPAND_FILL;add_child(center)
	var panel=PanelContainer.new();panel.custom_minimum_size=Vector2(438,485);panel.add_theme_stylebox_override("panel",box(Color("#d6a473"),Color("#9f4a34")));center.add_child(panel)
	var col=VBoxContainer.new();panel.add_child(col)
	var head=HBoxContainer.new();col.add_child(head);var title=txt("副 职 业   /   厨 师",22);title.size_flags_horizontal=SIZE_EXPAND_FILL;head.add_child(title);head.add_child(button("×",func():back_requested.emit()))
	stat=txt("正在核对原菜谱…",15);col.add_child(stat)
	var xp_actions=HBoxContainer.new();col.add_child(xp_actions)
	legacy=button("分配旧经验",func():xp_requested.emit("legacy",cuisine));legacy.name="AssignLegacyCuisine";xp_actions.add_child(legacy)
	bun=button("使用厨神包点",func():xp_requested.emit("bun",cuisine));bun.name="UseCuisineBun";xp_actions.add_child(bun)
	legacy.disabled=true;bun.disabled=true
	var source_hall=Hall.new();var hall_ok=source_hall.discover(source,supplement)
	var hall_text=txt("原厨师大厅/仙隐城实体均存在；入厅前实际核验。" if hall_ok else source_hall.why,12);hall_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;hall_text.custom_minimum_size=Vector2(410,32);col.add_child(hall_text)
	var cuisine_row=HBoxContainer.new();col.add_child(cuisine_row)
	for i in range(1,9):
		var b=button(Cook.CUISINES[i],_choose_cuisine.bind(i));b.toggle_mode=true;b.custom_minimum_size.x=40;cuisine_row.add_child(b);cuisine_buttons[i]=b
	var grade_row=HBoxContainer.new();col.add_child(grade_row)
	grade_row.add_child(txt("菜系等级",12))
	for i in range(1,11):
		var b=button(str(i),_choose_grade.bind(i));b.toggle_mode=true;grade_row.add_child(b);grade_buttons[i]=b
	cards=GridContainer.new();cards.columns=2;cards.add_theme_constant_override("h_separation",5);cards.add_theme_constant_override("v_separation",4);cards.size_flags_vertical=SIZE_EXPAND_FILL;col.add_child(cards)
	var nav=HBoxContainer.new();col.add_child(nav)
	counter=txt("",12);counter.size_flags_horizontal=SIZE_EXPAND_FILL;nav.add_child(counter)
	prev=button("‹",func():page=maxi(0,page-1);_show());nav.add_child(prev);next=button("›",func():page+=1;_show());nav.add_child(next)
	detail=txt("",13);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.custom_minimum_size=Vector2(414,35);col.add_child(detail)
	var foot=HBoxContainer.new();col.add_child(foot)
	foot.add_child(button("厨师大厅",func():hall_requested.emit()))
	cooking=button("烹饪制作",func():cook_requested.emit(selected));cooking.name="ProfessionCook";foot.add_child(cooking)
	foot.add_child(button("返回装备",func():back_requested.emit()))
	if not model.prepare(source):
		stat.text=model.reason;detail.text="本机源数据不足，无菜方制作。";cooking.disabled=true;return
	icons=reader._ani("ani/itemminicon.ani")
	_filter()
func _choose_cuisine(n:int):
	cuisine=n;page=0;selected="";_filter()
func _choose_grade(n:int):
	required=n;page=0;selected="";_filter()
func _filter():
	if model.recipes.is_empty():return
	var state=model.ledger(p)
	catalog=[]
	for id in model.recipes:
		var r=model.recipes[id][1]
		if r.cuisine==cuisine and r.req==required:catalog.append(id)
	catalog.sort_custom(func(a,b):return int(a)<int(b))
	for k in cuisine_buttons:cuisine_buttons[k].set_pressed_no_signal(int(k)==cuisine)
	for k in grade_buttons:grade_buttons[k].set_pressed_no_signal(int(k)==required)
	var g=model.grade(p,state,cuisine);var highest=model.grade(p,state)
	stat.text="最高菜系：%s　%s%d级 · 经验%d\n各系+旧总计%d · 旧经验待归入%d"%[model.grade_source.titles.get(highest,"未开放"),Cook.CUISINES[cuisine],g,model.cuisine_xp(state,cuisine),state.get("profession_xp",0),state.get("unassigned_xp",0)]
	legacy.disabled=state.is_empty() or int(state.get("unassigned_xp",0))<1 or not model.settings.allow_legacy_assignment
	bun.text="使用厨神包点 ×%d"%int(p.inventory.get(Cook.BUN,0));bun.disabled=not model.bun_ready(p,cuisine)
	_show()
func _show():
	for child in cards.get_children():cards.remove_child(child);child.queue_free()
	var state=model.ledger(p);var pages=maxi(1,ceili(float(catalog.size())/12.))
	page=clampi(page,0,pages-1)
	var in_view=catalog.slice(page*12,mini((page+1)*12,catalog.size()))
	if selected not in in_view:selected=in_view[0] if not in_view.is_empty() else ""
	for id in in_view:
		var r=model.current_recipe(p,id)
		if r.is_empty():continue
		var learnt=state.get("learned",{}).has(id)
		var b=button(("✓ " if learnt else "")+r.name+("\n已学 Lv."+str(r.level) if learnt else "\n未学"),_choose_recipe.bind(id));b.name="ProfessionRecipe_"+id;b.custom_minimum_size=Vector2(206,42)
		b.add_theme_font_size_override("font_size",13);b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.expand_icon=true;b.toggle_mode=true;b.set_pressed_no_signal(id==selected)
		var rel=str(icons.get("item"+r.product,""))
		if rel.begins_with("data/"):b.icon=reader.texture(reader.locate(rel))
		cards.add_child(b)
	var learned_count=0
	for id in catalog:
		if state.get("learned",{}).has(id):learned_count+=1
	counter.text="%s · 厨师%d级方：已学%d/%d    %d/%d页"%[Cook.CUISINES[cuisine],required,learned_count,catalog.size(),page+1,pages]
	prev.disabled=page<=0;next.disabled=page>=pages-1
	var r=model.current_recipe(p,selected)
	cooking.disabled=r.is_empty() or (model.grade(p,state,cuisine)<int(r.get("req",10)) and not model.can_cook_learned(p,state,r))
	detail.text="当前筛选没有经校验的菜方。" if r.is_empty() else "%s：原表耗时%d秒，所需厨师%d级。%s"%[r.name,r.seconds,r.req,"可打开真实地图灶位制作。" if not cooking.disabled else "厨师级别不足。"]
func _choose_recipe(id:String):
	selected=id;_show()
