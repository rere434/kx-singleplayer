extends RefCounted
## Normal 1005 object records. Parse start-to-end; no byte-pattern guesses past an unknown record.
const WIDTH={4:424,15:280,19:100}
static func field(t:PackedByteArray,at:int,n:int)->String:
	if at<0 or n<1 or at+n>t.size():return ""
	for j in range(at,at+n):
		if t[j]==0:return t.slice(at,j).get_string_from_ascii().replace("\\","/").to_lower()
		if t[j]<32 or t[j]>126:return ""
	return ""
static func read(t:PackedByteArray)->Dictionary:
	var out={"status":"unknown_object_layout","cues":[],"types":{},"covers":[],"effects":[],"invalid":[],"parsed":0,"declared":-1,"unknown_type":-1}
	if t.size()<12 or t.decode_u32(0)!=0:return out
	var n=t.decode_u32(4);out.declared=n
	if n>30000:return out
	var p=8
	for i in n:
		if p+4>t.size():return out
		var k=t.decode_u32(p)
		if not WIDTH.has(k):out.unknown_type=k;return out
		if p+int(WIDTH[k])>t.size():return out
		out.types[str(k)]=int(out.types.get(str(k),0))+1
		if k==4:
			var ani=field(t,p+4,260);var key=field(t,p+264,128)
			if ani.begins_with("ani/") and ani.ends_with(".ani") and not ani.contains("..") and not ani.contains(":") and key!="" and not key.contains("[") and not key.contains("]"):
				out.covers.append({"record":i,"ani":ani,"key":key,"at":Vector2i(t.decode_s32(p+392),t.decode_s32(p+396)),"extent":Vector2i(t.decode_s32(p+400),t.decode_s32(p+404)),"pivot":Vector2i(t.decode_s32(p+408),t.decode_s32(p+412)),"interval":t.decode_u32(p+416),"trailing":t.decode_u32(p+420)})
			else:out.invalid.append(i)
		elif k==19:
			var name=field(t,p+4,64);var v=[]
			for j in 6:v.append(t.decode_float(p+76+j*4))
			if name!="" and name.is_valid_ascii_identifier() and v.all(func(x):return is_finite(x)):
				out.effects.append({"record":i,"key":name,"xy":[t.decode_s32(p+68),t.decode_s32(p+72)],"raw6":v})
			else:out.invalid.append(i)
		elif k==15:
			var rel=field(t,p+4,260)
			if not rel.begins_with("sound/") or rel.count("/")!=1 or not rel.ends_with("-loop.wav") or rel.contains("..") or rel.contains(":") or out.cues.size()>=128:out.invalid.append(i);return out
			out.cues.append({"file":rel,"raw_xy":[t.decode_s32(p+264),t.decode_s32(p+268)],"raw_tail":[t.decode_s32(p+272),t.decode_s32(p+276)]})
		p+=int(WIDTH[k]);out.parsed+=1
	if p+4>t.size() or t.decode_u32(p)>4096:return out
	out.status="typed";return out
