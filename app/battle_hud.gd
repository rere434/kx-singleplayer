extends Control
## Original-compatible stage interaction, not a copy of server adjudication.
## Sprites are resolved exclusively from the player's own extracted directory.
signal choose(id:String)
signal submit
signal change_auto
signal change_auto_orders
signal leave
signal cancelled
var skill_key_owner
var medicine
var wild_capture
var foe_proof
var camera_replay
var art_root:=""
var source_item_key=false
var source_summon_hotkey:=false
var source_protect_hotkey:=false
var source_weapon_hotkey:=false
var source_swap_hotkey:=false
var spell_history=preload("res://game/manual_spell_history.gd").new()
var command_art=preload("res://app/art/skill_command_art.gd").new()
var modes:="order"
var chosen:=""
var actions:Array=[]
var action_display:Dictionary={}
var action_hotkeys:Dictionary={}
var snap:Dictionary={}
var auto_on:=false
var execution_until:=0
var cast_lock:=false
var presentation_stage
var board:Control
var sidebar:Control
var backplate:TextureRect
var choice_box:PanelContainer
var menu:VBoxContainer
var name_line:Label
var prompt:Label
var badge:Label
var auto_btn:Button
var auto_settings_btn:Button
var leave_btn:Button
var skills_btn:Button
var basic_btn:Button
var exit_aim:Button
var list_mode:Button
var buttons:Dictionary={}
var textures:Dictionary={}
var ext_count:=0
var summary:Label
var temper_summary:Label
var skill_picker:SkillOption
var target_picker:OptionButton
var manual:VBoxContainer
var ftr:HBoxContainer
var fallback_bg:Panel
var god_power_meter
const SlotButton=preload("res://app/source_slot_button.gd")
const SkillOption=preload("res://app/source_skill_option.gd")
const SkillDetail=preload("res://app/battle_skill_detail.gd")
const JADE=Color("#bdffef")
const PALE=Color("#f1fcff")
const RIM=Color("#5788a1")
const BLUE=Color("#162f47ed")

func flat(bg:Color,rim:Color,r:=5)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=rim;s.set_border_width_all(1);s.set_corner_radius_all(r);s.content_margin_left=8;s.content_margin_right=8;s.content_margin_top=3;s.content_margin_bottom=3
	return s
func tag(t:String,sz:int,color:Color)->Label:
	var q=Label.new();q.text=t;q.add_theme_font_size_override("font_size",sz);q.add_theme_color_override("font_color",color);q.add_theme_color_override("font_outline_color",Color("#10212cbf"));q.add_theme_constant_override("outline_size",3);q.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return q
func image_for(stem:String)->Texture2D:
	if art_root.is_empty() or stem.is_empty():return null
	if textures.has(stem):return textures[stem]
	var path=art_root.path_join("data/interface/fight").path_join(stem+".dds")
	if not FileAccess.file_exists(path):return null
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<128 or f.get_length()>2097152:return null
	var d=f.get_buffer(f.get_length())
	if d.slice(0,4).get_string_from_ascii()!="DDS " or d.decode_u32(12)>1024 or d.decode_u32(16)>1024:return null
	var im=Image.new()
	if im.load_dds_from_buffer(d)!=OK or (im.is_compressed() and im.decompress()!=OK):return null
	var rc=im.get_used_rect()
	if rc.size.x==0 or rc.size.y==0:return null
	var result=ImageTexture.create_from_image(im.get_region(rc));textures[stem]=result;ext_count+=1;return result

