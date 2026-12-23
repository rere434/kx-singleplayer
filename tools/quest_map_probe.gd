extends SceneTree
## Diagnostic only: public-format loose maps, actual existing Godot terrain reader.
## Request contains physical map IDs and source points (not executable commands).
const Reader=preload("res://world/source_reader.gd")
const Terrain=preload("res://world/map_terrain_check.gd")
const Travel=preload("res://game/local_travel.gd")
func _initialize():call_deferred("run")
func run():
	var opts={}
	for a in OS.get_cmdline_user_args():
		var k=a.find("=")
		if k>0:opts[a.left(k)]=a.substr(k+1)
	var source=str(opts.get("--source",""));var extra=str(opts.get("--supplement",""));var request=str(opts.get("--request",""))
	if source=="" or request=="":quit(2);return
	var f=FileAccess.open(request,FileAccess.READ)
	if not f or f.get_length()>4*1024*1024:quit(2);return
	var asks=JSON.parse_string(f.get_as_text());f.close()
	if not asks is Dictionary or asks.size()>128:quit(2);return
	var r=Reader.new();r.open(source,extra);var result={}
	for id in asks:
		if not r.valid_stem(id) or not asks[id] is Array or asks[id].size()>6000:quit(2);return
		var terrain=Terrain.new();terrain.begin(r,id)
		while terrain.phase=="checking":terrain.step(256,100000)
		var d={"phase":terrain.phase,"reason":terrain.why,"raw_present":r.locate("map/map/"+id+".dmap")!="","references":terrain.total,"present":terrain.present,"decoded_distinct":terrain.decoded,"summary":terrain.summary,"point_checks":{}}
		for p in asks[id]:
			if not p is Array or p.size()!=2 or not (p[0] is int or p[0] is float) or not (p[1] is int or p[1] is float) or p[0]!=floor(p[0]) or p[1]!=floor(p[1]) or p[0]<0 or p[1]<0 or p[0]>8191 or p[1]>8191:quit(2);return
			var dest=Vector2i(int(p[0]),int(p[1]));var key="%d,%d"%[dest.x,dest.y]
			d.point_checks[key]=terrain.phase=="ready" and not Travel.path(terrain.raw,terrain.start,dest).is_empty()
		result[id]=d;r.clear_textures()
	print("QUEST_MAP_PROBE ",JSON.stringify(result));quit(0)
