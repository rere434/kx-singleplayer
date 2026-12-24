extends Control
## Local exploration overlay. Geometry is referenced to two original game screenshots;
## calls and numbers come from this project's playable route, not online character state.
signal quest_journal_requested
const GuiSound=preload("res://audio/native_gui_sound.gd")
const AVATAR=preload("res://units/unit_avatar.gd")
const INK=Color("#231d2cf1")
const LINE=Color("#c39c63")
const TEXT=Color("#ffedcf")
const GOLD=Color("#f4d18a")
const MINT=Color("#9ce0c4")
var host
var w
var picker:=OptionButton.new()
var qtext:=Label.new()
var qbutton:Button
var track:=Control.new()
var atlas
var patrol
var emotes
var field_keys
var flight
var drawer:=Control.new()
var native_track:=VBoxContainer.new()
var shelf:=Control.new()
var radar:=Control.new()
var logs:Label
var notice_hits:=0
var skin:Dictionary={}
var pet_faces:Dictionary={}
var portrait_table:Dictionary={}
var status_names:={}
var mini_tex:Texture2D
var skin_key:=""
var avatar:Node2D
var actor_id:=""
var actor_hand:=""
var actor_valid:=false
var epoch:=0.
var bottom:Array=[]
var custom_fields_button:Button
var drill_button:Button
var object_button:Button
var herb_button:Button
var cook_button:Button
var raw_collection_button:Button
var home_button:Button
var balloon_button:Button
var balloon_host
var daily_guide
var rest_button:Button
var rest_host
var talk_button:Button
var master_marker:HBoxContainer
var master_label:Label
var master_exit:BaseButton
var breeder_marker:HBoxContainer
var breeder_label:Label
var breeder_exit:BaseButton
var map_title:=Label.new()
var coord_label:=Label.new()
var changes:String=""
var last_map:String=""
var last_mini_source:String=""
var meter_labels:Array=[]
var names:Array=[]
var action_keys:Dictionary={}
var style_choice:String="本地绘制"
var dock_open:=true
var dock_width:=154.
var dock_toggle:Button
var dock_block:=Control.new()
var log_history:Array[String]=[]
var last_logged:=""
var arrival_raw:=""
var arrival_caption:=""
var portrait_clip:Control
var hero_face:TextureRect
var hero_face_key=""
var _bottom_width:=63.
var log_text:=""
func _label(px:int,col:Color=TEXT)->Label:
	var l=Label.new();l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",col)
	l.add_theme_constant_override("outline_size",2);l.add_theme_color_override("font_outline_color",Color("#241518"));return l
func _style(bg:Color,edge:Color,r:int=5)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(1);s.set_corner_radius_all(r)
	s.content_margin_left=5;s.content_margin_right=5;s.content_margin_top=2;s.content_margin_bottom=2;return s
func _button(t:String,act:Callable,detail_card:=false)->Button:
	var b=preload("res://app/source_slot_button.gd").new() if detail_card else Button.new();b.text=t;b.focus_mode=Control.FOCUS_NONE;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",13);b.add_theme_color_override("font_color",TEXT)
	b.add_theme_stylebox_override("normal",_style(Color("#392b2af2"),Color("#a4875e")));b.add_theme_stylebox_override("hover",_style(Color("#71513c"),GOLD))
	b.add_theme_stylebox_override("pressed",_style(Color("#836345"),MINT));b.pressed.connect(act);return b
func _bounds(n:Control,x:float,y:float,ww:float,hh:float)->void:
	n.position=Vector2(x,y);n.size=Vector2(maxf(1,ww),maxf(1,hh))
func _mapped_texture(src:String)->Texture2D:
	if src.is_empty() or not src.begins_with("data/") or src.contains("..") or src.contains(":"):return null
	return w._s.texture(w._s.locate(src))
func _skin_load()->void:
	var ani:Dictionary=w._s._ani("ani/control.ani") if not w._root.is_empty() else {}
	for a in ["Main_HeroBG","Main_PetBG","Main_ChatBG","MiniMap_MiniMapBG","Main_TaskBtn","Main_PetBtn","Main_PetOfficialBtn","Main_SetupBtn","Status_OnLinePraNormalIco","Shop_CleverRockBtn","Main_SkillTreeBtn","Main_MonsterhandbookBtn","Main_MainBG1"]:
		var t=_mapped_texture(str(ani.get(a.to_lower(),"")))
		if t!=null:skin[a]=t
	if not skin.is_empty():style_choice="已读 Control.Ani → 本机 DDS/TGA"
	if w._root.is_empty():return
	var b:PackedByteArray=w._s._bytes("ini/eudemontype.ini",3*1024*1024)
	var ftable:Dictionary=w._s._ani("ani/eudemonface.ani")
	for row in b.get_string_from_ascii().split("\n",false):
		var f=row.strip_edges().split("\t",true)
		if f.size()>79 and f[0].is_valid_int() and f[79].is_valid_int():
			portrait_table[str(f[0])]=str(ftable.get("face"+str(int(f[79])),""))
