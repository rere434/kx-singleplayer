extends VBoxContainer
## Local training, cage and active-party UI. The caller owns save I/O and navigation.
signal profile_changed()
signal back_requested()
signal taming_requested()
signal fusion_requested()
const Relief=preload("res://game/pet_relief.gd")
const Capture=preload("res://game/capture_system.gd")
const Journal=preload("res://game/pet_journal.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const GOLD=Color("#edd49b")
const JADE=Color("#abe8cc")
const MIST=Color("#bdcec7")
const WARN=Color("#ffc492")
const INK=Color("#453729")
class Ring extends Control:
	func _draw():
		var v=size
		draw_rect(Rect2(Vector2.ZERO,v),Color("#122b29"))
		# Original practice-yard decoration (not from an original map).
		for layer in 3:
			var poly=PackedVector2Array()
			poly.append(Vector2(0,v.y))
			for i in 15:
				var x=v.x*i/14.
				var h=.44+.063*layer+.052*sin(float(i)*1.12+layer*.85)+.028*sin(float(i)*1.7)
				poly.append(Vector2(x,v.y*h))
			poly.append(v)
			draw_colored_polygon(poly,[Color("#1c3732"),Color("#234039"),Color("#304a3e")][layer])
		var mid=Vector2(v.x*.55,v.y*.82)
		for j in 3:
			var points=PackedVector2Array()
			var radius=minf(v.x*.36,102.)*(1.-j*.17)
			for i in 61:points.append(mid+Vector2(cos(i*TAU/60.)*radius,sin(i*TAU/60.)*radius*.20))
			draw_polyline(points,Color(Color("#80947c"),.48 if j==0 else .24),1.2,true)
var pet_arts
var pet_core
var achieve_win:Window;var achieve_btn:Button
var book_window:Window
var book_button:Button
var rename_button:Button
var rename_window:Window
var medal_button:Button
var core_btn:Button
var core_dialog:ConfirmationDialog
var core_quote={}
var hatch_panel
var egg_catalog
var deputy_pool
var deputy_button:Button
var first_button:Button
var first_slots:Array[Button]=[]
var deputy_slots:Array[Button]=[]
var formation_caption:Label
var art_button:Button
var care_button:Button
var care_popup:Window
var feed_button:Button
var feed_popup:Window
var feed_values:Dictionary={}
var art_confirm:ConfirmationDialog
var art_quote={}
var traits
var birth_ledger
var issuer=preload("res://game/pet_acquisition.gd").new()
var persist_profile:Callable
var native_card
var system
var user_profile:Dictionary
var root_path=""
var attached=false
var tab_idx=0
var picked_cage=""
var picked_pet=""
var confirm_recall=""
var response={}
var roster_rows:Array=[]
var deployed_slots:Dictionary={}
var cage_rows:Array=[]
var avatar
var model_evidence:Dictionary={}
var _anim_epoch=0
var tabs:Array[Button]=[]
var back:Button
var meta:Label
var page_stack:Control
var status:Label
var intro:Label
var field:Ring
var field_caption:Label
var model_note:Label
var turn_caption:Label
var chance_label:Label
var gauge:ProgressBar
var btn_begin:Button
var btn_weaken:Button
var btn_capture:Button
var btn_leave:Button
var btn_next:Button
var cage_picker:ItemList
var cage_capacity_label:Label
var cage_grid:GridContainer
var cage_stats:Label
var btn_open:Button
var btn_roster:Button
var pet_picker:ItemList
var pet_stats:Label
var pet_reason:Label
var btn_deploy:Button
var btn_recall:Button
var panels:Array[Control]=[]
var seat_buttons:Array[Button]=[]
var roster_space
var carry_count:Label
var type_looks:Dictionary={}
var faces:Dictionary={}
var face_cache:Dictionary={}
var control_faces:Dictionary={}
var control_textures:Dictionary={}
var tile_sources:Dictionary={};var tile_textures:Dictionary={}
var _layout_done=false
var journal_view={}
var journal_header:Label
var journal_seen:ItemList
var journal_pets:ItemList
var journal_detail:Label
var journal_jump:Button
var journal_choice={}
var journal_focus=""

func lbl(s:String,pt:int=15,col:Color=MIST)->Label:
	var v=Label.new();v.text=s;v.autowrap_mode=TextServer.AUTOWRAP_OFF;v.add_theme_font_size_override("font_size",pt);v.add_theme_color_override("font_color",col)
	return v
func prose(s:String,pt:int=15,col:Color=MIST)->Label:
	var v=lbl(s,pt,col);v.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return v
func button(t:String,cb:Callable,p:Node)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=33;b.pressed.connect(cb);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;paint_button(b);p.add_child(b);return b
func hbox(p:Node)->HBoxContainer:
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",9);p.add_child(h);return h
func card(p:Node)->VBoxContainer:
	var outer=PanelContainer.new();outer.size_flags_horizontal=SIZE_EXPAND_FILL
	var sty=StyleBoxFlat.new();sty.bg_color=INK;sty.set_corner_radius_all(3);sty.border_color=Color("#88704e");sty.set_border_width_all(1);sty.content_margin_left=13;sty.content_margin_right=13;sty.content_margin_top=8;sty.content_margin_bottom=8
	outer.add_theme_stylebox_override("panel",sty);p.add_child(outer);var inner=VBoxContainer.new();inner.add_theme_constant_override("separation",5);outer.add_child(inner);return inner
func _ready():ui_layout()
func box(bg:Color,edge:Color,rad:int=3,pad:int=6)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(1);s.set_corner_radius_all(rad);s.content_margin_left=pad;s.content_margin_right=pad;s.content_margin_top=4;s.content_margin_bottom=4;return s
func paint_button(b:Button,rail:bool=false)->void:
	b.add_theme_stylebox_override("normal",box(Color("#637579") if rail else Color("#594038"),Color("#a4afb1") if rail else Color("#bc9968"),3,8))
	b.add_theme_stylebox_override("hover",box(Color("#81908c") if rail else Color("#755042"),Color("#f3cd91"),3,8))
	b.add_theme_stylebox_override("pressed",box(Color("#843f32"),Color("#f1bf7b"),3,8))
	b.add_theme_stylebox_override("disabled",box(Color("#393737"),Color("#5f5a58"),3,8))
	b.add_theme_color_override("font_color",Color("#ffedc9"));b.add_theme_color_override("font_disabled_color",Color("#abaca4"))
func ui_layout():
	if _layout_done:return
	_layout_done=true;size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var barrel=PanelContainer.new();barrel.name="BeastLedger";barrel.size_flags_horizontal=SIZE_SHRINK_CENTER;barrel.size_flags_vertical=SIZE_EXPAND_FILL;barrel.custom_minimum_size.x=730
	barrel.add_theme_stylebox_override("panel",box(Color("#292721"),Color("#ba935c"),5,9));add_child(barrel)
	var inset=VBoxContainer.new();inset.add_theme_constant_override("separation",5);barrel.add_child(inset)
	var top=hbox(inset);var fleuron=lbl("◆",18,GOLD);top.add_child(fleuron);var title=lbl("幻  兽  信  息",22,GOLD);title.size_flags_horizontal=SIZE_EXPAND_FILL;top.add_child(title)
	meta=lbl("",13,Color("#f2d7b3"));top.add_child(meta);var fuse=button("幻化炉",func():fusion_requested.emit(),top);fuse.tooltip_text="打开实际幻化；永久消耗副宠仍需一次确认。";back=button("返回探索",func():back_requested.emit(),top)
	var body=hbox(inset);body.size_flags_vertical=SIZE_EXPAND_FILL
	var rail=VBoxContainer.new();rail.custom_minimum_size.x=64;rail.add_theme_constant_override("separation",4);body.add_child(rail)
	tabs.resize(5)
	for idx in [2,1,3,4,0]:
		var t=button(["捕兽演练","牢笼","出征","行历","孵化所"][idx],select_tab.bind(idx),rail);t.toggle_mode=true;paint_button(t,true);t.custom_minimum_size.y=49;tabs[idx]=t
	var commission=button("本机驯兽委托",func():taming_requested.emit(),rail);commission.tooltip_text="专门的单机胜后收服任务，不是普通野外掉落"
	var scroll=ScrollContainer.new();scroll.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.size_flags_vertical=SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body.add_child(scroll)
	page_stack=VBoxContainer.new();page_stack.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(page_stack)
	for i in 5:
		var pane=VBoxContainer.new();pane.add_theme_constant_override("separation",6);page_stack.add_child(pane);panels.append(pane);pane.visible=i==2
	build_training();build_cages();build_roster();build_journal()
	hatch_panel=preload("res://app/hatch_panel.gd").new();panels[4].add_child(hatch_panel)
	hatch_panel.claimed.connect(func(id):
		picked_pet=id;select_tab(2)
		var pet=user_profile.pets.get(id,{})
		var held=pet.get("birth6",{}).get("acquired",{}).get("native_held",false)
		status.text="新生原宠已进储备；原身体或动作未齐，暂不能出征。" if held and (egg_catalog==null or egg_catalog.combat_pet(pet).is_empty()) else "新生幻兽已进入随身名单，选空出征席。"
	)
	status=prose("选定本地档后开始。",14,JADE);inset.add_child(status)
func build_training():
	var p=panels[0]
	intro=prose("演练规则、捕获概率与奖励为单机设计，不代表原服地图刷新或掉落。",14);p.add_child(intro)
	var row=hbox(p);var left=card(row);var right=card(row)
	field=Ring.new();field.clip_contents=true;field.custom_minimum_size=Vector2(150,154);left.add_child(field)
	field_caption=lbl("待演练目标",16,GOLD);field.add_child(field_caption);field_caption.position=Vector2(8,5)
	avatar=Avatar.new();field.add_child(avatar);field.resized.connect(position_actor)
	model_note=prose("",12);left.add_child(model_note)
	turn_caption=lbl("",18,GOLD);right.add_child(turn_caption)
	chance_label=lbl("",15,JADE);right.add_child(chance_label)
	gauge=ProgressBar.new();gauge.max_value=10000;gauge.show_percentage=false;gauge.custom_minimum_size.y=10;right.add_child(gauge)
	var a=hbox(right);btn_begin=button("开始演练",begin,a);btn_capture=button("尝试捕捉",func():turn("capture"),a)
	var b=hbox(right);btn_weaken=button("安抚目标",func():turn("weaken"),b);btn_leave=button("退出演练",func():turn("leave"),b)
	btn_next=button("查看刚捕获的牢笼  →",func():select_tab(1),right)
	right.add_child(prose("人物回合行动。失败可以继续，成功只入笼；使用牢笼后才成为自有幻兽。",13))
	p.add_child(prose("来源：怪物与幻兽表用于核对名称、类型与外观。CaptureReq 原列没有可确认的捕获资格释义，不能据此断言原服可抓。",12))
func make_picker(p:Control,cols:int=6)->ItemList:
	var picker:=ItemList.new();picker.max_columns=cols;picker.same_column_width=true;picker.fixed_column_width=81;picker.fixed_icon_size=Vector2i(50,50);picker.icon_mode=ItemList.ICON_MODE_TOP
	picker.custom_minimum_size=Vector2(200,90);picker.add_theme_constant_override("h_separation",5);picker.add_theme_constant_override("v_separation",3);picker.add_theme_font_size_override("font_size",13)
	picker.add_theme_stylebox_override("panel",box(Color("#383129"),Color("#88745b")));picker.add_theme_stylebox_override("selected",box(Color("#57493b"),Color("#f7d58d")));picker.add_theme_stylebox_override("selected_focus",box(Color("#654f35"),Color("#ffdd83")))
	picker.add_theme_color_override("font_color",Color("#f3dfb6"));p.add_child(picker);return picker
func build_cages():
	var p=panels[1];p.add_child(lbl("捕捉牢笼",20,GOLD));p.add_child(lbl("先入笼，再放出。只在放出后加入储备，不会替换出征位。",14))
	var shell=card(p);cage_capacity_label=lbl("",15,GOLD);shell.add_child(cage_capacity_label);cage_grid=GridContainer.new();cage_grid.columns=3;shell.add_child(cage_grid);cage_picker=make_picker(shell)
	cage_picker.item_selected.connect(func(i):picked_cage=str(cage_picker.get_item_metadata(i));pick_cage_card(picked_cage))
	cage_stats=prose("",15);shell.add_child(cage_stats)
	var row=hbox(shell);btn_open=button("放出",open_cage,row);btn_open.tooltip_text="使用选中的幻兽牢笼，放入储备名册";btn_roster=button("查看储备 / 出征  →",func():select_tab(2),row)
	btn_open.mouse_entered.connect(choose_cage_frame.bind(3));btn_open.mouse_exited.connect(choose_cage_frame.bind(0));btn_open.button_down.connect(choose_cage_frame.bind(1));btn_open.button_up.connect(choose_cage_frame.bind(0))
func fill_cage_slots()->void:
	if cage_grid==null:return
	for old in cage_grid.get_children():
		cage_grid.remove_child(old);old.queue_free()
	var info=system.cage_space(user_profile);var ok=info.get("ok",false);var cap=int(info.get("limit",0));var use_guide=ok and not info.legacy
	var slots=maxi(cage_rows.size(),10 if use_guide else cap)
	cage_grid.columns=5 if use_guide else 3
	cage_capacity_label.text=("牢笼空间　%d / %d　　　剩余空间　%d"%[cage_rows.size(),cap,maxi(0,cap-cage_rows.size())]) if ok else str(info.message)
	if use_guide and cap<10:cage_capacity_label.tooltip_text="原资料提示通过任务扩至10；对应原任务未核实，本机不会满笼自动开。"
	else:cage_capacity_label.tooltip_text=""
	if selected(cage_rows,picked_cage).is_empty():picked_cage="" if cage_rows.is_empty() else str(cage_rows[0].id)
	for i in mini(slots,36):
		var p:Dictionary=cage_rows[i] if i<cage_rows.size() else {}
		var id=str(p.get("id",""));var group=VBoxContainer.new();group.size_flags_horizontal=SIZE_EXPAND_FILL;cage_grid.add_child(group)
		var b=Button.new();b.custom_minimum_size=Vector2(60,48);b.size_flags_horizontal=SIZE_EXPAND_FILL;paint_button(b);group.add_child(b)
		b.text=("待扩充" if i>=cap else "空位　%02d"%(i+1)) if p.is_empty() else str(p.name);b.icon=face_for(p);b.add_theme_constant_override("icon_max_width",32);b.disabled=p.is_empty();b.toggle_mode=not p.is_empty()
		b.set_pressed_no_signal(not p.is_empty() and id==picked_cage);b.set_meta("cage_id",id)
		if not p.is_empty():
			b.tooltip_text="选定笼中幻兽 "+str(p.name);b.pressed.connect(pick_cage_card.bind(id))
			var batch=system.ledger(user_profile).cages[id];var put=Button.new();put.text="放 出";put.set_meta("release_cage_id",id);put.tooltip_text="只放出本格："+str(p.name)+" "+id;group.add_child(put)
			put.disabled=not system.release_preview(user_profile,id).get("ok",false)
			put.accessibility_name="放出 "+str(p.name)+" "+id;set_tile_image(put,0)
			put.mouse_entered.connect(set_tile_image.bind(put,3));put.mouse_exited.connect(set_tile_image.bind(put,0));put.button_down.connect(set_tile_image.bind(put,1));put.button_up.connect(set_tile_image.bind(put,0))
			put.pressed.connect(open_tile.bind(id,str(batch.battle_id),str(p.get("birth6",{}).get("uid","")) if p.get("birth6") is Dictionary else ""))
	if slots>36:cage_capacity_label.text+="　（每页 36，更多见名单）"
	if slots>36:
		# Only a custom capacity above demo policy needs the complete accessible list.
		cage_picker.show();picked_cage=fill_list(cage_picker,cage_rows,picked_cage,true)
	else:cage_picker.hide()
func pick_cage_card(id:String)->void:
	picked_cage=id
	for b in cage_grid.find_children("*","Button",true,false):
		if not b.has_meta("cage_id"):continue
		b.set_pressed_no_signal(id!="" and str(b.get_meta("cage_id",""))==id)
	render_details()
func choose_cage_frame(state:int=0)->void:
	if not is_instance_valid(btn_open):return
	var idx=2 if btn_open.disabled else state
	var tex:Texture2D=control_textures.get(idx,null)
	if tex!=null:btn_open.icon=tex
func build_roster():
	var p=panels[2]
	var line=hbox(p);var title=lbl("出征阵列",19,GOLD);title.size_flags_horizontal=SIZE_EXPAND_FILL;line.add_child(title);line.add_child(lbl("单机双席　／　队伍编排",13))
	care_button=button("照料本宠",_open_care,line);care_button.tooltip_text="对已选随身幻兽使用忠诚丹或真实清洁丹"
	feed_button=button("喂食魔晶/球",_open_feed,line);feed_button.tooltip_text="已选本人宠的原魔晶与经验值球，今日共享5次"
	var seats=hbox(p)
	for i in 2:
		var wrap=card(seats);var h=hbox(wrap);var heading=lbl(["主将","副将"][i],19,GOLD);h.add_child(heading)
		h.add_child(lbl(["第一出征位","第二出征位"][i],12))
		var b=button("",pick_seat.bind(i),wrap);b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT;b.add_theme_constant_override("icon_max_width",54);b.custom_minimum_size=Vector2(115,64);b.alignment=HORIZONTAL_ALIGNMENT_LEFT;seat_buttons.append(b)
	# The original illustrated roster has two deputy cells and a 3×3 first echelon.
	# Keep the already-playable two permanent seats above; do not reinterpret them.
	var roster=hbox(p)
	var formation=card(roster);formation.name="ReliefFormation"
	var formbar=hbox(formation);var tag=lbl("候补阵列",15,GOLD);tag.size_flags_horizontal=SIZE_EXPAND_FILL;formbar.add_child(tag)
	formation_caption=lbl("0/9",12);formbar.add_child(formation_caption)
	formation.add_child(lbl("副将 · 阵亡依次替补",13,GOLD))
	var deputies=hbox(formation)
	for i in 2:
		var b=slot_button(deputies);b.pressed.connect(_choose_reserve.bind(false,i));deputy_slots.append(b)
	formation.add_child(lbl("第一梯队 · 手动召唤",13,GOLD))
	var cells=GridContainer.new();cells.name="FirstEchelonGrid";cells.columns=3;cells.add_theme_constant_override("h_separation",3);cells.add_theme_constant_override("v_separation",3);formation.add_child(cells)
	for i in Relief.FIRST_CAP:
		var b=slot_button(cells);b.pressed.connect(_choose_reserve.bind(true,i));first_slots.append(b)
	roster_space=preload("res://app/pet_roster_space_grid.gd").new();formation.add_child(roster_space)
	roster_space.finished.connect(func(r):
		on_result(r);refresh())
	var listbox=card(roster);var rr=hbox(listbox);var lab=lbl("随身幻兽",16,GOLD);lab.size_flags_horizontal=SIZE_EXPAND_FILL;rr.add_child(lab);carry_count=lbl("",13);rr.add_child(carry_count)
	pet_picker=make_picker(listbox,3);pet_picker.size_flags_vertical=SIZE_EXPAND_FILL;pet_picker.fixed_column_width=72;pet_picker.fixed_icon_size=Vector2i(44,44);pet_picker.item_selected.connect(func(i):picked_pet=str(pet_picker.get_item_metadata(i));confirm_recall="";render_details())
	rename_button=button("幻兽改名",_rename_individual,listbox);rename_button.name="RenameOwnedPet"
	book_button=button("兽诀技能",_open_book,listbox);book_button.name="OpenPetBookStudy"
	achieve_btn=button("幻兽成就",_pet_skill_achievements,listbox);achieve_btn.name="OpenOwnedSkillAchievements"

	deputy_button=button("登记为候补副将",_deputy,listbox);first_button=button("登记第一梯队",_first.bind(0),listbox)
	var foot=card(p);var fl=hbox(foot);pet_stats=prose("",14);pet_stats.size_flags_horizontal=SIZE_EXPAND_FILL;fl.add_child(pet_stats)
	var ops=VBoxContainer.new();fl.add_child(ops);art_button=button("研习本宠神技",_preview_art,ops)
	art_confirm=ConfirmationDialog.new();art_confirm.title="单机神技研习";art_confirm.ok_button_text="确认研习";art_confirm.cancel_button_text="取消";add_child(art_confirm)
	art_confirm.confirmed.connect(_commit_art);art_confirm.canceled.connect(func():art_quote={})
	medal_button=button("个体勋章",_medals,ops);medal_button.name="InspectPetStatMedals"
	core_btn=button("内丹修为",_preview_core,ops)
	core_dialog=ConfirmationDialog.new();core_dialog.title="内丹修为 · 综合素质";core_dialog.ok_button_text="领取本机修为";core_dialog.cancel_button_text="返回";add_child(core_dialog)
	core_dialog.confirmed.connect(_commit_core);core_dialog.canceled.connect(func():core_quote={})
	btn_deploy=button("让它出征",deploy_selected,ops);btn_recall=button("召回到储备",recall_selected,ops)
	pet_reason=prose("",13,WARN);foot.add_child(pet_reason)
	native_card=preload("res://app/native_trait_card.gd").new();p.add_child(native_card);native_card.hide()
	p.add_child(prose("保留双出阵位。副将1/2按顺序替补主将；第一梯队九格仅主动召唤。先选储备宠，再点空格登记。二/三梯队下方逐格开启随身空间，不增加出阵位。",12))
func slot_button(w:Node)->Button:
	var b=Button.new();b.custom_minimum_size=Vector2(93,37);b.size_flags_horizontal=SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",12);b.add_theme_constant_override("icon_max_width",30);b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	# The exact Eudemon/Name slot skin is referenced by Control.Ani but absent locally.
	# Warm inset colors follow the 2014 screenshot; portraits use actual EudemonFace assets.
	for pair in [["normal","#d7ad79","#af7b56"],["hover","#eac795","#f4d8a2"],["pressed","#f4d39c","#fff0c6"],["disabled","#9d896f","#786553"]]:
		b.add_theme_stylebox_override(pair[0],box(Color(pair[1]),Color(pair[2]),3,4))
	for key in ["font_color","font_hover_color","font_pressed_color"]:b.add_theme_color_override(key,Color("#573220"))
	b.add_theme_color_override("font_disabled_color",Color("#cdbda8"));b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.toggle_mode=true;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;w.add_child(b);return b
func _choose_reserve(is_first:bool,i:int):
	var slots=first_slots if is_first else deputy_slots
	var id=str(slots[i].get_meta("pet_id",""))
	if id!="":_select_individual(id);return
	if is_first:_first(i+1)
	else:status.text="在随身名册选储备宠，再点「登记为候补副将」，按空位顺序编排。"
func _select_individual(id:String):
	for j in pet_picker.item_count:
		if str(pet_picker.get_item_metadata(j))==id:
			pet_picker.select(j);pet_picker.ensure_current_is_visible();pet_picker.item_selected.emit(j);return
func _verified_reserve()->bool:
	if deputy_pool==null:
		deputy_pool=preload("res://game/source_encounters.gd").new();deputy_pool.load_local(root_path)
	if Relief.checked_avatar(user_profile,user_profile.pets.get(picked_pet,{}),deputy_pool,egg_catalog)=="":
		on_result(Relief.bad("缺少该个体可出战的原物种、原动作或模板；未登记，也不使用替身。"));return false
	return true
func _first(seat:int=0):
	if not attached or tab_idx!=2 or not user_profile.pets.has(picked_pet):return
	var pet=user_profile.pets[picked_pet]
	if (seat!=0 or not pet.has(Relief.FIRST)) and not _verified_reserve():return
	on_result(Relief.register_first(user_profile,picked_pet,persist_profile,seat));refresh()
func _deputy():
	if attached and tab_idx==2:
		var rule=preload("res://game/pet_relief.gd")
		if not user_profile.pets.get(picked_pet,{}).has(rule.KEY) and not _verified_reserve():return
		on_result(rule.register(user_profile,picked_pet,persist_profile));refresh()
func _preview_art():
	if pet_arts==null or not attached or tab_idx!=2 or art_confirm.visible:return
	art_quote=pet_arts.next_rank(user_profile,picked_pet,birth_ledger) if _can_show_rank() else pet_arts.offer(user_profile,picked_pet,birth_ledger)
	if not art_quote.ok:status.text=art_quote.message;art_quote={};return
	art_confirm.title="本宠神技进修" if art_quote.has("rank") else "单机神技研习"
	art_confirm.ok_button_text="确认进修" if art_quote.has("rank") else "确认研习"
	art_confirm.dialog_text="%s · %s\n%s" % [user_profile.pets[picked_pet].name,pet_arts.name_for(art_quote.skill),art_quote.message]
	if not art_quote.has("rank"):art_confirm.dialog_text+="\n本次 %d 银两，现有 %d 银两。" % [art_quote.fee,art_quote.wallet]
	art_confirm.popup_centered(Vector2i(500,180))
func _commit_art():
	var q=art_quote.duplicate(true);art_quote={}
	if not attached or tab_idx!=2 or q.get("key")!=picked_pet or not is_visible_in_tree():return
	on_result(pet_arts.commit_rank(user_profile,q,persist_profile,birth_ledger) if q.has("rank") else pet_arts.learn(user_profile,q,persist_profile,birth_ledger));refresh()
func _preview_core():
	if pet_core==null or not attached or tab_idx!=2 or core_dialog.visible:return
	var v=pet_core.view(user_profile,picked_pet)
	core_quote=pet_core.quote(user_profile,picked_pet) if v.ok else {}
	core_dialog.get_ok_button().disabled=not core_quote.get("ok",false)
	if not v.ok:core_dialog.dialog_text=v.message
	else:
		var grade="尚未达到1阶" if v.rank==0 else "%d星神兽 · 内丹评分 %d星"%[v.rank,v.score]
		var lines=["%s　%s"%[v.name,grade],"独立修为 %d / %d　（不是总星级）"%[v.points,v.next_threshold],"原当前内丹技能："]
		for sk in v.skills:
			if sk.get("effect")=="dao_reflect":
				var effective=pet_core.dao_reflect_row(v.type,sk)
				lines.append("· "+sk.name+"  "+("当前："+effective.description if not effective.is_empty() else "原技能已列，本机配置/版本冲突锁定；不影响内丹阶。"))
			elif sk.get("effect")=="dao_control":
				var effective=pet_core.dao_control_row(v.type,sk)
				lines.append("· "+sk.name+"  "+("当前："+effective.description if not effective.is_empty() else "原技能已列，本机配置/版本冲突锁定；不影响已得内丹阶。"))
			else:lines.append("· "+sk.name+"  "+("已实装："+sk.desc.trim_prefix("被动：") if sk.has("effect") else "原资料可查，作用尚未接入"))
		if v.skills.is_empty():lines.append("无")
		if v.next_skills.size()>0:lines.append("下一内丹阶原技能："+str(v.next_skills.map(func(x):return x.name)).replace('"',"").left(180))
		lines.append("本人未领取胜场 %d；本次使用 %d 场，增加 %d 修为。" % [v.available,v.use,v.win_gain])
		if v.house_available>0:lines.append("精修阁待领取 %d，本次领取 %d，计入同一内丹。" % [v.house_available,v.house_use])
		if not v.house_note.is_empty():lines.append(v.house_note)
		lines.append("本机补充获取方式，不等于原红宠、水晶儿或原服精修。")
		core_dialog.dialog_text="\n".join(lines)
	core_dialog.popup_centered(Vector2i(610,470))
func _commit_core():
	var q=core_quote.duplicate(true);core_quote={}
	if not attached or tab_idx!=2 or picked_pet!=q.get("key") or not q.get("ok",false) or not is_visible_in_tree():return
	on_result(pet_core.commit(user_profile,q,persist_profile));refresh()
func _can_show_rank()->bool:
	var pet=user_profile.get("pets",{}).get(picked_pet)
	return pet is Dictionary and pet_arts.can_show_rank(pet)
func pick_seat(i:int)->void:
	var id=str(seat_buttons[i].get_meta("pet_id",""))
	if id=="":return
	_select_individual(id)
func redraw_seats(party:Array)->void:
	var by_slot={}
	for e in party:by_slot[str(e.get("field_slot",""))]=e
	for i in 2:
		var b:Button=seat_buttons[i];var q:Dictionary=by_slot.get("pet"+str(i+1),{})
		b.icon=face_for(q);b.disabled=q.is_empty();b.set_meta("pet_id",str(q.get("id","")));b.text="空席" if q.is_empty() else "%s\nLv.%s　%d★"%[q.name,int(q.level),int(q.get("total_stars",0))]
		if not q.is_empty():
			var shown=preload("res://game/local_star_assessment.gd").effective(q)
			if shown>int(q.get("total_stars",0)):b.text+=" / 本机%d★"%shown
		b.tooltip_text="可从下方选择储备幻兽出征" if q.is_empty() else "选定 "+str(q.name)
	var view_=system.carry_view(user_profile)
	carry_count.text=("%d / %d 只%s"%[int(view_.n),int(view_.limit),("（随身%d）"%roster_rows.size()) if int(view_.n)>roster_rows.size() else ""]) if view_.ok else ("%d 只 / 上限待核"%roster_rows.size())
	roster_space.bind_model(user_profile,int(system.cfg.local.pet_capacity),persist_profile,view_)
	redraw_reserve()
func redraw_reserve():
	var deputies=Relief.ranked(user_profile);var first=Relief.first(user_profile);var valid=deputies.size()==2 and first.size()==Relief.FIRST_CAP
	var allowed=Relief.policy_data().get("first_echelon_manual",false)
	formation_caption.text="%d/9"%first.filter(func(k):return k!="").size() if valid else "名册异常"
	for is_first in [false,true]:
		var seats=first_slots if is_first else deputy_slots;var chosen=first if is_first else deputies
		for i in seats.size():
			var b:Button=seats[i];var key=str(chosen[i]) if valid else "";var q=selected(roster_rows,key)
			b.set_meta("pet_id",key);b.icon=face_for(q);b.set_pressed_no_signal(key!="" and key==picked_pet)
			b.text="%d · 空格"%(i+1) if key=="" else (str(q.get("name","资料缺失")) if is_first else "%d · %s"%[i+1,q.get("name","资料缺失")])
			b.disabled=not valid or (key=="" and (not is_first or not allowed))
			b.tooltip_text=("第%d格 · "%(i+1)+str(q.get("name",key))+" · Lv."+str(q.get("level","?"))) if key!="" else ("先选储备宠，点此指定空格" if is_first else "按副将空位顺序登记")
func index_portraits()->void:
	type_looks.clear();faces.clear();face_cache.clear();control_faces.clear();control_textures.clear();tile_sources.clear();tile_textures.clear()
	if root_path=="":return
	var bytes=read_limited("ini/EudemonType.ini",3*1024*1024)
	for l in bytes.get_string_from_ascii().split("\n",false):
		var f=l.strip_edges().split("\t",true)
		if f.size()>80 and f[0].is_valid_int() and f[79].is_valid_int():type_looks[f[0]]=str(int(f[79]))
	var section=""
	for l in read_limited("ani/EudemonFace.ani",3*1024*1024).get_string_from_ascii().split("\n",false):
		var t=l.strip_edges()
		if t.begins_with("["):section=t.trim_prefix("[").trim_suffix("]").trim_prefix("Face")
		elif t.begins_with("Frame0=") and section.is_valid_int():
			var rel=t.trim_prefix("Frame0=").replace("\\","/").to_lower()
			if rel.begins_with("data/eudemonface/") and rel.get_file()==rel.trim_prefix("data/eudemonface/"):faces[section]=rel
	var key=""
	for l in read_limited("ani/Control.Ani",3*1024*1024).get_string_from_ascii().split("\n",false):
		var t=l.strip_edges()
		if t.begins_with("["):key=t.trim_prefix("[").trim_suffix("]")
		elif key=="skill_Use_Button" and t.begins_with("Frame"):
			var f=t.split("=",true,1);var expected={"Frame0":"usenormal","Frame1":"useclick","Frame2":"useunclick","Frame3":"useemboss"}
			if f.size()==2 and expected.has(f[0]) and not tile_sources.has(f[0]) and str(f[1]).replace("\\","/").to_lower()=="data/interface/skill/"+str(expected[f[0]])+".dds":tile_sources[f[0]]=str(f[1]).replace("\\","/").to_lower()
		elif key=="Public_UseBtn" and t.begins_with("Frame"):
			var pair=t.split("=",true,1)
			if pair.size()==2 and pair[0] in ["Frame0","Frame1","Frame2","Frame3"]:
				var rel=pair[1].replace("\\","/").to_lower()
				if rel.begins_with("data/interface/public/") and rel.get_file()==rel.trim_prefix("data/interface/public/"):control_faces[pair[0]]=rel
	for i in 4:
		var rel=str(control_faces.get("Frame"+str(i),""))
		if rel!="":control_textures[i]=read_dds(rel,true)
		var small=str(tile_sources.get("Frame"+str(i),""))
		if small!="":tile_textures[i]=read_dds(small,true)
func read_limited(rel:String,limit:int)->PackedByteArray:
	if rel.is_absolute_path() or rel.contains(":") or rel.contains(".."):return PackedByteArray()
	var full=preload("res://runtime/local_path.gd").file(root_path,rel) if rel.get_slice("/",0).to_lower()=="ini" else root_path.path_join(rel)
	if full.is_empty() or not FileAccess.file_exists(full):return PackedByteArray()
	var f=FileAccess.open(full,FileAccess.READ)
	if f==null or f.get_length()>limit:return PackedByteArray()
	return f.get_buffer(f.get_length())
func read_dds(rel:String,trim:bool=false)->Texture2D:
	var b:PackedByteArray=read_limited(rel,1024*1024)
	if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)>512 or b.decode_u32(16)>512:return null
	var im=Image.new()
	if im.load_dds_from_buffer(b)!=OK or (im.is_compressed() and im.decompress()!=OK):return null
	if trim and im.get_used_rect().has_area():im=im.get_region(im.get_used_rect())
	return ImageTexture.create_from_image(im)
