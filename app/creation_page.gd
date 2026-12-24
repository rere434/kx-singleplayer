extends VBoxContainer
## Offline local character creation, modern single-screen adaptation of the official four steps.
signal created
signal back_requested
const Role=preload("res://game/role_creation.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const GOLD=Color("#ffdf91")
const LAV=Color("#cec6ef")
var service=Role.new();var growth;var writer:Callable
var root_path="";var chosen=0;var leader=0;var saving=false;var complete=false;var confirming=false
var actor;var native;var face:TextureRect;var stage:Control;var native_stage:Control;var model_ok=false;var native_ok=false
var name_input:LineEdit;var nickname:LineEdit;var school_buttons:Dictionary={};var body_buttons:Array=[];var actions:Array=[]
var diagnosis_note:Label;var info:Label;var pet_label:Label;var heading:Label;var why:Label;var next:Button;var confirm:Button;var edit:Button;var live=false
var opening:="adventure";var mode_buttons:Dictionary={};var mode_summary:Label
class Stage extends Control:
	func _draw():
		draw_rect(Rect2(Vector2.ZERO,size),Color("#282a55"));var d=Vector2(size.x*.50,size.y*.84)
		for i in 7:
			var points=PackedVector2Array()
			for j in 65:
				var a=j*TAU/64.;points.append(d+Vector2(cos(a)*size.x*.39,sin(a)*size.y*.12)*(1.-i*.13))
			draw_polyline(points,Color("#686798") if i%2==0 else Color("#454d7c"),1.,true)
		for i in 4:
			var x=size.x*(.08+.21*i);var y=22.+19*(i%2)
			draw_arc(Vector2(x,y),11.+i*2,PI*1.04,TAU*.97,12,Color("#484970"),1.,true)
func style(bg:Color,edge:Color,pad:int=7,rad:int=6)->StyleBoxFlat:
	var x=StyleBoxFlat.new();x.bg_color=bg;x.border_color=edge;x.set_border_width_all(1);x.set_corner_radius_all(rad);x.content_margin_left=pad;x.content_margin_right=pad;x.content_margin_top=5;x.content_margin_bottom=5;return x
func lab(p,t:String,n:int,col:Color,wrap=false)->Label:
	var x=Label.new();x.text=t;x.add_theme_font_size_override("font_size",n);x.add_theme_color_override("font_color",col)
	if wrap:x.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	p.add_child(x);return x
func button(p,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=33;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.add_theme_stylebox_override("normal",style(Color("#494776"),Color("#9c94be")));b.add_theme_stylebox_override("hover",style(Color("#67659a"),GOLD));b.add_theme_stylebox_override("pressed",style(Color("#484075"),GOLD));b.add_theme_color_override("font_disabled_color",GOLD);b.add_theme_color_override("icon_disabled_color",Color.WHITE);b.add_theme_stylebox_override("disabled",style(Color("#3b395f"),Color("#c5a772")));p.add_child(b);b.pressed.connect(cb);return b
func box(p:Control,stretch:float)->VBoxContainer:
	var card=PanelContainer.new();card.size_flags_horizontal=Control.SIZE_EXPAND_FILL;card.size_flags_stretch_ratio=stretch;card.add_theme_stylebox_override("panel",style(Color("#33365a"),Color("#8682ae"),12));p.add_child(card)
	var q=VBoxContainer.new();q.add_theme_constant_override("separation",6);card.add_child(q);return q
func line(p:Control)->HBoxContainer:
	var b=HBoxContainer.new();b.add_theme_constant_override("separation",8);p.add_child(b);return b
func setup(root:String,system,commit_first:Callable)->Dictionary:
	root_path=root;growth=system;writer=commit_first
	var res=service.load_local(root);opening=service.opening_default
	if not service.schools.is_empty():chosen=int(service.schools.keys()[0])
	_build();return res
func _build():
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical=SIZE_EXPAND_FILL;add_child(scroll)
	var sheet=VBoxContainer.new();sheet.size_flags_horizontal=SIZE_EXPAND_FILL;sheet.add_theme_constant_override("separation",8);scroll.add_child(sheet)
	var h=line(sheet);var ttl=lab(h,"初 入 仙 门",25,GOLD);ttl.size_flags_horizontal=SIZE_EXPAND_FILL;lab(h,"新档建角　／　仅本机保存",13,LAV);button(h,"返回资源台",func():if not saving and not complete:back_requested.emit())
	var cols=line(sheet);var left=box(cols,.96);var right=box(cols,1.18)
	heading=lab(left,"人 物 与 原 生 宠",18,GOLD)
	stage=Stage.new();stage.custom_minimum_size=Vector2(200,202);stage.clip_contents=true;left.add_child(stage)
	actor=Avatar.new();stage.add_child(actor);actor.set_height_px(120);native=Avatar.new();stage.add_child(native);native.hide()
	face=TextureRect.new();face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;face.custom_minimum_size=Vector2(65,65);stage.add_child(face);stage.resized.connect(_position)
	var br=line(left);for sex in 2:body_buttons.append(button(br,"女修 · 0001" if sex==0 else "男修 · 0003",_select_body.bind(sex)))
	var actrow=line(left)
	for x in [["待机","idle"],["行走","walk"],["普攻","attack"]]:actions.append(button(actrow,x[0],_act.bind(x[1])))
	pet_label=lab(left,"",14,LAV,true)
	lab(right,"一　选择门派与原生宠",17,GOLD);var grid=GridContainer.new();grid.columns=3;right.add_child(grid)
	for k in service.schools:
		var r=service.schools[k];var b=button(grid,r.name,_select_school.bind(k));b.icon=service.faces[r.type_id];b.add_theme_constant_override("icon_max_width",34);b.tooltip_text=r.name+" · "+r.pet_name;school_buttons[k]=b
	info=lab(right,"",14,LAV,true)
	if service.schools.size()<6:
		diagnosis_note=lab(right,"本机原建角资料已通过 %d/6 门派；点击下方复制逐项诊断，不含存档、人物名或绝对路径。"%service.schools.size(),13,GOLD,true)
		button(right,"复制建角诊断",func():
			DisplayServer.clipboard_set(service.report_text())
			diagnosis_note.text="建角诊断已复制。可直接粘贴给协作者（无须上传资源包）。")
	lab(right,"二　角色名",16,GOLD);name_input=LineEdit.new();name_input.max_length=12;name_input.placeholder_text="1–12 个字，不需真实姓名";right.add_child(name_input);name_input.text_changed.connect(func(_s):_edit_check())
	lab(right,"原生宠昵称（可留空）",14,LAV);nickname=LineEdit.new();nickname.max_length=12;right.add_child(nickname);nickname.text_changed.connect(func(_s):_edit_check())
	lab(right,"三　开局方式（仅新档）",16,GOLD)
	var mrow=line(right)
	for mode in Role.OPENING_MODES:
		var m=button(mrow,Role.opening_caption(mode),_select_opening.bind(mode));m.toggle_mode=true;m.size_flags_horizontal=SIZE_EXPAND_FILL;mode_buttons[mode]=m
		m.tooltip_text="仅本门1只原生宠，0草，其他宠自己获取。" if mode=="adventure" else "保留4只与教学初始数值；较快体验高级宠和幻化。"
	mode_summary=lab(right,"",14,LAV,true)
	why=lab(sheet,"",15,GOLD,true)
	var ops=line(sheet);next=button(ops,"核对创建信息",_review);confirm=button(ops,"确认新建并保存",_confirm);edit=button(ops,"返回修改",_edit_check)
	lab(sheet,"两种开局都保留两位同行人物。旧档不会改动。五行、发饰DIY、籍贯没有实装；出生等级、数值为单机平衡。",13,LAV,true)
	live=true;_select_opening(opening);_select_body(leader);_select_school(chosen)
func _opening_details()->String:
	var local:Dictionary={} if growth==null else growth.fusion_policy.cfg.get("local",{})
	if opening=="adventure":
		return "1只本门原生宠（Lv.%s / %s星），0草。其余幻兽靠主动捕捉、驯兽或购蛋孵化；战胜只给正常奖励，不补教学副宠或草。"%[str(service.policy.get("level","?")),str(service.policy.get("stars","?"))]
	return "4只：原生＋火云老道（教学Lv.%d / %d星）＋树妖Lv.1＋教学副宠Lv.%d，%d草。保留旧版教学补宠。"%[int(local.get("starter_main_level",1)),int(local.get("starter_total_stars",0)),int(local.get("starter_aux_level",1)),int(local.get("starter_grass",0))]
func _select_opening(mode:String)->void:
	if saving or complete or mode not in Role.OPENING_MODES:return
	opening=mode
	for key in mode_buttons:mode_buttons[key].set_pressed_no_signal(key==mode)
	mode_summary.text=_opening_details()+_experience_caption();_edit_check()
func _experience_caption()->String:
	if opening!="adventure" or growth.book.values.get("initial_xp_curve","flat")=="flat":return "\n新人物：本机平坦经验模式。"
	return "\n新人物：原经验表第二字段推断曲线 × %d/%d。绑定新档，不改变旧档。"%[growth.book.values.source_xp_numerator,growth.book.values.source_xp_denominator]
func _position():
	if not is_instance_valid(stage):return
	actor.position=Vector2(stage.size.x*.33,stage.size.y*.86);native.position=Vector2(stage.size.x*.72,stage.size.y*.85);face.position=Vector2(stage.size.x*.72-32,stage.size.y*.73-56);face.size=Vector2(65,65)
func _select_body(k:int):
	if saving or complete:return
	leader=k;model_ok=actor.configure(root_path,Role.AVATARS[leader],"idle","");actor.visible=model_ok
	for i in body_buttons.size():body_buttons[i].disabled=i==leader
	for b in actions:b.disabled=not model_ok
	_edit_check();_position()
func _select_school(k):
	if not service.policy_error.is_empty():why.text=service.policy_error
	if saving or complete or not service.schools.has(k):return
	chosen=int(k);var s=service.schools[k]
	for key in school_buttons:school_buttons[key].disabled=key==k
	info.text="%s原生宠：%s　｜　物种 %s · 外观 %s"%[s.name,s.pet_name,s.type_id,s.look]
	if s.editor_name!=s.pet_name:info.text+="\n建角表旧注："+str(s.editor_name)+"；按同一物种编号核对，不按名字替换。"
	face.texture=service.faces.get(s.type_id);native_ok=false
	if s.mesh_present:
		native_ok=native.configure(root_path,"monster_"+s.look,"idle")
		if native_ok:
			for act in ["walk","run","attack","hit","ko","cast"]:
				if not native.set_action(act):native_ok=false;break
			if native_ok:native.set_action("idle");native.set_height_px(90)
	native.visible=native_ok;face.visible=not native_ok
	pet_label.text=s.pet_name+" · 原模型可用" if native_ok else s.pet_name+" · 本机原头像；未核对到完整本体/战斗动作，不借别种模型。"
	nickname.placeholder_text=s.pet_name;_edit_check();_position()
func _act(a:String):
	if model_ok:actor.set_action(a);actor.reset_action()
func _edit_check():
	if not live or saving or complete:return
	confirming=false;confirm.hide();edit.hide();next.show()
	var good=opening in Role.OPENING_MODES and model_ok and service.schools.has(chosen) and Role.text_ok(name_input.text) and (nickname.text.is_empty() or Role.text_ok(nickname.text)) and writer.is_valid()
	next.disabled=not good;why.text="" if good else (("未读到本机人物模型。" if not model_ok else ("门派资料校验未通过；请点击复制建角诊断。"+(" "+service.policy_error if service.policy_error!="" else ""))) if not model_ok or service.schools.is_empty() else "填写不超过12字的名称（可用中英文、数字、·、- 或 _）。")
func _review():
	if not live or next.disabled or saving or complete:return
	confirming=true;next.hide();edit.show();confirm.show()
	var s=service.schools[chosen];var n=nickname.text if not nickname.text.is_empty() else str(s.pet_name);why.text="新档确认：%s · %s · %s　/　主将：%s（%s）。\n%s：%s\n现有存档绝不覆盖。"%[name_input.text,("女修" if leader==0 else "男修"),s.name,n,s.pet_name,Role.opening_caption(opening),_opening_details()+_experience_caption()]
func _confirm():
	if not confirming or saving or complete or not writer.is_valid():return
	var r=service.candidate(growth,chosen,leader,name_input.text,opening)
	if not r.ok:why.text=r.message;return
	if not nickname.text.is_empty():
		if not Role.text_ok(nickname.text):why.text="宠物昵称无效。";return
		r.profile.pets.starter.name=nickname.text
	saving=true;var persist=writer.call(r.profile,r.world);saving=false
	if not persist is Dictionary or persist.get("ok",false)!=true:why.text=str(persist.get("message","未写入新档，可以重试。")) if persist is Dictionary else "没有写入新档。";return
	complete=true;confirm.disabled=true;created.emit()