func _subbutton(p:Control,t:String,tip:String,cb:Callable,x:int,y:int,ww:int,hh:int)->Button:
	var b=_button(t,cb);p.add_child(b);_bounds(b,x,y,ww,hh);b.tooltip_text=tip;return b
static func original_pet_key(root_:String)->bool:
	var path=preload("res://runtime/local_path.gd").file(root_,"ini/HotKeySetting.ini")
	if path=="" or FileAccess.get_size(path)>65536:return false
	var sec="";var sections=0;var keys=0;var value=""
	for raw in FileAccess.get_file_as_bytes(path).get_string_from_ascii().split("\n",false):
		var ln=raw.strip_edges().to_upper()
		if ln.begins_with("[") and ln.ends_with("]"):
			sec=ln
			if sec=="[EUDEMON]":sections+=1
		elif sec=="[EUDEMON]" and ln.begins_with("KEY="):keys+=1;value=ln.trim_prefix("KEY=").replace(" ","")
	return sections==1 and keys==1 and value=="ALT,P"
var pet_key_verified=false
func setup(app,world)->void:
	name="ExplorationHUD";host=app;w=world;mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT);_skin_load();pet_key_verified=original_pet_key(w._root)
	# Each click maps to a real playable operation. No fake social / currency / combat bars.
	dock_block.name="LocalActivityDock";dock_block.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(dock_block)
	dock_toggle=_button("‹",_toggle_dock);dock_toggle.tooltip_text="收起／展开本地动态（没有网络聊天）";add_child(dock_toggle)
	radar.name="MapOverview";radar.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(radar)
	radar.gui_input.connect(_radar_input)
	for l in [map_title,coord_label]:
		radar.add_child(l);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.add_theme_font_size_override("font_size",13)
		l.add_theme_constant_override("outline_size",3);l.add_theme_color_override("font_color",TEXT)
	_subbutton(radar,"路标","按当前逻辑地图 ID 列出原表记录 [O]",w.open_poi_view,1,129,56,25)
	_subbutton(radar,"地图","打开 / 收起本地地图选择与大图 [Ctrl+M]",toggle_map,63,129,56,25)
	shelf.name="ShortcutBar";shelf.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(shelf)
	var rows=[["进入斗法","本地斗法","","战",host.enter_battle],["幻兽与装备","养成、装备与幻化","Main_PetBtn","兽",host.pet_page]]
	if not host.training:
		var identity=preload("res://game/role_creation.gd").get_role(host.profile)
		if not identity.is_empty() and not host.block_save:
			rows.append(["本门修习","查看本门已学、可学阶数和银两；仅确认后扣款","Main_SkillTreeBtn","术",host.school_page])
		rows.append(["捕兽与出征","查看幻兽、捕兽、设置出征"+(" [Alt+P]" if pet_key_verified else ""),"","捕",host.capture_page])
		if not host.training and not host.block_save:rows.append(["幻兽官职","任命或解除真实持有幻兽","Main_PetOfficialBtn","官",host.pet_offices_page])
		rows.append(["幻兽宝典","查询本机导入的幻兽宝典","Main_MonsterhandbookBtn","典",host.codex])
		rows.append(["任务","打开任务手册 [Alt+Q]","Main_TaskBtn","笺",func():quest_journal_requested.emit();w.quest_journal_requested.emit()])
	rows.append(["保存进度","写入本地游戏存档","","存",host.save])
	rows.append(["资源台","返回本地资源台","","返",host.home])
	rows.append(["系统设置","本机实际音乐、音效及画面选项","Main_SetupBtn","设",host.open_player_settings])
	if not host.training and not host.block_save and not preload("res://game/role_creation.gd").get_role(host.profile).is_empty():rows.append(["灵石商店","本机战斗所得灵石兑换，不联网、不充值","Shop_CleverRockBtn","灵",host.spirit_page]);rows.append(["在线练功","原祝福生效后，本机实际运行计时，满100点可领","Status_OnLinePraNormalIco","练",host._open_practice])
	if not host.training and not host.block_save and not preload("res://game/role_creation.gd").get_role(host.profile).is_empty():
		daily_guide=preload("res://world/daily_guide_host.gd").new();add_child(daily_guide);daily_guide.setup(self,w,host)
		rows.append(["今日推荐","原综合信息：今日已接玩法、等级建议、旧活动时刻与日领状态","Info_TodayCommendBtn","荐",daily_guide.toggle])
	for row in rows:
		var b=_button(str(row[0]),row[4],true);b.name="Action"+str(bottom.size());b.tooltip_text=row[1];b.alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size",12);b.add_theme_color_override("font_color",Color.TRANSPARENT);b.add_theme_color_override("font_hover_color",Color.TRANSPARENT);b.add_theme_color_override("font_pressed_color",Color.TRANSPARENT)
		shelf.add_child(b)
		if row[2]=="Main_TaskBtn":GuiSound.wire(b,host,w._root,"130-1507",row[2],row[4])
		elif row[2]=="Main_PetOfficialBtn":GuiSound.wire(b,host,w._root,"130-1013",row[2],row[4])
		var glyph=TextureRect.new() if skin.has(row[2]) else _label(16,GOLD);b.add_child(glyph);glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if glyph is TextureRect:
			var tex:Texture2D=skin[row[2]];var atlas=AtlasTexture.new();atlas.atlas=tex;atlas.region=Rect2(tex.get_image().get_used_rect()) if row[2] in ["Shop_CleverRockBtn","Status_OnLinePraNormalIco"] else Rect2(1,5,49,56)
			glyph.texture=atlas;glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		else:
			glyph.text=str(row[3]);glyph.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;glyph.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var caption=_label(12);b.add_child(caption);caption.text=row[0];caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var shortcut=_label(9,GOLD);shortcut.name="KeyMarker";b.set_meta("base_tip",row[1]);shortcut.text="F"+str(bottom.size()+1);b.add_child(shortcut);shortcut.position=Vector2(3,1)
		bottom.append([b,glyph,caption]);action_keys[int(KEY_F1)+bottom.size()-1]=row[4]
	native_track.name="NativeTaskTrack";native_track.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(native_track)
	track.name="QuestTracker";track.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(track)
	var bg:=Panel.new();bg.add_theme_stylebox_override("panel",_style(Color("#29212bc4"),Color("#a18255b8")));track.add_child(bg);bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var qt=_label(14,GOLD);qt.text="◆ 四境传笺   /   委托";track.add_child(qt);_bounds(qt,10,5,167,22)
	qtext.mouse_filter=Control.MOUSE_FILTER_IGNORE;qtext.add_theme_font_size_override("font_size",12);qtext.add_theme_color_override("font_color",TEXT);qtext.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	track.add_child(qtext);_bounds(qtext,10,29,168,45)
	qbutton=_button("接取四境传笺",host.journey_action);track.add_child(qbutton);_bounds(qbutton,9,78,167,26)
	track.visible=not host.training
	drawer.name="MapPicker";drawer.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(drawer)
	var map_bg:=Panel.new();map_bg.add_theme_stylebox_override("panel",_style(INK,LINE));drawer.add_child(map_bg);map_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT);map_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var title=_label(15,GOLD);title.text="山河图  /  场景";drawer.add_child(title);_bounds(title,10,5,166,24)
	_subbutton(drawer,"×","收起地图选择",toggle_map,168,4,23,22)
	picker.name="MapList";drawer.add_child(picker);_bounds(picker,8,34,184,34);picker.add_theme_font_size_override("font_size",13)
	for m in w.list_maps():
		picker.add_item(str(m.name));picker.set_item_metadata(picker.item_count-1,str(m.id))
		if str(m.id)==str(w._current_id):picker.select(picker.item_count-1)
	picker.item_selected.connect(func(i):host.select_world_map(str(picker.get_item_metadata(i))));drawer.hide()
	if not host.training and host.has_method("open_custom_field") and FileAccess.file_exists(preload("res://game/custom_field.gd").FILE):
		custom_fields_button=_subbutton(drawer,"自编遭遇 · 核验","只核对本地图的玩家配置；不会取代普通战",host.open_custom_field,8,74,184,28)
		custom_fields_button.name="InspectCustomField"

	if not host.training and not host.block_save and host.has_method("open_wild_drill") and not preload("res://game/role_creation.gd").get_role(host.profile).is_empty():
		drill_button=_subbutton(drawer,"本图练功","从本机可用物种中挑选对手；先步行到点再挑战",func():toggle_map();host.open_wild_drill(),8,106 if is_instance_valid(custom_fields_button) else 74,184,28)
		drill_button.name="OpenWildDrill"
		var exercise=preload("res://world/break_course.gd").new()
		add_child(exercise);exercise.setup(self,w,host)
		object_button=_subbutton(drawer,"破阵演武","在当前地图近处安放原物件，走近后亲自击破；单机演武不掉物。",func():toggle_map();exercise.toggle_course(),8,139 if is_instance_valid(custom_fields_button) else 107,184,28)
		object_button.name="OpenBreakCourse"
		herb_button=_subbutton(drawer,"采药外勤","在原草药区或本机练习点挑战，胜后按原方取药。",func():toggle_map();host.open_wild_drill(true),8,172 if is_instance_valid(custom_fields_button) else 140,90,28)
		herb_button.name="OpenHerbForage"
		var kitchen=preload("res://world/cooking_host.gd").new();add_child(kitchen);kitchen.setup(self,w,host)
		var hall=preload("res://world/cooking_hall_host.gd").new();add_child(hall);hall.setup(self,w,host)
		cook_button=_subbutton(drawer,"烹饪副职","先步行到灶位，学习原菜谱并出锅；本机学徒。",func():toggle_map();kitchen.toggle(),102,172 if is_instance_valid(custom_fields_button) else 140,90,28)
		cook_button.name="OpenCooking"
		var gather=preload("res://world/raw_collection_host.gd").new();add_child(gather);gather.setup(self,w,host)
		raw_collection_button=_subbutton(drawer,"挖矿与伐木","实际走到本机工作点采集，车载转加工材料。",func():toggle_map();gather.toggle(),8,205 if is_instance_valid(custom_fields_button) else 173,184,28)
		raw_collection_button.name="OpenRawCollection"
		var house=preload("res://world/local_home_host.gd").new();add_child(house);house.setup(self,w,host)
		home_button=_subbutton(drawer,"本机房屋管理","真实令牌、建造及仓库；原住宅地图未核，不作假传送。",func():toggle_map();house.toggle(),8,238 if is_instance_valid(custom_fields_button) else 206,184,28)
		home_button.name="OpenLocalHome"
		balloon_host=preload("res://world/local_balloon_host.gd").new();add_child(balloon_host);balloon_host.setup(self,w,host)
		balloon_button=_subbutton(drawer,"打气球小游戏","独立原规则小游戏，本机每日正式1局。",func():toggle_map();balloon_host.toggle(),8,271 if is_instance_valid(custom_fields_button) else 239,184,28)
		balloon_button.name="OpenLocalBalloon"
		rest_host=preload("res://world/local_rest_host.gd").new();add_child(rest_host);rest_host.setup(self,w,host)
		rest_button=_subbutton(drawer,"休息 · 精神焕发","本机自愿休息，完成后普通本人经验双倍。",func():toggle_map();rest_host.toggle(),8,304 if is_instance_valid(custom_fields_button) else 272,184,28)
		rest_button.name="OpenLocalRest";rest_host.attach_trigger(rest_button)


	logs=_label(13,TEXT);logs.name="LocalMessages";logs.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM;logs.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;logs.max_lines_visible=28;add_child(logs)
	talk_button=_button("交谈 [F]",w.request_source_quest);talk_button.tooltip_text="在蓝色原图任务NPC身边交谈";add_child(talk_button)
	if not host.training and not host.block_save and preload("res://game/breeder_policy.gd").eligible(host.profile):
		var art=preload("res://app/breeder_art.gd")
		breeder_marker=HBoxContainer.new();breeder_marker.name="BreederStatus";breeder_marker.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(breeder_marker)
		var tex=art.frame(w._root,"StatusIcon_NurseryGIco",0,"data/interface/statusicon/nurserygovernessico.dds")
		if tex!=null:
			var icon=TextureRect.new();icon.texture=tex;icon.custom_minimum_size=Vector2(22,22);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;breeder_marker.add_child(icon)
		breeder_label=_label(14,GOLD);breeder_marker.add_child(breeder_label)
		breeder_exit=art.control(w._root,"Nazarite_ExitFeedPetBtn","data/interface/nazarite/exitfeedpetbtn","退出保育员");breeder_exit.name="BreederExit";breeder_exit.pressed.connect(host.request_breeder_exit);add_child(breeder_exit)
		breeder_marker.hide();breeder_exit.hide()
		master_marker=HBoxContainer.new();master_marker.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(master_marker)
		var mtex=art.frame(w._root,"StatusIcon_FeedPetIco",0,"data/interface/statusicon/feedpetico.dds")
		if mtex!=null:
			var icon=TextureRect.new();icon.texture=mtex;icon.custom_minimum_size=Vector2(22,22);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;master_marker.add_child(icon)
		master_label=_label(14,GOLD);master_marker.add_child(master_label)
		master_exit=art.control(w._root,"Nazarite_ExitFeedPetBtn","data/interface/nazarite/exitfeedpetbtn","退出养宠大师");master_exit.name="PetMasterExit";master_exit.pressed.connect(host.request_pet_master_exit);add_child(master_exit)
		master_marker.hide();master_exit.hide()
	for i in 2:
		var nm=_label(15 if i==0 else 13);add_child(nm);names.append(nm)
		var met=_label(12,GOLD);add_child(met);meter_labels.append(met)
	portrait_clip=Control.new();portrait_clip.name="PlayerPortrait";portrait_clip.clip_contents=true;portrait_clip.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(portrait_clip)
	if not w._root.is_empty():
		avatar=AVATAR.new();portrait_clip.add_child(avatar);avatar.position=Vector2(21,65);avatar.set_height_px(68)
	hero_face=TextureRect.new();hero_face.name="SavedNativePortrait";hero_face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hero_face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;hero_face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_clip.add_child(hero_face);hero_face.size=Vector2(43,43);hero_face.hide()
	w.notice.connect(_notice);if not w._notice.is_empty():_notice(w._notice)
	dock_toggle.move_to_front()
	atlas=preload("res://world/native_map_atlas.gd").new();add_child(atlas);atlas.setup(self,w)
	if not host.training and not host.block_save and not preload("res://game/role_creation.gd").get_role(host.profile).is_empty() and not w.emote_catalog.rows.is_empty():
		emotes=preload("res://world/role_emote_window.gd").new();add_child(emotes);emotes.setup(self,w)
		field_keys=preload("res://world/role_emote_bindings.gd").new();add_child(field_keys);field_keys.setup(self,w,host)
	resized.connect(_layout);_layout();_refresh()
	if not host.training and not preload("res://game/role_creation.gd").get_role(host.profile).is_empty():
		patrol=preload("res://world/patrol_marker.gd").new();add_child(patrol);patrol.setup(self,w,host)
	if not host.training and not host.block_save and not preload("res://game/role_creation.gd").get_role(host.profile).is_empty():
		var stroll=preload("res://world/pet_stroll.gd").new();add_child(stroll);stroll.setup(host,w)
		if preload("res://game/iron_weapon.gd").eligible(host.profile):
			flight=preload("res://world/sword_flight.gd").new();add_child(flight);flight.setup(host,w,self);w.sword_flight=flight
		var trip=preload("res://world/local_travel_host.gd").new();add_child(trip);trip.setup(self,w,host)
		var cargo_drop=preload("res://world/cargo_drop_host.gd").new();add_child(cargo_drop);cargo_drop.setup(self,w,host)
