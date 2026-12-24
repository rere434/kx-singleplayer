extends VBoxContainer
## Historical actual 2014 registration/parent-management views; 5670 GUI title/fees are source bound.
const School=preload("res://game/pet_classroom.gd")
const Reader=preload("res://world/source_reader.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Role=preload("res://game/role_creation.gd")
signal back_requested
var persist_profile:Callable
var logic=School.new()
var reader=Reader.new()
var profile:Dictionary
var selected=""
var course="1"
var allow_registration=false
var active_view=false
var page_index=0
var candidates=[]
var wrap:Control
var note:Label
var enroll_btn:Button
var detail:Label
var manage_btn:Button
var verify:ConfirmationDialog
var pending={}
var feedback=""
func box(bg:Color)->StyleBoxFlat:
	var x=StyleBoxFlat.new();x.bg_color=bg;x.border_color=Color("#b47548");x.set_border_width_all(2);x.set_corner_radius_all(5);return x
func place(host:Control,n:Control,x:float,y:float,w:float,h:float)->void:host.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func panel(host:Control,x:float,y:float,w:float,h:float,col:Color)->Panel:
	var n=Panel.new();n.mouse_filter=Control.MOUSE_FILTER_IGNORE;n.add_theme_stylebox_override("panel",box(col));place(host,n,x,y,w,h);return n
func label(host:Control,t:String,x:float,y:float,w:float,h:float,f:int=15)->Label:
	var n=Label.new();n.text=t;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_color_override("font_color",Color("#663a25"));n.add_theme_font_size_override("font_size",f);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h);return n
