extends VBoxContainer
## Local training, cage and active-party UI. The caller owns save I/O and navigation.
signal profile_changed()
signal back_requested()
const Capture=preload("res://game/capture_system.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const GOLD=Color("#edd49b")
const JADE=Color("#abe8cc")
const MIST=Color("#bdcec7")
const WARN=Color("#ffc492")
const INK=Color("#162f2c")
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
var cage_stats:Label
var btn_open:Button
var btn_roster:Button
var pet_picker:ItemList
var pet_stats:Label
var pet_reason:Label
var btn_deploy:Button
var btn_recall:Button
var panels:Array[Control]=[]
var _layout_done=false

func lbl(s:String,pt:int=15,col:Color=MIST)->Label:
	var v=Label.new();v.text=s;v.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_theme_font_size_override("font_size",pt);v.add_theme_color_override("font_color",col)
	return v
func button(t:String,cb:Callable,p:Node)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=33;b.pressed.connect(cb);b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;p.add_child(b);return b
func hbox(p:Node)->HBoxContainer:
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",9);p.add_child(h);return h
func card(p:Node)->VBoxContainer:
	var outer=PanelContainer.new();outer.size_flags_horizontal=SIZE_EXPAND_FILL
	var sty=StyleBoxFlat.new();sty.bg_color=INK;sty.set_corner_radius_all(8);sty.content_margin_left=13;sty.content_margin_right=13;sty.content_margin_top=8;sty.content_margin_bottom=8
	outer.add_theme_stylebox_override("panel",sty);p.add_child(outer);var inner=VBoxContainer.new();inner.add_theme_constant_override("separation",5);outer.add_child(inner);return inner
func _ready():ui_layout()
func ui_layout():
	if _layout_done:return
	_layout_done=true;size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var top=hbox(self);var title=lbl("驭兽庭",23,GOLD);title.size_flags_horizontal=SIZE_EXPAND_FILL;top.add_child(title)
	back=button("返回探索",func():back_requested.emit(),top)
	var nav=hbox(self)
	for i in 3:
		var idx=i
		var tab=button(["①　捕兽演练","②　幻兽牢笼","③　储备 / 出征"][i],func():select_tab(idx),nav)
		tab.toggle_mode=true;tabs.append(tab)
	meta=lbl("",13);meta.size_flags_horizontal=SIZE_EXPAND_FILL;meta.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;nav.add_child(meta)
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(scroll)
	page_stack=VBoxContainer.new();page_stack.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(page_stack)
	for i in 3:
		var pane=VBoxContainer.new();pane.add_theme_constant_override("separation",7);page_stack.add_child(pane);panels.append(pane);pane.visible=i==0
	build_training();build_cages();build_roster()
	status=lbl("选定本地档后开始。",15,JADE);add_child(status)
func build_training():
	var p=panels[0]
	intro=lbl("演练规则、捕获概率与奖励为单机设计，不代表原服地图刷新或掉落。",14);p.add_child(intro)
	var row=hbox(p);var left=card(row);var right=card(row)
	field=Ring.new();field.clip_contents=true;field.custom_minimum_size=Vector2(150,154);left.add_child(field)
	field_caption=lbl("待演练目标",16,GOLD);field.add_child(field_caption);field_caption.position=Vector2(8,5)
	avatar=Avatar.new();field.add_child(avatar);field.resized.connect(position_actor)
	model_note=lbl("",12);left.add_child(model_note)
	turn_caption=lbl("",18,GOLD);right.add_child(turn_caption)
	chance_label=lbl("",15,JADE);right.add_child(chance_label)
	gauge=ProgressBar.new();gauge.max_value=10000;gauge.show_percentage=false;gauge.custom_minimum_size.y=10;right.add_child(gauge)
	var a=hbox(right);btn_begin=button("开始演练",begin,a);btn_capture=button("尝试捕捉",func():turn("capture"),a)
	var b=hbox(right);btn_weaken=button("安抚目标",func():turn("weaken"),b);btn_leave=button("退出演练",func():turn("leave"),b)
	btn_next=button("查看刚捕获的牢笼  →",func():select_tab(1),right)
	right.add_child(lbl("人物回合行动。失败可以继续，成功只入笼；使用牢笼后才成为自有幻兽。",13))
	p.add_child(lbl("来源：怪物与幻兽表用于核对名称、类型与外观。CaptureReq 原列没有可确认的捕获资格释义，不能据此断言原服可抓。",12))
func build_cages():
	var p=panels[1];p.add_child(lbl("已捕获，不等于已拥有",21,GOLD));p.add_child(lbl("选中一只牢笼，使用后把这只幻兽收入储备。不会替换出征位。",14))
	var row=hbox(p);var left=card(row);var right=card(row)
	cage_picker=ItemList.new();cage_picker.custom_minimum_size=Vector2(155,142);left.add_child(cage_picker)
	cage_picker.item_selected.connect(func(i):picked_cage=str(cage_picker.get_item_metadata(i));render_details())
	cage_stats=lbl("",15);right.add_child(cage_stats);btn_open=button("使用选中牢笼",open_cage,right);btn_roster=button("查看储备 / 出征  →",func():select_tab(2),right)
func build_roster():
	var p=panels[2];p.add_child(lbl("幻兽名册",21,GOLD));p.add_child(lbl("出征位数为单机规则。指南限制：忠诚低于60，或幻兽等级超过主人10级，不能新出征。",14))
	var row=hbox(p);var left=card(row);var right=card(row)
	pet_picker=ItemList.new();pet_picker.custom_minimum_size=Vector2(155,146);left.add_child(pet_picker)
	pet_picker.item_selected.connect(func(i):picked_pet=str(pet_picker.get_item_metadata(i));confirm_recall="";render_details())
	pet_stats=lbl("",15);right.add_child(pet_stats);pet_reason=lbl("",13,WARN);right.add_child(pet_reason)
	var ops=hbox(right);btn_deploy=button("让它出征",deploy_selected,ops);btn_recall=button("召回到储备",recall_selected,ops)
func position_actor():
	if avatar!=null and is_instance_valid(avatar):
		avatar.position=Vector2(field.size.x*.55,field.size.y*.82)
		avatar.set_height_px(clampf(field.size.y*.64,65.,128.))
func setup(p:Dictionary,asset_root:String="",policy=null)->Dictionary:
	ui_layout()
	user_profile=p;root_path=asset_root;system=policy if policy!=null else Capture.new()
	var result=system.attach_profile(p)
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
	select_tab(0)
	status.text="先开始演练，尝试直接捕捉，或安抚后再捕捉。"
	return result
func select_tab(idx:int):
	if idx<0 or idx>2 or not attached:return
	tab_idx=idx;confirm_recall=""
	for i in 3:
		panels[i].visible=i==idx;tabs[i].disabled=false;tabs[i].set_pressed_no_signal(i==idx)
	refresh()
func on_result(result:Dictionary,show:bool=true):
	response=result.duplicate(true)
	if show:
		status.text=result.get("message","")
		status.add_theme_color_override("font_color",WARN if not result.ok or result.get("code")=="miss" else JADE)
	if result.get("changed",false):profile_changed.emit()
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
	var r:Dictionary=system.training_turn(user_profile,action)
	if r.get("code")=="caught":picked_cage=str(r.cage_id)
	on_result(r)
	if r.ok:
		if action=="weaken":pulse("hit")
		elif action=="capture":pulse("cast" if r.get("success") else "walk")
	refresh()
func open_cage():
	if not attached or picked_cage.is_empty():return
	var r:Dictionary=system.release_cage(user_profile,picked_cage)
	if r.ok:picked_pet=str(r.pet_id);picked_cage=""
	on_result(r);refresh()
func deploy_selected():
	if not attached:return
	on_result(system.deploy(user_profile,picked_pet));confirm_recall="";refresh()
func recall_selected():
	if not attached:return
	var p=selected(roster_rows,picked_pet)
	if confirm_recall!=picked_pet and redeploy_blocked(p):
		confirm_recall=picked_pet;status.text="召回后，这只幻兽暂时不能再次出征。再次点“仍要召回”确认。";render_details();return
	on_result(system.recall(user_profile,picked_pet));confirm_recall="";refresh()
func redeploy_blocked(p:Dictionary)->bool:
	return not p.is_empty() and (int(p.level)>int(user_profile.level)+int(system.cfg.guide.deploy_level_lead_max) or int(p.loyalty)<int(system.cfg.guide.loyalty_min))
func selected(rows:Array,id:String)->Dictionary:
	for pet in rows:
		if str(pet.id)==id:return pet
	return {}
func fill_list(where:ItemList,rows:Array,id:String,is_cage:bool)->String:
	where.clear();var chosen=-1
	for pet in rows:
		var tag="笼中" if is_cage else (str(deployed_slots.get(str(pet.id),"出征")) if pet.deployed else "储备")
		var i=where.add_item("［%s］%s   Lv.%d"%[tag,pet.name,pet.level]);where.set_item_metadata(i,str(pet.id));where.set_item_tooltip(i,str(pet.id))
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
	btn_begin.disabled=active;btn_begin.text="重新演练" if not s.is_empty() and not active else "开始演练"
	btn_capture.disabled=not active or not v.get("ok",false)
	btn_weaken.disabled=not active or int(s.get("weakens",0))>=int(cfg.max_weakens);btn_leave.disabled=not active
	btn_next.visible=not s.is_empty() and s.get("result","")=="caught"
	cage_rows=system.cages(user_profile);roster_rows=system.roster(user_profile)
	var party=system.field_party(user_profile);deployed_slots={}
	for entry in party:
		deployed_slots[str(entry.id)]={"pet1":"出征①","pet2":"出征②"}.get(str(entry.get("field_slot","")),"出征")
	meta.text="笼 %d/%d　·　出征 %d/%d"%[cage_rows.size(),cfg.cage_capacity,party.size(),cfg.field_slots]
	picked_cage=fill_list(cage_picker,cage_rows,picked_cage,true);picked_pet=fill_list(pet_picker,roster_rows,picked_pet,false)
	render_details()
func pct(bp)->String:
	var val=int(bp)
	return str(int(val/100.)) if val%100==0 else "%.2f"%(val/100.)
func summary(p:Dictionary)->String:
	var a:Dictionary=p.get("attrs",{})
	return "%s　Lv.%d\n类型 %s · 忠诚 %s\n生命 %s　攻 %s　防 %s　敏 %s"%[p.name,int(p.level),p.type_id,int(p.loyalty),a.get("hp","?"),a.get("atk","?"),a.get("def","?"),a.get("spd","?")]
func render_details():
	if not attached:return
	var c=selected(cage_rows,picked_cage);var p=selected(roster_rows,picked_pet)
	cage_stats.text="牢笼里还没有幻兽。回演练页捕捉一只。" if c.is_empty() else summary(c)+"\n笼编号："+str(c.id)
	var full=roster_rows.size()>=int(system.cfg.local.pet_capacity)
	btn_open.disabled=c.is_empty() or full
	if full and not c.is_empty():cage_stats.text+="\n名册已满，本笼保留。"
	pet_stats.text="没有可选幻兽。" if p.is_empty() else summary(p)+"\n档内编号："+str(p.id)
	btn_recall.disabled=p.is_empty() or not p.get("deployed",false)
	btn_recall.text="仍要召回" if confirm_recall==picked_pet and confirm_recall!="" else "召回到储备"
	if p.is_empty():btn_deploy.disabled=true;pet_reason.text="";return
	var v=system.deploy_preview(user_profile,picked_pet)
	btn_deploy.disabled=not v.ok
	pet_reason.text=("当前出征中。"+str(deployed_slots.get(str(p.id),""))) if p.deployed else str(v.message)
	if p.deployed and redeploy_blocked(p):pet_reason.text+=" 召回后暂不符合再次出征条件。"
	if not user_profile.pets[p.id].has("loyalty"):pet_reason.text+=" 旧档未记忠诚，以上为本地默认。"
