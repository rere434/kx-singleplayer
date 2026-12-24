extends VBoxContainer
## Display only the established trades of this independently verified original NPC.
## All pricing, source checks, item identity and mutation remain in each existing service.
signal back_requested
const MODES={"gem_worker":["jewel","fusion"],"level_smith":["level","lower"],"quality_smith":["quality"],"addition_smith":["addition","high_add"]}
const PAGES={"jewel":preload("res://app/socket_page.gd"),"fusion":preload("res://app/gem_fusion_page.gd"),"level":preload("res://app/equipment_forge_page.gd"),"lower":preload("res://app/equipment_downgrade_page.gd"),
	"quality":preload("res://app/quality_page.gd"),"addition":preload("res://app/addition_page.gd"),"high_add":preload("res://app/equipment_high_add_page.gd")}
const LABEL={"jewel":"宝石镶嵌／替换","fusion":"宝石融合","level":"提升装备等级","lower":"降低装备所需等级","quality":"改良装备品质","addition":"普通装备追加","high_add":"高级装备追加"}
var service=""
var p:Dictionary
var path:String
var book
var present:Callable
var write:Callable
var menu:VBoxContainer
var child
var art=preload("res://app/npc_dialog_art.gd").new()
var notice:Label
var option_grid:GridContainer
var generation:=0
func setup(kind:String,p_:Dictionary,s:String,b,here:Callable,save:Callable):
	service=kind;p=p_;path=s;book=b;present=here;write=save
	menu=VBoxContainer.new();add_child(menu)
	art.setup(s)
	menu.add_spacer(true)
	var panel=PanelContainer.new();menu.add_child(panel)
	var bg=art.tex("bg",1)
	if bg!=null:
		var skin=StyleBoxTexture.new();skin.texture=bg
		for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_texture_margin(side,18);skin.set_content_margin(side,20)
		panel.add_theme_stylebox_override("panel",skin)
	else:
		var skin=StyleBoxFlat.new();skin.bg_color=Color("#f3e1c2");skin.border_color=Color("#cb8b74");skin.set_border_width_all(2);skin.set_content_margin_all(18);panel.add_theme_stylebox_override("panel",skin)
	var col=VBoxContainer.new();panel.add_child(col)
	notice=Label.new();notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;notice.add_theme_color_override("font_color",Color("#693723"));notice.text="材料须另备。选下方项目先看装备和消耗，确认后才办理。";col.add_child(notice)
	option_grid=GridContainer.new();option_grid.columns=2;col.add_child(option_grid)
	if kind=="gem_worker":notice.text="想镶嵌、替换已有孔的宝石，还是融合手中同种同阶的石？开洞请找对应工匠。"
	var items:Array=MODES.get(kind,[]).duplicate()
	if kind=="level_smith":items=["level","exchange","lower"]
	items.append("exit")
	for op in items:
		var btn=Button.new();btn.name=op;btn.flat=true;btn.icon=art.tex("choice");btn.alignment=HORIZONTAL_ALIGNMENT_LEFT;btn.size_flags_horizontal=SIZE_EXPAND_FILL
		btn.add_theme_constant_override("icon_max_width",20);btn.add_theme_color_override("font_color",Color("#853d2d"));btn.add_theme_color_override("font_hover_color",Color("#ae332b"));btn.add_theme_color_override("font_disabled_color",Color("#807269"));option_grid.add_child(btn)
		if op=="exit":btn.text="离开";btn.pressed.connect(func():back_requested.emit())
		elif op=="exchange":btn.text="兑换强化斑斓石（待核配方）";btn.disabled=true;btn.tooltip_text="原对话有此项；本机未确认兑换数量和条件，不会收材料。"
		else:btn.text=LABEL[op];btn.pressed.connect(open.bind(op))
func open(op:String)->void:
	if not op in MODES.get(service,[]) or is_instance_valid(child) or not present.is_valid() or not present.call():return
	if op=="quality" and (book.quality_source==null or book.quality_source.source!=path or not book.quality_source.current(true)):
		notice.text="本机原品质表缺失或已变化，请重新导入后再来。";return
	generation+=1;var visit=generation
	menu.hide();child=PAGES[op].new();child.onsite=true;add_child(child)
	child.size_flags_horizontal=SIZE_EXPAND_FILL;child.size_flags_vertical=SIZE_EXPAND_FILL
	child.persist_profile=_save.bind(visit);child.back_requested.connect(_back.bind(visit))
	match op:
		"jewel","fusion":child.setup(p,path,book.socket_source)
		"quality":child.setup(p,path,book.quality_source,book.socket_source)
		"addition":child.setup(p,path,book.addition_source)
		_:child.setup(p,path,book)
func _save(c:Dictionary,visit:int)->Dictionary:
	if visit!=generation or not is_instance_valid(child) or not child.is_visible_in_tree() or not present.is_valid() or not write.is_valid():
		return {"ok":false,"message":"锻造界面或原地已失效，交易未保存。"}
	# The bound world writer deep-checks the exact NPC, location and source immediately before CAS.
	return write.call(c)
func _back(visit:int)->void:
	if visit!=generation:return
	revoke(false);menu.show()
func revoke(clear_host:=true)->void:
	generation+=1
	if is_instance_valid(child):
		if child.system.has_method("cancel"):child.system.cancel()
		child.persist_profile=Callable();child.hide();child.queue_free();child=null
	if clear_host:present=Callable();write=Callable()