func face_for(p:Dictionary)->Texture2D:
	var id=str(type_looks.get(str(p.get("type_id","")),""))
	if not faces.has(id):return null
	if not face_cache.has(id):face_cache[id]=read_dds(faces[id])
	return face_cache[id]
func cage_button_skin()->void:
	var img:Texture2D=control_textures.get(2 if btn_open.disabled else 0,null)
	if img!=null:
		btn_open.text="";btn_open.icon=img;btn_open.accessibility_name="放出";btn_open.add_theme_constant_override("icon_max_width",61)
	else:
		btn_open.text="放出";btn_open.accessibility_name="放出";btn_open.icon=null
func position_actor():
	if avatar!=null and is_instance_valid(avatar):
		avatar.position=Vector2(field.size.x*.55,field.size.y*.82)
		avatar.set_height_px(clampf(field.size.y*.64,65.,128.))
func setup(p:Dictionary,asset_root:String="",policy=null)->Dictionary:
	ui_layout()
	user_profile=p;root_path=asset_root;index_portraits();system=policy if policy!=null else Capture.new()
	var aa=preload("res://world/source_reader.gd").new();aa.open(root_path)
	rename_button.icon=preload("res://app/pet_nickname_window.gd").original(aa,"entry")
	rename_button.tooltip_text="所选出生个体；不更改物种名称。"+("原改名按钮图本机缺件。" if rename_button.icon==null else "")
	system.egg_catalog=egg_catalog
	hatch_panel.loaded=false
	# This original button is assigned in Control.Ani, not inferred from a similar filename.
	var ctl=read_limited("ani/Control.Ani",3*1024*1024).get_string_from_ascii().to_lower()
	tabs[4].icon=null
	if ctl.replace("\r","").contains("[main_egghatchbtn]\nframeamount=5\nframe0=data/interface/main/egghatchbtnnormal.dds"):
		tabs[4].icon=read_dds("data/interface/main/egghatchbtnnormal.dds",true);tabs[4].add_theme_constant_override("icon_max_width",65)
	issuer.setup(asset_root,birth_ledger);system.birth_issuer=issuer
	var result=system.attach_profile(p,false) # Read-only layout must not initialize/save a missing legacy cage ledger.
	attached=result.ok;response={};tab_idx=0;picked_pet="";picked_cage="";confirm_recall=""
	model_evidence={};avatar.hide();model_note.text=""
	if not attached:
		status.text=str(result.message);for pane in panels:pane.hide()
		for t in tabs:t.disabled=true
		meta.text="只读保护 / 未写入";return result
	var pet:Dictionary=system.cfg.local.pet
	field_caption.text=str(pet.name)+"  ·  Lv."+str(int(pet.level))
	var uid=str(pet.avatar)
	if root_path!="" and avatar.configure(root_path,uid,"idle"):
		model_evidence=avatar.info();model_note.text="原 C3 模型与贴图 · "+uid+" · 实时待机";avatar.show();position_actor()
	else:model_note.text="未载入此幻兽的原模型；演练仍可进行。"
	on_result(result,false)
	select_tab(2)
	status.text="点击主将、副将或宠物头像选定；行历可查看真正捕获和已同战的个体。"
	return result
