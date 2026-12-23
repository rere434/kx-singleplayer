extends RefCounted
## Small, read-only reader for the ordinary MAXFILE C3 00001 family.
## No archive, key or network support. Paths are provided by the owner.
const LIMIT := 32000000

static func chunks(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 24 or file.get_length() > LIMIT:
		return []
	var b := file.get_buffer(file.get_length())
	if b.slice(0,16).get_string_from_ascii() != "MAXFILE C3 00001": return []
	var out := []
	var p := 16
	while p + 8 <= b.size():
		var count := b.decode_u32(p+4)
		if count > b.size() - p - 8: return []
		out.append([b.slice(p,p+4).get_string_from_ascii(), b.slice(p+8,p+8+count)])
		p += 8 + count
	return out if p == b.size() else []

static func name_of(b: PackedByteArray) -> String:
	if b.size() < 8: return ""
	var n := b.decode_u32(0)
	if n > 256 or n+4 > b.size(): return ""
	return b.slice(4,4+n).get_string_from_ascii()

static func v3(b: PackedByteArray,p: int)->Vector3:
	return Vector3(b.decode_float(p),b.decode_float(p+4),b.decode_float(p+8))

static func mesh_body(b: PackedByteArray,stride:int=40) -> Dictionary:
	if b.size()<4 or not stride in [40,52]:return {}
	var off := 4+b.decode_u32(0)
	if off+12 > b.size(): return {}
	# Both opaque and alpha batches are in one vertex/index space.
	var nv := b.decode_u32(off+4) + b.decode_u32(off+8)
	off += 12
	if nv < 1 or nv > 65535 or off + stride*nv + 8 > b.size(): return {}
	var pos := PackedVector3Array()
	var uv := PackedVector2Array()
	var ids := PackedInt32Array()
	var wt := PackedFloat32Array()
	var max_bone := 0
	pos.resize(nv); uv.resize(nv); ids.resize(nv*2); wt.resize(nv*2)
	for i in nv:
		pos[i] = v3(b,off)
		uv[i] = Vector2(b.decode_float(off+12),b.decode_float(off+16))
		var a := b.decode_u32(off+24); var c := b.decode_u32(off+28)
		var w0 := b.decode_float(off+32); var w1 := b.decode_float(off+36)
		if not pos[i].is_finite() or not uv[i].is_finite() or not is_finite(w0) or not is_finite(w1) or a >= 512 or (w1>0.000001 and c>=512): return {}
		ids[2*i] = a; ids[2*i+1] = c if w1>0.000001 else a
		wt[2*i] = w0 if w1>0.000001 else 1.0
		wt[2*i+1] = w1 if w1>0.000001 else 0.0
		max_bone = maxi(max_bone,maxi(ids[2*i],ids[2*i+1]))
		off+=stride
	var nt := b.decode_u32(off)+b.decode_u32(off+4)
	off+=8
	if nt<1 or nt>400000 or off+nt*6>b.size(): return {}
	var idx:=PackedInt32Array(); idx.resize(nt*3)
	for i in idx.size():
		idx[i]=b.decode_u16(off+i*2)
		if idx[i]>=nv: return {}
	return {"pos":pos,"uv":uv,"ids":ids,"weights":wt,"index":idx,"max_bone":max_bone}

static func layout(path: String) -> Dictionary:
	var names := PackedStringArray()
	var motions := []
	var body: Dictionary = {}
	for chunk in chunks(path):
		var b: PackedByteArray=chunk[1]
		if chunk[0] in ["PHY4","PHY ","PHY"]:
			var n:=name_of(b)
			names.append(n)
			if n=="v_body" and chunk[0]=="PHY4":
				body=mesh_body(b)
		elif chunk[0]=="MOTI": motions.append(b)
	if motions.is_empty(): return {}
	return {"names":names,"motions":motions,"body":body}

static func block_for(data:Dictionary,name:String,slot:int,expected:int) -> Dictionary:
	if data.is_empty(): return {}
	var names:PackedStringArray=data.names
	var idx:int=names.find(name) if not names.is_empty() else slot
	if idx<0 or idx>=data.motions.size(): return {}
	var b:PackedByteArray=data.motions[idx]
	if b.size()<16:return {}
	var bones:=b.decode_u32(0);var frames:=b.decode_u32(4)
	if bones<1 or bones>512 or (expected>0 and expected!=bones) or frames<1 or frames>10000:return {}
	var kind:=b.slice(8,12).get_string_from_ascii();var k:=b.decode_u32(12)
	var stride:int={"ZKEY":28,"XKEY":48,"KKEY":64}.get(kind,0)
	if stride==0 or k<1 or k>4096:return {}
	var ib:=4 if kind=="KKEY" else 2
	var rowsize:=ib+bones*stride
	if 16+k*rowsize>b.size():return {}
	var fs:=PackedInt32Array()
	for j in k:
		var at:=16+j*rowsize
		var f:=b.decode_u32(at) if ib==4 else b.decode_u16(at)
		if f>=frames or (j>0 and f<fs[-1]):return {}
		fs.append(f)
	return {"buf":b,"kind":kind,"nb":bones,"frames":frames,"keys":fs,"ib":ib,"stride":stride,"rowsize":rowsize,"decoded":{}}

static func transform_for(b:PackedByteArray,p:int,kind:String)->Transform3D:
	if kind=="ZKEY":
		var q:=Quaternion(b.decode_float(p),b.decode_float(p+4),b.decode_float(p+8),b.decode_float(p+12))
		return Transform3D(Basis(q.normalized()) if q.length_squared()>0.000001 else Basis.IDENTITY,v3(b,p+16))
	var step:=12 if kind=="XKEY" else 16
	return Transform3D(Basis(v3(b,p),v3(b,p+step),v3(b,p+2*step)),v3(b,p+3*step))

static func key_mats(m:Dictionary,k:int)->Array:
	var cached:Dictionary=m.decoded
	if cached.has(k):return cached[k]
	var p:int=16+k*m.rowsize+m.ib
	var a: Array=[]
	for j in int(m.nb):
		a.append(transform_for(m.buf,p+j*m.stride,m.kind))
	# Limit decoded data per clip; full source frames remain compressed in memory.
	if cached.size()>=4:cached.erase(cached.keys()[0])
	cached[k]=a
	return a

static func at_frame(m:Dictionary,frame:int)->Array:
	var keys:PackedInt32Array=m.keys
	var hi:=keys.bsearch(frame)
	if hi==0:return key_mats(m,0)
	if hi>=keys.size():return key_mats(m,keys.size()-1)
	if keys[hi]==frame:return key_mats(m,hi)
	var weight:=float(frame-keys[hi-1])/float(keys[hi]-keys[hi-1])
	var left:=key_mats(m,hi-1);var right:=key_mats(m,hi)
	var a:Array=[]
	for i in left.size():
		var l:Transform3D=left[i];var r:Transform3D=right[i]
		# Matrix axes are row-vector source basis columns after transposition.
		a.append(Transform3D(Basis(l.basis.x.lerp(r.basis.x,weight),l.basis.y.lerp(r.basis.y,weight),l.basis.z.lerp(r.basis.z,weight)),l.origin.lerp(r.origin,weight)))
	return a

static func skinned(mesh:Dictionary,mats:Array)->PackedVector3Array:
	var pos:PackedVector3Array=mesh.pos;var ids:PackedInt32Array=mesh.ids;var ws:PackedFloat32Array=mesh.weights
	var out:=PackedVector3Array();out.resize(pos.size())
	for i in pos.size():
		var v:=pos[i];var j:=i*2;var m0:Transform3D=mats[ids[j]]
		var p:=m0*v
		if ws[j+1]>0.000001:
			var m1:Transform3D=mats[ids[j+1]]
			p=p*ws[j]+(m1*v)*ws[j+1]
		# Source stands towards negative Z. Rotation, not reflection.
		out[i]=Vector3(p.x,-p.z,p.y)
	return out
