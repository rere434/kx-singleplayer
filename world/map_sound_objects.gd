extends RefCounted
## Compatibility accessor for the map's independent sound channel.
static func read(t:PackedByteArray)->Dictionary:
	var d=preload("res://world/map_objects_data.gd").read(t)
	return {"status":d.status,"types":d.types,"cues":d.cues}
