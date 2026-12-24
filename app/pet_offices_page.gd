extends VBoxContainer
signal back_requested
signal soul_requested
const Model=preload("res://game/pet_offices.gd")
const Art=preload("res://app/jewelry_shop_page.gd")
var service
var profile={}
var persist_profile:=Callable()
var art=Art.new()
var left:VBoxContainer
var right:VBoxContainer
var candidates:VBoxContainer
var detail:Label
var confirm:Button
var cancel:Button
var pending={}
var selected=""
var role_buttons={}
var pick_buttons={}
var remove_buttons={}
var diagnostics={}
var faces=""
func _exit_tree()->void:
	if is_instance_valid(art):art.free()
func skin_panel(color:String)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=Color(color);s.border_color=Color("#b77749");s.set_border_width_all(2);s.set_corner_radius_all(8);s.content_margin_left=7;s.content_margin_right=7;s.content_margin_top=6;s.content_margin_bottom=6;return s
func note(parent:Node,msg:String,sz:int=13,color:String="#693815")->Label:
	var l=Label.new();parent.add_child(l);l.text=msg;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color(color));l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func button(parent:Node,text_:String,action_:Callable)->Button:
	var b=Button.new();parent.add_child(b);b.text=text_;b.add_theme_font_size_override("font_size",13);b.add_theme_color_override("font_color",Color("#843b3c"));b.add_theme_color_override("font_hover_color",Color("#6a2433"));b.add_theme_stylebox_override("normal",skin_panel("#f9d9ac"));b.add_theme_stylebox_override("hover",skin_panel("#ffe4bd"));b.pressed.connect(action_);return b
func card(parent:Node)->VBoxContainer:
	var p=PanelContainer.new();parent.add_child(p);p.add_theme_stylebox_override("panel",skin_panel("#e7b988"));var v=VBoxContainer.new();p.add_child(v);v.add_theme_constant_override("separation",3);return v
func setup(p:Dictionary,model,source:String,save_:Callable)->void:
	name="PetOffices";profile=p;service=model;persist_profile=save_
	art.resolver.root_path=source;art.art_text=art._file(["ani","Control.Ani"],4194304,true);faces=art._file(["ani","EudemonFace.Ani"],4194304,true)
	var top=HBoxContainer.new();add_child(top);note(top,"幻兽官职",23,"#ffe7bf").size_flags_horizontal=SIZE_EXPAND_FILL;button(top,"返回地图",func():back_requested.emit())
	if int(preload("res://game/role_creation.gd").get_role(profile).get("school_id",0))==3:button(top,"魂魄兑换",func():soul_requested.emit())
	var sc=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL;sc.size_flags_horizontal=SIZE_EXPAND_FILL
	var wrapper=CenterContainer.new();sc.add_child(wrapper);wrapper.size_flags_horizontal=SIZE_EXPAND_FILL
	var row=HBoxContainer.new();wrapper.add_child(row)
	var stage=Control.new();stage.custom_minimum_size=Vector2(445,580);row.add_child(stage)
	var bg=art._tex(art._frame0(art.art_text,"PetAppoint_PetAppointBG","data/interface/"),false)
	if bg!=null:
		var t=TextureRect.new();stage.add_child(t);t.texture=bg;t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.size=stage.custom_minimum_size;t.mouse_filter=MOUSE_FILTER_IGNORE
	else:
		var panel=Panel.new();stage.add_child(panel);panel.size=stage.custom_minimum_size;panel.add_theme_stylebox_override("panel",skin_panel("#efcea1"));panel.mouse_filter=MOUSE_FILTER_IGNORE
		var title=note(stage,"幻兽官职",21);title.position=Vector2(151,8)
	diagnostics={"native_skin":bg!=null,"catalogue_rows":0,"raw_positions":service.positions.size(),"quarantined":service.invalid_rows.size(),"supported":service.admitted.keys()}
	for id in service.rows:
		for sid in service.rows[id]:diagnostics.catalogue_rows+=service.rows[id][sid].size()
	var expl=note(stage,"不同官职提供不同加成；任职须为确实持有幻兽。当前开放十种圣使、十一位已核灵将（收魂／回魂见本机参数）；其余效果未接入。",13);expl.position=Vector2(24,38);expl.size=Vector2(397,52)
	for x in [28,228]:
		var heading=note(stage,"幻兽圣使" if x==28 else "幻兽灵将",16,"#8c4728");heading.position=Vector2(x,96)
		var list=ScrollContainer.new();stage.add_child(list);list.position=Vector2(x-7,126);list.size=Vector2(198,423);list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		var col=VBoxContainer.new();list.add_child(col);col.size_flags_horizontal=SIZE_EXPAND_FILL
		if x==28:left=col
		else:right=col
	var side=PanelContainer.new();row.add_child(side);side.custom_minimum_size=Vector2(193,513);side.add_theme_stylebox_override("panel",skin_panel("#efd0a5"))
	var vs=VBoxContainer.new();side.add_child(vs);note(vs,"符合任职条件的幻兽",16)
	detail=note(vs,"请先选择一个官职。",13)
	var cs=ScrollContainer.new();vs.add_child(cs);cs.size_flags_vertical=SIZE_EXPAND_FILL;cs.custom_minimum_size=Vector2(180,200);cs.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	candidates=VBoxContainer.new();cs.add_child(candidates);candidates.size_flags_horizontal=SIZE_EXPAND_FILL
	confirm=button(vs,"确认任命／解除",apply_pending);cancel=button(vs,"取消",func():pending={};refresh_candidates())
	refresh()
