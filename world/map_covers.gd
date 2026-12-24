extends RefCounted
## Closed frame lists for exact [ANI section] names. Never infer DDS from the section suffix.
var paths={}
var loaded={}
var active=[]
var audit={}
var px=0
var registration=preload("res://world/map_cover_registration.gd").new()
const LIMIT_FRAMES=64
const PIXEL_BUDGET=16*1024*1024
func parse(r,rel:String)->Dictionary:
	if paths.has(rel):return paths[rel]
	var rows={};var bad={};var key="";var sec={}
	for raw in r._bytes(rel,16*1024*1024).get_string_from_ascii().split("\n",false):
		var line=raw.strip_edges().to_lower()
		if line.begins_with("["):
			if not line.ends_with("]"):key="";continue
			key=line.substr(1,line.length()-2);sec={}
			if rows.has(key):bad[key]=true
			rows[key]=sec
		elif key!="" and line.begins_with("frame"):
			var eq=line.find("=")
			if eq<6:bad[key]=true;continue
			var k=line.left(eq).strip_edges();var val=line.substr(eq+1).strip_edges().replace("\\","/")
			if sec.has(k):bad[key]=true
			sec[k]=val
	for k in bad:rows.erase(k)
	paths[rel]=rows;return rows
func refs(r,item:Dictionary)->Dictionary:
	var sec=parse(r,item.ani).get(item.key,{})
	if not sec is Dictionary:return {}
	var raw=str(sec.get("frameamount",""));var n=int(raw)
	if not raw.is_valid_int() or str(n)!=raw or n<1 or n>LIMIT_FRAMES or sec.size()!=n+1:return {}
	var frames=[]
	for i in n:
		var rel=str(sec.get("frame"+str(i),""))
		if not r._safe(rel) or not rel.begins_with("data/") or not(rel.get_extension() in ["dds","png","tga","jpg","jpeg"]):return {}
		frames.append(rel)
	return {"frames":frames}
func reset()->void:paths.clear();loaded.clear();active.clear();px=0;audit={"drawn":0,"animated":0,"missing_first":0,"partial":0,"invalid_ani":0}
func strip(r,item:Dictionary)->Dictionary:
	var tag=item.ani+"|"+item.key
	if loaded.has(tag):return loaded[tag]
	var def={"frames":item.source_frames} if item.has("source_frames") else refs(r,item);var ret={"state":"invalid_ani","textures":[],"frames":[]}
	if def.is_empty():loaded[tag]=ret;return ret
	ret.frames=def.frames
	for i in def.frames.size():
		var p=r.locate(def.frames[i]);var s:Texture2D=r.texture(p) if p!="" else null
		if not s:
			ret.state="missing_first" if i==0 else "partial";break
		var size=s.get_width()*s.get_height()
		if i>0 and (px+size>PIXEL_BUDGET or s.get_size()!=ret.textures[0].get_size()):ret.state="partial";break
		ret.textures.append(s)
		if i>0:px+=size
	if ret.textures.size()==def.frames.size():ret.state="ready"
	elif ret.textures.size()>1:ret.textures.resize(1)
	loaded[tag]=ret;return ret
func attach(r,item:Dictionary,layer:Node,position:Vector2,base:Dictionary={})->void:
	var v=strip(r,item)
	if v.state!="ready":audit[v.state]+=1
	if v.textures.is_empty():return
	var s=Sprite2D.new();s.centered=false;s.texture=v.textures[0];s.position=position;s.offset=-Vector2(item.pivot)
	var adjustment=registration.check(r,item,position,base)
	if not adjustment.is_empty():s.offset.y+=int(adjustment.offset_y);s.set_meta("original_ground_registration",adjustment)
	s.set_meta("map_record",item.record);s.set_meta("origin_binding",item.ani+" ["+item.key+"]");layer.add_child(s);audit.drawn+=1
	if v.state=="ready" and v.textures.size()>1 and item.interval>=16 and item.interval<=2000:
		active.append({"sprite":s,"strip":v.textures,"period":item.interval,"last":0});audit.animated+=1
func step(elapsed:float)->void:
	for v in active:
		var n=int(elapsed*1000/maxi(1,v.period))%v.strip.size()
		if n!=v.last and is_instance_valid(v.sprite):v.sprite.texture=v.strip[n];v.last=n