func _layout()->void:
	if not is_instance_valid(w):return
	var compact=size.x<1040
	dock_width=clampf(size.x*.136,123,180) if dock_open else 0.
	_bounds(dock_block,0,0,maxf(1,dock_width),size.y-55);dock_block.visible=dock_open
	_bounds(dock_toggle,maxf(4,dock_width-26),6,23,22);dock_toggle.text="‹" if dock_open else "›"
	_bounds(radar,dock_width+8,4,123,155);_bounds(map_title,0,0,120,21);_bounds(coord_label,0,103,120,24)
	_bounds(portrait_clip,size.x-206,12,43,43)
	_bottom_width=61 if compact else 69
	var ww:float=_bottom_width*bottom.size()
	_bounds(shelf,maxf(6,size.x-ww-12),size.y-66,ww,62)
	for i in bottom.size():
		var p=bottom[i];_bounds(p[0],i*_bottom_width,0,_bottom_width-2,59);_bounds(p[1],5,4,_bottom_width-12,30);_bounds(p[2],0,36,_bottom_width-2,19)
	_bounds(native_track,size.x-196,87,186,54);_bounds(track,size.x-196,150,186,112);_bounds(drawer,radar.position.x+130,10,200,75+(33 if is_instance_valid(custom_fields_button) else 0)+(33 if is_instance_valid(drill_button) else 0)+(33 if is_instance_valid(object_button) else 0)+(33 if is_instance_valid(herb_button) else 0)+(33 if is_instance_valid(raw_collection_button) else 0)+(33 if is_instance_valid(home_button) else 0)+(33 if is_instance_valid(balloon_button) else 0)+(33 if is_instance_valid(rest_button) else 0))
	if is_instance_valid(atlas):atlas.place_in(size)
	_bounds(talk_button,size.x-130,size.y-109,115,31)
	if is_instance_valid(breeder_marker):
		_bounds(master_marker,size.x-206,58,196,23);_bounds(master_exit,size.x-260,size.y-109,122,31)
		_bounds(breeder_marker,size.x-206,58,196,23);_bounds(breeder_exit,size.x-260,size.y-109,122,31)
	if is_instance_valid(emotes):emotes.place()
	if is_instance_valid(field_keys):field_keys.place()
	_bounds(logs,8,40,maxf(10,dock_width-17),maxf(95,size.y-110));logs.visible=dock_open
	for i in names.size():
		var x:float=size.x-156 if i==0 else size.x-365
		var y:float=8 if i==0 else 13
		_bounds(names[i],x,y,179,22);_bounds(meter_labels[i],x,y+23,180,19)
	queue_redraw()
