extends SceneTree
## Offline numeric/appearance diagnostic. The PNG is a CPU projection of live engine mesh data,
## not a screenshot. Provide an explicit private destination OUTSIDE the source repository.
const Avatar = preload("res://units/unit_avatar.gd")
const SIDE=256
func _initialize()->void:
	run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2:print("Usage: -- DATA PRIVATE_OUTPUT.png");quit(2);return
	var output:String=ProjectSettings.globalize_path(args[1]).simplify_path()
	if not output.is_absolute_path() or output.begins_with(ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/")+"/"):
		push_error("Use an output outside the source checkout");quit(2);return
	var sheet:=Image.create_empty(SIDE*6,SIDE*2,false,Image.FORMAT_RGBA8)
	var resources:=["player_0001","player_0003","monster_101","monster_146","monster_469","monster_470"]
	var coverage:=[]
	for j in resources.size():
		var av:=Avatar.new();root.add_child(av);av.playing=false
		if not av.configure(args[0],resources[j]):print(av.last_error);quit(1);return
		for row in 2:
			if row==1:av.set_action("attack");av.inspect_frame(maxi(1,int(av._active.frames*0.5)))
			var image:=raster(av,args[0]);coverage.append(str(image.get_used_rect()))
			sheet.blit_rect(image,Rect2i(0,0,SIDE,SIDE),Vector2i(j*SIDE,row*SIDE))
		av.free()
	print(JSON.stringify({"capture":"independent CPU rasterizer of actual projected Godot mesh / DDS, not GPU","visible":coverage,"out":output}))
	quit(0 if sheet.save_png(output)==OK else 1)

func raster(av:Node2D,base:String)->Image:
	var img:=Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	var depths:=PackedFloat32Array();depths.resize(SIDE*SIDE);depths.fill(-INF)
	var cam:Camera3D=av._camera
	for part in av._parts:
		var texture:=Image.new()
		if texture.load_dds_from_buffer(FileAccess.get_file_as_bytes(base.path_join(part.src+".dds")))!=OK:continue
		if texture.is_compressed():texture.decompress()
		var positions:PackedVector3Array=part.posed;var projected:=PackedVector3Array()
		for p in positions:
			var rel:=cam.to_local(p)
			projected.append(Vector3(SIDE*(.5+rel.x/cam.size),SIDE*(.5-rel.y/cam.size),rel.z))
		var idx:PackedInt32Array=part.mesh.index;var uvs:PackedVector2Array=part.mesh.uv
		for k in range(0,idx.size(),3):
			var a:=projected[idx[k]];var b:=projected[idx[k+1]];var c:=projected[idx[k+2]]
			var AB:=b-a;var AC:=c-a
			var area:=AB.x*AC.y-AC.x*AB.y
			if absf(area)<.0001:continue
			var xmin:=maxi(0,floori(minf(a.x,minf(b.x,c.x))));var xmax:=mini(SIDE-1,ceili(maxf(a.x,maxf(b.x,c.x))))
			var ymin:=maxi(0,floori(minf(a.y,minf(b.y,c.y))));var ymax:=mini(SIDE-1,ceili(maxf(a.y,maxf(b.y,c.y))))
			var ta:=uvs[idx[k]];var tb:=uvs[idx[k+1]];var tc:=uvs[idx[k+2]]
			for y in range(ymin,ymax+1):
				for x in range(xmin,xmax+1):
					var px:=x+0.5-a.x;var py:=y+0.5-a.y
					var w1:=(px*AC.y-py*AC.x)/area;var w2:=(py*AB.x-px*AB.y)/area;var w0:=1.-w1-w2
					if minf(w0,minf(w1,w2))<0.:continue
					var z:=w0*a.z+w1*b.z+w2*c.z;var off:=x+y*SIDE
					if z<=depths[off]:continue
					var uv:=w0*ta+w1*tb+w2*tc
					var tex:Color=texture.get_pixel(floori(fposmod(uv.x,1.)*texture.get_width()),floori(fposmod(uv.y,1.)*texture.get_height()))
					if tex.a<.24:continue
					depths[off]=z;img.set_pixel(x,y,tex)
	return img
