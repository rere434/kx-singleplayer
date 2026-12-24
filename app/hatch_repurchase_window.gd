extends Window
const S=preload("res://game/hatch_repurchase.gd")
const Base=preload("res://app/egg_direct_window.gd")
var parent_view
var service=S.new()
var body:VBoxContainer
var species:OptionButton
var individuals:OptionButton
var identity:Label
var notice:Label
var note:Label
var check:CheckBox
var prepare_btn:Button
var confirm_btn:Button
var cancel_btn:Button
var original_buttons=[]
var quote={}
var list_by_type={}
var jobs={}
var family=""
func txt(t:String,n:int=14)->Label:
	return parent_view.label(body,t,n)
func line()->HBoxContainer:
	var box=HBoxContainer.new();body.add_child(box);return box
func open(view):
	parent_view=view;family=view.family;service.open(view.hub)
	title="孵化所 · 成蛋处置";size=Vector2i(700,530);min_size=Vector2i(665,510);transient=true;exclusive=true
	close_requested.connect(queue_free)
	var panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",Base.box(Color("#e6ae82"),8));add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll=ScrollContainer.new();panel.add_child(scroll);body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(body);body.add_theme_constant_override("separation",6)
	txt(family+" · 已孵出的幻兽",21)
	species=OptionButton.new();species.name="MatureSpecies";body.add_child(species);species.item_selected.connect(func(_i):select_species())
	individuals=OptionButton.new();individuals.name="MatureIndividual";body.add_child(individuals);individuals.item_selected.connect(func(_i):reset())
	identity=txt("");identity.custom_minimum_size.y=43;identity.add_theme_font_size_override("font_size",13)
	var controls=line()
	for s in ["低评分轮回","轮回","放生","全部放生","全部轮回"]:
		var b=parent_view.button(controls,s,func():pass);b.disabled=true;b.tooltip_text="原界面有此操作。缺原服判定、功德和价格，不执行。";original_buttons.append(b)
	txt("原轮回：原文提到灵石、金币、功德与宝宝折扣。资料中没有完整换算；以上原按钮只读。",13)
	note=txt("");notice=txt("");notice.custom_minimum_size.y=45
	var row=line();prepare_btn=parent_view.button(row,"预览：本机单只同种重购",prepare);prepare_btn.name="RepurchasePreview"
	cancel_btn=parent_view.button(row,"取消本次",reset)
	check=CheckBox.new();check.text="我核对了上方UID；旧个体永久退出，不保留其已鉴定状态。";body.add_child(check);check.add_theme_color_override("font_color",Base.INK);check.toggled.connect(func(on):confirm_btn.disabled=not on)
	confirm_btn=parent_view.button(body,"确认永久替换所示单只",apply);confirm_btn.name="RetireSingleConfirmed"
	parent_view.button(body,"关闭",queue_free);populate();popup_centered()
func populate():
	list_by_type={};jobs=parent_view.hub.state(parent_view.profile).get("slots",{});species.clear()
	for k in jobs:
		if not str(k).begins_with(family+":") or int(jobs[k].due)>parent_view.hub.now():continue
		var typ=jobs[k].pet.type_id
		if not list_by_type.has(typ):list_by_type[typ]=[]
		list_by_type[typ].append(k)
	var types=list_by_type.keys();types.sort()
	for typ in types:
		var arr=list_by_type[typ];arr.sort();species.add_item("%s × %d"%[jobs[arr[0]].pet.name,arr.size()]);species.set_item_metadata(species.item_count-1,typ)
	select_species()
func select_species():
	individuals.clear();individuals.add_item("请选择一个真实个体");individuals.set_item_metadata(0,"")
	if species.selected>=0:
		var rec=service.appraisal.record(parent_view.profile)
		for k in list_by_type[species.get_item_metadata(species.selected)]:
			var j=jobs[k];individuals.add_item("第%d格　%s　%s"%[int(k.get_slice(":",1))+1,j.id,"已鉴定" if rec.get("receipts",{}).has(j.pet.birth6.uid) else "未鉴定"]);individuals.set_item_metadata(individuals.item_count-1,k)
	individuals.select(0);reset()
func chosen_slot()->String:
	return "" if individuals.selected<0 else str(individuals.get_item_metadata(individuals.selected))
func reset():
	quote={};check.visible=false;check.button_pressed=false;confirm_btn.disabled=true;confirm_btn.visible=false;cancel_btn.visible=false
	var k=chosen_slot();var j=jobs.get(k,{})
	identity.text="未选择；不会自动选择或替换整组。" if j.is_empty() else "%s　%s　UID：%s"%[j.pet.name,j.id,j.pet.birth6.uid]
	var a=service.archive(parent_view.profile);var count=a.get("entries",{}).size()
	var policy=S.mode()
	note.text="本机同种重购：一次只处理一个已鉴定普通成蛋，按原专用购蛋价重新购一枚。不照搬原轮回。累计归档%d只。"%count
	prepare_btn.disabled=j.is_empty() or policy!="local_same_species_repurchase";notice.text="默认关闭本机重购。旧蛋不会变化。" if policy=="reference_only" else ("换蛋参数无效；禁止操作。" if policy=="" else "选择个体可预览价格和保护条件。")
func prepare():
	reset();var q=service.quote(parent_view.profile,chosen_slot());notice.text=q.message
	if not q.ok:return
	quote=q;check.visible=true;confirm_btn.visible=true;cancel_btn.visible=true
func apply():
	if quote.is_empty() or not check.button_pressed:return
	var r=service.exchange(parent_view.profile,quote)
	if not r.ok:reset();notice.text=r.message;return
	if not parent_view.persist(r):notice.text=parent_view.msg.text;return
	parent_view.refresh();populate();notice.text=r.message+" 新UID："+r.new_uid
