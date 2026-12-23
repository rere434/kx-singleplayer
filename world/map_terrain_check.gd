extends RefCounted
## Only the selected loose DMAP is decoded. On each step decode a small batch of distinct real textures.
var reader
var id:=""
var raw:Dictionary={}
var phase:="idle"
var why:=""
var files:Array=[]
var basefiles:Dictionary={}
var index:=0
var decoded:=0
var total:=0
var present:=0
var reached:=0
var optional:=""
var start:=Vector2i(-1,-1)
var seen_base:=false
var summary:Dictionary={}
var stamps:Dictionary={}
func _stamp(path:String)->Vector2i:
	var f=FileAccess.open(path,FileAccess.READ)
	if not f:return Vector2i(-1,-1)
	var size_bytes=f.get_length();f.close()
	return Vector2i(size_bytes,FileAccess.get_modified_time(path))
func unchanged()->bool:
	if phase!="ready":return false
	for file in stamps:
		if _stamp(file)!=stamps[file]:return false
	return true
func _stop(reason:String)->void:
	phase="failed";why=reason;raw.clear();files.clear();basefiles.clear()
func begin(r,map_id:String)->void:
	reader=r;id=map_id
	if not r.valid_stem(id):_stop("不支持的物理地图名。");return
	var path="map/map/"+id+".dmap"
	if r.locate(path).is_empty():_stop("缺 "+path+"；逻辑表或缩略图不能代替原地图。");return
	stamps[r.locate(path)]=_stamp(r.locate(path))
	var g:Dictionary=r.read_map(id)
	if g.has("error"):_stop(str(g.error));return
	if not g.get("missing_layers",[]).is_empty():_stop("缺少或不能读取原图声明的层："+str(g.missing_layers[0]));return
	var seen={}
	for lay in g.layers:
		if lay.get("ani","")=="" or r.locate(lay.ani).is_empty():_stop("缺图块索引："+str(lay.ani));return
		for rel in [lay.source,lay.ani]:
			var p=r.locate(rel);stamps[p]=_stamp(p)
		total+=int(lay.total);present+=int(lay.present)
		for k in lay.files:
			var f=str(lay.files[k])
			if f=="":
				var hint=str(lay.names.get(k,""));if why=="":why=("缺图块 "+hint if hint!="" else ("缺索引 %s [Puzzle%s] "%[lay.ani,k]))
			elif not seen.has(f):seen[f]=true;files.append(f)
	if total!=present or total<1 or files.is_empty():_stop("原分块 %d/%d。%s"%[present,total,why]);return
	var base:Dictionary=g.layers[-1]
	for f in base.files.values():
		if str(f)!="":basefiles[f]=true
	if basefiles.is_empty():_stop("原主地表没有可显示图块；不使用缩略图补地面。");return
	start=r.spawn_cell(g)
	if start.x<0:_stop("没有相邻的可走格，不能游览。");return
	raw=g;reached=int(g.walkable);optional="摆件文件 %d/%d"%[g.objects_found,g.object_refs]
	phase="checking";summary={"id":id,"cells":[g.cols,g.rows],"walkable":reached,"floor_refs":total,"unique_tiles":files.size(),"objects_referenced":g.object_refs,"objects_found":g.objects_found}
func step(budget:int=8,micros:int=3500)->void:
	if phase!="checking":return
	var timer=Time.get_ticks_usec()
	for _i in clampi(budget,1,1024):
		if index>=files.size():
			if seen_base:phase="ready";why="原地表已逐图实解，可步行。"
			else:_stop("主地表的图片没有任何可见像素，不能显示。")
			return
		var path=str(files[index]);index+=1
		var stamp=_stamp(path)
		var img:Image=reader.decode_image(path)
		if img==null:_stop("图块不能解码："+str(path.get_file())+"（%d/%d）"%[decoded,summary.unique_tiles]);return
		stamps[path]=stamp;decoded+=1
		if not seen_base and basefiles.has(path) and img.get_used_rect().has_area():seen_base=true
		if Time.get_ticks_usec()-timer>=micros:break
