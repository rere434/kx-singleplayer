extends RefCounted
## Two reviewed original foregrounds duplicate the real local floor art.
## Compare original pixels at both positions before applying the measured offset.
## Does not move the pawn, handling grid, depth anchor, effects or other decorations.
const MAP="68a5a7874168e55bba0a7487f276ed1eb49eba500b1c22d413931c05ae1ecd27"
const FRAMES={
"crystalcave005.tga":"e611a0c2f15763c3268bdc1f0e34b1fb225135224a7873a61a5423f02e75ae2b",
"crystalcave023.tga":"28a20ca42385783d5c5dc0e795a295ba64796ca9e16dbd81a8a164efa2fff015"}
const DY=16
var enabled=false
var images={}
func start(digest:String)->void:
	enabled=false;images.clear()
	if digest!=MAP:return
	var cfg=preload("res://world/original_water.gd").read_json("res://rules/map_cover_registration.json")
	if cfg.get("schema")!="kx.map-cover-registration/1" or not cfg.get("enabled") is bool:return
	var path="user://map_cover_registration.local.json"
	if FileAccess.file_exists(path):
		var v=preload("res://world/original_water.gd").read_json(path)
		if v.size()!=1 or not v.get("enabled") is bool:return
		cfg.enabled=v.enabled
	enabled=cfg.enabled
func image_(r,p:String):
	if p=="":return null
	if images.has(p):return images[p]
	var im=r.decode_image(p)
	if im!=null and im.is_compressed() and im.decompress()!=OK:im=null
	images[p]=im;return im
func floor_(r,base:Dictionary,xy:Vector2i):
	if xy.x<0 or xy.y<0 or xy.x>=128*base.cols or xy.y>=128*base.rows:return null
	var ix=(xy.y>>7)*base.cols+(xy.x>>7);var tile=base.ids[ix]
	var p=base.files.get(tile,"");var im=image_(r,p)
	if im==null or im.get_width()!=128 or im.get_height()!=128:return null
	var c:Color=im.get_pixel(xy.x%128,xy.y%128)
	return c if c.a>=.92 else null
func error_(a:Color,b:Color)->float:
	return (absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b))*85.
func check(r,item:Dictionary,anchor:Vector2,base:Dictionary)->Dictionary:
	if not enabled or not FRAMES.has(item.key) or item.ani!="ani/mapscene.ani" or base.get("ani","")!="ani/crystalcave.ani" or base.get("offset",Vector2.ZERO)!=Vector2.ZERO:return {}
	if FileAccess.get_sha256(item.path)!=FRAMES[item.key]:return {}
	var im=image_(r,item.path)
	if im==null:return {}
	var hits=0;var old=0.;var next=0.
	var pos=Vector2i(anchor)-Vector2i(item.pivot)
	for y in range(7,im.get_height(),11):
		for x in range(5,im.get_width(),13):
			var c:Color=im.get_pixel(x,y)
			if c.a<.92:continue
			var spot=pos+Vector2i(x,y);var a=floor_(r,base,spot);var b=floor_(r,base,spot+Vector2i(0,DY))
			if a==null or b==null:continue
			hits+=1;old+=error_(c,a);next+=error_(c,b)
	if hits<48:return {}
	old/=hits;next/=hits
	if next>10 or next>.6*old or old-next<6:return {}
	return {"offset_y":DY,"sampled_native_pixels":hits,"mean_rgb_error_before":old,"mean_rgb_error_after":next}