func _refresh()->void:
	if is_instance_valid(master_marker):
		var st=preload("res://game/pet_master.gd").state(host.profile);var active=st.get("active",false)
		master_marker.visible=active;master_exit.visible=active;master_exit.disabled=w.state().get("engaged",false)
		if active:master_label.text="养宠大师 Lv.%d"%int(st.level)
	if is_instance_valid(breeder_marker):
		var B=preload("res://game/breeder_policy.gd")
		var show=B.active(host.profile);breeder_marker.visible=show;breeder_exit.visible=show;breeder_exit.disabled=w.state().get("engaged",false)
		if show:breeder_label.text="保育员 · Lv.%d"%int(B.state(host.profile).level)

	if w._m.is_empty():return
	if is_instance_valid(atlas) and atlas.visible and atlas.key()!=atlas.map_key:atlas.popup()
	if last_map!=w._current_id or last_mini_source!=str(w._m.minimap):
		last_mini_source=str(w._m.minimap)
		last_map=w._current_id;arrival_raw="";arrival_caption="";radar.tooltip_text="";mini_tex=w._s.texture(str(w._m.minimap));map_title.text=w.map_caption(last_map,str(w.state().known_travel_domain)).split(" ·")[0]
	var daylight:Dictionary=w.daylight_status()
	coord_label.text="(%d, %d)"%[w._cell.x,w._cell.y]+(" · "+str(daylight.label) if daylight.get("enabled",false) else "")
	var p:Dictionary=host.profile
	var unit:String=w._actor_keys[w._avatar_index]
	var hand:String=w.actor_hand(unit)
	if unit!=actor_id or actor_hand!=hand:
		actor_id=unit;actor_hand=hand;actor_valid=false
		if avatar!=null:
			actor_valid=avatar.configure(w._root,unit,"idle",hand);avatar.playing=false
	var hn:String=str(host.book.encounter.units[w._avatar_index].name) if host.book!=null else "角色"
	var created=preload("res://game/role_creation.gd").get_role(p)
	if not created.is_empty() and int(created.leader)==w._avatar_index:hn=created.name
	var ap=preload("res://game/appearance_design.gd");var chosen=ap.state(p)
	var face_key=w._root+"|"+str(w._avatar_index)+"|"+str(chosen.get("face",-1))+"|"+str(chosen.get("owner",""))
	if face_key!=hero_face_key:
		hero_face_key=face_key;hero_face.texture=ap.saved_texture(w._root,p,w._avatar_index);hero_face.visible=hero_face.texture!=null
	if is_instance_valid(avatar):avatar.visible=not hero_face.visible
	names[0].text=hn+"   Lv."+str(int(p.get("level",1)))
	var cap:int=preload("res://game/experience_progression.gd").threshold(p,"hero",int(p.get("level",1)),int(host.book.values.level_xp)) if host.book!=null else 0
	meter_labels[0].text="历练 %d / %d"%[int(p.get("xp",0)),cap]
	var active:Array=[]
	for k in p.get("pets",{}):
		if p.pets[k].get("deployed",false):active.append(k)
	active.sort()
	var seats=preload("res://game/capture_system.gd").formation(p)
	var pet:Dictionary=seats.get("pet1",seats.get("pet2",{}))
	names[1].text=str(pet.get("name","未出征"))+("   Lv."+str(int(pet.get("level",0))) if not pet.is_empty() else "")
	meter_labels[1].text="同行 %d  ·  历练 %d / %d"%[active.size(),int(pet.get("xp",0)),preload("res://game/experience_progression.gd").threshold(p,"pet",int(pet.get("level",1)),int(host.book.values.pet_level_xp))] if not pet.is_empty() and host.book!=null else "储备幻兽未计入"
	var type_id:String=str(pet.get("type_id",""))
	if not pet_faces.has(type_id):pet_faces[type_id]=_mapped_texture(str(portrait_table.get(type_id,"")))
	status_names={"hero":hn,"deployed":active.size(),"pet":pet.get("name",""),"face_id":type_id,"xp":p.get("xp",0),"cap":cap}
	if not bottom.is_empty():
		for item in bottom:item[0].disabled=w.is_jumping()
		bottom[0][0].disabled=not w.has_local_encounter() or w.is_jumping();bottom[0][0].tooltip_text="普通单机斗法" if w.has_local_encounter() else "此图没有配置单机遇敌点。"
	talk_button.visible=not w._poi_npc.is_empty();talk_button.disabled=not w.can_talk_source_quest()
	var msg:=str(host.log_text) if not str(host.log_text).is_empty() else log_text
	# Keep exact tile/scenery counts on the minimap and in the inspector, not in the story log.
	if msg.begins_with("外部原图块 ") and msg==w._notice and not host.training and not host.block_save and not w._tour:
		if msg!=arrival_raw:
			arrival_raw=msg
			var st:Dictionary=w.state()
			arrival_caption=arrival_line(map_title.text,int(st.get("tile_present",0)),int(st.get("tile_references",0)),int(st.get("scene_objects_found",0)),int(st.get("scene_objects",0)))
			radar.tooltip_text=arrival_raw
		msg=arrival_caption
	if not msg.is_empty() and msg!=last_logged:
		last_logged=msg;log_history.append("· "+msg)
		while log_history.size()>7:log_history.pop_front()
		logs.text="\n\n".join(log_history)
	radar.tooltip_text=(arrival_raw+("\n已学鬼影步：本机步行 +%d%%，不提高斗法敏捷。"%w.ghoststep_pct() if w.ghoststep_pct()>0 else "")).strip_edges()
	queue_redraw()