func select_tab(idx:int):
	if idx<0 or idx>4 or not attached:return
	tab_idx=idx;confirm_recall=""
	for i in 5:
		panels[i].visible=i==idx;tabs[i].disabled=false;tabs[i].set_pressed_no_signal(i==idx)
	if idx==4 and not hatch_panel.loaded:
		hatch_panel.fusion_values=feed_values
		hatch_panel.setup(user_profile,root_path,birth_ledger,persist_profile,Callable(self,"face_for"),egg_catalog)
	refresh()
func on_result(result:Dictionary,show:bool=true):
	response=result.duplicate(true)
	if show:
		status.text=result.get("message","")
		status.add_theme_color_override("font_color",WARN if not result.ok or result.get("code")=="miss" else JADE)
	if result.get("changed",false) and not result.get("persisted",false):profile_changed.emit()
func begin():
	if not attached:return
	var r:Dictionary=system.begin_training(user_profile)
	on_result(r);if r.ok:status.text="演练已开始。只有这只单机目标允许捕捉。"
	refresh()
func pulse(action:String):
	if model_evidence.is_empty() or not avatar.visible:return
	_anim_epoch+=1;var stamp=_anim_epoch
	if not avatar.set_action(action):return
	avatar.reset_action()
	var t=create_tween();t.tween_interval(.58);t.tween_callback(func():
		if _anim_epoch==stamp and avatar.visible:avatar.set_action("idle"))
