extends SceneTree
## Independent existing original C3Reader matrices for actual XKEY/ZKEY/KKEY
## source samples. No effect media or motion generated.
const R=preload("res://units/c3_reader.gd")
func _initialize():run.call_deferred()
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func run():
	var out=[]
	for path in OS.get_cmdline_user_args():
		var chunks=R.chunks(path);var lookup=R.layout(path)
		if chunks.is_empty() or lookup.is_empty():quit(2);return
		for i in range(lookup.motions.size()):
			var names=lookup.names;var name_=str(names[i]) if i<names.size() else ""
			var m=R.block_for(lookup,name_,i,0)
			if m.is_empty():quit(3);return
			var frames=[0,int(m.frames/2),int(m.frames)-1]
			var unique={}
			for frame in frames:unique[frame]=true
			var sample={};var mesh={};var skinned={}
			if i==0:
				for chunk in chunks:
					if chunk[0]=="PHY4":
						mesh=R.mesh_body(chunk[1]);break
			for f in unique:
				var mats=R.at_frame(m,int(f));var b={}
				for bone in [0,int(m.nb/2),int(m.nb)-1]:
					var t:Transform3D=mats[bone]
					b[str(bone)]=[vec(t.basis.x),vec(t.basis.y),vec(t.basis.z),vec(t.origin)]
				sample[str(f)]=b
				if not mesh.is_empty() and int(mesh.max_bone)<int(m.nb):
					var pos=R.skinned(mesh,mats);var skin={}
					var indices=[0,int(pos.size()/2),pos.size()-1]
					for v in range(pos.size()):
						if mesh.weights[2*v+1]>0.000001:indices.append(v);break
					for v in indices:skin[str(v)]=vec(pos[v])
					skinned[str(f)]=skin
			out.append({"path":path,"motion_index":i,"kind":m.kind,"frames":m.frames,"bones":m.nb,"keys":Array(m.keys),"sample":sample,"skinned":skinned})
			break
	print("NATIVE_MOTION_REFERENCE ",JSON.stringify(out))
	quit()
