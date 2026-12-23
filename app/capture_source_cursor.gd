extends Node2D
## Draw only the owner's native Cursor.ani frames over a genuine, legal ordinary-capture target.
## A software cursor keeps scaling local to the viewport; no generated projectile/rope/carriage is added.
const PathRef=preload("res://runtime/local_path.gd")
const PERIOD:=0.12 # local timing: the owner's catch section has no frame duration
const HOT:=Vector2(16,7) # local clickable center of the loop, not a claimed client hotspot
var sprites:Array[Texture2D]=[]
var refs:PackedStringArray=[]
var source_alt_g=false
var phase:=0.
var shown_frame:=-1
var hud
var arena
var hid_pointer:=false
func _read(path:String,limit:int)->PackedByteArray:
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if f==null or f.get_length()<=0 or f.get_length()>limit:return PackedByteArray()
	return f.get_buffer(f.get_length())
static func section_lines(txt:String,wanted:String)->Dictionary:
	var count_section=0;var selected=false;var result={}
	for raw in txt.split("\n",false):
		var s=raw.strip_edges()
		if s=="" or s.begins_with("//") or s.begins_with(";") or s.begins_with("#"):continue
		if s.begins_with("["):
			selected=s.to_lower()=="["+wanted+"]"
			if selected:count_section+=1
		elif selected:
			var pair=s.split("=",true,1)
			if pair.size()!=2:return {}
			var k=pair[0].strip_edges().to_lower()
			if k=="" or result.has(k):return {}
			result[k]=pair[1].strip_edges()
	return result if count_section==1 else {}
func configure(root_path:String)->Dictionary:
	_hide_pointer_art()
	sprites.clear();refs.clear();source_alt_g=false
	var raw=_read(PathRef.file(root_path,"ini/HotKeySetting.ini"),65536)
	var hk=section_lines(raw.get_string_from_ascii(),"capture")
	source_alt_g=str(hk.get("key","")).to_upper()=="ALT,G"
	raw=_read(PathRef.file(root_path,"ani/Cursor.ani"),262144)
	var fields=section_lines(raw.get_string_from_ascii(),"catch")
	if fields.size()!=4 or fields.get("frameamount","")!="3":return {"ready":false,"shortcut":source_alt_g}
	var textures:Array[Texture2D]=[];var names:PackedStringArray=[]
	for i in 3:
		var rel=str(fields.get("frame%d"%i,"")).replace("\\","/")
		if not rel.to_lower().begins_with("data/cursor/") or not rel.to_lower().ends_with(".dds") or names.has(rel.to_lower()):return {"ready":false,"shortcut":source_alt_g}
		var bytes=_read(PathRef.file(root_path,rel),1048576)
		if bytes.size()<128 or bytes.slice(0,4).get_string_from_ascii()!="DDS " or bytes.decode_u32(12)!=32 or bytes.decode_u32(16)!=32:return {"ready":false,"shortcut":source_alt_g}
		var im=Image.new()
		if im.load_dds_from_buffer(bytes)!=OK or (im.is_compressed() and im.decompress()!=OK) or not im.get_used_rect().has_area():return {"ready":false,"shortcut":source_alt_g}
		textures.append(ImageTexture.create_from_image(im));names.append(rel.to_lower())
	sprites=textures;refs=names;return {"ready":true,"frames":3,"shortcut":source_alt_g}
func setup(controls,path:String)->void:
	hud=controls;arena=hud.get_parent();name="CaptureSourceCursor";z_index=120;texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	configure(path)
func can_choose()->bool:
	return is_instance_valid(hud) and hud.is_visible_in_tree() and not hud.cast_lock and not hud.auto_on and is_instance_valid(hud.wild_capture) and hud.wild_capture.available()
func _unhandled_key_input(e:InputEvent)->void:
	if not source_alt_g or not e is InputEventKey or not e.pressed or e.echo or not e.alt_pressed or e.ctrl_pressed or e.shift_pressed or e.meta_pressed:return
	if (e.keycode==KEY_G or e.physical_keycode==KEY_G) and can_choose() and hud.modes=="order":
		hud.wild_capture.choose();get_viewport().set_input_as_handled()
func _process(dt:float)->void:
	if sprites.size()!=3 or not is_instance_valid(hud) or not is_instance_valid(arena) or not hud.is_visible_in_tree() or hud.modes!="catch" or not is_instance_valid(hud.wild_capture) or not hud.wild_capture.armed or hud.cast_lock or hud.auto_on or not hud.snap.get("result","").is_empty() or hud.snap.get("actor","")!="hero1":
		_hide_pointer_art();return
	var win=get_window();var vp=get_viewport()
	# Do not replace mouse when it is over another menu, popup, window, or in another mouse mode.
	if win==null or not win.has_focus() or vp.gui_get_hovered_control()!=arena or (Input.mouse_mode!=Input.MOUSE_MODE_VISIBLE and not (hid_pointer and Input.mouse_mode==Input.MOUSE_MODE_HIDDEN)):
		_hide_pointer_art();return
	var ap:Vector2=arena.get_local_mouse_position();var target=arena._target_at(ap)
	if target=="" or not target in arena.legal or not hud.wild_capture.valid() or not target in hud.wild_capture.sys.choices():
		_hide_pointer_art();return
	var is_new=shown_frame<0
	if is_new:phase=0.
	else:phase=fmod(phase+maxf(0.,dt),PERIOD*3.)
	shown_frame=int(phase/PERIOD)%3;global_position=arena.get_global_transform()*ap
	if not hid_pointer and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode=Input.MOUSE_MODE_HIDDEN;hid_pointer=true
	queue_redraw()
func _hide_pointer_art()->void:
	if hid_pointer:
		if Input.mouse_mode==Input.MOUSE_MODE_HIDDEN:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		hid_pointer=false
	if shown_frame!=-1:shown_frame=-1;queue_redraw()
func _draw()->void:
	if shown_frame>=0 and shown_frame<sprites.size():draw_texture(sprites[shown_frame],-HOT)
func _notification(n:int)->void:
	if n==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():_hide_pointer_art()
	if n==NOTIFICATION_WM_WINDOW_FOCUS_OUT or n==NOTIFICATION_WM_MOUSE_EXIT:_hide_pointer_art()
func _exit_tree()->void:_hide_pointer_art()