func button(parent:Control,t:String,cb:Callable,stem:="",hint:="",disabled_now:=false)->Button:
	var b=SlotButton.new();b.text=t;b.accessibility_name=t;b.tooltip_text=hint;b.disabled=disabled_now;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",14);b.add_theme_stylebox_override("normal",flat(BLUE,RIM));b.add_theme_stylebox_override("hover",flat(Color("#285976"),JADE));b.add_theme_stylebox_override("pressed",flat(Color("#143046"),JADE))
	b.add_theme_stylebox_override("disabled",flat(Color("#283744"),Color("#4f6570")));b.add_theme_color_override("font_color",PALE)
	if not stem.is_empty():
		var original=image_for(stem+"normal")
		if original!=null:
			for pair in [["normal","normal"],["hover","emboss"],["pressed","click"],["disabled","unclick"]]:
				var t2=image_for(stem+str(pair[1]))
				if not t2:t2=original
				var sb=StyleBoxTexture.new();sb.texture=t2;sb.content_margin_left=0;sb.content_margin_right=0;sb.content_margin_top=0;sb.content_margin_bottom=0;b.add_theme_stylebox_override(pair[0],sb)
			for key in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color","font_hover_pressed_color"]:
				b.add_theme_color_override(key,Color.TRANSPARENT)
			b.set_meta("source_stem",stem);b.set_meta("source_dimensions",original.get_size())
	b.add_theme_stylebox_override("focus",flat(Color.TRANSPARENT,Color("#feeb92"),3))
	parent.add_child(b);b.pressed.connect(cb);buttons[t]=b
	return b
func rect(n:Control,x:float,y:float,w:float,h:float)->void:n.position=Vector2(x,y);n.size=Vector2(w,h)
func add_menu(t:String,cb:Callable,stem:String,y:int,hint:String,locked:=false)->Button:
	var q=button(sidebar,t,cb,stem,hint,locked);rect(q,76,y,77,26);return q
static func summon_default_key(text:String)->bool:
	var found=0;var keys=0;var raw="";var inside=false
	for ln in text.split("\n",false):
		var line=ln.strip_edges().to_upper()
		if line.begins_with("["):
			inside=line=="[SUMMON]"
			if inside:found+=1
		elif inside and line.begins_with("KEY="):
			keys+=1;raw=line.trim_prefix("KEY=").replace(" ","")
	return found==1 and keys==1 and raw=="ALT,C"
