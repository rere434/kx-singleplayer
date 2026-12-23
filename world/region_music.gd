extends Node
## Read-only original region→filename binding. No fuzzy matches or ambient substitute.
const Reader=preload("res://world/source_reader.gd")
var reader=Reader.new()
var domains:Dictionary={}
var regions:Dictionary={}
var ready_source=false
var owner_world
var player:AudioStreamPlayer
var held_key=""
var expected=""
var reason=""
var queue:Array=[]
var body_tracks:Array=[]
var next_in:=0.0
var pulse:=0.0
var delay:=0.0
var current=""
var last_location=[]
var gain:float=-20.0
var enabled=true
var daylight_override=false
var section_count=0
func setup(world,source:String)->void:
	owner_world=world;reader.open(source);domains.clear();regions.clear();last_location=[];section_count=0
	var cf="user://field_music.local.json"
	if FileAccess.file_exists(cf):
		var v=JSON.parse_string(FileAccess.get_file_as_string(cf))
		if not v is Dictionary or not v.get("enabled",true) is bool or not (v.get("gain_db",-20) is int or v.get("gain_db",-20) is float) or not is_finite(float(v.get("gain_db",-20))) or not (-60<=v.get("gain_db",-20) and v.get("gain_db",-20)<=0):
			reason="本机地图音乐参数无效，未播放。";return
		for k in v:
			if k not in ["enabled","gain_db"]:reason="未知本机地图音乐参数，未播放。";return
		enabled=v.get("enabled",true);gain=float(v.get("gain_db",-20))
	if not enabled:reason="地图原曲已按本机配置关闭。";return
	player=AudioStreamPlayer.new();player.bus=preload("res://runtime/player_preferences.gd").bus_name("KXMusic");add_child(player);player.volume_db=gain;player.finished.connect(_ended)
	var tab=_ini("ini/GameMap.dat");var cues=_ini("ini/MusicRegion.ini",true)
	if tab.is_empty() or cues.is_empty():reason="原地图或区域音乐表缺失/重名。";return
	for id in tab:
		var key=str(tab[id].get("file","")).replace("\\","/").to_lower()
		if not str(id).is_valid_int() or not key.begins_with("map/map/") or key.count("/")!=2 or not key.ends_with(".dmap") or not reader._safe(key):continue
		var physical=key.get_file().get_basename()
		if not domains.has(physical):domains[physical]=[]
		domains[physical].append(id)
	for key in cues:
		var d=_region(cues[key])
		if d.is_empty():continue
		section_count+=1
		if not regions.has(d.id):regions[d.id]=[]
		regions[d.id].append(d)
	ready_source=true;pulse=0
func _ini(path:String, region_rows:=false)->Dictionary:
	var bytes=reader._bytes(path,2097152);if bytes.is_empty() or bytes.find(0)>=0:return {}
	var out={};var sec=""
	for row in bytes.get_string_from_ascii().split("\n",false):
		var l=row.strip_edges()
		if l.begins_with("[") and l.ends_with("]"):
			sec=l.substr(1,l.length()-2)
			if region_rows:
				# Section labels are not IDs: original 031 occurs twice for two distinct Mapid values.
				sec=str(out.size())
			elif out.has(sec):return {}
			out[sec]={}
		elif not sec.is_empty() and l.contains("="):
			var i=l.find("=");var k=l.left(i).strip_edges().to_lower()
			if out[sec].has(k):return {}
			out[sec][k]=l.substr(i+1).strip_edges()
	return out
func _ref(x:String)->String:
	var s=x.replace("\\","/").to_lower()
	if not reader._safe(s) or s.count("/")!=1 or not s.begins_with("music/") or not s.ends_with(".ogg"):return ""
	return s
func _region(d:Dictionary)->Dictionary:
	for k in ["mapid","bound_x","bound_y","bound_cx","bound_cy","amount","delaytime"]:
		if not str(d.get(k,"")).is_valid_int():return {}
	var xy=Vector2i(int(d.bound_x),int(d.bound_y));var sz=Vector2i(int(d.bound_cx),int(d.bound_cy));var count=int(d.amount)
	if xy.x<0 or xy.y<0 or sz.x<1 or sz.y<1 or sz.x>20000 or sz.y>20000 or count<1 or count>16 or int(d.delaytime)<0 or int(d.delaytime)>300:return {}
	var names=[];var intro=""
	for n in count:
		var ref=_ref(str(d.get("music%02d"%(n+1),"")));if ref.is_empty():return {}
		names.append(ref)
	if str(d.get("titlemusic","NULL")).to_upper()!="NULL":
		intro=_ref(str(d.titlemusic));if intro.is_empty():return {}
	return {"id":str(d.mapid),"rect":Rect2i(xy,sz),"intro":intro,"names":names,"gap":int(d.delaytime)}
