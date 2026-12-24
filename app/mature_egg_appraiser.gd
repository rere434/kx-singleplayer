extends Window
## Separate original "identify a mature egg" action; does not require a reference
## individual. Existing M61 handles the separate native same-species comparison.
const A=preload("res://game/hatch_appraisal.gd")
const Base=preload("res://app/egg_direct_window.gd")
const FIELDS=["hp","mp","atk","def","agi","luck"]
const TITLES=["初始生命","初始法力","初始攻击","初始防御","初始敏捷","幸运"]
var parent_view;var service=A.new()
var body:VBoxContainer;var hint:Label;var result:Label;var price:Label
var species:OptionButton;var select:OptionButton;var portrait:TextureRect
var fee:Button;var group:Button;var commit:Button;var cancel:Button
var list={};var all={};var selection={};var offer={};var family=""
func label(t:String,n:int=14)->Label:return parent_view.label(body,t,n)
func row()->HBoxContainer:
	var box=HBoxContainer.new();body.add_child(box);return box
func open(view):
	parent_view=view;family=parent_view.family;service.open(view.hub)
	title="幻兽批量孵化所 · 成蛋鉴定";size=Vector2i(630,500);min_size=Vector2i(540,440);transient=true;exclusive=true;close_requested.connect(queue_free)
	var panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",Base.box(Color("#eabe91"),9));add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll=ScrollContainer.new();panel.add_child(scroll);body=VBoxContainer.new();scroll.add_child(body);body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",8)
	label(family+" · 成蛋鉴定",21)
	label("可直接鉴定成熟成蛋，无需先持有同种对比幻兽。只有比较两个个体才要求同种。",13)
	var picker=row();species=OptionButton.new();species.size_flags_horizontal=Control.SIZE_EXPAND_FILL;species.name="FamilyMatureSpecies";picker.add_child(species)
	select=OptionButton.new();select.size_flags_horizontal=Control.SIZE_EXPAND_FILL;select.name="FamilyMatureUID";picker.add_child(select)
	species.item_selected.connect(func(_i):choose_species());select.item_selected.connect(func(_i):choose_individual())
	var head=row();portrait=TextureRect.new();portrait.custom_minimum_size=Vector2(48,48);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;head.add_child(portrait)
	hint=parent_view.label(head,"",14);hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	result=label("");result.custom_minimum_size.y=60
	var acts=row();fee=parent_view.button(acts,"鉴定这一个体",preview.bind(false));fee.name="MatureAppraiseOne";group=parent_view.button(acts,"鉴定本系此种未鉴定成蛋",preview.bind(true));group.name="MatureAppraiseSpecies"
	price=label("");price.custom_minimum_size.y=46
	var controls=row();commit=parent_view.button(controls,"确认扣本机银两",pay);commit.name="MatureAppraiseConfirm"
	cancel=parent_view.button(controls,"取消",clear);parent_view.button(controls,"返回孵化所",queue_free)
	rebuild();popup_centered()
func rebuild(keep:String=""):
	all=service.subjects(parent_view.profile);list={};species.clear()
	for uid in all:
		var s=all[uid]
		if s.where!="cell" or not str(s.key).begins_with(family+":") or s.due>parent_view.hub.now():continue
		if not list.has(s.type):list[s.type]=[]
		list[s.type].append(s)
	var kinds=list.keys();kinds.sort()
	var want_type=str(all.get(keep,{}).get("type",""))
	for typ in kinds:
		list[typ].sort_custom(func(a,b):return int(a.key.get_slice(":",1))<int(b.key.get_slice(":",1)))
		species.add_item("%s × %d"%[list[typ][0].name,list[typ].size()]);species.set_item_metadata(species.item_count-1,typ)
		if want_type==typ:species.select(species.item_count-1)
	choose_species(keep)
func choose_species(keep:String=""):
	var d=service.record(parent_view.profile);select.clear()
	if species.selected>=0:
		var typ=species.get_item_metadata(species.selected)
		for s in list[typ]:
			select.add_item("第%d格 · %s"%[int(s.key.get_slice(":",1))+1,"已鉴定" if A.known(d,s) else "未鉴定"]);select.set_item_metadata(select.item_count-1,s.uid)
			if s.uid==keep:select.select(select.item_count-1)
	choose_individual()
func clear():
	offer={};commit.visible=false;cancel.visible=false;price.text="预览不会扣费。已鉴定的个体不再重复收费。"
func choose_individual():
	clear();selection={};result.text="";portrait.texture=null;fee.disabled=true;group.disabled=true
	if select.selected<0:
		hint.text="此系还没有孵化完成的蛋。";return
	var uid=str(select.get_item_metadata(select.selected));var s=all.get(uid,{});var d=service.record(parent_view.profile)
	if s.is_empty() or not service.current() or d.is_empty():hint.text="原物种、鉴定资料或个体记录未核实。";return
	selection=s
	var bay=parent_view.hub.state(parent_view.profile).slots[s.key];portrait.texture=parent_view.true_face(str(bay.pet.birth6.acquired.egg_item_id))
	hint.text="%s　%s　%s\n本机个体 UID：%s"%[s.name,s.key,bay.id,uid]
	fee.disabled=A.known(d,s);group.disabled=list[s.type].all(func(t):return A.known(d,t))
	if not fee.disabled:result.text="尚未鉴定。出生数值在孵化时已生成；鉴定只揭示，不重掷。";return
	var vals=[]
	for k in FIELDS.size():vals.append("%s：%d"%[TITLES[k],int(s.born[FIELDS[k]])])
	result.text="已鉴定 · 本个体出生值\n"+"　".join(vals)+"\n成长率、原服评分未核，不作推算。"
func preview(batch:bool):
	clear()
	if selection.is_empty():return
	var d=service.record(parent_view.profile);var picks=[]
	for s in list[selection.type]:
		if (batch or s.uid==selection.uid) and not A.known(d,s):picks.append(s.uid)
	if picks.is_empty():price.text="所选成蛋均已鉴定，不重复收费。";return
	var q=service.offer(parent_view.profile,picks);price.text=q.message
	if not q.ok:return
	offer=q;commit.visible=true;cancel.visible=true
func pay():
	if offer.is_empty():return
	var keep=selection.uid;var tx=service.pay(parent_view.profile,offer)
	if not tx.ok:clear();price.text=tx.message;return
	if not parent_view.persist(tx):price.text=parent_view.msg.text;return
	parent_view.refresh();rebuild(keep);price.text=tx.message