func button(host:Control,t:String,x:float,y:float,w:float,h:float,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.add_theme_color_override("font_color",Color("#6d3c26"));b.add_theme_color_override("font_hover_color",Color("#6d3c26"));b.add_theme_stylebox_override("normal",box(Color("#ffde9d")));b.add_theme_stylebox_override("hover",box(Color("#ffedb8")));b.add_theme_stylebox_override("pressed",box(Color("#eab775")));b.pressed.connect(cb);place(host,b,x,y,w,h);return b
func setup(p:Dictionary,root:String,births,can_register:bool)->void:
	name="PetClassroomPage";profile=p;allow_registration=can_register;active_view=not can_register;reader.open(root);logic.prepare(root,births)
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(sc)
	var center=CenterContainer.new();center.size_flags_vertical=Control.SIZE_EXPAND_FILL;center.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(center)
	wrap=Control.new();wrap.custom_minimum_size=Vector2(820,530);center.add_child(wrap)
	verify=ConfirmationDialog.new();verify.title="确认办理课程";verify.ok_button_text="确认";verify.cancel_button_text="取消";add_child(verify)
	verify.confirmed.connect(_commit);verify.canceled.connect(func():pending={});verify.close_requested.connect(func():pending={})
	rebuild()
func original_face(pet:Dictionary)->Texture2D:
	var native=Role.unit_pet(pet)
	if not native.is_empty():return Role.png_face(logic.source,str(native.look))
	var a=str(pet.get("avatar",""))
	if not a.begins_with("monster_") or not a.trim_prefix("monster_").is_valid_int():return null
	var path=str(reader._ani("ani/eudemonface.ani").get("face"+str(int(a.trim_prefix("monster_"))),""))
	if not path.begins_with("data/eudemonface/") or path.get_extension()!="dds":return null
	return reader.texture(reader.locate(path))
func thumb(host:Control,p:Dictionary,x:float,y:float,w:float,h:float)->void:
	var tex=original_face(p)
	if tex==null:return
	var n=TextureRect.new();n.texture=tex;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(host,n,x,y,w,h)
func rebuild()->void:
	for n in wrap.get_children():wrap.remove_child(n);n.queue_free()
	_panel_base()
	var d=logic.ledger(profile)
	var ready=logic.error=="" and not d.is_empty()
	if not ready:
		label(wrap,"原课堂源/档案未核： "+logic.error,25,100,765,100);return
	if active_view:
		label(wrap,"家长管理 · 仅本人实际托管幻兽",18,48,780,26,18)
		label(wrap,"幻兽　　课程　　下课时间 / 剩余时间　　处理",37,83,735,30)
		var keys=d.active.keys();keys.sort();var i=0
		for key in keys.slice(page_index*7,page_index*7+7):
			var a=d.active[key];var y=115+i*49;panel(wrap,19,y,782,46,Color("#f0ca9e"));thumb(wrap,a.pet,29,y+4,40,38)
			var remain=maxi(0,int(a.end)-School.now())
			label(wrap,"%s　%d★　%s　%s"%( [a.pet.get("name","幻兽"),Star.effective(a.pet),School.TITLES[a.course],"剩余%d秒"%remain if remain>0 else "已完成，待领取"] ),76,y+4,537,36,15)
			var b=button(wrap,"早退" if remain>0 else "领取",650,y+7,128,32,_return.bind(key,remain>0));b.name="ClassReturn_"+key;i+=1
		if keys.is_empty():label(wrap,"现在没有正在上课的幻兽。课程结果保存在个体UID的独立五维记录。",37,140,730,68)
		button(wrap,"‹",310,464,52,29,func():page_index=maxi(0,page_index-1);rebuild())
		button(wrap,"›",457,464,52,29,func():page_index=mini(maxi(0,ceili(float(keys.size())/7.)-1),page_index+1);rebuild())
		label(wrap,"%d/%d"%[page_index+1,maxi(1,ceili(float(keys.size())/7.))],374,465,72,28)
		var reg=button(wrap,"报名上课",20,464,135,30,func():active_view=false;page_index=0;rebuild());reg.disabled=not allow_registration
		button(wrap,"更新时间",165,464,121,30,rebuild)
		note=label(wrap,feedback,21,500,782,28,13);return
	panel(wrap,15,47,371,398,Color("#efc19a"));panel(wrap,396,47,409,398,Color("#f0c9a4"))
	label(wrap,"幻兽上课须知",29,53,338,25,17)
	label(wrap,"10★起｜每堂%d分钟｜每天5堂｜对应素质+100，上限2400。上课中不可出征或任职；同一原随身格仍占用。"%ceili(float(logic.settings.duration_seconds)/60.),29,81,339,72,14)
	panel(wrap,28,159,112,109,Color("#dca67d"));panel(wrap,148,159,224,109,Color("#f8dcb5"))
	var pet=profile.pets.get(selected,{})
	if not pet.is_empty():thumb(wrap,pet,37,166,92,85);label(wrap,str(pet.name),34,246,105,26,13)
	var record=d.records.get(School.uid_of(pet),{});var v=record.get("quality",School.values());var names=[]
	for k in School.TITLES:names.append("%s %d%s"%[School.TITLES[k],int(v[k])," → %d"%mini(int(v[k])+100,2400) if k==course and not pet.is_empty() else ""])
	detail=label(wrap,"　".join(names)+("\n原个人素质资料未知时从本机0开始" if not pet.is_empty() else "\n请先选幻兽。"),158,167,207,95,14)
	label(wrap,"选择课程",29,280,338,24,16)
	var j=0
	for k in School.TITLES:
		var b=button(wrap,School.TITLES[k],28+j*67,310,62,35,_course.bind(k));b.name="ClassCourse"+k
		if k==course:b.modulate=Color("#ffcb83")
		j+=1
	label(wrap,"支付方式（仅已赚普通灵石）",29,353,338,25,14)
	var w=School.Wallet.ledger(profile)
	label(wrap,"10普通灵石 · 当前%s\n原赠灵石10 / 功德20未建立真实钱包，禁用。"%str(w.get("balance","未核")),29,382,338,55,14)
	label(wrap,"符合条件的随身储备幻兽（点击选择）",409,53,384,29,16)
	candidates=[]
	for key in profile.pets:
		var q=profile.pets[key]
		if q.get("deployed")==false and not q.has("relief_deputy") and not q.has("relief_first_echelon") and Star.effective(q)>=10 and logic.births.inspect(q).get("ok",false):candidates.append(key)
	candidates.sort();j=0
	for key in candidates.slice(page_index*12,page_index*12+12):
		var q=profile.pets[key];var x=408+(j%3)*130;var y=89+int(j/3)*78
		var r=d.records.get(School.uid_of(q),{});var count=int(r.count) if r.get("day")==School.day(School.now()) else 0
		var b=button(wrap,"",x,y,123,73,_pick.bind(key));b.name="ClassPet_"+key;b.tooltip_text=str(q.name)+" · "+str(key)
		if selected==key:b.modulate=Color("#ffb976")
		thumb(wrap,q,x+5,y+6,40,38)
		label(wrap,"%s\n%d★"%[q.name,Star.effective(q)],x+47,y+5,72,46,12)
		label(wrap,"今日剩余%d次"%(5-count),x+8,y+49,109,20,12);j+=1
	if candidates.is_empty():label(wrap,"暂无符合10★、未出征且已核身份的储备幻兽。",412,100,376,56)
	button(wrap,"‹",491,410,32,24,func():page_index=maxi(0,page_index-1);rebuild())
	label(wrap,"%d/%d"%[page_index+1,maxi(1,ceili(float(candidates.size())/12.))],538,411,71,23,14)
	button(wrap,"›",618,410,32,24,func():page_index=mini(maxi(0,ceili(float(candidates.size())/12.)-1),page_index+1);rebuild())
	manage_btn=button(wrap,"幻兽学堂 / 家长管理",20,461,195,32,func():active_view=true;page_index=0;rebuild());manage_btn.name="ClassManagement"
	enroll_btn=button(wrap,"报名上课",326,461,167,32,_enroll);enroll_btn.name="ClassEnroll"
	var q=logic.preview(profile,selected,course,School.now())
	enroll_btn.disabled=not allow_registration or not q.ok or not persist_profile.is_valid()
	note=label(wrap,feedback if feedback!="" else str(q.get("message","已核本机缴费条件；仍需确认。")),21,500,780,28,13)
func _panel_base()->void:
	panel(wrap,0,0,820,530,Color("#ebba91"))
	var key="class_classbg" if active_view else "class_signonebg"
	var path=str(reader._ani("ani/control.ani").get(key,""))
	var tex=reader.texture(reader.locate(path)) if path.begins_with("data/interface/class/") and path.get_extension()=="dds" else null
	if tex!=null:
		var bg=TextureRect.new();bg.texture=tex;bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.stretch_mode=TextureRect.STRETCH_SCALE;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(wrap,bg,0,0,820,530)
	panel(wrap,7,6,806,36,Color("#e5a873"))
	var s=label(wrap,"幻兽学堂" if active_view else "报名上课",15,9,789,29,21);s.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(wrap,"本机仿原布局" if tex==null else "本机原底图",20,14,175,22,12)
	button(wrap,"×",778,10,29,28,func():back_requested.emit())
func _pick(k:String)->void:selected=k;feedback="";pending={};rebuild()
func _course(k:String)->void:course=k;feedback="";pending={};rebuild()
func _enroll()->void:
	if not allow_registration or enroll_btn.disabled:return
	var q=logic.preview(profile,selected,course,School.now())
	if not q.ok:feedback=q.message;rebuild();return
	pending={"op":"enroll","q":q};verify.dialog_text="报名%s：实际扣10普通灵石；同一幻兽进入课堂托管，%d秒后领取。早退无素质奖励、无退款。"%( [School.TITLES[q.course],q.duration] );verify.popup_centered(Vector2i(440,158))
func _return(key:String,withdraw:bool)->void:
	pending={"op":"return","key":key,"withdraw":withdraw};verify.dialog_text="确定提前离开？不返学费，不加素质。" if withdraw else "确认领取完成课程的同一幻兽及对应100素质？";verify.popup_centered(Vector2i(425,151))
func _commit()->void:
	var q=pending;pending={}
	if q.is_empty():return
	var r={}
	if q.op=="enroll" and allow_registration:r=logic.enroll(profile,q.q,School.now(),persist_profile)
	elif q.op=="return":r=logic.return_pet(profile,q.key,q.withdraw,School.now(),persist_profile)
	feedback=str(r.get("message","未办理。"));rebuild()