func turn(action:String):
	if not attached:return
	var r:Dictionary=system.transact(user_profile,"training_turn",[action],persist_profile)
	if r.get("code")=="caught":picked_cage=str(r.cage_id)
	on_result(r)
	if r.ok:
		if action=="weaken":pulse("hit")
		elif action=="capture":pulse("cast" if r.get("success") else "walk")
	refresh()
func set_tile_image(b:Button,state:int):
	var face=tile_textures.get(2 if b.disabled else state,null)
	if not face is Texture2D:return
	b.text="";b.icon=face;b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;b.expand_icon=false;b.add_theme_constant_override("icon_max_width",61)
func open_tile(id:String,event:String,uid:String):
	if not attached:return
	var c=system.ledger(user_profile).cages.get(id,{})
	if not c is Dictionary or c.get("battle_id")!=event or not c.get("pet") is Dictionary:return
	var real=str(c.pet.get("birth6",{}).get("uid","")) if c.pet.get("birth6") is Dictionary else ""
	if real!=uid:return
	picked_cage=id;open_cage()
func open_cage():
	if not attached or picked_cage.is_empty():return
	var r:Dictionary=system.transact(user_profile,"release_cage",[picked_cage],persist_profile)
	if r.ok:picked_pet=str(r.pet_id);picked_cage=""
	on_result(r);refresh()