func _process(dt:float)->void:
	if w==null or not is_instance_valid(w):return
	epoch+=dt
	if epoch>=0.12:epoch=0.;_refresh()
static func arrival_line(title:String,present:int,needed:int,props_present:int,props_needed:int)->String:
	var t="来到"+(title if title!="" else "新地点")+"。"
	if needed>0 and present<needed:t+="地面图块缺 %d/%d，缺图处会留暗底。"%[needed-present,needed]
	if props_needed>0 and props_present<props_needed:t+="尚缺 %d 处场景摆件。"%[props_needed-props_present]
	return t
func _notice(t:String)->void:
	log_text=t;notice_hits+=1
func _toggle_dock()->void:
	dock_open=not dock_open;_layout()

func toggle_map()->void:
	if w.is_jumping():return
	drawer.visible=not drawer.visible;w._mini=drawer.visible
	if drawer.visible:atlas.popup()
	else:atlas.hide()
	w._update_view();queue_redraw()
func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or not (e is InputEventKey) or not e.pressed or e.echo:return
	if is_instance_valid(flight) and (flight.active or (e.keycode==KEY_F8 and not (is_instance_valid(field_keys) and field_keys.win.visible))):
		var dialog=get_window().get_last_exclusive_window();var focused=get_viewport().gui_get_focus_owner()
		if e.keycode==KEY_F8 and (dialog==null or dialog==get_window()) and not (focused is LineEdit or focused is TextEdit or e.ctrl_pressed or e.alt_pressed or e.shift_pressed or e.meta_pressed):flight.toggle();get_viewport().set_input_as_handled();return
		if flight.active:return
	if w==null or w._occupied or w.is_jumping() or (is_instance_valid(balloon_host) and balloon_host.opened) or (is_instance_valid(rest_host) and rest_host.opened) or (is_instance_valid(daily_guide) and daily_guide.opened):return
	var win=get_window()
	if win and win.get_last_exclusive_window()!=null and win.get_last_exclusive_window()!=win:return
	if e.keycode==KEY_P and e.alt_pressed and not e.ctrl_pressed and not e.shift_pressed and not e.meta_pressed:
		var pet_focus=get_viewport().gui_get_focus_owner()
		if pet_key_verified and not host.training and not host.block_save and host.screen=="world" and host.world_view==w and not (pet_focus is LineEdit or pet_focus is TextEdit) and not get_viewport().gui_is_dragging() and not (is_instance_valid(field_keys) and field_keys.win.visible):
			get_viewport().set_input_as_handled();host.capture_page(2)
		return
	if e.keycode>=KEY_F1 and e.keycode<=KEY_F8:
		if host.screen!="world" or host.world_view!=w:return
		var focus=get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit or get_viewport().gui_is_dragging() or e.ctrl_pressed or e.alt_pressed or e.meta_pressed or e.shift_pressed:return
		if is_instance_valid(field_keys) and field_keys.consume(e):
			get_viewport().set_input_as_handled();return
	if e.keycode==KEY_M:
		toggle_map();get_viewport().set_input_as_handled()
	elif e.keycode==KEY_F1 and not w.has_local_encounter():
		get_viewport().set_input_as_handled()
	elif action_keys.has(e.keycode):
		var fn:Callable=action_keys[e.keycode];get_viewport().set_input_as_handled();fn.call()
