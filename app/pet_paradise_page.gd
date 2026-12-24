extends VBoxContainer
## Original 2015 remote facility hub: layout from actual GUI.ini slots and original guide images.
## Schematic fallback for absent PetScenario DDS; never pretend recovered residential scenery.
const Paradise=preload("res://game/pet_paradise.gd")
const Reader=preload("res://world/source_reader.gd")
const POS={"1":[83,38,77,109,"IllusionBtn"],"2":[665,39,96,115,"ClassBtn"],"3":[368,60,180,121,"FlyBtn"],"5":[426,326,144,113,"ForgingBtn"],"6":[645,430,150,148,"BarracksBtn"],"7":[720,288,99,133,"SecretPlacesBtn"],"8":[584,109,64,100,"AdvancedBtn"]}
const SCALE=0.75
signal back_requested
signal fusion_requested
signal classroom_requested
signal barracks_requested
signal expedition_requested
signal forging_requested
signal stone_requested
var persist_profile:Callable
var logic=Paradise.new()
var reader=Reader.new()
var profile:Dictionary
var root_path=""
var selected="1"
var buttons={}
var detail:Label
var info:Label
var build_button:Button
var enter_button:Button
var note:Label
var verify:ConfirmationDialog
var pending={}
var raw_art_count=0
var coins:Label
func _style(bg:Color,border:Color)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=border;s.set_border_width_all(2);s.set_corner_radius_all(6);return s
func _place(host:Control,node:Control,x:float,y:float,w:float,h:float)->void:
	host.add_child(node);node.position=Vector2(x,y);node.size=Vector2(w,h)
func _panel(host:Control,x:float,y:float,w:float,h:float,bg:Color)->Panel:
	var p=Panel.new();p.mouse_filter=Control.MOUSE_FILTER_IGNORE;p.add_theme_stylebox_override("panel",_style(bg,Color("#b47749")));_place(host,p,x,y,w,h);return p
func _label(host:Control,text_:String,x:float,y:float,w:float,h:float,font:int=15,col:=Color("#683a24"))->Label:
	var l=Label.new();l.text=text_;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",font);l.add_theme_color_override("font_color",col);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;_place(host,l,x,y,w,h);return l
func _button(host:Control,text_:String,x:float,y:float,w:float,h:float,cb:Callable)->Button:
	var b=Button.new();b.text=text_;b.add_theme_color_override("font_color",Color("#633a20"));b.add_theme_color_override("font_hover_color",Color("#633a20"));b.add_theme_stylebox_override("normal",_style(Color("#ffdfa1"),Color("#b77a51")));b.add_theme_stylebox_override("hover",_style(Color("#fff4bc"),Color("#c99156")));b.add_theme_stylebox_override("pressed",_style(Color("#efb96e"),Color("#b77a51")));b.pressed.connect(cb);_place(host,b,x,y,w,h);return b
func _source_texture(section:String,expected:String)->Texture2D:
	var path=str(reader._ani("ani/control.ani").get(("PetScenario_"+section).to_lower(),""))
	if path!=("data/interface/petscenario/"+expected).to_lower():return null
	var loc=reader.locate(path)
	if loc.is_empty() or FileAccess.get_size(loc)>8388608:return null
	var im=reader.decode_image(loc)
	if im==null or im.get_width()>2048 or im.get_height()>2048:return null
	return ImageTexture.create_from_image(im)
func setup(p:Dictionary,root:String)->void:
	name="PetParadisePage";profile=p;root_path=root;logic=Paradise.shared(root);reader.open(root)
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(sc)
	var center=CenterContainer.new();center.size_flags_horizontal=Control.SIZE_EXPAND_FILL;center.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.add_child(center)
	var stage=Control.new();stage.custom_minimum_size=Vector2(928,531);center.add_child(stage)
	_panel(stage,0,0,928,531,Color("#f1c29a"))
	_panel(stage,7,7,914,34,Color("#eeb583"))
	var title=_label(stage,"幻兽乐园",20,8,886,31,22);title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var close=_button(stage,"×",886,10,27,27,func():back_requested.emit());close.name="ParadiseClose"
	var hub=Control.new();_place(stage,hub,7,49,625.5,468.75)
	var background=_source_texture("SceneBG","SceneBG.dds")
	if background!=null:
		var tex=TextureRect.new();tex.texture=background;tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;tex.stretch_mode=TextureRect.STRETCH_SCALE;tex.mouse_filter=Control.MOUSE_FILTER_IGNORE;_place(hub,tex,0,0,625.5,468.75);raw_art_count+=1
	else:
		_panel(hub,0,0,625.5,468.75,Color("#287d8a"))
		_label(hub,"原乐园底图缺失 · 本机建筑位置示意（原GUI坐标）",14,12,503,24,14,Color("#f7faed"))
	for id in POS:
		var z=POS[id];var x=float(z[0])*SCALE;var y=float(z[1])*SCALE;var w=float(z[2])*SCALE;var h=float(z[3])*SCALE
		var art=_source_texture(str(z[4]),str(z[4])+"Normal.dds")
		if art!=null:
			var tex=TextureRect.new();tex.texture=art;tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;tex.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;tex.mouse_filter=Control.MOUSE_FILTER_IGNORE;_place(hub,tex,x,y,w,h);raw_art_count+=1
		var bw=maxf(92.0,w);var bx=clampf(x+w*.5-bw*.5,2.0,625.0-bw-2.0)
		if art==null:
			_panel(hub,bx,y+4,bw,h-8,Color("#3c998c"))
		var n=_button(hub,Paradise.NAMES[id],bx,y+h-27,bw,27,_choose.bind(id));n.name="ParadiseBuilding"+id;buttons[id]=n
	coins=_label(hub,"乐园币："+logic.expedition_coins(profile),32,416,250,27,14,Color("#fbefcc"))
	_panel(stage,640,49,281,468.75,Color("#f8dfbd"))
	detail=_label(stage,"",653,60,253,50,20)
	info=_label(stage,"",653,116,253,232,16)
	build_button=_button(stage,"建造",655,357,249,32,_confirm);build_button.name="ParadiseBuild"
	enter_button=_button(stage,"进入远程设施",655,394,249,32,_enter);enter_button.name="ParadiseEnter"
	note=_label(stage,"",653,432,255,75,13)
	verify=ConfirmationDialog.new();verify.title="确认建造远程设施";verify.ok_button_text="确认扣费";verify.cancel_button_text="取消";add_child(verify)
	verify.confirmed.connect(_commit);verify.canceled.connect(func():pending={});verify.close_requested.connect(func():pending={})
	_refresh()
