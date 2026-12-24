extends SceneTree
const Reader=preload("res://world/source_reader.gd")
var errors=[];var n=0
func ck(v:bool,key:String)->void:
	n+=1
	if not v:errors.append(key)
func write(path:String,txt:String)->void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(txt);file.close()
func _initialize()->void:call_deferred("test")
func test()->void:
	root.size=Vector2i(1120,665)
	var src=OS.get_environment("KX_TEST_MAP_ROOT")
	var rootdir=OS.get_user_data_dir()+"/authored-mini-"+str(Time.get_ticks_usec())
	var maps="[41]\nFile=map/map/same.dmap\n[42]\nFile=map/map/same.dmap\n[50]\nFile=map/map/other.dmap\n[61]\nFile=map/map/duplicate.dmap\n[62]\nFile=map/map/single.dmap\n"
	var mini="[41]\nFrameAmount=1\nFrame0=data/minimap/reference.tga\n[42]\nFrameAmount=1\nFrame0=data/minimap/other.jpg\n[50]\nFrameAmount=1\nFrame0=c3/body/1.dds\n[61]\nFrameAmount=1\nFrame0=data/minimap/duplicate.jpg\n[61]\nFrameAmount=1\nFrame0=data/minimap/duplicate.jpg\n[62]\nFrameAmount=1\nFrame0=data/minimap/one.jpg\n"
	write(rootdir+"/ini/GameMap.dat",maps);write(rootdir+"/ani/MiniMap.Ani",mini)
	write(rootdir+"/data/minimap/one.jpg","fake-only-check-existence")
	write(rootdir+"/data/minimap/same.jpg","must-never-be-chosen")
	var r=Reader.new();r.open(rootdir);var b=r.memo_minimap
	ck(b.binding(r,"same").state=="no_unanimous_domain_image","shared map no default")
	ck(b.binding(r,"same","41").state=="missing_declared_frame" and b.binding(r,"same","41").relative.ends_with("reference.tga"),"exact TGA, no same-stem substitute")
	ck(b.binding(r,"single").path.ends_with("one.jpg") and b.binding(r,"single").resolution=="all_mapped_domains_agree","unanimous original binding")
	ck(b.binding(r,"same","50").state=="wrong_domain","wrong shared domain")
	ck(b.binding(r,"other","50").path=="","model placeholder never a map")
	ck(b.binding(r,"duplicate","61").path=="","duplicate section rejected")
	if src!="":
		r=Reader.new();r.open(src);b=r.memo_minimap
		var city=b.binding(r,"centercity03","1000");ck(city.relative=="data/minimap/centercity03.tga" and city.state=="local_original_frame" and r.decode_image(city.path).get_size()==Vector2i(450,248),"real exact city TGA even though a different JPEG exists")
		ck(r.locate("data/minimap/centercity03.jpg")!="","real actual distinct JPEG exists")
		var bam=b.binding(r,"bamboo","202");ck(bam.path!="" and r.decode_image(bam.path).get_size()==Vector2i(450,188),"real bamboo pixels decoded")
		ck(b.binding(r,"hou-pk01","10305").path!="" and r.decode_image(b.binding(r,"hou-pk01","10305").path).get_width()==450,"real arena pixels")
		ck(b.binding(r,"doa01","11237").relative=="data/minimap/doa01.jpg","real gate declared image is not a floor")
		ck(b.binding(r,"doa01","11238").state=="wrong_domain","real return map isolation")
		var book=preload("res://app/map_browser.gd").new();root.add_child(book);book.setup(src);book.present.button_pressed=false;book.search.text="centercity03";book.search.text_changed.emit("centercity03");ck(book.selected=="centercity03" and book.enter.disabled and book.verify.disabled,"missing city DMAP blocks walk not image")
		book.preview.pressed.emit();ck(book.preview_box.visible and book.preview_image.texture!=null and book.preview_image.texture.get_size()==Vector2(450,248) and book.preview_text.text.contains(".tga") and book.preview_select.item_count==1,"actual 1000/9000 same original 450×248 TGA")
		for _frame in 4:await process_frame
		var box=book.preview_box
		print("MINI_GEOMETRY root ",root.size," popup ",box.size,"@",box.position," image ",book.preview_image.get_global_rect()," label ",book.preview_text.get_global_rect()," viewport ",box.get_visible_rect())
		ck(box.size.y<=430 and book.preview_image.get_global_rect().end.y<=box.size.y and book.preview_text.get_global_rect().end.y<=box.size.y,"entire texture and label fit in popup after layout")
		book.preview_box.hide();ck(book.enter.disabled and book.viewer==null and book.catalog.probes==0,"preview does not create a world, verify terrain or grant a warp");book.free()
	print("MAP_MINI ",JSON.stringify({"passed":n-errors.size(),"total":n,"errors":errors}));quit(1 if errors.size() else 0)