func setup(root_path:String)->void:
	var shortcut_file=preload("res://runtime/local_path.gd").file(root_path,"ini/HotKeySetting.ini")
	var keys=FileAccess.open(shortcut_file,FileAccess.READ) if shortcut_file!="" else null
	if keys!=null and keys.get_length()<=65536:
		var text=keys.get_buffer(keys.get_length()).get_string_from_ascii();source_item_key=preload("res://game/grave_potions.gd").hotkey(text);source_summon_hotkey=summon_default_key(text);source_protect_hotkey=preload("res://game/active_protect.gd").source_key(text)=="ALT,T";source_weapon_hotkey=preload("res://game/weapon_exchange.gd").key(text)=="ALT,X";source_swap_hotkey=preload("res://game/frontback.gd").key(text)=="ALT,S"
	name="BattleHUD";art_root=root_path;command_art.setup(root_path);mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=20;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board=Control.new();board.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(board)
	sidebar=Control.new();sidebar.mouse_filter=Control.MOUSE_FILTER_IGNORE;board.add_child(sidebar)
	fallback_bg=Panel.new();fallback_bg.add_theme_stylebox_override("panel",flat(Color("#174f6bc4"),Color("#57a7b9b5"),7));fallback_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE;sidebar.add_child(fallback_bg);rect(fallback_bg,0,10,158,196)
	backplate=TextureRect.new();backplate.texture=image_for("mainlongbg");backplate.mouse_filter=Control.MOUSE_FILTER_IGNORE;backplate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;sidebar.add_child(backplate);rect(backplate,0,0,174,208);fallback_bg.visible=backplate.texture==null
	badge=tag("",13,Color("#fff1c9"));badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;sidebar.add_child(badge);rect(badge,128,6,35,25)
	skills_btn=add_menu("法术",func():open_mode("magic"),"mana",37,"展开当前行动者的实际技能")
	add_menu("捕捉",func():
		if is_instance_valid(wild_capture):wild_capture.choose()
		,"catch",66,"本场敌人未验证可捕。到探索界面的「捕兽与出征」参加独立演练。",true)
	add_menu("防御",func():choose.emit("defend"),"defence",95,"防御并回复法力，立即在自己身上生效")
	add_menu("辅助",func():open_mode("assist"),"assistantbtn",124,"查看物品状态及无鼠标点选的指令列表")
	add_menu("逃跑",func():open_mode("escape"),"escape",153,"退出本地战斗，不算胜利；不模拟原服逃跑率")
	auto_btn=button(board,"自动 / 手动",func():change_auto.emit(),"auto","切换自动/手动战斗");rect(auto_btn,8,11,100,26)
	auto_settings_btn=button(board,"修改自动指令",func():change_auto_orders.emit(),"amendbtn","修改本机当前人物/幻兽自动指令（不消耗回合）");auto_settings_btn.name="ModifyAutoOrders";rect(auto_settings_btn,112,11,56,26)
	god_power_meter=preload("res://app/art/godpower_meter.gd").new();add_child(god_power_meter);god_power_meter.setup(root_path)
	choice_box=PanelContainer.new();choice_box.name="CommandDetail";choice_box.add_theme_stylebox_override("panel",flat(BLUE,RIM));add_child(choice_box)
	menu=VBoxContainer.new();menu.add_theme_constant_override("separation",3);choice_box.add_child(menu)
	ftr=HBoxContainer.new();ftr.name="LocalShortcuts";ftr.add_theme_constant_override("separation",4);ftr.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(ftr)
	basic_btn=button(ftr,"普攻",func():choose.emit("attack"),"generalattackbtn","选定普攻，再点一个敌人")
	list_mode=button(ftr,"指令列表",func():open_mode("list"),"","键盘备用：从真实技能和合法目标列表选择")
	leave_btn=button(ftr,"返回地图",func():leave.emit(),"","本地快捷返回；未胜利不会发放奖励")
	basic_btn.custom_minimum_size=Vector2(68,24)
	summary=tag("",16,Color("#fff2af"));summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(summary)
	temper_summary=tag("",13,Color("#fff2af"));temper_summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;temper_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(temper_summary)
	manual=VBoxContainer.new();manual.add_theme_constant_override("separation",4);menu.add_child(manual)
	skill_picker=SkillOption.new();skill_picker.name="CommandPicker";manual.add_child(skill_picker)
	target_picker=OptionButton.new();target_picker.name="TargetPicker";manual.add_child(target_picker)
	var apply=button(manual,"施放所选技能",func():submit.emit(),"","执行列表中当前选择的合法行动");apply.name="CommitFromList"
	resized.connect(layout);layout();open_mode("order")
func bind_medicine(host)->void:
	if medicine!=null:return
	medicine=preload("res://app/medicine_combat_bridge.gd").new();medicine.name="BattleMedicine";add_child(medicine);medicine.setup(host,self)
func wipe_dynamic():
	for n in menu.get_children():
		if n!=manual:menu.remove_child(n);n.queue_free()
func menu_button(t:String,f:Callable,why:="",inactive:=false):
	var b=button(menu,t,f,"",why,inactive);b.alignment=HORIZONTAL_ALIGNMENT_LEFT;return b
