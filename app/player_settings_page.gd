extends ConfirmationDialog
## Original SystemSetupBG, with local supported choices only.
const Pref=preload("res://runtime/player_preferences.gd")
const Reader=preload("res://world/source_reader.gd")
signal applied(prefs:Dictionary)
var reader=Reader.new()
var original_skin=false
var background:TextureRect
var draft={}
var checks={}
var sliders={}
var note:Label
var board:Control
var presentation
var check_tex:Texture2D
var slider_tex:Texture2D
func tex(rel:String)->Texture2D:
	var b=reader._bytes(rel,2097152)
	if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)>1024 or b.decode_u32(16)>1024:return null
	var im=Image.new()
	if im.load_dds_from_buffer(b)!=OK or (im.is_compressed() and im.decompress()!=OK) or not im.get_used_rect().has_area():return null
	return ImageTexture.create_from_image(im.get_region(im.get_used_rect()))
func put_text(t:String,at:Vector2i,sz:int=12)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",Color("#803a22"));l.mouse_filter=Control.MOUSE_FILTER_IGNORE;board.add_child(l);l.position=Vector2(at);return l
func box_at(key:String,at:Vector2i,caption:String,enabled:=true)->Button:
	var b=Button.new();b.name="Setting_"+key;b.flat=true;b.focus_mode=Control.FOCUS_ALL;b.tooltip_text=caption;b.accessibility_name=caption
	b.position=Vector2(at-Vector2i(6,6));b.size=Vector2(26,26);b.disabled=not enabled;b.add_theme_color_override("font_color",Color("#8a4518"));b.add_theme_font_size_override("font_size",15)
	if check_tex:b.icon=check_tex
	board.add_child(b);checks[key]=b;return b
func slider_at(key:String,y:int,caption:String):
	var s=HSlider.new();s.name="Setting_"+key;s.min_value=0;s.max_value=100;s.step=1;s.position=Vector2(190,y-4);s.size=Vector2(153,20);s.tooltip_text=caption;s.accessibility_name=caption
	if original_skin:
		var empty=StyleBoxEmpty.new();s.add_theme_stylebox_override("slider",empty);s.add_theme_stylebox_override("grabber_area",empty);s.add_theme_stylebox_override("grabber_area_highlight",empty)
		if slider_tex:s.add_theme_icon_override("grabber",slider_tex);s.add_theme_icon_override("grabber_highlight",slider_tex)
	board.add_child(s);sliders[key]=s
	s.value=int(draft[key]);s.value_changed.connect(func(v):draft[key]=int(v);_refresh())