func _radar_input(e:InputEvent)->void:
	if not (e is InputEventMouseButton) or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT:return
	# The circular map is an overview, zoom using the map button; no coordinate jumps.
	if Rect2(5,22,110,83).has_point(e.position):
		toggle_map();radar.accept_event()
func _frame(r:Rect2,c:Color)->void:
	draw_rect(r,c);draw_rect(r,Color("#bd9962"),false,1)
func _text(at:Vector2,t:String,px:int=12,c:Color=TEXT)->void:
	draw_string(get_theme_default_font(),at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)
func _draw()->void:
	if w==null or not is_instance_valid(w) or w._m.is_empty():return
	if w._mini and not is_instance_valid(atlas):
		var big:Rect2=w._mini_rect()
		_frame(big.grow_individual(5,27,5,24),Color("#322723f5"))
		w.draw_overview_on(self,big)
		_text(big.position+Vector2(7,-8),"山河图  /  "+str(map_title.text),14,GOLD)
		_text(Vector2(big.position.x+7,big.end.y+18),"点击可走位置寻路   ·   M 收起",12,TEXT)
	# UI skin sample may differ from the archived interface screenshot by client build.
	for i in 2:
		var x:float=size.x-215 if i==0 else size.x-422;var y:float=5 if i==0 else 10
		var r:=Rect2(x,y,208 if i==0 else 200,55 if i==0 else 50)
		_frame(r,Color("#382929df"));var k="Main_HeroBG" if i==0 else "Main_PetBG"
		if skin.has(k):
			# Crop to the occupied area, not the power-of-two transparent tail.
			draw_texture_rect_region(skin[k],r,Rect2(0,0,144 if i==0 else 113,58),Color(1,1,1,.65))
		draw_rect(Rect2(x+47 if i==0 else x+48,y+2,r.size.x-50,r.size.y-4),Color("#331e1bea"))
		if i==0:
			if not actor_valid and not hero_face.visible:_text(Vector2(x+16,y+34),"修",19,GOLD)
		else:
			var face=pet_faces.get(status_names.get("face_id",""))
			if face!=null:draw_texture_rect(face,Rect2(x+4,y+6,40,39),false)
			else:_text(Vector2(x+15,y+32),"兽",16)
		var bar:=Rect2(x+56,y+46,139,3)
		if i==0:draw_rect(bar,Color("#302721"));draw_rect(Rect2(bar.position,Vector2(bar.size.x*clampf(float(status_names.get("xp",0))/maxf(1.,float(status_names.get("cap",1))),0,1),3)),MINT)
	# Archived 2010 HUD uses a LEFT inset rectangular map, RIGHT party status and left-side communication column.
	# Keep camera the same, collapse offline notices independently instead of pretending to implement chat.
	if dock_open:
		_frame(Rect2(0,0,dock_width,size.y-59),Color("#453026e6"))
		draw_line(Vector2(3,32),Vector2(dock_width-4,32),Color("#ad8960"),1)
		_text(Vector2(9,23),"本地动态",14,GOLD)
	var base:=radar.position
	var bounds:=Rect2(base+Vector2(3,21),Vector2(112,85))
	draw_rect(bounds.grow(4),Color("#553622"));draw_rect(bounds.grow(3),Color("#ca9e67"));draw_rect(bounds.grow(1),Color("#87572e"));draw_rect(bounds,Color("#283d35"))
	var picture:=Vector2(w._m.picture)
	var tex_ratio:float=picture.x/maxf(1.,picture.y)
	var win:float=bounds.size.x/bounds.size.y
	var span:=Vector2(minf(1.,win/tex_ratio),minf(1.,tex_ratio/win))
	var center:Vector2=(w._feet/picture).clamp(span*.5,Vector2.ONE-span*.5)
	if mini_tex:
		var img:Vector2=mini_tex.get_size()
		draw_texture_rect_region(mini_tex,bounds,Rect2((center-span*.5)*img,span*img))
	else:
		for a in range(1,5):
			var py:float=bounds.position.y+a*bounds.size.y/5
			draw_line(Vector2(bounds.position.x,py),Vector2(bounds.end.x,py),Color("#57736670"))
		_text(bounds.position+Vector2(16,63),"坐标示意",11,MINT)
	var list=[[w._feet,Color("#fff1a3"),4]]
	if w.has_local_encounter():list.append([w._xy(w._entry),Color("#5be1a9"),3])
	if w._poi_cell.x>=0:list.append([w._xy(w._poi_cell),Color("#8edbff"),3])
	if w._quest.x>=0:list.append([w._xy(w._quest),Color("#ffc765"),4])
	for a in list:
		var uv:Vector2=(Vector2(a[0])/picture-center)/span+Vector2.ONE*.5
		var dest:Vector2=bounds.position+uv*bounds.size
		if bounds.grow(-2).has_point(dest):
			draw_circle(dest,float(a[2])+1.,Color("#382d26"));draw_circle(dest,float(a[2]),a[1])
	_frame(Rect2(0,size.y-57,size.x-2,52),Color("#533526d9"))
	_text(Vector2(14,size.y-32),"◇  开心 · 单机行记",15,GOLD)
	if size.x>925:_text(Vector2(14,size.y-13),"WASD 移动  ·  Ctrl+左键跳跃  ·  E 遇敌  ·  Tab 换领队",11,TEXT)
	# Source bottom frame, deliberately not a row of fake skill shortcuts.
	if skin.has("Main_MainBG1"):draw_texture_rect_region(skin.Main_MainBG1,Rect2(shelf.position-Vector2(3,4),shelf.size+Vector2(4,5)),Rect2(0,0,552,64),Color(1,1,1,.60))
