extends RefCounted
## Read only the typed, bounded object sequence. Never search arbitrary bytes for a WAV path.
const WIDTH={4:424,15:280,19:100}
static func read(t:PackedByteArray)->Dictionary:
	var out={"status":"unknown_object_layout","cues":[],"types":{}}
	if t.size()<12 or t.decode_u32(0)!=0:return out
	var n=t.decode_u32(4)
	if n>30000:return out
	var p=8;var cues=[];var counts={}
	for _i in n:
		if p+4>t.size():return out
		var k=t.decode_u32(p)
		if not WIDTH.has(k) or p+int(WIDTH[k])>t.size():return out
		counts[str(k)]=int(counts.get(str(k),0))+1
		if k==15:
			var stop=t.find(0,p+4)
			if stop<=p+4 or stop>=p+264:return out
			for j in range(p+4,stop):
				if t[j]<32 or t[j]>126:return out
			var rel=t.slice(p+4,stop).get_string_from_ascii().replace("\\","/").to_lower()
			if not rel.begins_with("sound/") or rel.count("/")!=1 or not rel.ends_with("-loop.wav") or rel.contains("..") or rel.contains(":"):return out
			if cues.size()>=128:return out
			cues.append({"file":rel,"raw_xy":[t.decode_s32(p+264),t.decode_s32(p+268)],"raw_tail":[t.decode_s32(p+272),t.decode_s32(p+276)]})
		p+=int(WIDTH[k])
	if p+4>t.size() or t.decode_u32(p)>4096:return out
	out.status="typed";out.cues=cues;out.types=counts;return out
