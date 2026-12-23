extends RefCounted
## Ordinary client skill-icon ANI sections. Index names, not skill-ID file guessing.
const Source=preload("res://world/source_reader.gd")
var reader=Source.new()
var paths:Dictionary={}
var textures:Dictionary={}
func setup(base:String):
	paths.clear();textures.clear();reader.open(base)
	if base.is_empty():return
	var b:PackedByteArray=reader._bytes("ani/Magic.Ani",1_000_000)
	if b.is_empty() or b.find(0)>=0:return
	var id=""
	for raw in b.get_string_from_ascii().split("\n",false):
		var line=raw.strip_edges().to_lower()
		if line.begins_with("[") and line.ends_with("]"):
			id=line.substr(1,line.length()-2)
			if not id.is_valid_int() or id.length()>10:id=""
		elif not id.is_empty() and line.length()>7 and line.left(7) in ["frame0=","frame1=","frame2="]:
			var key=id+":"+line.substr(5,1);var rel=line.substr(7).strip_edges().replace("\\","/")
			if paths.has(key):paths[key]="";continue # ambiguous duplicate definitions fail closed
			if rel.begins_with("data/magic/") and rel.count("/")==2 and rel.ends_with(".dds") and reader._safe(rel):paths[key]=rel
func lookup(id:String,frame:int)->Texture2D:
	var key=id+":"+str(frame)
	if textures.has(key):return textures[key]
	var rel=str(paths.get(key,""));var tex:Texture2D
	if not rel.is_empty():
		var p=reader.locate(rel)
		if not p.is_empty() and FileAccess.get_size(p)<=2_097_152:tex=reader.texture(p)
	textures[key]=tex;return tex