func open_mode(next:String):
	modes=next
	if next!="aim":chosen=""
	if not is_instance_valid(menu):return
	wipe_dynamic();manual.visible=next=="list"
	var title=tag({"catch":"收服 · 点击场上目标或名称","magic":"法术  /  选择招式","aim":"选定目标","assist":"辅助指令","escape":"离开本场？","list":"指令列表"}.get(next,""),15,JADE);menu.add_child(title);menu.move_child(title,0)
	if next=="magic":
		_read_bound_skill_keys()
		spell_history.display_recent(self)
		var hot=action_hotkeys
		for a in actions:
			var k=str(a.id)
			if k in ["defend","attack","protect","switch_pos","change_weapon"]:continue
			var caption="%s　·　%d 法力"%[a.name,a.cost]
			if int(a.get("gp_cost",0))>0:caption+=" / %d 神力"%int(a.gp_cost)
			var item=menu_button(caption,choose.emit.bind(k),str(a.get("description","")),not a.enabled);item.set_meta("skill_id",k)
			if hot.has(k):item.set_meta("bound_skill_keys",hot[k])
			var skill_icon=command_art.lookup(k,0 if a.enabled else 1)
			if skill_icon!=null:
				item.icon=skill_icon;item.add_theme_constant_override("icon_max_width",23);item.set_meta("original_skill_icon",true)
			decorate_skill(item,a,skill_icon)
		if menu.get_child_count()==2:menu.add_child(tag("当前没有可施放的法术",13,PALE))
	elif next=="assist":
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",8);menu.add_child(row)
		if actions.any(func(a):return a.id=="protect"):
			var q=button(row,"保护",func():choose.emit("protect"),"safeguard","选在场同伴，承接一次普通攻击"+(" · Alt+T" if source_protect_hotkey else ""),not can_protect())
			q.name="ProtectAlly";q.custom_minimum_size=Vector2(69,27)
		elif not str(snap.get("active_protect_note","")).is_empty():menu_button("保护 · 未启用",func():pass,str(snap.active_protect_note),true)
		if can_switch():
			var q=button(row,"换位",func():choose.emit("switch_pos"),"transposition","本人和主将互换站位"+(" · Alt+S" if source_swap_hotkey else ""));q.name="SwitchPosition";q.custom_minimum_size=Vector2(69,27)
		elif not str(snap.get("frontback_note","")).is_empty():menu_button("换位 · 未启用",func():pass,str(snap.frontback_note),true)
		if can_weapon():
			var q=button(menu,"换兵器",func():choose.emit("change_weapon"),"barterweapon","本人两把不同实物；只有持用的一把提供攻击 · Alt+X")
			q.name="SwapWeapon";q.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;q.custom_minimum_size=Vector2(72,27)
		elif not str(snap.get("weapon_exchange_note","")).is_empty():menu_button("换兵器 · 未启用",func():pass,str(snap.weapon_exchange_note),true)
		var usable=relief_available()
		var relief=button(row,"召唤",open_relief,"replace","主角回合，召唤一只可出战的储备幻兽；先选择、再确认。" if usable else "仅限有可出战储备的普通战、主角手动回合；演武不动真实编队。",not usable)
		relief.name="SummonPet";relief.custom_minimum_size=Vector2(76,28)
		if snap.has("yuanying") and yuan_swap.is_valid():
			var ya=bool(snap.get("yuan_reserve_alive",false)) and snap.get("actor")=="hero1" and not cast_lock and not auto_on
			var back=snap.yuanying.active=="yuan"
			var swap=button(row,"人物参战" if back else "元婴参战",yuan_swap,"chafibtn" if back else "nebornfibtn","切换不消耗回合；各自保留生命、法力和状态",not ya)
			swap.name="YuanYingSwitch";swap.custom_minimum_size=Vector2(76,28)

		row.add_child(tag(("替换主将　Alt+C" if source_summon_hotkey else "替换主将") if usable else "当前不可召唤",13,PALE))
		if is_instance_valid(medicine) and medicine.authorized():
			var item_row=HBoxContainer.new();menu.add_child(item_row)
			var item_cmd=button(item_row,"道具　·　随身药囊",medicine.open,"prop","复核持有数、目标与药效；取消不扣药"+("（Alt+E）" if source_item_key else ""));item_cmd.name="MedicineCommand";item_cmd.custom_minimum_size=Vector2(76,27)
		else:menu_button("道具　·　不可用",func():pass,"无原资料、无奖演武、练习等模式不会动真实背包。",true)
		if art_root!="":menu_button("本场敌情 · 来源",open_enemy_facts,"区分原物种、实例键、单机招式与本场数值；不会推进回合")
		if art_root!="":menu_button("回看原场镜头",open_camera_replay,"只重放原摄像和战场，不推进战斗")
		menu_button("打开指令列表",func():open_mode("list"))
	elif next=="escape":
		menu_button("离开，不领取奖励",func():leave.emit())
	elif next=="aim":
		var spell_name:="招式";var ground=false
		for a in actions:
			if str(a.id)==chosen:spell_name=str(a.name);ground=a.get("target_kind")=="ground";break
		menu.add_child(tag(spell_name+("  ·  点击亮框空地格（本机）" if ground else ("  ·  点击倒下友方的亮圈" if chosen in ["200032","6197191"] else "  ·  点击角色或脚下的圈")),13,PALE))
		spell_history.display_confirmation(self)
		var alt=menu_button("用列表选目标",func():open_mode("list"));alt.tooltip_text="键盘操作或目标重叠时可用"
	if next!="order":
		exit_aim=menu_button("取消",cancel_command)
	layout();paint_mode()
