extends VBoxContainer
## 2014 original appearance design reference, warm split panel with real actor and face selection.
const Appearance=preload("res://game/appearance_design.gd")
const Role=preload("res://game/role_creation.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Iron=preload("res://game/iron_weapon.gd")
signal back_requested
var persist_profile:Callable
var logic=Appearance.new()
var profile:Dictionary
var root_path=""
var stage:Control
var actor
var portrait:TextureRect
var face_label:Label
var note:Label
var cost:Label
var balance:Label
var hair_note:Label
var hair_box:OptionButton
var ids:Array=[]
var selected=-1
var preview_side=1
var motion_idx=0
var actions=["idle","walk","run","attack","cast"]
var motion_names=["待机","走路","跑步","攻击","施法动作"]
var motion_label:Label
var save_btn:Button
var previous:Button
var next:Button
var verify:ConfirmationDialog
var pending={}
var originals_ready=0
func _box(color_:Color,edge:Color,width_:int=1)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=color_;s.border_color=edge;s.set_border_width_all(width_);s.set_corner_radius_all(7);return s
func place(n:Control,host:Control,x:float,y:float,w:float,h:float)->void:
	host.add_child(n);n.position=Vector2(x,y);n.size=Vector2(w,h)
func panel(host:Control,x:float,y:float,w:float,h:float,color_:Color)->Panel:
	var p=Panel.new();p.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_theme_stylebox_override("panel",_box(color_,Color("#aa6948")));place(p,host,x,y,w,h);return p
func label(host:Control,value:String,x:float,y:float,w:float,h:float,size_:int=15)->Label:
	var n=Label.new();n.text=value;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_font_size_override("font_size",size_);n.add_theme_color_override("font_color",Color("#633323"));n.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(n,host,x,y,w,h);return n
func button(host:Control,text_:String,x:float,y:float,w:float,h:float,cb:Callable)->Button:
	var b=Button.new();b.text=text_;b.add_theme_font_size_override("font_size",15)
	b.add_theme_color_override("font_color",Color("#733420"));b.add_theme_color_override("font_hover_color",Color("#733420"))
	b.add_theme_stylebox_override("normal",_box(Color("#ffdf9f"),Color("#ac7651")))
	b.add_theme_stylebox_override("hover",_box(Color("#fff0bd"),Color("#c0834f")))
	b.add_theme_stylebox_override("pressed",_box(Color("#eab776"),Color("#ac7651")))
	b.pressed.connect(cb);place(b,host,x,y,w,h);return b
func setup(p:Dictionary,root:String,hand:String)->void:
	name="AppearanceDesignPage";profile=p;root_path=root;logic.load_local(root,profile)
	var scroll=ScrollContainer.new();scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(scroll)
	var center=CenterContainer.new();center.size_flags_horizontal=Control.SIZE_EXPAND_FILL;center.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.add_child(center)
	stage=Control.new();stage.custom_minimum_size=Vector2(842,504);center.add_child(stage)
	panel(stage,2,2,838,500,Color("#efbd94"))
	panel(stage,8,8,826,39,Color("#e9ab77"))
	var title=label(stage,"形象设计",14,12,805,31,21);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var close=button(stage,"×",803,12,29,29,func():back_requested.emit());close.name="AppearanceClose"
	var left=panel(stage,15,56,249,397,Color("#d99d72"))
	var mid=panel(stage,273,56,350,397,Color("#f2cba8"))
	panel(stage,631,56,196,397,Color("#eca77d"))
	panel(left,9,11,231,282,Color("#c58c65"));label(left,"当前人物原模型",15,12,220,24,16)
	var r=Role.get_role(profile)
	if not r.is_empty():
		actor=Avatar.new();left.add_child(actor);actor.position=Vector2(124,265);actor.set_height_px(192)
		if not actor.configure(root,str(r.avatar),"idle",hand):label(left,"本机原角色模型未载入",18,120,211,56)
	else:label(left,"未找到本机正式角色",18,120,211,56)
	button(left,"◀ 转向",12,305,78,31,func():_turn(-1));button(left,"还原",93,305,63,31,_reset);button(left,"转向 ▶",160,305,78,31,func():_turn(1))
	button(left,"‹",22,350,33,29,func():_motion(-1));motion_label=label(left,motion_names[0],62,349,132,31,15);motion_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button(left,"›",194,350,33,29,func():_motion(1))
	label(mid,"选择体型（只读）",12,8,313,24,17)
	var names=["中女 · 当前","小女 · 未有原模型"] if logic.gender==2 else ["中男 · 当前","小男 · 未有原模型","大男 · 未有原模型"]
	for i in names.size():
		var b=button(mid,names[i],9+i*(329./names.size()),36,326./names.size()-4,34,func():pass);b.disabled=true
	label(mid,"发型、颜色 · 原表样式目录，暂不改变模型",13,76,332,32,14)
	hair_box=OptionButton.new();hair_box.name="AppearanceHairReadOnly";place(hair_box,mid,17,112,318,32)
	var keys=logic.hair.keys();keys.sort()
	for k in keys:hair_box.add_item(str(logic.hair[k].name),int(k))
	hair_note=label(mid,"",18,149,316,29,13)
	if not keys.is_empty():hair_box.select(0);_hair_update(0)
	else:hair_box.disabled=true;hair_note.text="未核到本机发型表"
	hair_box.item_selected.connect(_hair_update)
	var row_y=185
	for group in logic.colors:
		for i in group.size():
			var col=ColorRect.new();var argb:String=group[i];col.color=Color.html(argb.substr(2)+argb.left(2));col.tooltip_text="原色 "+argb+"（仅查看）"
			place(col,mid,18+i*25,row_y,20,13)
		row_y+=17
	var eye=label(mid,"眼睛 · 未核真实模型部件，关闭收费",157,180,180,45,13)
	eye.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	panel(mid,10,258,330,129,Color("#eab78f"));label(mid,"选择头像",25,263,294,24,16)
	portrait=TextureRect.new();portrait.name="OriginalPortraitPreview";portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	place(portrait,mid,130,287,90,72)
	previous=button(mid,"‹",26,310,50,34,func():_select(-1));previous.name="AppearancePrev"
	next=button(mid,"›",273,310,50,34,func():_select(1));next.name="AppearanceNext"
	face_label=label(mid,"",78,361,193,22,13);face_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(stage,"结算",649,70,161,30,18).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cost=label(stage,"",642,103,174,177,15)
	balance=label(stage,"",642,286,174,59,15)
	save_btn=button(stage,"保存形象",654,359,150,36,_confirm);save_btn.name="AppearanceSave"
	var caption=label(stage,"仅本机已赚灵石；不花真实货币、不发商城实物。",643,405,174,41,12)
	note=label(stage,"",16,461,811,34,14)
	verify=ConfirmationDialog.new();verify.title="确认保存形象";verify.ok_button_text="确定";verify.cancel_button_text="取消";add_child(verify)
	verify.confirmed.connect(_commit);verify.canceled.connect(func():pending={});verify.close_requested.connect(func():pending={})
	ids=logic.faces.keys();ids.sort()
	for id in ids:
		if logic.faces[id].get("texture")!=null:originals_ready+=1
	var s=Appearance.state(profile)
	selected=ids.find(int(s.get("face",-1)))
	if selected<0 and not ids.is_empty():selected=0
	_refresh()
func _hair_update(i:int)->void:
	if i<0 or i>=hair_box.item_count:return
	var r=logic.hair.get(hair_box.get_item_id(i),{})
	hair_note.text="原价：%d金币／%d灵石 · 本机不收取"%[int(r.get("gold",0)),int(r.get("spirit",0))]
func _turn(v:int)->void:
	preview_side=v
	if is_instance_valid(actor):actor.set_facing(v)
func _motion(delta:int)->void:
	motion_idx=posmod(motion_idx+delta,actions.size());motion_label.text=motion_names[motion_idx]
	if is_instance_valid(actor) and not actor.set_action(actions[motion_idx]):motion_label.text="此原动作未载入"
func _reset()->void:
	preview_side=1;motion_idx=1;_turn(1);_motion(-1)
	var s=Appearance.state(profile);selected=ids.find(int(s.get("face",-1)))
	if selected<0 and not ids.is_empty():selected=0
	pending={};_refresh()
func _select(delta:int)->void:
	if ids.is_empty():return
	selected=posmod(selected+delta,ids.size());pending={};_refresh()
func _refresh()->void:
	previous.disabled=ids.size()<2;next.disabled=ids.size()<2;save_btn.disabled=true
	var a=Wallet.ledger(profile)
	balance.text="本机灵石余额：%s\n原头像实载：%d/%d"%[str(int(a.balance)) if not a.is_empty() else "未核",originals_ready,ids.size()]
	cost.text="发型：未接（0）\n体型：未接（原%d）\n眼睛：未接（原%d）\n头像：未选\n\n合计：0灵石"%[logic.prices.get("look",0),logic.prices.get("eyes",0)]
	if ids.is_empty() or selected<0:
		face_label.text="原头像目录未核";portrait.texture=null;note.text=logic.error;return
	var id:int=ids[selected];var row=logic.faces[id]
	portrait.texture=row.get("texture");var s=Appearance.state(profile);var equal=s.get("face")==id
	var q=logic.quote(profile,id)
	var price:int=0 if equal else int(logic.prices.get("face",0))
	face_label.text="%d/%d · 原头像%d%s"%[selected+1,ids.size(),id," 已使用" if equal else ""]
	cost.text="发型：未接（0）\n体型：未接（原%d）\n眼睛：未接（原%d）\n头像：%d灵石\n\n合计：%d灵石"%[logic.prices.get("look",0),logic.prices.get("eyes",0),price,price]
	note.text="已核原头像，选择「保存形象」后还需确认。" if q.ok else str(row.get("error",q.message))
	save_btn.disabled=not q.ok or not persist_profile.is_valid()
func _confirm()->void:
	if save_btn.disabled or selected<0 or selected>=ids.size():return
	var q=logic.quote(profile,ids[selected])
	if not q.ok:note.text=q.message;return
	pending=q;verify.dialog_text="将本人头像改为原头像 %d，实际扣除 %d 已赚灵石；其余体型、发型、眼睛不改。\n当前 %d，预计剩余 %d。"%[q.face,q.price,q.old_balance,q.old_balance-q.price]
	verify.popup_centered(Vector2i(442,171))
func _commit()->void:
	var q=pending;pending={}
	if q.is_empty() or selected<0 or selected>=ids.size() or q.face!=ids[selected]:return
	var result=logic.apply(profile,q,persist_profile)
	_refresh()
	note.text="已保存原头像%d；扣%d灵石，余额%d。"%[result.face,result.price,result.remaining] if result.ok else str(result.message)