func deploy_selected():
	if not attached:return
	on_result(system.transact(user_profile,"deploy",[picked_pet],persist_profile));confirm_recall="";refresh()
func recall_selected():
	if not attached:return
	var p=selected(roster_rows,picked_pet)
	if confirm_recall!=picked_pet and redeploy_blocked(p):
		confirm_recall=picked_pet;status.text="召回后，这只幻兽暂时不能再次出征。再次点“仍要召回”确认。";render_details();return
	on_result(system.transact(user_profile,"recall",[picked_pet],persist_profile));confirm_recall="";refresh()
func redeploy_blocked(p:Dictionary)->bool:
	return not p.is_empty() and (int(p.level)>int(user_profile.level)+int(system.cfg.guide.deploy_level_lead_max) or int(p.loyalty)<int(system.cfg.guide.loyalty_min))
func selected(rows:Array,id:String)->Dictionary:
	for pet in rows:
		if str(pet.id)==id:return pet
	return {}
func fill_list(where:ItemList,rows:Array,id:String,is_cage:bool)->String:
	where.clear();var chosen=-1
	for pet in rows:
		var role=preload("res://game/role_creation.gd")
		var tag="笼中" if is_cage else (str(deployed_slots.get(str(pet.id),"出征")) if pet.deployed else ("第%d副将"%int(pet[Relief.KEY]) if role._exact_int(pet.get(Relief.KEY),1,2) else ("第一梯队 %d"%int(pet[Relief.FIRST]) if role._exact_int(pet.get(Relief.FIRST),1,9) else "储备")))
		var fallback=str(pet.name).trim_suffix("·副宠");var displayed=fallback if is_cage else preload("res://game/pet_nickname.gd").display(user_profile.pets.get(str(pet.id),{}),fallback);var i=where.add_item(displayed,face_for(pet));where.set_item_metadata(i,str(pet.id));where.set_item_tooltip(i,"%s · Lv.%d · %s · %s"%[pet.name,pet.level,tag,pet.id])
		if str(pet.id)==id:chosen=i
	if where.item_count==0:return ""
	if chosen<0:chosen=0
	where.select(chosen);return str(where.get_item_metadata(chosen))
