extends Control
## Independent redraw of the original's sky, translucent balloons, and pop particles.
## Read actual ANI face art from the user's local resource set as substitute motifs.
const L=preload("res://game/local_balloon.gd")
const PALETTE=[Color("#378bd8"),Color("#ec7c4d"),Color("#d65ed6"),Color("#65c2ae")]
const FACE=["533","534","535","536"]
var game
var motifs=[]
var original_count=0
var shells=[]
var drawn=[]
const SkyArt=preload("res://world/art/local_balloon_sky.gd")
var sky:Texture2D
signal popped(result:int)
func setup(g,reader):
	game=g;mouse_filter=MOUSE_FILTER_STOP;clip_contents=true;mouse_default_cursor_shape=CURSOR_CROSS
	motifs=[];original_count=0;shells=[];drawn=[]
	if sky==null:sky=SkyArt.texture()
	for c in PALETTE:
		# Cache independent original vector shells once, not hundreds of polygon draws every frame.
		var shell='<svg xmlns="http://www.w3.org/2000/svg" width="96" height="118" viewBox="0 0 96 118"><defs><radialGradient id="b" cx=".26" cy=".18" r=".92"><stop stop-color="#%s"/><stop offset=".52" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></radialGradient></defs><ellipse cx="49" cy="51" rx="34" ry="39" fill="#16546b" opacity=".24"/><path d="M48 87Q42 94 45 97L54 96 51 87" fill="#%s"/><path fill="none" stroke="#8c755c" stroke-width="1.5" d="M49 96Q58 101 51 107T53 116"/><ellipse cx="48" cy="49" rx="34" ry="39" fill="url(#b)" stroke="#e6faf9" stroke-width="2.5"/><ellipse cx="32" cy="27" rx="11" ry="5" transform="rotate(-25 32 27)" fill="#ffffff" opacity=".58"/><path d="M22 36Q23 22 37 16" fill="none" stroke="#fff" stroke-width="2.6" opacity=".5"/></svg>'%[c.lightened(.7).to_html(false),c.to_html(false),c.darkened(.37).to_html(false),c.darkened(.24).to_html(false)]
		var rgb=Image.new()
		shells.append(ImageTexture.create_from_image(rgb) if rgb.load_svg_from_string(shell)==OK else null)
	var a=reader._ani("ani/eudemonface.ani")
	for id in FACE:
		var rel=str(a.get("face"+id,""))
		var tex=reader.texture(reader.locate(rel)) if rel.begins_with("data/eudemonface/") else null
		if tex!=null:
			var im=tex.get_image()
			if im!=null and not im.is_empty():
				if im.is_compressed():im.decompress()
				im.convert(Image.FORMAT_RGBA8);im.resize(48,48,Image.INTERPOLATE_LANCZOS)
				# Round mask. Keep actual pixels, not a replacement portrait.
				for y in 48:
					for x in 48:
						var c=im.get_pixel(x,y);var d=Vector2(x-23.5,y-23.5).length()
						c.a*=clampf(24.-d,0.,1.);im.set_pixel(x,y,c)
				tex=ImageTexture.create_from_image(im)
		if tex!=null:original_count+=1
		else:
			var pts=[]
			for i in 12:
				var at=Vector2(24,24)+Vector2.from_angle(i*TAU/12.)*(20. if i%(motifs.size()+2)==0 else 11.)
				pts.append("%.2f,%.2f"%[at.x,at.y])
			var im=Image.new()
			if im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48"><polygon points="%s" fill="#ffe9a2"/><circle cx="24" cy="24" r="5" fill="#785530"/></svg>'%" ".join(pts))==OK:tex=ImageTexture.create_from_image(im)
		motifs.append(tex)
func _gui_input(ev:InputEvent):
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		popped.emit(game.hit_display(ev.position,drawn));accept_event()
func ellipse(p:Vector2,r:Vector2,c:Color):
	var pts=PackedVector2Array()
	for i in 48:pts.append(p+Vector2.from_angle(TAU*i/48.)*r)
	draw_colored_polygon(pts,c)
func balloon(at:Vector2,kind:int,r:float):
	var body=PALETTE[kind]
	if kind<shells.size() and shells[kind]!=null:
		draw_texture_rect(shells[kind],Rect2(at-Vector2(r*48/34.,r*49/34.),Vector2(r*96/34.,r*118/34.)),false)
	else:ellipse(at,Vector2(r,r*1.16),body)
	if kind<motifs.size() and motifs[kind]!=null:
		draw_texture_rect(motifs[kind],Rect2(at-Vector2.ONE*r*.60,Vector2.ONE*r*1.2),false)
	else:
		var pts=PackedVector2Array()
		for i in 12:pts.append(at+Vector2.from_angle(i*TAU/12.)*r*(.48 if i%(kind+2)==0 else .23))
		draw_colored_polygon(pts,Color("#ffe9a2"));draw_circle(at,r*.12,body.darkened(.45))

func _draw():
	if sky!=null:draw_texture_rect(sky,Rect2(Vector2.ZERO,L.FIELD),false)
	else:draw_rect(Rect2(Vector2.ZERO,L.FIELD),Color("#55c2df"))
	if game==null or not game.active:return
	var t=game.elapsed()
	drawn=game.display_snapshot(t)
	for b in drawn:
		balloon(b.p,int(b.kind),L.RADIUS)
	for e in game.popped_effects:
		var a=float(t-int(e.when))/460.
		var c=PALETTE[e.kind];c.a=1.-a
		for i in 9:
			var p:Vector2=e.p+Vector2.from_angle(TAU*i/9.)*(14.+65.*a)
			draw_circle(p,4.5*(1.-a)+1.,c)
		var text_="+10" if e.good else "−8"
		draw_string(get_theme_default_font(),e.p+Vector2(-17,-12.-a*42.),text_,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color(1.,.98,.61,1.-a) if e.good else Color(.73,.14,.12,1.-a))
