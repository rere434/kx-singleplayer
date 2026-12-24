extends VBoxContainer
## Local layout after the official pink "丹童子炼丹" screenshot, not an original client screenshot.
signal back_requested
signal changed
const Alchemy=preload("res://game/alchemy.gd")
const Pot=preload("res://app/art/practice_cauldron.gd")
var persist_profile:=Callable()
var model=Alchemy.new()
var p={}
var selected="10001"
var token=0
var hold_kind=""
var status:Label
var balance:Label
var title:Label
var desc:Label
var count:Label
var formula:Label
var price_info:Label
var bag:GridContainer
var confirm:Button
var cancel:Button
var request_btn:Button
var brew_btn:Button
var choices={}
var bag_labels={}
var source_dir:String
var root_dir=""
var verdict={}
var sdk_note:Label
var recipe_scroll:ScrollContainer
var bag_scroll:ScrollContainer
func _box(style:Color,border:Color,margin_:int=12)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=style;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(8);s.set_content_margin_all(margin_);return s
func _label(parent:Node,t:String,sz:int,c:Color,wrap:bool=false)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",c);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF;parent.add_child(l);return l
func _button(parent:Node,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.pressed.connect(cb);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.focus_mode=Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal",_box(Color("#624049"),Color("#b88769"),7));b.add_theme_stylebox_override("hover",_box(Color("#835554"),Color("#e9c692"),7));b.add_theme_stylebox_override("pressed",_box(Color("#684547"),Color("#e6b175"),7))
	parent.add_child(b);return b
func _margin(parent:Node,color:Color)->VBoxContainer:
	var panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",_box(color,Color("#b78b72")));parent.add_child(panel);var col=VBoxContainer.new();col.add_theme_constant_override("separation",6);panel.add_child(col);return col
func setup(profile:Dictionary,asset_root:String)->Dictionary:
	p=profile;root_dir=asset_root;verdict=model.load_local(asset_root)
	for node in get_children():remove_child(node);node.queue_free()
	choices={};bag_labels={};token=0;hold_kind="";selected="10001";add_theme_constant_override("separation",7)
	var tb=HBoxContainer.new();add_child(tb);_label(tb,"丹  房",26,Color("#f4d8ac"));_label(tb," 炼丹手记  /  原方与单机借鼎",15,Color("#dfb5a7"))
	var fill=Control.new();fill.size_flags_horizontal=Control.SIZE_EXPAND_FILL;tb.add_child(fill);_button(tb,"返回背包",func():model.cancel();back_requested.emit())
	if not verdict.ok:_label(self,"暂不可炼："+str(verdict.message),18,Color("#f0bb9c"),true);return verdict
	if not model.recipes.has(selected):selected=model.recipes.keys()[0]
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var body=VBoxContainer.new();sc.add_child(body);body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",8)
	balance=_label(body,"",17,Color("#ffda9d"),true)
	var row=HBoxContainer.new();body.add_child(row);row.size_flags_vertical=Control.SIZE_EXPAND_FILL;row.add_theme_constant_override("separation",8)
	var left=_margin(row,Color("#53343d"));left.get_parent().custom_minimum_size.x=212
	_label(left,"药　谱",18,Color("#f8dbb8"));_label(left,"%d方已核 / 每方一枚"%model.recipes.size(),12,Color("#d7b4a2"))
	recipe_scroll=ScrollContainer.new();recipe_scroll.custom_minimum_size=Vector2(0,200);recipe_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;recipe_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;left.add_child(recipe_scroll)
	var list=VBoxContainer.new();list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;recipe_scroll.add_child(list)
	for id in model.IDS:
		if id in ["10001","10101","10201","10301","10601","10701","10801","10901","11001","11301","11101","11201","11401","12101","11801","11601","11501"]:_label(list,{"10001":"战斗 · 生命","10101":"战斗 · 法力","10201":"照料 · 清洁","10301":"照料 · 幻兽","10601":"战外 · 生命上限","10701":"战外 · 法力上限","10801":"战外 · 提高直伤","10901":"战外 · 直伤减免","11001":"战外 · 敏捷","11301":"战斗 · 幻兽抗眠","11101":"战斗 · 幻兽抗混乱","11201":"战斗 · 幻兽抗石化","11401":"战斗 · 幻兽抗毒","12101":"战外 · 人物永久自由点","11801":"战外 · 人物/元婴永久自由点","11601":"战外 · 经验丹","11501":"战斗 · 抗冰冻"}[id],13,Color("#f4c891"))
		if model.recipes.has(id):
			var b=_button(list,model.recipes[id].name,func():choose(id));b.custom_minimum_size.y=30;choices[id]=b
		else:
			var missing=model.item_name(model.INDEX[id][0]);var l=_label(list,missing+"（未核）",12,Color("#c79c8c"),true);l.tooltip_text=str(model.unavailable.get(id,"当前资源未核"))
	var mid=_margin(row,Color("#65424c"));mid.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title=_label(mid,"",21,Color("#ffead5"));desc=_label(mid,"",15,Color("#e6cebf"),true)
	var art=new_pot();mid.add_child(art);count=_label(mid,"",13,Color("#f7d4a2"),true)
	var side=_margin(row,Color("#694852"));side.get_parent().custom_minimum_size.x=175;_label(side,"药材包",17,Color("#f7dfc1"));_label(side,"原料记录  /  %d 种"%model.verified_herbs.size(),13,Color("#debdad"))
	bag_scroll=ScrollContainer.new();side.add_child(bag_scroll);bag_scroll.custom_minimum_size.y=200;bag_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;bag_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	bag=GridContainer.new();bag_scroll.add_child(bag);bag.columns=1
	for id in model.verified_herbs:bag_labels[id]=_label(bag,"",12,Color("#f0d3be"))
	_label(side,"药名与原ID尾号区分，不借图",11,Color("#d4ac9f"))
	var lower=_margin(self,Color("#523b3c"));formula=_label(lower,"",15,Color("#f5dac0"),true);price_info=_label(lower,"",14,Color("#d9c09e"),true)
	var actions=HBoxContainer.new();lower.add_child(actions);request_btn=_button(actions,"委托采药",func():propose("collect"));brew_btn=_button(actions,"开炉炼制",func():propose("craft"));confirm=_button(actions,"确认",finish);cancel=_button(actions,"取消",abort)
	status=_label(lower,"选一张药方，先看已有材料。",14,Color("#ffdda5"),true)
	sdk_note=_label(self,"原配方；本机借鼎、保成即取。可步行采药或已领奖胜场委托。战斗药与抗性丹走辅助道具（抗性丹仅幻兽）；清洁丹、忠诚丹走幻兽照料；临时丹、经验丹及人物／元婴永久属性丹战外背包使用。原幻兽永久丹仍暂停。",11,Color("#dbbca8"),true)
	refresh();return verdict
func new_pot()->TextureRect:
	var v=TextureRect.new();var img=Image.new();if img.load_svg_from_string(Pot.SVG)==OK:v.texture=ImageTexture.create_from_image(img)
	v.custom_minimum_size=Vector2(112,96);v.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;v.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;v.tooltip_text="据官网实图布局重绘的练习鼎示意，不是原丹炉";return v
func choose(id:String):
	if not model.recipes.has(id):return
	model.cancel();token=0;hold_kind="";selected=id;status.text="已查看「"+str(model.recipes[id].name)+"」";refresh()
func refresh():
	var r:Dictionary=model.recipes[selected]
	balance.text="银两 %d　│　可委托 %d 次　│　借鼎 %d / %d 级"%[int(p.get("gold",0)),model.remaining(p),model.current_grade(p),int(model.cfg.boiler_grade)]
	for id in choices:
		choices[id].text=("◆ " if selected==id else "  ")+str(model.recipes[id].name)
		choices[id].tooltip_text=model.grade_gate(p,id).message+("；官网丹药%d级"%model.recipes[id].medicine_level)
	title.text=r.name
	if r.stat=="cleanliness":desc.text="幻兽脏度 −%d（%s） · 使用时仅消耗实际一枚"%[int(r.amount),"旧官网统一1000" if model.hygiene.cfg.historical_guide_dose else "5670原物品表"]
	elif r.stat=="experience_pct":desc.text="普通实战本人／元婴／幻兽各自经验 +%d%% · %s（官网逐阶5/10/15/20%%；原5670均100%%）"%[int(r.amount),"指南口径" if model.experience.cfg.mode=="guide" else "客户端表口径"]
	elif r.stat=="permanent_point":desc.text="永久自由属性点 +1 · %s · 每种每身体一次"%("限人物" if preload("res://game/permanent_draughts.gd").FACTS[r.product][2]=="hero" else "人物／元婴")
	elif r.stat=="loyalty":desc.text="照料本人幻兽，忠诚 +%d"%r.amount
	elif r.stat in preload("res://game/vital_draughts.gd").STATS:desc.text="战外服用 · %s +%s（临时）"%[preload("res://game/vital_draughts.gd").stat_title(r.stat),preload("res://game/vital_draughts.gd").amount_text(r.stat,r.amount)]
	elif r.stat in ["sleep_resist","stone_resist","confusion_resist","poison_resist","ice_resist"]:desc.text="战斗内给本人幻兽 · %s +%d点（原10回合）"%[preload("res://game/sleep_draughts.gd").title(r.stat.trim_suffix("_resist")),int(r.amount)]
	else:desc.text="战斗内恢复 %s %d"%["生命" if r.stat=="hp" else "法力",int(r.amount)]
	count.text="原方需 %d 级鼎 / 官网丹药 %d 级\n已有 %d 枚 · 出炉 1 枚\n%s"%[r.grade,r.medicine_level,int(p.inventory.get(r.product,0)),model.grade_gate(p,selected).message]
	var req=[];var parts=[]
	for k in model.ingredient_counts(r.ingredients):
		var qty=r.ingredients.count(k)
		req.append("%s（%d/%d）"%[model.item_name(k),int(p.inventory.get(k,0)),qty])
		if model.HERBS.has(k):parts.append("%s ×%d"%[model.item_name(k),qty])
	formula.text="原方投料   "+(" ＋ ".join(req));price_info.text="外勤委托   "+("、".join(parts))+" ；消耗 1 次普通胜场资格、%d 两运费。"%model.fee(selected)
	for k in bag_labels:bag_labels[k].text="%s%s  ×%d"%["► " if k in r.ingredients else "",model.item_name(k),int(p.inventory.get(k,0))]
	confirm.visible=token!=0;cancel.visible=token!=0;request_btn.disabled=token!=0;brew_btn.disabled=token!=0
func propose(kind:String):
	var r=model.quote(p,selected,kind,true);token=r.get("token",0);hold_kind=kind;status.text=r.message
	confirm.text="确认委托" if kind=="collect" else "确认炼制";refresh()
func abort():
	model.cancel();token=0;hold_kind="";status.text="已取消，未改变背包。";refresh()
func finish():
	var got=model.commit(p,token,true,persist_profile);token=0;hold_kind="";status.text=got.message
	if got.ok:changed.emit()
	refresh()