var yuan_swap:Callable
func open_camera_replay():
	if art_root=="" or modes!="assist" or cast_lock or auto_on:return
	if not is_instance_valid(camera_replay):
		camera_replay=preload("res://app/camera_playback.gd").new();camera_replay.name="SourceCameraReplay";add_child(camera_replay)
	camera_replay.inspect(art_root,get_parent(),actions)
func relief_available()->bool:
	var chooser=get_node_or_null("PetReliefPicker")
	return is_visible_in_tree() and snap.get("result","") == "" and snap.get("actor","")=="hero1" and not cast_lock and not auto_on and chooser!=null and chooser.has_method("available") and chooser.available()
func open_relief()->void:
	if relief_available():get_node("PetReliefPicker").open()
func open_enemy_facts():
	if art_root=="" or modes!="assist" or cast_lock or auto_on:return
	if not is_instance_valid(foe_proof):
		foe_proof=preload("res://app/foe_evidence_dialog.gd").new();foe_proof.name="EnemySourceDetails";add_child(foe_proof)
	foe_proof.inspect(art_root,snap.get("units",[]))
func arm(id:String):
	chosen=id;open_mode("aim")
func cancel_command():
	open_mode("order");cancelled.emit()
func decorate_skill(b:Button,a:Dictionary,img:Texture2D=null,extra:String="")->void:
	if not b.has_method("bind_slot") or a.is_empty():return
	var k=str(a.get("id",""))
	var data=SkillDetail.payload(a,snap,action_display.get(k,{}),img,action_hotkeys.get(k,[]),extra)
	b.bind_slot(data)
	b.tooltip_text=SkillDetail.as_text(data)
func decorate_cached_skill(b:Button,k:String,img:Texture2D=null,extra:String="")->void:
	for a in actions:
		if str(a.get("id",""))==k:decorate_skill(b,a,img,extra);return
func clear_list_details()->void:skill_picker.clear_details()
func bind_list_skill(i:int,a:Dictionary)->void:
	var k=str(a.get("id",""));var img=command_art.lookup(k,0 if a.get("enabled",false) else 1)
	skill_picker.bind_item_detail(i,SkillDetail.payload(a,snap,action_display.get(k,{}),img,action_hotkeys.get(k,[])))
	# Keep native popup text/keyboard behavior. Icon is from this exact original section.
	if img!=null:skill_picker.set_item_icon(i,img)
func _read_bound_skill_keys()->void:
	action_hotkeys.clear()
	if not is_instance_valid(skill_key_owner) or skill_key_owner.sim==null or snap.get("actor")!="hero1" or skill_key_owner.sim.yuan_active!="hero":return
	var record=preload("res://game/role_emote_shortcuts.gd").state(skill_key_owner.profile)
	if not record.ok:return
	for n in range(1,9):
		var ref=record.slots.get(str(n))
		if preload("res://game/learned_skill_shortcut.gd").canonical(ref):
			if not action_hotkeys.has(ref.id):action_hotkeys[ref.id]=[]
			action_hotkeys[ref.id].append("F"+str(n))