func _choose(id:String)->void:
	if not POS.has(id):return
	selected=id;pending={};_refresh()
func _refresh()->void:
	var d=logic.ledger(profile);var a=logic.authority(profile)
	detail.text=Paradise.NAMES[selected]
	var q=logic.quote(profile,selected);var opened=logic.can_open(profile,selected)
	var r=logic.rows.get(selected,{})
	var created=not d.is_empty() and d.buildings.has(selected)
	for id in buttons:
		buttons[id].tooltip_text=("已建" if not d.is_empty() and d.buildings.has(id) else ("可核门槛" if id in ["1","2","3","5","6","7"] else "未开放，不能收费"))
	info.text="本机余额：%s 银两\n%s\n原建筑价格：%s 金币\n单机折算：%d 银两\n原门槛：人物130级、已飞升\n原视觉实载：%d/8"%( [str(int(profile.get("gold",0))), "已建造" if created else "未建造",str(r.raw[0]) if not r.is_empty() else "未核",logic.fee(selected),raw_art_count] )
	if selected not in ["1","2","3","5","6","7"]:info.text+="\n"+str(Paradise.UNAVAILABLE.get(selected,"缺已核真实功能。"))
	build_button.disabled=not q.ok or not persist_profile.is_valid()
	enter_button.disabled=not opened.ok
	note.text=("仅获得远程幻化入口；原幻化材料、门槛及免费旧入口不改。" if selected=="1" and (q.ok or opened.ok) else str(q.get("message","已核本机设施条件。")))
	if selected=="2" and (q.ok or opened.ok):note.text="原五维课堂；学费仍按10普通灵石逐次扣。不是神技课堂。"
	if selected=="6" and (q.ok or opened.ok):note.text="四系每种唯一实际驻扎/取回；仅现有随身与已建房仓。秘境奖励不在此收费。"
	if selected=="3" and (q.ok or opened.ok):note.text="真正已获原晶石提炼、同阶石合成；原90★门槛和概率预览，未开放无证仙兽升阶。"
	if selected=="5" and (q.ok or opened.ok):note.text="秘境实赚币锻造原幻兽装备；未知抽取时机与池为本机可配置规则，穿戴和追加未开放。"
	if selected=="7" and (q.ok or opened.ok):note.text="真实计时、原表任务与独立币/石、成功原物品奖励仓；未知数值为可配本机规则。"
	if logic.error!="":note.text=logic.error
	if not a.ok and selected=="1" and not created:note.text=str(a.message) if logic.error=="" else logic.error
func _confirm()->void:
	if build_button.disabled:return
	var q=logic.quote(profile,selected)
	if not q.ok:note.text=q.message;return
	pending=q
	verify.dialog_text="建造"+Paradise.NAMES[selected]+"建筑：原价%d金币，本机折算%d银两。余额%d→%d。只增加入口，不减少后续实际费用。"%( [q.raw_gold,q.silver,q.balance,q.balance-q.silver] )
	verify.popup_centered(Vector2i(453,174))
func _commit()->void:
	var q=pending;pending={}
	if q.is_empty() or q.get("id")!=selected:return
	var r=logic.apply(profile,q,persist_profile);_refresh();note.text=str(r.message)
func _enter()->void:
	var a=logic.can_open(profile,selected)
	if not a.ok:note.text=a.message;return
	if selected=="1":fusion_requested.emit()
	elif selected=="2":classroom_requested.emit()
	elif selected=="6":barracks_requested.emit()
	elif selected=="7":expedition_requested.emit()
	elif selected=="5":forging_requested.emit()
	elif selected=="3":stone_requested.emit()
