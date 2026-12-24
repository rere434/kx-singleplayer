extends Control
## Exact original 90x8 GP skin from the user's root. Only actual GP ledger
## state shown, no inferred regeneration or UI-local gameplay values.
const Path=preload("res://runtime/local_path.gd")
const Receipt=preload("res://fx/immortal_thunder_presentation.gd")
var current=0
var cap=0
var original=false
var meter:TextureProgressBar
var caption:Label
func read_frame(base:String,leaf:String):
	var path=Path.file(base,"data/interface/public/"+leaf)
	if path.is_empty() or FileAccess.get_size(path)<=0 or FileAccess.get_size(path)>65536:return null
	var img=Image.load_from_file(path)
	if img==null or img.get_size()!=Vector2i(128,8) or img.get_used_rect()!=Rect2i(0,0,90,8):return null
	return ImageTexture.create_from_image(img.get_region(Rect2i(0,0,90,8)))
func setup(base:String):
	name="ActualGodPowerMeter";mouse_filter=MOUSE_FILTER_IGNORE;custom_minimum_size=Vector2(185,32)
	caption=Label.new();caption.name="ActualGodPowerValue";caption.mouse_filter=MOUSE_FILTER_IGNORE;caption.add_theme_font_size_override("font_size",14);caption.add_theme_color_override("font_color",Color("#fff1cb"));caption.add_theme_constant_override("outline_size",3);caption.add_theme_color_override("font_outline_color",Color("#30263a"));add_child(caption);caption.position=Vector2(0,0)
	meter=TextureProgressBar.new();meter.name="OriginalGodPowerTrack";meter.mouse_filter=MOUSE_FILTER_IGNORE;meter.position=Vector2(0,21);meter.size=Vector2(90,8);meter.step=1.;add_child(meter)
	var fill=read_frame(base,"godpowerpic.tga");var bg=read_frame(base,"godpowerbg.tga")
	if fill!=null and bg!=null:
		meter.texture_progress=fill;meter.texture_under=bg;original=true
	meter.visible=original;hide()
func sync(snapshot:Dictionary):
	var u=Receipt.owner(snapshot)
	if u.is_empty():current=0;cap=0;hide();return
	current=int(u.god_power);cap=int(u.max_god_power)
	meter.max_value=cap;meter.value=current
	caption.text="神力:%d/%d"%[current,cap]+("" if original else " · 缺原条")
	# Only show actual numerical value if source frames are unavailable.
	meter.visible=original;show()