func sync(snapshot:Dictionary,opts:Array,auto:bool,reset:bool=true,notes:Dictionary={}):
	snap=snapshot;actions=opts;auto_on=auto;action_display=notes.duplicate(true);_read_bound_skill_keys()
	if is_instance_valid(god_power_meter):god_power_meter.sync(snapshot)
	if reset:open_mode("order")
	badge.text="";var active_name=""
	for u in snap.get("units",[]):
		if u.id==snap.get("actor",""):
			active_name=u.name;badge.text=active_name.left(1);break
	summary.text=""
	if not str(snap.get("result","")).is_empty():
		summary.text="胜　利" if str(snap.result)=="win" else "战斗结束"
	elif auto_on:summary.text="自动战斗中"
	elif str(snap.get("actor","")).begins_with("enemy"):summary.text="敌方行动"
	var temper_lines:Array[String]=[]
	for u in snap.get("units",[]):
		var t=u.get("local_tempering",{})
		if int(t.get("tier",0))>0 and u.get("side","")=="ally" and int(u.hp)>0:
			var g=t.gains;temper_lines.append("%s 本机灵纹%d阶 · 生+%d 攻+%d 防+%d 敏+%d"%[u.name,int(t.tier),int(g.hp),int(g.atk),int(g.def),int(g.spd)])
	temper_summary.text="\n".join(temper_lines);temper_summary.visible=not temper_lines.is_empty()
	auto_btn.tooltip_text="自动已开，点击改手动" if auto else "自动已关，点击启用自动"
	paint_mode()
func bind_presentation(stage):
	presentation_stage=stage
	stage.presentation_opened.connect(func(_epoch):
		if not is_instance_valid(presentation_stage):return
		_sync_presentation_lock())

func _sync_presentation_lock()->void:
	if not is_instance_valid(presentation_stage):return
	var next=bool(presentation_stage.presentation_blocked())
	if cast_lock!=next:cast_lock=next;paint_mode()

func performing(seconds:float):
	if is_instance_valid(presentation_stage):cast_lock=bool(presentation_stage.presentation_blocked())
	else:execution_until=Time.get_ticks_msec()+roundi(seconds*1000);cast_lock=true
	paint_mode()
func paint_mode():
	if is_instance_valid(medicine):medicine.sync()
	if buttons.has("捕捉") and is_instance_valid(wild_capture):
		var can=wild_capture.available() and not cast_lock
		buttons["捕捉"].disabled=not can
		buttons["捕捉"].tooltip_text="本机许可物种：点击选择战场上的存活敌方，不代表原服捕获名单。" if can else wild_capture.sys.condition() if wild_capture.sys.condition()!="" else "本场没有有据且受本机许可的存活目标。"
	if not is_instance_valid(board):return
	var done=not str(snap.get("result","")).is_empty()
	var player=not str(snap.get("actor","")).begins_with("enemy")
	var usable=not done and not auto_on and player and not cast_lock
	board.visible=not done;sidebar.visible=usable and modes=="order"
	auto_btn.visible=not done
	auto_settings_btn.visible=not done
	auto_settings_btn.disabled=cast_lock or not change_auto_orders.has_connections()
	choice_box.visible=usable and modes!="order"
	basic_btn.visible=usable and modes=="order";list_mode.visible=usable and modes=="order"
	leave_btn.visible=true
func _process(_dt:float):
	if is_instance_valid(presentation_stage):_sync_presentation_lock();return
	if cast_lock and Time.get_ticks_msec()>=execution_until:
		cast_lock=false;paint_mode()
func can_weapon()->bool:
	return is_visible_in_tree() and snap.get("result","")=="" and not auto_on and not cast_lock and actions.any(func(a):return a.id=="change_weapon" and a.enabled)