func refresh():
	if not attached:return
	var s=system.training_state();var active=not s.is_empty() and s.get("result","")==""
	var v=system.capture_preview(user_profile,s,"wild") if active else {}
	var cfg:Dictionary=system.cfg.local
	intro.text="%s。消耗 %d 银两/次；安抚每次 +%s 个百分点，最多 %d 次。不是原服捕率。"%[cfg.label,cfg.fee_silver,pct(cfg.weaken_bonus_bp),cfg.max_weakens]
	turn_caption.text="等待开始" if s.is_empty() else ("人物回合 %d"%int(s.round) if active else ("已入笼" if s.result=="caught" else "演练已退出"))
	var chance=int(v.get("chance_bp",cfg.base_bp))
	gauge.value=chance;gauge.visible=active and v.get("ok",false)
	chance_label.text=("本次捕率 "+pct(chance)+"%　·　已安抚 "+str(int(s.weakens))+"/"+str(int(cfg.max_weakens)) if v.get("ok",false) else str(v.get("message",""))) if active else ("基础捕率 "+pct(cfg.base_bp)+"% · 单机演练")
	var training_allowed=Capture.training_awards_allowed(user_profile)
	if not training_allowed:intro.text="当前为冒险开局。教学演练不发永久幻兽；请从现有地图捕捉、竹林安抚或购蛋孵化。"
	btn_begin.disabled=active or not training_allowed;btn_begin.text="重新演练" if not s.is_empty() and not active else "开始演练"
	btn_capture.disabled=not training_allowed or not active or not v.get("ok",false)
	btn_weaken.disabled=not training_allowed or not active or int(s.get("weakens",0))>=int(cfg.max_weakens);btn_leave.disabled=not active
	btn_next.visible=not s.is_empty() and s.get("result","")=="caught"
	cage_rows=system.cages(user_profile);roster_rows=system.roster(user_profile)
	var party=system.field_party(user_profile);deployed_slots={}
	for entry in party:
		deployed_slots[str(entry.id)]={"pet1":"出征①","pet2":"出征②"}.get(str(entry.get("field_slot","")),"出征")
	meta.text="笼 %d/%d　·　出征 %d/%d"%[cage_rows.size(),system.cage_space(user_profile).get("limit",0),party.size(),cfg.field_slots]
	fill_cage_slots();picked_pet=fill_list(pet_picker,roster_rows,picked_pet,false)
	redraw_seats(party);journal_view=Journal.project(user_profile,birth_ledger);render_journal();render_details()
func pct(bp)->String:
	var val=int(bp)
	return str(int(val/100.)) if val%100==0 else "%.2f"%(val/100.)
