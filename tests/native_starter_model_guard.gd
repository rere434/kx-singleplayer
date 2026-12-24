extends SceneTree
const Native=preload("res://units/native_starter_models.gd")
const Reader=preload("res://units/c3_reader.gd")
const Local=preload("res://runtime/local_path.gd")
var errors:Array=[];var passed=0;var actual:Array=[]
func ck(b:bool,s:String):
	if b:passed+=1
	else:errors.append(s)
func _initialize():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2:quit(2);return
	for look in Native.SPEC:
		var spec=Native.SPEC[look];var p=Native.source_plan(a[0],look)
		ck(p.ok and p.get("type_id")==spec.type and p.get("base","")=="c3/monster/"+look+"/"+look+"000000" and p.get("files",{}).size()==8 and p.get("optional",{}).size()==1,"real 5670 role and dual look exact "+look+" "+str(p))
		if not p.ok:continue
		# Cloud can have no exact starter body; this is a negative assertion,
		# not a fabricated copy of the older models into a starter directory.
		if Local.file(a[0],p.files.body)=="":
			var v=Native.verify_native(a[0],look)
			ck(not v.ok and p.files.body in v.missing and v.actions.is_empty(),"missing exact source does not borrow 1.c3 "+look)
	var cases={"croc_278":[9,104,0],"bobo_280":[16,61,0],"cat_294":[10,110,0],"hero_291":[13,85,12],"lamp_296":[9,92,8],"mage_283":[9,25,0]}
	for folder in cases:
		var expected=cases[folder]
		var dir=String(a[1]).path_join(folder).path_join("c3")
		var body=Native.inspect_body(dir.path_join("6.c3"),dir.path_join("6.dds"),expected[0],expected[1])
		ck(body.ok and body.get("slot",-1)==expected[2] and body.get("nodes",[]).size()==expected[0],"actual source slot layout "+folder+" "+str(body.get("message","")))
		if not body.ok:continue
		var helpers=0
		for n in body.nodes:
			if n.name!="v_body" and n.bones==1:helpers+=1
		ck(helpers==expected[0]-1,"actual helper tracks are one bone, not repeated full skeleton "+folder)
		var row={"source":folder,"slots":expected[0],"body_slot":body.slot,"bones":body.bones,"vertices":body.vertices,"actions":{},"rejected":[]}
		var d=DirAccess.open(dir)
		for file in d.get_files():
			if file.get_extension()!="c3" or file=="6.c3":continue
			var m=Native.inspect_action(body,dir.path_join(file))
			ck(m.ok==(folder!="mage_283"),"actual complete action tracks "+folder+"/"+file+" "+str(m.get("message","")))
			if m.ok:
				# Real Godot mesh and original DDS, not just a file/header match.
				var arrays=[];arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX]=Reader.skinned(body.body,Reader.at_frame(m.motion,int(m.frames/2)))
				arrays[Mesh.ARRAY_TEX_UV]=body.body.uv;arrays[Mesh.ARRAY_INDEX]=body.body.index
				var geom=ArrayMesh.new();geom.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				var box=geom.get_aabb()
				var valid=geom.get_surface_count()==1 and geom.surface_get_array_len(0)==body.vertices and box.position.is_finite() and box.size.is_finite() and box.size.length()>0.
				ck(valid,"real C3 skinned mesh reaches Godot ArrayMesh "+folder+"/"+file)
				var mat=StandardMaterial3D.new();mat.albedo_texture=ImageTexture.create_from_image(body.image)
				ck(mat.albedo_texture!=null and mat.albedo_texture.get_width()==body.texture_px.x,"same original DDS texture "+folder+"/"+file)
				row.actions[file]={"frames":m.frames,"kind":m.kind,"godot_mesh":valid}
			else:row.rejected.append(file)
		ck(not Native.inspect_action(body,dir.path_join("does-not-exist.c3")).ok,"missing source remains blocked "+folder)
		ck(not Native.inspect_body(dir.path_join("6.c3"),dir.path_join("6.dds"),expected[0]+1,expected[1]).ok,"wrong original count refuses "+folder)
		ck(not Native.inspect_body(dir.path_join("6.c3"),dir.path_join("6.dds"),expected[0],expected[1]+1).ok,"wrong original bones refuses "+folder)
		actual.append(row)
	print("NATIVE_STARTER_MODEL_GUARD "+JSON.stringify({"passed":passed,"errors":errors,"actual_old_example_only":actual}))
	quit(0 if errors.is_empty() else 1)