func setup(source:String):
	name="PlayerSettingsDialog";title="系统设置 · 本机";ok_button_text="应用并关闭";cancel_button_text="取消";dialog_hide_on_ok=false;exclusive=true
	reader.open(source)
	var original=reader._ani("ani/Control.Ani")
	var bg=tex("data/interface/systemsetup/systemsetupbg.dds") if original.get("systemsetup_systemsetup_bg")=="data/interface/systemsetup/systemsetupbg.dds" else null
	check_tex=tex("data/interface/public/check.dds")
	slider_tex=tex("data/interface/systemsetup/dragnormal.dds")
	original_skin=bg!=null;var root_box=VBoxContainer.new();add_child(root_box)
	var info=Pref.read();draft=Pref.current();board=Control.new();board.custom_minimum_size=Vector2(376,366);root_box.add_child(board)
	background=TextureRect.new();background.name="OriginalSystemSettingsSkin";background.texture=bg;background.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;background.mouse_filter=Control.MOUSE_FILTER_IGNORE;board.add_child(background);background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not original_skin:
		var sb=StyleBoxFlat.new();sb.bg_color=Color("#e2ba86");sb.border_color=Color("#ac7449");sb.set_border_width_all(2);var panel=Panel.new();panel.add_theme_stylebox_override("panel",sb);board.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
		for row in [["系统设置",140,8],["画质设置",20,44],["简单阴影",126,43],["复杂阴影",265,43],["名字显示",126,65],["音量设置",20,93],["音乐音量",126,94],["音效音量",126,118],["窗口设置",20,151],["1024×768",126,151],["1920×1080",265,151],["战斗场景",20,181],["2D场景",126,181],["3D场景",265,181],["战斗提示",20,211],["显示",126,211],["不显示",265,211],["界面设置",20,241],["账号管理",20,271],["其他设置",20,301]]:
			put_text(row[0],Vector2i(row[1],row[2]))
	box_at("simple",Vector2i(114,54),"当前单机简单阴影",false)
	box_at("complex",Vector2i(252,54),"复杂阴影尚无已核原实现",false)
	box_at("names",Vector2i(114,74),"战场单位名字标签（选中目标仍有名字）").pressed.connect(func():draft.names=not draft.names;_refresh())
	box_at("music",Vector2i(114,102),"音乐开关；拖动右侧实际音量").pressed.connect(func():_toggle_audio("music"))
	box_at("sound",Vector2i(114,126),"音效开关；拖动右侧实际音量").pressed.connect(func():_toggle_audio("sound"))
	slider_at("music",101,"地图、昼夜及战斗音乐")
	slider_at("sound",125,"技能、跳跃及昼夜音效")
	box_at("1024x768",Vector2i(114,158),"1024×768原窗口尺寸（系统许可时应用）").pressed.connect(func():_window("1024x768"))
	box_at("1920x1080",Vector2i(252,158),"1920×1080原窗口尺寸（系统许可时应用）").pressed.connect(func():_window("1920x1080"))
	box_at("2d",Vector2i(114,187),"原2D战图未完整核对，暂不开放",false)
	box_at("3d",Vector2i(252,187),"当前实际3D战图",false)
	box_at("hints_yes",Vector2i(114,217),"显示技能演出文字提示").pressed.connect(func():draft.battle_hint=true;_refresh())
	box_at("hints_no",Vector2i(252,217),"隐藏技能演出提示，仍显示战斗结果").pressed.connect(func():draft.battle_hint=false;_refresh())
	put_text("原皮 · 单机已接部分",Vector2i(123,240))
	put_text("离线无账号",Vector2i(123,270))
	var modes=HBoxContainer.new();root_box.add_child(modes)
	var pl=Label.new();pl.text="战斗演出节奏（单机）";modes.add_child(pl)
	var pth="res://fx/turn_presentation_policy.gd"
	if ResourceLoader.exists(pth):
		presentation=load(pth)
		if presentation!=null and presentation.get_script_method_list().any(func(m):return m.name=="settings") and presentation.get_script_method_list().any(func(m):return m.name=="save_mode"):
			var select=OptionButton.new();select.name="PresentationMode";select.add_item("原演出");select.add_item("快速");select.select(1 if presentation.settings(false).get("mode")=="fast" else 0);modes.add_child(select)
			var apply_mode=Button.new();apply_mode.name="ApplyPresentationMode";apply_mode.text="应用节奏";modes.add_child(apply_mode);apply_mode.pressed.connect(func():
				note.text="战斗节奏已应用；下一次提交生效。" if presentation.save_mode("fast" if select.selected==1 else "native") else "战斗节奏未能写入。")
		else:pl.text="战斗演出节奏尚未接入"
	else:pl.text="战斗演出节奏尚未接入"
	var reset=Button.new();reset.text="保留当前窗口尺寸";root_box.add_child(reset);reset.pressed.connect(func():draft.window="current";_refresh())
	note=Label.new();note.custom_minimum_size.x=376;note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;root_box.add_child(note);note.text=str(info.note) if not info.ok else ("原系统设置底板已载入。未接原选项不作虚假切换。" if original_skin else "缺原系统设置底板，使用单机清晰入口。")
	if not Pref.can_window(draft):note.text+=" 当前显示器不能容纳上次保存的窗口尺寸。可保留当前尺寸。"
	confirmed.connect(_commit);_refresh()
func _window(key:String):
	draft.window=key if draft.window!=key else "current";_refresh()
func _toggle_audio(key:String):
	sliders[key].value=0 if int(draft[key])>0 else 100
func _mark(key:String,on:bool):
	var b=checks[key];b.icon=check_tex if check_tex and on else null;b.text="✓" if on and not check_tex else ""
func _refresh():
	for row in [["simple",true],["complex",false],["names",draft.names],["music",draft.music>0],["sound",draft.sound>0],["1024x768",draft.window=="1024x768"],["1920x1080",draft.window=="1920x1080"],["2d",false],["3d",true],["hints_yes",draft.battle_hint],["hints_no",not draft.battle_hint]]:
		_mark(row[0],row[1])
	for key in sliders:sliders[key].tooltip_text="%s%% · %s"%[draft[key],"音乐" if key=="music" else "音效"]
func _commit():
	var r=Pref.save(draft)
	if not r.ok:note.text=str(r.get("message","设置保存失败。"));return
	applied.emit(draft.duplicate(true));hide();queue_free()
