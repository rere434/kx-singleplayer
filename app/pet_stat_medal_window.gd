extends Window
## Source-referenced local view: original detailed pet stat sheet / tooltip, not an original client capture.
const Medals=preload("res://game/pet_stat_medals.gd")
const Reader=preload("res://world/source_reader.gd")
const INK=Color("#4b2e26")
var fact={}
var summary:Label
var rows={}
var artwork_note:Label
var marker:Texture2D
func st(bg:Color,border:Color,w:int=1)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=border;s.set_border_width_all(w);s.set_corner_radius_all(6)
	s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=7;s.content_margin_bottom=7;return s
func label(parent:Node,s:String,font:int=15,color:Color=INK)->Label:
	var x=Label.new();x.text=s;x.add_theme_color_override("font_color",color);x.add_theme_font_size_override("font_size",font);parent.add_child(x);return x
func original(root_path:String)->Texture2D:
	if root_path.is_empty():return null
	var reader=Reader.new();reader.open(root_path)
	var rel="data/interface/eudemon/medalico.dds"
	if reader._ani("ani/control.ani").get("eudemon_medalico","")!=rel:return null
	var path=reader.locate(rel)
	if path.is_empty() or FileAccess.get_size(path)>8192:return null
	var image=reader.decode_image(path)
	if image==null or image.get_width()!=16 or image.get_height()!=16:return null
	if image.is_compressed() and image.decompress()!=OK:return null
	if not image.get_used_rect().has_area():return null
	return ImageTexture.create_from_image(image)
func open(p:Dictionary,seat:String,births,root_path:String,portrait:Texture2D)->void:
	var pet=p.get("pets",{}).get(seat,{})
	name="PetStatMedalWindow";title="幻兽列表 · 详细 / 综合素质";size=Vector2i(570,450);min_size=Vector2i(570,450);unresizable=true;transient=true;exclusive=true
	close_requested.connect(queue_free)
	var base=PanelContainer.new();base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);base.add_theme_stylebox_override("panel",st(Color("#f1d6b4"),Color("#966244"),2));add_child(base)
	var v=VBoxContainer.new();base.add_child(v)
	var header=HBoxContainer.new();v.add_child(header)
	if portrait!=null:
		var face=TextureRect.new();face.texture=portrait;face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;face.custom_minimum_size=Vector2(44,44);header.add_child(face)
	var who=VBoxContainer.new();header.add_child(who);label(who,str(pet.get("name","幻兽"))+"　·　个体勋章",20)
	label(who,"幻兽列表 / 详细 / 综合素质",12,Color("#795636"))
	fact=Medals.inspect(p,seat,births,Medals.rules());marker=original(root_path)
	var table=GridContainer.new();table.columns=4;table.add_theme_constant_override("h_separation",13);table.add_theme_constant_override("v_separation",3);v.add_child(table)
	for head in ["属性","出生 → 当前初始 / 上限","初始勋章","属性成长"]:label(table,head,13)
	if fact.ok:
		for key in Medals.KEYS:
			var f:Dictionary=fact.facts[key];label(table,Medals.TITLE[key],15)
			label(table,"%d → %d / %d"%[f.born,f.current,f.cap],15)
			var cell=HBoxContainer.new();table.add_child(cell)
			if f.initial and marker!=null:
				var original_icon=TextureRect.new();original_icon.texture=marker;original_icon.stretch_mode=TextureRect.STRETCH_KEEP_CENTERED;cell.add_child(original_icon)
			var badge=label(cell,("+1%　已满" if f.initial else ("未满" if f.eligible else "未核")),14,Color("#8c341b") if f.initial else Color("#785c48"))
			badge.mouse_filter=Control.MOUSE_FILTER_STOP;badge.tooltip_text="勋章：增加1%%的幻兽%s值，仅作用在该宠该项。"%Medals.TITLE[key] if f.initial else "未获勋章；不从模板或战斗面板反推。";rows[key]=badge
			label(table,"未知",13,Color("#806855"))
	summary=label(v,("本宠已获初始勋章："+("、".join(fact.names) if not fact.names.is_empty() else "无")) if fact.ok else str(fact.message),15);summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var proof=label(v,("依据："+str(fact.source)) if fact.ok else "原档不变。",12);proof.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var n=label(v,"原规：同一属性的初始与成长各满可各得1%。当前无已核个体成长记录，所以不计算第二枚。幸运没有对应已证勋章。",13);n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	artwork_note=label(v,"图标：本机原至尊勋章DDS已核。" if marker!=null else "本机未载入该勋章原图标，以上用文字标记。",12,Color("#77563e"))
	var extra=preload("res://game/roster_bath.gd").row(pet)
	label(v,"其他素质　/　清洁度："+str(extra.get("text",extra.get("message","未记录"))),14)
	var back=Button.new();back.text="返回幻兽名单";back.pressed.connect(queue_free);v.add_child(back);popup_centered()