func summary(p:Dictionary)->String:
	var a:Dictionary=p.get("attrs",{})
	return "%s　Lv.%d\n类型 %s · 忠诚 %s\n生命 %s　攻 %s　防 %s　敏 %s"%[p.name,int(p.level),p.type_id,int(p.loyalty),a.get("hp","?"),a.get("atk","?"),a.get("def","?"),a.get("spd","?")]
func render_details():
	if not attached:return
	var c=selected(cage_rows,picked_cage);var p=selected(roster_rows,picked_pet)
	native_card.update_pet(traits,p)
	cage_stats.text=("牢笼里还没有幻兽。回演练页捕捉一只。" if Capture.training_awards_allowed(user_profile) else "还没有入笼幻兽。南门普通斗法可收服许可野宠；竹林也有安抚事件。") if c.is_empty() else summary(c)+"\n笼编号："+str(c.id)
	var desc=issuer.describe(c)
	if not desc.is_empty():cage_stats.text+="\n"+desc
	var jc=find_journal("cage",picked_cage)
	if not jc.is_empty():cage_stats.text+="\n"+Journal.route_text(jc)
	var release:Dictionary={} if c.is_empty() else system.release_preview(user_profile,picked_cage)
	btn_open.disabled=not release.get("ok",false)
	btn_open.tooltip_text=release.get("message","请先选择捕兽笼。")
	cage_button_skin()
	if not release.is_empty() and not release.ok:cage_stats.text+="\n"+str(release.message)
	medal_button.disabled=p.is_empty()
	pet_stats.text="没有可选幻兽。" if p.is_empty() else summary(p)+"\n编号："+str(p.id)
	var cur=issuer.describe(p)
	pet_stats.tooltip_text=cur
	if not p.is_empty() and not cur.is_empty():pet_stats.text+="\n"+cur.get_slice("\n",1)
	var jp=find_journal("roster",picked_pet)
	if not jp.is_empty():
		pet_stats.text+="\n"+Journal.route_text(jp)+" · "+Journal.tag(jp)
		pet_stats.text+="\n当前经验 %d · "%jp.xp+("参与已结算 %d 胜"%jp.wins if jp.entered else "尚无实战收据")
		if jp.verified:pet_stats.tooltip_text=Journal.detail(jp)
	var r=preload("res://game/pet_relief.gd")
	var rk=r.ranked(user_profile);var first=r.first(user_profile);var first_allowed=r.policy_data().get("first_echelon_manual",false)
	var valid=rk.size()==2 and first.size()==r.FIRST_CAP;var picked_first=first.find(picked_pet) if valid else -1;var picked_vice=rk.find(picked_pet) if valid else -1
	redraw_reserve()
	deputy_button.visible=not p.is_empty() and (not p.get("deployed",false) or p.has(r.KEY))
	deputy_button.disabled=not valid or (picked_vice<0 and (p.has(r.FIRST) or not r.eligible(user_profile,p) or not "" in rk))
	first_button.visible=not p.is_empty() and not p.get("deployed",false) and not p.has(r.KEY)
	first_button.disabled=not valid or (picked_first<0 and (not first_allowed or not r.eligible(user_profile,p) or not "" in first))
	first_button.text="撤下第一梯队第%d格"%(picked_first+1) if picked_first>=0 else "登记第一梯队"
	first_button.tooltip_text="可手动召唤替换主战位；不自动接替阵亡主将。不占两个常驻席。先撤下副将或常驻出阵。"
	deputy_button.text="撤下第%d副将"%(picked_vice+1) if picked_vice>=0 else "登记为候补副将"
	deputy_button.tooltip_text="不挤占常驻出阵位；普通战主人可召唤，主将阵亡时依序替补。最多两位。"
	if achieve_btn!=null:achieve_btn.disabled=p.is_empty() or not persist_profile.is_valid() or not preload("res://game/pet_skill_achievements.gd").on()
	if book_button!=null:book_button.disabled=p.is_empty() or not persist_profile.is_valid() or not preload("res://game/pet_book_study.gd").settings().get("enabled",false)
	if rename_button!=null:rename_button.disabled=p.is_empty() or not persist_profile.is_valid() or not preload("res://game/pet_nickname.gd").settings().get("enabled",false)
	care_button.disabled=p.is_empty() or not persist_profile.is_valid()
	feed_button.disabled=care_button.disabled or feed_values.is_empty()
	core_btn.visible=pet_core!=null and not p.is_empty() and pet_core.plans.has(p.get("type_id",""))
	if core_btn.visible:
		var dao=pet_core.view(user_profile,picked_pet)
		core_btn.disabled=not dao.ok;core_btn.tooltip_text=str(dao.message)
		if dao.ok:
			pet_stats.text+="\n内丹修为 %d · %s"%[dao.points,("%d阶"%dao.rank if dao.rank>0 else "未达1阶")]
			var detail_="本人未领胜场 %d；本次可领 %d场 → +%d修为"%[int(dao.available),int(dao.use),int(dao.win_gain)]
			if int(dao.house_available)>0:detail_+="；精修阁待领%d（本次%d）"%[int(dao.house_available),int(dao.house_use)]
			pet_stats.text+="\n"+detail_;core_btn.tooltip_text=detail_+"\n查看并明确领取；只查看不领取。"
	art_button.visible=pet_arts!=null and pet_arts.has_lesson_type(str(p.get("type_id","")))
	if art_button.visible:
		var advance=_can_show_rank()
		var off=pet_arts.next_rank(user_profile,picked_pet,birth_ledger) if advance else pet_arts.offer(user_profile,picked_pet,birth_ledger)
		var art_name=pet_arts.lesson_name(str(p.type_id))
		art_button.disabled=not off.ok;art_button.text=("进修"+art_name if advance else "研习本宠神技") if off.ok else ((art_name+" · 已满阶" if str(off.message).contains("九阶") else art_name+" · 暂不可进修") if advance else "本宠神技 · "+str(off.message))
		if advance:pet_stats.text+="\n"+str(off.message).get_slice("\n",0)
		art_button.tooltip_text=off.message
	btn_recall.disabled=p.is_empty() or not p.get("deployed",false)
	btn_recall.text="仍要召回" if confirm_recall==picked_pet and confirm_recall!="" else "召回到储备"
	if p.is_empty():btn_deploy.disabled=true;pet_reason.text="";return
	var v=system.deploy_preview(user_profile,picked_pet)
	btn_deploy.disabled=not v.ok
	pet_reason.text=("当前出征中。"+str(deployed_slots.get(str(p.id),""))) if p.deployed else str(v.message)
	if p.deployed and p.get("origin")=="local_egg_hatch" and (egg_catalog==null or egg_catalog.combat_pet(p).is_empty()):pet_reason.text+=" 原件暂不能核验：本次不入战；可召回或重新扫描，个体不删除。"
	if p.deployed and redeploy_blocked(p):pet_reason.text+=" 召回后暂不符合再次出征条件。"
	if not user_profile.pets[p.id].has("loyalty"):pet_reason.text+=" 旧档未记忠诚，以上为本地默认。"

func _pet_skill_achievements()->void:
	if not attached or not persist_profile.is_valid() or tab_idx!=2 or not user_profile.pets.has(picked_pet) or is_instance_valid(achieve_win):return
	achieve_win=preload("res://app/pet_skill_achievements_window.gd").new();add_child(achieve_win)
	achieve_win.changed.connect(func(msg):refresh();status.text=msg)
	achieve_win.open(user_profile,picked_pet,birth_ledger,root_path,persist_profile)
func _open_book()->void:
	if not attached or not persist_profile.is_valid() or tab_idx!=2 or not user_profile.pets.has(picked_pet) or is_instance_valid(book_window):return
	book_window=preload("res://app/pet_book_study_window.gd").new();add_child(book_window)
	book_window.changed.connect(func(msg):refresh();status.text=msg)
	book_window.open(user_profile,picked_pet,birth_ledger,root_path,persist_profile,pet_core)