func can_switch()->bool:
	return is_visible_in_tree() and snap.get("result","")=="" and not auto_on and not cast_lock and actions.any(func(a):return a.id=="switch_pos" and a.enabled)
func can_protect()->bool:
	return is_visible_in_tree() and snap.get("result","") == "" and not auto_on and not cast_lock and actions.any(func(a):return a.id=="protect" and a.enabled)
func _unhandled_key_input(e:InputEvent):
	if is_instance_valid(skill_key_owner) and preload("res://game/learned_skill_shortcut.gd").key(skill_key_owner,self,e,preload("res://game/role_emote_shortcuts.gd")):
		get_viewport().set_input_as_handled();return
	if source_weapon_hotkey and can_weapon() and modes in ["order","assist","aim","list"] and e is InputEventKey and e.pressed and not e.echo and e.alt_pressed and not e.ctrl_pressed and not e.shift_pressed and not e.meta_pressed and (e.keycode==KEY_X or e.physical_keycode==KEY_X):
		choose.emit("change_weapon");get_viewport().set_input_as_handled();return
	if source_item_key and is_instance_valid(medicine) and medicine._active() and not medicine.window.visible and modes in ["order","assist","list","aim"] and e is InputEventKey and e.pressed and not e.echo and e.alt_pressed and not e.ctrl_pressed and not e.shift_pressed and not e.meta_pressed and (e.keycode==KEY_E or e.physical_keycode==KEY_E):
		medicine.open();get_viewport().set_input_as_handled();return
	if source_swap_hotkey and can_switch() and modes in ["order","assist","aim","list"] and e is InputEventKey and e.pressed and not e.echo and e.alt_pressed and not e.ctrl_pressed and not e.shift_pressed and not e.meta_pressed and (e.keycode==KEY_S or e.physical_keycode==KEY_S):
		choose.emit("switch_pos");get_viewport().set_input_as_handled();return
	if source_protect_hotkey and can_protect() and modes in ["order","assist","aim","list"] and e is InputEventKey and e.pressed and not e.echo and e.alt_pressed and not e.ctrl_pressed and not e.shift_pressed and not e.meta_pressed and (e.keycode==KEY_T or (e.keycode==0 and e.physical_keycode==KEY_T)):
		choose.emit("protect");get_viewport().set_input_as_handled();return
	if e is InputEventKey and e.pressed and not e.echo and e.alt_pressed and not e.ctrl_pressed and not e.shift_pressed and not e.meta_pressed and (e.keycode==KEY_Z or e.physical_keycode==KEY_Z) and snap.get("result","")=="":
		change_auto.emit();get_viewport().set_input_as_handled();return
	if source_summon_hotkey and e is InputEventKey and e.pressed and not e.echo and e.alt_pressed and not e.ctrl_pressed and not e.shift_pressed and not e.meta_pressed and (e.keycode==KEY_C or e.physical_keycode==KEY_C) and relief_available():
		open_relief();get_viewport().set_input_as_handled();return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and modes!="order" and not cast_lock:
		cancel_command();get_viewport().set_input_as_handled()
func layout():
	if not is_instance_valid(ftr):return
	var x=maxf(1,size.x-185);var y=6.0
	rect(board,x,y,174,212);rect(sidebar,0,0,174,212)
	if is_instance_valid(god_power_meter):rect(god_power_meter,maxf(4,x-191),8,185,32)
	var h=choice_box.get_combined_minimum_size().y;var w=minf(maxf(choice_box.get_combined_minimum_size().x,204),maxf(204,size.x*.42))
	rect(choice_box,size.x-w-13,47,w,h)
	ftr.position=Vector2(10,maxf(1,size.y-ftr.get_combined_minimum_size().y-28))
	rect(summary,size.x*.31,size.y*.14,size.x*.38,33)
	rect(temper_summary,size.x*.21,size.y*.14+34,size.x*.58,44)
