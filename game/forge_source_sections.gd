extends RefCounted
## GBK is decoded only for verified section bodies / identified numeric lines.
## The Latin-1 index has one character per input byte; offsets are never UTF-8.
static func subset(raw:PackedByteArray,ids:Array,sections:bool,db)->String:
	var index=raw.get_string_from_ascii()
	if index.length()!=raw.size():return ""
	var result=PackedStringArray()
	for name in ids:
		var marker=("["+str(name)+"]") if sections else (str(name)+"=")
		var header=marker if index.begins_with(marker) else "\n"+marker
		var at=index.find(header)
		if at<0:continue
		at+=1 if header.begins_with("\n") else 0
		if index.find("\n"+marker,at+marker.length())>=0:return ""
		var end=raw.size()
		if sections:
			var trailer=index.substr(at+marker.length(),1)
			if trailer not in ["\r","\n",""]:return ""
			var stop=index.find("\n[",at+marker.length())
			if stop>=0:end=stop
		else:
			var stop=index.find("\n",at+marker.length())
			if stop>=0:end=stop
		result.append(db._decode(raw.slice(at,end),false))
	return "\n".join(result)
