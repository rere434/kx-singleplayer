extends VBoxContainer
## Local first hero only. A displayed preview is never a profile write.
signal back_requested
signal applied
const Reader=preload("res://world/source_reader.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Birth=preload("res://game/role_creation.gd")
const NAMES=["生命","法力","攻击","防御","敏捷"]
const MARK=["生","灵","攻","御","敏"]
const DESCR=["提高生命上限","提高法力上限","增强攻击","增强防御","影响出手顺序"]
const GOLD=Color("#ffe5a1")
const LIGHT=Color("#f2e2c3")
const MUTED=Color("#c5b698")
const CYAN=Color("#9de5ce")
var model
var profile:Dictionary={}
var persist:Callable
var resource_root:=""
var rd=Reader.new()
var native:Dictionary={}
var built=false
var school_id=1
var mode_draft="auto"
var delta=[0,0,0,0,0]
var op=""
var args:Dictionary={}
var quoted:Dictionary={}
var before:Dictionary={}
var live:Dictionary={}
var notice=""
var busy=false
var reset_draft=false
var main_row:HBoxContainer
var info_card:PanelContainer
var right_card:PanelContainer
var scroll:ScrollContainer
var rank:Label
var plan:Label
var description:Label
var identity:Label
var missing:Label
var portrait
var stance:Control
var paper:TextureRect
var sheet_title:Label
var sheet_values:Array=[]
var sheet_pips:Array=[]
var reserve_label:Label
var earned:Label
var school:OptionButton
var modes:OptionButton
var school_row:HBoxContainer
var mode_row:HBoxContainer
var buttons_minus:Array=[]
var buttons_plus:Array=[]
var buttons_fill:Array=[]
var fixed_labels:Array=[]
var free_labels:Array=[]
var values:Array=[]
var result_note:Label
var operation:Label
var reset:Button
var advance:Button
var undo:Button
var art_note:Label
var preset_box:VBoxContainer
var preset_grid:GridContainer
var preset_label:Label
var plan_key:=""
var pending_row:HBoxContainer
func setup(m,p:Dictionary,save_fn:Callable,source_root:String="")->void:
	model=m;profile=p;persist=save_fn;resource_root=source_root
	rd.open(resource_root);native.clear();school_id=int(Birth.get_role(profile).get("school_id",1));plan_key="";mode_draft="auto";_clear();notice=""
	if built:_load_art();_refresh(true)
func _ready()->void:
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	_build();built=true;resized.connect(_fit);_load_art();_refresh(true);call_deferred("_fit")
func _style(bg:Color,edge:Color,roundness:int=3)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(1);s.set_corner_radius_all(roundness)
	s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=8;s.content_margin_bottom=8;return s
func _v(parent:Node,sep:int=4)->VBoxContainer:
	var x=VBoxContainer.new();x.add_theme_constant_override("separation",sep);parent.add_child(x);return x
func _h(parent:Node,sep:int=6)->HBoxContainer:
	var x=HBoxContainer.new();x.add_theme_constant_override("separation",sep);parent.add_child(x);return x
func _lab(p:Node,s:String,fs:int=15,color:Color=LIGHT,wrap:bool=false)->Label:
	var l=Label.new();l.text=s;l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",color)
	if wrap:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.add_child(l);return l
func _btn(p:Node,s:String,fn:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=30;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.pressed.connect(fn);p.add_child(b);return b
func _fill(n:Control)->void:n.size_flags_horizontal=Control.SIZE_EXPAND_FILL
func _gap(p:Node)->void:
	var c=Control.new();_fill(c);p.add_child(c)
func _panel(p:Node,b:String,e:String)->PanelContainer:
	var x=PanelContainer.new();x.add_theme_stylebox_override("panel",_style(Color(b),Color(e)));p.add_child(x);return x
func _tex(key:String)->Texture2D:
	if native.has(key):return native[key]
	native[key]=null
	if resource_root.is_empty():return null
	var path:String=rd._ani("ani/control.ani").get(key,"")
	if not(path.begins_with("data/interface/equip/") or path.begins_with("data/interface/hero/")):return null
	var t:Texture2D=rd.texture(rd.locate(path))
	if t==null:return null
	var im=t.get_image()
	if im==null:return null
	if im.is_compressed() and im.decompress()!=OK:return null
	var crop=im.get_used_rect()
	if crop.has_area():native[key]=ImageTexture.create_from_image(im.get_region(crop))
	return native[key]
func _onpaper(s:String,x:int,y:int,w:int,h:int,fs:int)->Label:
	var l=_lab(stance,s,fs,Color("#43251b"));l.position=Vector2(x,y);l.size=Vector2(w,h);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func _build()->void:
	var nav=_h(self);_lab(nav,"人物装备  /  人物配点",17,GOLD);_gap(nav);_btn(nav,"返回人物装备",func():_clear();back_requested.emit())
	scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(scroll)
	main_row=HBoxContainer.new();main_row.add_theme_constant_override("separation",12);main_row.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(main_row)
	info_card=_panel(main_row,"#183232","#506d62");info_card.size_flags_horizontal=Control.SIZE_EXPAND_FILL;info_card.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	var left=_v(info_card,4);var cc=CenterContainer.new();left.add_child(cc)
	stance=Control.new();stance.custom_minimum_size=Vector2(399,499);stance.clip_contents=true;cc.add_child(stance)
	paper=TextureRect.new();paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;paper.mouse_filter=Control.MOUSE_FILTER_IGNORE;stance.add_child(paper);paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_title=_onpaper("人物装备",110,5,178,29,21);sheet_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	portrait=Avatar.new();stance.add_child(portrait);portrait.position=Vector2(145,225)
	missing=_onpaper("外观未载入",80,140,133,30,13)
	identity=_onpaper("第一主角 · 属性成长",42,231,272,22,15)
	rank=_onpaper("",42,254,325,23,13)
	for i in NAMES.size():
		var l=_onpaper("＋0",105,303+i*20,93,21,14);sheet_values.append(l)
		var dot=_onpaper("0",219,304+i*20,90,19,14);dot.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;sheet_pips.append(dot)
	plan=_onpaper("",48,420,295,25,16);description=_lab(left,"",13,MUTED,true)
	description.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	right_card=_panel(main_row,"#4a3329","#b99760");right_card.custom_minimum_size.x=500;right_card.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	var body=_v(right_card,5);var titlebar=_h(body);_lab(titlebar,"属性点分配",21,GOLD);_gap(titlebar);reserve_label=_lab(titlebar,"尚余 0 点",18,CYAN)
	earned=_lab(body,"",13,MUTED,true)
	school_row=_h(body);_lab(school_row,"配点模板",15);school=OptionButton.new();_fill(school);school_row.add_child(school);school.item_selected.connect(_school_changed)
	mode_row=_h(body);_lab(mode_row,"升级配点",15);modes=OptionButton.new();modes.add_item("自动 · 按模板分配",0);modes.add_item("手动 · 保留自由点",1);_fill(modes);mode_row.add_child(modes);modes.item_selected.connect(_mode_changed)
	preset_box=_v(body,3);preset_label=_lab(preset_box,"",13,GOLD,true)
	preset_grid=GridContainer.new();preset_grid.columns=3;preset_box.add_child(preset_grid)
	var hdr=_h(body);_lab(hdr,"基础属性",14,GOLD).custom_minimum_size.x=87;_lab(hdr,"固定",14,MUTED).custom_minimum_size.x=40;_lab(hdr,"已分自由",14,MUTED).custom_minimum_size.x=72;_lab(hdr,"本次增减",14,GOLD)
	for i in NAMES.size():
		var p=_panel(body,"#372a25" if i%2==0 else "#402e25","#65513e")
		var compact=p.get_theme_stylebox("panel") as StyleBoxFlat;compact.content_margin_top=3;compact.content_margin_bottom=3
		var row=_h(p,5);var name_l=_lab(row,str(NAMES[i]),16,GOLD);name_l.custom_minimum_size.x=73;name_l.tooltip_text=DESCR[i]
		var f=_lab(row,"0",15,MUTED);f.custom_minimum_size.x=39;fixed_labels.append(f)
		var fr=_lab(row,"0",15,LIGHT);fr.custom_minimum_size.x=62;free_labels.append(fr)
		var mi=_btn(row,"−",_bump.bind(i,-1));mi.name="Minus"+str(i);mi.tooltip_text="撤回本次添加的"+str(NAMES[i]);mi.custom_minimum_size=Vector2(28,26);buttons_minus.append(mi)
		var box=Control.new();box.custom_minimum_size=Vector2(46,26);row.add_child(box)
		var frame=TextureRect.new();frame.name="Frame";frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;frame.stretch_mode=TextureRect.STRETCH_SCALE;frame.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_child(frame);frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var a=_lab(box,"0",15,GOLD);a.name="Number";a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);a.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;a.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;values.append(a)
		var pl=_btn(row,"+",_bump.bind(i,1));pl.name="Plus"+str(i);pl.tooltip_text="为"+str(NAMES[i])+"增加 1 个自由点";pl.custom_minimum_size=Vector2(28,26);buttons_plus.append(pl);row.move_child(box,3);row.move_child(pl,4)
		var all=_btn(row,"全加",_fill_points.bind(i));all.name="Fill"+str(i);all.tooltip_text="把尚未分配的余点全部添加至本次草案，仍须确认。";all.custom_minimum_size=Vector2(43,26);buttons_fill.append(all)
	pending_row=_h(body);reset=_btn(pending_row,"重新分配",_reset_clicked);_gap(pending_row);operation=_lab(body,"",14,CYAN,true)
	result_note=_lab(body,"",14,LIGHT,true)
	var actions=_h(body);_gap(actions);undo=_btn(actions,"取消",_cancel);advance=_btn(actions,"确认分配",_advance);advance.name="ConfirmPointDraft"
	art_note=_lab(body,"",12,MUTED,true)
func _fit()->void:
	if not is_instance_valid(info_card):return
	info_card.visible=size.x>=907
	right_card.custom_minimum_size.x=clampf(size.x*.48,428,536) if info_card.visible else 0
	right_card.size_flags_horizontal=Control.SIZE_SHRINK_END if info_card.visible else Control.SIZE_EXPAND_FILL
func _load_art()->void:
	if not is_instance_valid(portrait):return
	var role=Birth.get_role(profile);identity.text=str(role.get("name","第一主角"))+" · 属性成长"
	var looks=preload("res://game/iron_weapon.gd").new().checked_appearance(resource_root,profile)
	var avatar_id=str(role.get("avatar","player_0001"))
	var m=not resource_root.is_empty() and portrait.configure(resource_root,avatar_id,"idle",str(looks.modes.get(avatar_id,"")));portrait.visible=m;missing.visible=not m
	identity.tooltip_text=looks.message if not looks.ok else "与当前真实配装一致；其余已穿物品不一定有外观模型。"
	identity.mouse_filter=MOUSE_FILTER_STOP
	if m:portrait.set_height_px(150)
	paper.texture=_tex("equip_bg")
	for lbl in [sheet_title,identity,rank,plan,missing]+sheet_values+sheet_pips:
		lbl.add_theme_color_override("font_color",Color("#492817") if paper.texture!=null else LIGHT)
	var fr=_tex("equip_allotframebg");var pl=_tex("equip_addbtn");var mi=_tex("equip_decreasebtn")
	for i in NAMES.size():
		var b1:Button=buttons_minus[i];b1.icon=mi;b1.text="−" if mi==null else "";b1.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var b2:Button=buttons_plus[i];b2.icon=pl;b2.text="+" if pl==null else "";b2.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		values[i].get_parent().get_node("Frame").texture=fr
		values[i].add_theme_color_override("font_color",Color("#42271c") if fr!=null else GOLD)
	art_note.text="原加减按钮与数值框 · 本地重排" if (fr!=null and pl!=null and mi!=null) else "本机原控件不齐，使用文字按钮；功能相同。"
func _clear()->void:
	op="";args={};quoted={};before={};delta=[0,0,0,0,0];reset_draft=false
func _cancel()->void:
	_clear();notice="已取消，存档没有变化。";_refresh(true)
func _has_pending()->bool:
	return not op.is_empty() or _sum_delta()>0
func _sum_delta()->int:
	var total=0
	for x in delta:total+=int(x)
	return total
func _num(v:Dictionary,k:String,i:int)->int:
	var a=v.get(k,[]);return int(a[i]) if typeof(a)==TYPE_ARRAY and a.size()>i else 0
func _current()->Dictionary:
	if model==null or not model.has_method("status"):return {"ok":false,"message":"配点规则未就绪。"}
	return model.status(profile,school_id)
func _school_changed(i:int)->void:
	if busy or bool(live.get("enabled",false)) or bool(live.get("school_locked",false)):return
	school_id=school.get_item_id(i);_clear();notice="";_refresh()
func _mode_changed(i:int)->void:
	if busy:return
	mode_draft="manual" if i==1 else "auto";_clear();notice="";_refresh()
func _bump(i:int,by:int)->void:
	if busy or reset_draft or not bool(live.get("enabled",false)) or live.get("mode","")!="manual" or mode_draft!="manual":return
	if by>0:by=mini(by,int(live.get("reserve",0))-_sum_delta())
	if by==0:return
	delta[i]=maxi(0,int(delta[i])+by);notice="";_refresh()
func _fill_points(i:int)->void:
	_bump(i,maxi(0,int(live.get("reserve",0))-_sum_delta()))
func _reset_clicked()->void:
	if busy or not bool(live.get("enabled",false)):return
	_clear();mode_draft=live.get("mode","auto");reset_draft=true;notice="";_refresh()
func _refresh(sync_mode:bool=false)->void:
	if not built:return
	live=_current();var valid=bool(live.get("ok",false));var active=bool(live.get("enabled",false))
	if bool(live.get("school_locked",false)):school_id=int(live.get("school",school_id))
	if sync_mode and active:school_id=int(live.get("school",1));mode_draft=str(live.get("mode","auto"))
	modes.select(1 if mode_draft=="manual" else 0)
	_sync_preview(valid,active)
	var view:Dictionary=quoted.get("view",live);var shows=not quoted.is_empty();var locked=reset_draft;var free=int(live.get("reserve",0));var edits=_sum_delta()
	school.clear();var which=0;var sc:Dictionary={}
	for item in live.get("schools",[]):
		if not item is Dictionary:continue
		var id=int(item.get("id",-1));school.add_item(str(item.get("name","未命名")),id)
		if id==school_id:which=school.item_count-1;sc=item
	if school.item_count:school.select(which)
	school.disabled=not valid or active or locked or live.get("school_locked",false);modes.disabled=not valid or locked
	rank.text="配点成长增益（非总面板） · %d 级，基线 %d 级"%[int(live.get("level",0)),int(live.get("anchor",13))];plan.text=str(sc.get("name","配点"))+" · "+str(sc.get("scheme_name","门派模板"))
	var weights:Array=sc.get("weights",[]);var vals=[]
	for w in weights:vals.append(str(w))
	description.text="生／法／攻／防／敏 推荐比： "+(" : ".join(vals) if not vals.is_empty() else "未提供")
	reserve_label.text="尚余 %d 点"%int(view.get("reserve",free)) if shows else ("尚余 %d 点"%maxi(0,free-edits) if active else "尚未启用")
	var gifts=int(live.get("draught_points",0));var achievements=int(live.get("achievement_points",0));var all_points=int(live.get("earned",0));var practice=int(live.get("practice_points",0))
	earned.text=("等级累计 %d · 成就 +%d · 永久丹 +%d · 历练 +%d · 自由点共 %d"%[all_points-achievements-gifts-practice,achievements,gifts,practice,all_points]) if active and practice>0 else ("等级累计 %d · 成就 +%d · 永久丹 +%d · 自由点共 %d"%[all_points-achievements-gifts,achievements,gifts,all_points]) if active and (gifts+achievements)>0 else ("从基线升级累计 %d 自由点 · 固定点不能重置"%all_points if active else "只作用于第一主角；选模板不入派、不学新技能。")
	if live.get("legacy_template",false):earned.text+=" · 早期存档的自选模板，保留原投入。"
	var manual=valid and active and not locked and live.get("mode","")=="manual" and mode_draft=="manual"
	_presets(valid and active and live.get("mode","")=="manual" and mode_draft=="manual",manual and free>0,free)
	for i in NAMES.size():
		fixed_labels[i].text=str(_num(view,"fixed",i));free_labels[i].text=str(_num(live,"alloc",i))
		sheet_values[i].text="%+d"%_num(view,"bonus",i)
		sheet_pips[i].text=str(_num(view,"alloc",i)+_num(view,"fixed",i))
		var d:int=(_num(view,"alloc",i)-_num(live,"alloc",i)) if shows else int(delta[i]);values[i].text=("%+d"%d) if d else "0"
		buttons_minus[i].disabled=not manual or int(delta[i])<=0;buttons_plus[i].disabled=not manual or edits>=free;buttons_fill[i].disabled=not manual or edits>=free
	var changed_mode=active and str(live.get("mode","auto"))!=mode_draft
	var spent=bool(live.get("reset_today",false));var used_points=0
	for n in live.get("alloc",[]):used_points+=int(n)
	reset.disabled=not active or not valid or locked or spent or not used_points;reset.text="今日已重配" if spent else "免费重配 · 今日一次"
	advance.text="确认免费重配（每日一次）" if reset_draft else ("确认启用" if not active else ("确认切换配点模式" if changed_mode else "确认分配 %d 点"%edits))
	advance.disabled=not valid or busy or not shows
	undo.disabled=not(reset_draft or edits or changed_mode or not notice.is_empty())
	operation.text="本页为即时预览，确认按钮才写入。"+(" 这次将使用当日一次的重配机会。" if reset_draft else (" 自动模式会分配余点；切换模式须先确认。" if mode_draft=="auto" else " ＋／−／全加均编辑草案。"))
	if not valid:result_note.text=str(live.get("message","存档资料异常；未改动。"))
	elif shows:result_note.text=(notice+"\n" if not notice.is_empty() else "")+str(quoted.get("message",""))+"   "+("只退回已分自由点；不会重置固定点，也不扣费。" if op=="reset" else "")
	else:result_note.text=notice
func _presets(shown:bool,can_pick:bool,free:int)->void:
	preset_box.visible=shown
	if not shown:return
	var recipes:Array=model.plans_for(school_id);var tag=JSON.stringify(recipes)
	if tag!=plan_key:
		plan_key=tag
		for prev in preset_grid.get_children():preset_grid.remove_child(prev);prev.queue_free()
		for r in recipes:
			var b=_btn(preset_grid,("推荐·" if r.recommended else "")+str(r.name),_pick_plan.bind(int(r.id)))
			b.name="Plan"+str(r.id);b.tooltip_text="生命／法力／攻击／防御／敏捷 · 比例 "+" : ".join(r.weights.map(func(x):return str(int(x))))
	for b in preset_grid.get_children():b.disabled=not can_pick
	preset_label.text=("本门方案 · 预填本次全部 %d 点，可继续调整"%free) if not recipes.is_empty() else "本机资料缺少完整的本门方案；可手动逐项分配。"
func _pick_plan(id:int)->void:
	if busy or reset_draft or mode_draft!="manual" or live.get("mode","")!="manual":return
	var q:Dictionary=model.preview(profile.duplicate(true),"preset",{"scheme":id})
	if not q.get("ok",false):
		notice=str(q.get("message","方案不可用。"));_refresh();return
	for i in NAMES.size():delta[i]=_num(q.view,"alloc",i)-_num(live,"alloc",i)
	notice="已用本门推荐方案预填草案；可以继续用＋／−调整。";_refresh()
func _sync_preview(valid:bool,active:bool)->void:
	op="";args={};quoted={};before={}
	if not valid or model==null or not model.has_method("preview"):return
	var action="";var data={}
	if reset_draft:action="reset"
	elif not active:action="enable";data={"school":school_id,"mode":mode_draft}
	elif mode_draft!=live.get("mode","auto"):action="mode";data={"mode":mode_draft}
	elif _sum_delta()>0:action="assign";data={"points":delta.duplicate()}
	if action.is_empty():return
	var q:Dictionary=model.preview(profile.duplicate(true),action,data.duplicate(true))
	if not q.get("ok",false) or not q.get("next_profile",null) is Dictionary or not q.get("view",null) is Dictionary:
		notice=str(q.get("message","无法预览，未改动。"));return
	op=action;args=data;quoted=q.duplicate(true);before=profile.duplicate(true)
func _advance()->void:
	if busy or advance.disabled or quoted.is_empty():return
	if profile!=before or not persist.is_valid():
		_clear();notice="存档已变化或保存不可用。请重新选择，未写入。";_refresh(true);return
	var q:Dictionary=model.preview(profile.duplicate(true),op,args.duplicate(true))
	if not q.get("ok",false) or not q.get("next_profile",null) is Dictionary or q.next_profile!=quoted.next_profile:
		_clear();notice=str(q.get("message","预览已过期，请重新选择。"));_refresh(true);return
	busy=true
	var candidate:Dictionary=q.next_profile.duplicate(true);var result=persist.call(candidate.duplicate(true))
	var saved:bool=(typeof(result)==TYPE_BOOL and result==true) or (typeof(result)==TYPE_DICTIONARY and bool(result.get("ok",false)))
	busy=false
	if not saved:
		_clear();notice="保存失败：配点没有改变。请确认存档可写后再试。";_refresh(true);return
	profile.assign(candidate);_clear();notice="已保存，新配点只对第一主角生效。";_refresh(true);applied.emit()