func _rename_individual()->void:
	if not attached or not persist_profile.is_valid() or tab_idx!=2 or not user_profile.pets.has(picked_pet) or is_instance_valid(rename_window):return
	rename_window=preload("res://app/pet_nickname_window.gd").new();add_child(rename_window)
	rename_window.changed.connect(func(msg):refresh();status.text=msg)
	rename_window.open(user_profile,picked_pet,birth_ledger,root_path,persist_profile)
func _medals()->void:
	if not user_profile.get("pets",{}).has(picked_pet):return
	var w=preload("res://app/pet_stat_medal_window.gd").new();add_child(w);w.open(user_profile,picked_pet,birth_ledger,root_path,face_for(user_profile.pets[picked_pet]))
func _open_care()->void:
	if not attached or not persist_profile.is_valid() or not user_profile.pets.has(picked_pet):return
	if is_instance_valid(care_popup):return
	var popup=preload("res://app/pet_care_window.gd").new();care_popup=popup;add_child(popup)
	popup.updated.connect(func(msg):refresh();status.text=msg)
	popup.open(user_profile,picked_pet,root_path,persist_profile,face_for(user_profile.pets[picked_pet]),birth_ledger)

func _open_feed()->void:
	if not attached or feed_values.is_empty() or not persist_profile.is_valid() or not user_profile.pets.has(picked_pet):return
	if is_instance_valid(feed_popup):return
	var popup=preload("res://app/pet_feed_window.gd").new();feed_popup=popup;add_child(popup)
	popup.updated.connect(func(msg):refresh();status.text=msg)
	popup.open(user_profile,picked_pet,root_path,feed_values,birth_ledger,persist_profile,face_for(user_profile.pets[picked_pet]))

# Local history is intentionally distinct from the official atlas.
func build_journal()->void:
	var p=panels[3]
	p.add_child(lbl("本机幻兽行历",20,GOLD))
	p.add_child(prose("本机收据：普通捕捉／有奖战等已保存事件。未留下收据不等于未见过。",13))
	journal_header=prose("",15,JADE);p.add_child(journal_header)
	var pair=hbox(p)
	var left=card(pair);left.add_child(lbl("已存档敌方目击",15,GOLD))
	journal_seen=ItemList.new();journal_seen.custom_minimum_size=Vector2(210,142);journal_seen.fixed_icon_size=Vector2i(31,31);journal_seen.add_theme_font_size_override("font_size",13);left.add_child(journal_seen)
	journal_seen.item_selected.connect(show_sighting)
	var right=card(pair);right.add_child(lbl("我的个体 · 当前与历史",15,GOLD))
	journal_pets=ItemList.new();journal_pets.custom_minimum_size=Vector2(250,142);journal_pets.fixed_icon_size=Vector2i(31,31);journal_pets.add_theme_font_size_override("font_size",13);right.add_child(journal_pets)
	journal_pets.item_selected.connect(show_journal_pet)
	var detail_card=card(p)
	journal_detail=prose("选择一项查看收据证据。",15);journal_detail.name="LocalPetSourceCard";detail_card.add_child(journal_detail)
	journal_jump=button("在牢笼 / 出征页定位该个体",jump_journal,detail_card);journal_jump.disabled=true
	p.add_child(prose("只记录本机角色实际获得或参与的个体与已保存的敌方目击，不读取宝典124条作为收集进度。演武、未保存败/退不计入；胜场经验仍以原有结算为准。",12))
func find_journal(location:String,k:String)->Dictionary:
	for r in journal_view.get("individuals",[]):
		if r.location==location and r.key==k:return r
	return {}
func render_journal()->void:
	if journal_header==null:return
	journal_seen.clear();journal_pets.clear();journal_choice={}
	var seen_count=0;var caught=0;var own_count=0;var used=0;var n=-1
	for m in journal_view.get("seen",[]):
		if m.verified:seen_count+=1
		var j=journal_seen.add_item(m.name+("　已见" if m.verified else "　待核"),face_for({"type_id":m.type}));journal_seen.set_item_metadata(j,m)
	for r in journal_view.get("individuals",[]):
		if r.verified and r.acq.get("route")=="ordinary_local":caught+=1
		if r.location=="roster":own_count+=1
		if r.verified and r.entered:used+=1
		var j=journal_pets.add_item(r.name+"　"+Journal.tag(r),face_for({"type_id":r.type}));journal_pets.set_item_metadata(j,r)
		journal_pets.set_item_tooltip(j,"%s · %s · %s"%[r.key,Journal.route_text(r),Journal.tag(r)])
		if r.uid==journal_focus:n=j
	journal_header.text="已见 %d 种 ｜ 普通实抓 %d 只 ｜ 随身 %d 只 ｜ 有实战收据 %d 只"%[seen_count,caught,own_count,used]
	if not journal_view.get("intact",true):journal_header.text+="\n历史字段异常：保留原档不覆盖；仅显示当前有据个体。"
	elif journal_view.get("full",false):journal_header.text+="\n历史收据达本机上限，不影响战斗或养成；仍显示当前个体。"
	journal_detail.text="选左侧物种或右侧个体。";journal_jump.disabled=true
	if journal_pets.item_count>0:
		if n<0:n=0
		journal_pets.select(n);show_journal_pet(n)
func show_sighting(i:int)->void:
	if i<0 or i>=journal_seen.item_count:return
	journal_pets.deselect_all();var r:Dictionary=journal_seen.get_item_metadata(i);journal_choice={};journal_jump.disabled=true
	journal_detail.text=r.name+"　物种 "+r.type+"\n"+("已存档目击 · "+("成功捕捉时见到" if r.source=="captured" else "有奖斗法结算时见到") if r.verified else "当前资料待复核")
	journal_detail.text+="\n不会因此自动判定可捕、持有、宝典 PID 或真正原服所在地图。"
func show_journal_pet(i:int)->void:
	if i<0 or i>=journal_pets.item_count:return
	journal_seen.deselect_all();journal_choice=journal_pets.get_item_metadata(i);journal_focus=journal_choice.uid
	journal_detail.text=Journal.detail(journal_choice);journal_jump.disabled=journal_choice.location in ["archive","home","classroom","barracks","city"]
	if journal_choice.location=="home":journal_detail.text+="\n当前在本机房屋幻兽仓库；探索 → 地图 → 本机房屋管理取出。";journal_jump.tooltip_text="非当前随身个体，先到本机房屋管理取出"
	elif journal_choice.location=="city":journal_detail.text+="\n在仙隐城白大姐的公共幻兽仓库，不在本机房屋。";journal_jump.tooltip_text="到公共仓取出"
	elif journal_choice.location=="classroom":journal_detail.text+="\n在课堂托管；幻化炉 → 家长管理完成或早退，同一格仍占用。";journal_jump.tooltip_text="课堂托管个体不在出征名单"
	elif journal_choice.location=="barracks":journal_detail.text+="\n已驻扎兵营；幻化炉 → 兵营取回，返还原随身或原房仓。";journal_jump.tooltip_text="兵营驻扎个体不在出征名单"
	else:journal_jump.tooltip_text=""
func jump_journal()->void:
	if journal_choice.is_empty() or journal_choice.location in ["archive","home","classroom","barracks","city"]:return
	var key=journal_choice.key
	if journal_choice.location=="cage":picked_cage=key;select_tab(1);pick_cage_card(key);return
	picked_pet=key;select_tab(2)