func portrait(parent:Node,pet:Dictionary)->void:
	var look=str(pet.get("avatar","")).trim_prefix("monster_")
	if not look.is_valid_int():return
	var tex=art._tex(art._frame0(faces,"Face"+look,"data/eudemonface/"),false)
	if tex==null:return
	var pic=TextureRect.new();parent.add_child(pic);pic.texture=tex;pic.custom_minimum_size=Vector2(38,38);pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.mouse_filter=MOUSE_FILTER_IGNORE
func clear_list(node:Node)->void:
	for v in node.get_children():node.remove_child(v);v.queue_free()
func refresh()->void:
	role_buttons={};remove_buttons={};clear_list(left);clear_list(right)
	var state=Model.records(profile)
	var assigned=state.get("roles",{})
	var cur=Model.cfg()
	for r in service.positions:
		var id=str(r.id)
		var col=left if r.side=="Civil" else right
		var v=card(col)
		var active=assigned.get(id,{})
		note(v,str(service.names.get(id,"官职 "+id)),15,"#843b3c")
		var names_=[]
		for sid in service.rows.get(id,{}):names_.append(str(service.births.rows.get(sid,{}).get("name",sid)) if service.births!=null else sid)
		var msg="、".join(names_)
		var fact=Model.VERIFIED.get(id,r)
		var txt=note(v,"人物%d／幻兽%d级%s"%[fact.hero,fact.pet," · 门派%d"%r.school if r.school>0 else ""],11)
		txt.tooltip_text=msg
		var school=int(preload("res://game/role_creation.gd").get_role(profile).get("school_id",-1))
		var playable=service.admitted.has(id) and not cur.is_empty() and cur.enabled and (int(fact.get("school",0))==0 or int(fact.school)==school)
		if not active.is_empty():
			var check=service.candidate(profile,id,str(active.key))
			if check.is_empty() or check.uid!=active.uid:note(v,"任职个体不在可核名册，当前无加成。",12,"#94453f")
			else:
				var e=service.effect(id,check,cur)
				portrait(v,profile.pets[active.key]);note(v,"%s · %d★\n%s"%[check.name,check.stars,Model.Civil.describe(e)],12,"#427033")
		else:note(v,"未任命" if playable else "原表已读 · 效果尚未接入",12,"#ab4b72")
		var actions=HBoxContainer.new();v.add_child(actions)
		var b=button(actions,"更改" if not active.is_empty() else "任命",choose_role.bind(id));b.disabled=not playable;role_buttons[id]=b
		if not active.is_empty():remove_buttons[id]=button(actions,"解除",prepare_remove.bind(id))
	refresh_candidates()
func choose_role(id:String)->void:
	selected=id;pending={};refresh_candidates()
func prepare_remove(id:String)->void:
	selected=id;pending=service.plan(profile,id,"");refresh_candidates()
func choose_pet(key:String)->void:
	pending=service.plan(profile,selected,key);refresh_candidates()
func refresh_candidates()->void:
	clear_list(candidates);pick_buttons={}
	confirm.disabled=pending.is_empty();cancel.disabled=pending.is_empty()
	if selected.is_empty():return
	detail.text=str(service.names.get(selected,selected))+"\n"+("原表与个体已核，等待确认。" if not pending.is_empty() else "选择符合资格的实际持有幻兽。")
	var count=0
	for key in profile.get("pets",{}):
		var c=service.candidate(profile,selected,str(key))
		if c.is_empty():continue
		var v=card(candidates);var e=service.effect(selected,c,Model.cfg());count+=1
		portrait(v,profile.pets[key])
		note(v,"%s · Lv%d · %d★"%[c.name,profile.pets[key].level,c.stars],13)
		note(v,Model.Civil.describe(e),12,"#427033")
		pick_buttons[key]=button(v,"任职",choose_pet.bind(str(key)))
	if count==0:note(candidates,"当前名册没有达到原表等级与物种条件的个体。")
func apply_pending()->void:
	var r=service.commit(profile,pending,persist_profile);pending={};refresh();detail.text=str(r.get("message","没有完成。"))