func select(physical:String,logical:String,cell:Vector2i)->Dictionary:
	var ids=domains.get(physical,[])
	if not logical.is_empty():
		if logical not in ids:return {"ok":false,"reason":"逻辑地图与实体图不符。"}
		ids=[logical]
	if ids.is_empty():return {"ok":false,"reason":"无对应的逻辑地图。"}
	var same="";var chosen={}
	for id in ids:
		var one=""
		for d in regions.get(id,[]):
			if not d.rect.has_point(cell):continue
			var k=JSON.stringify([d.intro,d.names,d.gap])
			if not one.is_empty() and k!=one:return {"ok":false,"reason":"同一格多条不同原乐区，优先级未核实。"}
			one=k;chosen=d
		if one.is_empty():return {"ok":false,"reason":"没有该逻辑地图/格点的原乐区。"}
		if not same.is_empty() and same!=one:return {"ok":false,"reason":"该实体图的不同逻辑地图曲目不一致。"}
		same=one
	return {"ok":true,"cue":chosen,"key":same}
func _existing(rel:String)->bool:
	var file=reader.locate(rel);if file.is_empty():return false
	var f=FileAccess.open(file,FileAccess.READ);return f!=null and f.get_length()>=32 and f.get_length()<=64*1024*1024
func _reset()->void:
	if is_instance_valid(player):player.stop();player.stream=null
	held_key="";current="";expected="";queue.clear();body_tracks=[];delay=0;next_in=0
# Only an actually loaded exact GameMap phase OGG may temporarily take this audio channel.
func set_daylight_override(active:bool)->void:
	if active==daylight_override:return
	daylight_override=active;_reset();last_location=[]
func update(w:Dictionary)->void:
	if not ready_source or not enabled or daylight_override:return
	var xy=w.get("cell",[])
	if not w.get("external",false) or not xy is Array or xy.size()!=2:
		if held_key!="":_reset()
		last_location=[];return
	var place=[str(w.get("map","")),str(w.get("poi_domain","")),int(xy[0]),int(xy[1])]
	if last_location==place:return
	last_location=place
	var selection=select(place[0],place[1],Vector2i(place[2],place[3]))
	if not selection.ok:
		_reset();reason=selection.reason;return
	if selection.key==held_key:return
	_reset();held_key=selection.key;var cue=selection.cue;expected="、".join(cue.names);delay=float(cue.gap)
	if cue.intro!="" and _existing(cue.intro):queue.append(cue.intro)
	for name in cue.names:
		if _existing(name):body_tracks.append(name)
	queue.append_array(body_tracks)
	if queue.is_empty():reason="原曲在音乐表有记录，但本机缺少对应文件："+expected;return
	_play_next()
func _play_next()->void:
	if not is_instance_valid(player):return
	if queue.is_empty():queue=body_tracks.duplicate()
	if queue.is_empty():return
	var file=str(queue.pop_front())
	var s=AudioStreamOggVorbis.load_from_file(reader.locate(file)) if _existing(file) else null
	if s==null:reason="不能读取原曲："+file;body_tracks.clear();queue.clear();current="";return
	s.loop=false;player.stream=s;player.play();current=file;reason="本机区域原曲："+file;next_in=0
func _ended()->void:current="";next_in=maxf(.001,delay)
func _process(dt:float)->void:
	if not ready_source or not is_instance_valid(owner_world) or daylight_override:return
	pulse-=dt
	if pulse<=0:pulse=.30;update(owner_world.state())
	if next_in>0:
		next_in-=dt
		if next_in<=0:_play_next()
func _exit_tree()->void:
	if is_instance_valid(player):
		if player.finished.is_connected(_ended):player.finished.disconnect(_ended)
		player.stop();player.stream=null
