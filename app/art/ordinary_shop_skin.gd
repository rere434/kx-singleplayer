extends RefCounted
## Shared exact ordinary NPC rack source. Does not guess a premium/special rack, look up products, or transact.
const Safe=preload("res://runtime/local_path.gd")
const ANI="ani/Control.Ani"
const FRAME="data/interface/shop/dialognpcbuy.dds"
const SPEC=Vector2(217,268)
const GRID=Vector2(20,51)
const STEP=35
const CELL=32
const COUNT=20
static func read(source:String)->Dictionary:
	var out={"status":"index_unavailable","path":"","texture":null}
	var path=Safe.file(source,ANI)
	if path=="" or FileAccess.get_size(path)<1 or FileAccess.get_size(path)>8*1024*1024:return out
	var f=FileAccess.open(path,FileAccess.READ);if not f:return out
	var sections=0;var active=false;var amount=[];var frames=[]
	# Relevant section/keys/paths are ASCII; Control.Ani also has GBK descriptions.
	# Do not call get_line (UTF-8) over those irrelevant strings or flood the customer log.
	var data=f.get_buffer(f.get_length()).get_string_from_ascii();f.close()
	for line in data.split("\n",false):
		var row=line.strip_edges()
		if row.begins_with("[") and row.ends_with("]"):
			active=row.to_lower()=="[shop_bg]";if active:sections+=1
		elif active and row.contains("="):
			var k=row.get_slice("=",0).strip_edges().to_lower();var v=row.substr(row.find("=")+1).strip_edges()
			if k=="frameamount":amount.append(v)
			if k=="frame0":frames.append(v.to_lower().replace("\\","/"))
	if sections!=1 or amount!=["1"] or frames!=[FRAME]:out.status="missing_or_ambiguous_ordinary_rack";return out
	out.path=FRAME;path=Safe.file(source,FRAME);out.status="dds_missing"
	if path=="" or FileAccess.get_size(path)<128 or FileAccess.get_size(path)>8388608:return out
	var b=FileAccess.get_file_as_bytes(path);out.status="dds_invalid"
	if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)<1 or b.decode_u32(12)>2048 or b.decode_u32(16)<1 or b.decode_u32(16)>2048:return out
	var im=Image.new()
	if im.load_dds_from_buffer(b)!=OK or (im.is_compressed() and im.decompress()!=OK):return out
	var rect=im.get_used_rect();if rect.size.x<1 or rect.size.y<1:return out
	out.status="ready";out.texture=ImageTexture.create_from_image(im.get_region(rect));out["pixels"]=[rect.size.x,rect.size.y];out["dds_pixels"]=[im.get_width(),im.get_height()];return out
