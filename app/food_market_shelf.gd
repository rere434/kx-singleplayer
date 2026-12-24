extends VBoxContainer
## Historical ordinary shop layout; all actual goods come from the selected source shop, not the artwork.
const Rack=preload("res://app/art/ordinary_shop_skin.gd")
const Pics=preload("res://runtime/native_item_frame0.gd")
signal item_picked(id:String)
signal page_turned
var panel=Control.new()
var grid=GridContainer.new()
var back=Button.new();var forward=Button.new();var paging=Label.new()
var choices:Array=[]
var products={}
var images={}
var original={}
var page=0
var chosen=""
var fallback_title="食材柜台"
func setup(source:String,stock:Array,items:Dictionary):
	choices=stock.duplicate();products=items;images=Pics.read_exact(source,choices);original=Rack.read(source)
	var hold=CenterContainer.new();add_child(hold);hold.add_child(panel);panel.custom_minimum_size=Rack.SPEC
	if original.texture!=null:
		var bg=TextureRect.new();panel.add_child(bg);bg.texture=original.texture;bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.size=Rack.SPEC;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	else:
		var bg=Panel.new();panel.add_child(bg);bg.size=Rack.SPEC;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var style=StyleBoxFlat.new();style.bg_color=Color("#6f5148");style.border_color=Color("#c9a178");style.set_border_width_all(1);style.set_corner_radius_all(6);bg.add_theme_stylebox_override("panel",style)
		var label=Label.new();panel.add_child(label);label.text=fallback_title;label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.position=Vector2(20,9);label.size=Vector2(177,32)
	panel.add_child(grid);grid.position=Rack.GRID;grid.columns=5;grid.add_theme_constant_override("h_separation",Rack.STEP-Rack.CELL);grid.add_theme_constant_override("v_separation",Rack.STEP-Rack.CELL)
	var nav=HBoxContainer.new();add_child(nav);nav.alignment=BoxContainer.ALIGNMENT_CENTER
	for c in [back,paging,forward]:nav.add_child(c)
	back.text="‹";forward.text="›";back.tooltip_text="上一页";forward.tooltip_text="下一页";back.pressed.connect(turn.bind(-1));forward.pressed.connect(turn.bind(1))
	paint()
func turn(d:int):
	var n=clampi(page+d,0,maxi(0,ceili(choices.size()/20.)-1));if n==page:return
	page=n;chosen="";page_turned.emit();paint()
func pick(id:String):
	if not choices.slice(page*20,(page+1)*20).has(id):return
	chosen=id;mark(id);item_picked.emit(id)
func mark(id:String):
	chosen=id
	for b in grid.get_children():
		b.button_pressed=b.get_meta("source_id")==id
func paint():
	for c in grid.get_children():grid.remove_child(c);c.queue_free()
	var pages=maxi(1,ceili(choices.size()/20.));back.disabled=page==0;forward.disabled=page+1>=pages;paging.text="第 %d / %d 页 · %d 件"%[page+1,pages,choices.size()]
	for id in choices.slice(page*20,(page+1)*20):
		var b=Button.new();grid.add_child(b);b.set_meta("source_id",id);b.custom_minimum_size=Vector2(Rack.CELL,Rack.CELL)
		b.clip_text=true;b.focus_mode=Control.FOCUS_ALL;b.expand_icon=true;b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.toggle_mode=true;b.button_pressed=id==chosen;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		var data=images.get(id,{});var has_image=data.get("status")=="ready" and data.get("texture")!=null
		if has_image:b.icon=data.texture
		else:b.text=str(products[id].name);b.add_theme_font_size_override("font_size",12)
		for st in ["normal","hover","pressed","focus","hover_pressed"]:
			var box=StyleBoxFlat.new();box.set_content_margin_all(1);box.set_corner_radius_all(3)
			box.bg_color=Color(0,0,0,.08 if has_image else .34)
			if st!="normal":box.set_border_width_all(2);box.border_color=Color("#fce29f")
			b.add_theme_stylebox_override(st,box)
		b.tooltip_text="%s · 原物品 %s\n原表标价 %d%s"%[products[id].name,id,products[id].price,"" if has_image else "\n本机无可核的原图标，显示原名。"]
		b.pressed.connect(pick.bind(id))
