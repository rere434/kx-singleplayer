extends Control
## Runtime-bound native Chat_FaceBtn and 315 panel art. Row packing adapts the unlisted individual positions.
const GuiSound=preload("res://audio/native_gui_sound.gd")
const Art=preload("res://app/breeder_art.gd")
const Slot=preload("res://app/source_slot_button.gd")
const Detail=preload("res://world/field_shortcut_detail.gd")
const SkillDetail=preload("res://app/battle_skill_detail.gd")
var hover_cache:Dictionary={}
var page=0;var back;var next;var marker;var w;var hud;var launcher:BaseButton;var win=Panel.new();var preview=TextureRect.new();var caption=Label.new();var icons={};var rows={};var tileproof={}
func setup(owner_hud,world):
	hud=owner_hud;w=world;name="EmoteControl";mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	launcher=Art.control(w._root,"Chat_FaceBtn","data/interface/chat/facebtn","动作");add_child(launcher);launcher.name="FieldEmote";launcher.tooltip_text="人物动作（场外 Alt+D）";launcher.size=Vector2(29,28);launcher.pressed.connect(toggle)
	if "host" in hud and is_instance_valid(hud.host):GuiSound.wire(launcher,hud.host,w._root,"145-1096","Chat_FaceBtn",toggle)
	add_child(win);win.name="Native315";win.mouse_filter=Control.MOUSE_FILTER_STOP;win.size=Vector2(195,205)
	var tex=tex0("chat_DialogActBG","data/interface/chat/chataction/dialogactbg.dds")
	if tex!=null:
		win.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
		var bg=TextureRect.new();win.add_child(bg);bg.texture=tex;bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.size=win.size;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;preview.mouse_filter=Control.MOUSE_FILTER_IGNORE;win.add_child(preview);preview.position=Vector2(10,125);preview.size=Vector2(46,45)
	win.add_child(caption);caption.position=Vector2(61,117);caption.size=Vector2(128,60);caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_font_size_override("font_size",12);caption.add_theme_color_override("font_color",Color("#4b2623"));caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for i in w.emote_catalog.rows.size():
		var r=w.emote_catalog.rows[i];var b=Slot.new();b.flat=true;b.focus_mode=Control.FOCUS_NONE;b.set_meta("code",r.code);b.set_meta("page",int(i/15));win.add_child(b);b.position=Vector2(9+(i%5)*36,31+int((i%15)/5)*28);b.size=Vector2(34,26);b.add_theme_constant_override("h_separation",0);b.add_theme_font_size_override("font_size",11)
		var t=tex0(r.btn,"data/interface/chat/chataction/"+r.stem+"btnnormal.dds");if t==null:b.text=r.label
		else:
			var im=TextureRect.new();im.mouse_filter=Control.MOUSE_FILTER_IGNORE;im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;im.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;im.texture=t;b.add_child(im);im.set_anchors_and_offsets_preset(PRESET_FULL_RECT);b.set_meta("original_control",r.btn)
		b.accessibility_name=r.label;b.mouse_entered.connect(hover.bind(r.code));b.pressed.connect(play.bind(r.code));rows[r.code]=b
	var close=Button.new();win.add_child(close);close.text="关闭";close.position=Vector2(145,181);close.size=Vector2(46,22);close.add_theme_font_size_override("font_size",11);close.pressed.connect(win.hide)
	back=Button.new();next=Button.new();marker=Label.new()
	for cell in [[back,6,"‹",-1],[next,60,"›",1]]:
		var arrow=cell[0];win.add_child(arrow);arrow.position=Vector2(cell[1],182);arrow.size=Vector2(21,23);arrow.text=cell[2];arrow.pressed.connect(turn.bind(cell[3]))
	win.add_child(marker);marker.position=Vector2(35,184);marker.mouse_filter=Control.MOUSE_FILTER_IGNORE;marker.add_theme_font_size_override("font_size",11)
	win.hide();resized.connect(place);place()
func turn(step:int):
	page=clampi(page+step,0,maxi(0,ceili(rows.size()/15.)-1));back.disabled=page==0;next.disabled=(page+1)*15>=rows.size();marker.text=str(page+1)
	for k in rows:rows[k].visible=int(rows[k].get_meta("page"))==page
func tex0(section:String,expected:String)->Texture2D:
	var named=str(w._s._ani("ani/control.ani").get(section.to_lower(),"")).replace("\\","/").to_lower()
	if named!=expected:return null
	if not icons.has(named):icons[named]=Art.decode(w._root,named)
	return icons[named]
func place():
	if not is_instance_valid(launcher):return
	launcher.position=Vector2(maxf(12,hud.dock_width-33),maxf(1,hud.size.y-88))
	win.position=Vector2(clampf(launcher.position.x,2,maxf(2,hud.size.x-200)),maxf(1,launcher.position.y-210))
func hover(code:int):
	# Proof and original preview were resolved once when the panel opened.
	var d=hover_cache.get(code,{});if d.is_empty():return
	caption.text=d.caption;preview.texture=d.get("icon")
func toggle():
	if win.visible:win.hide();return
	if w._occupied or w.is_jumping():return
	hover_cache.clear()
	for k in rows:
		var r=w.emote_catalog.by_code[k];var p=w.emote_catalog.proof(w,k);var pic=tex0(r.pic,"data/interface/chat/chataction/"+r.stem+"1pic.dds")
		var payload=Detail.emote(r,p,pic)
		hover_cache[k]={"caption":r.label+" · "+("%d原帧"%p.frames if p.ok else p.why),"icon":pic}
		rows[k].disabled=not p.ok;rows[k].modulate=Color.WHITE if p.ok else Color(.67,.65,.63,1);rows[k].bind_slot(payload);rows[k].tooltip_text=SkillDetail.as_text(payload)
	turn(0);caption.text="选择动作。灰色表示当前不可播放。";preview.texture=null;win.show()
func play(code:int):
	var p=w.do_emote(code);if p.ok:win.hide()
	else:caption.text=p.why
