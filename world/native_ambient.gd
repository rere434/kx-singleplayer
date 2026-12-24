extends Node
## Exact type-15 map loop. Raw point, range and gain are NOT interpreted as original playback maths.
const CFG="res://rules/map_ambient.json"
const PATCH="user://map_ambient.local.json"
var w
var voice:AudioStreamPlayer
var status:Dictionary={}
var last_map=""
static func json_file(path:String):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>8192:return null
	return JSON.parse_string(f.get_as_text())
static func cfg()->Dictionary:
	var v=json_file(CFG)
	if not v is Dictionary or v.get("schema")!="kx.map-ambient/1":return {}
	if FileAccess.file_exists(PATCH):
		var o=json_file(PATCH)
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","local_gain_db"]:return {}
			v[k]=o[k]
	var g=v.get("local_gain_db")
	return v if v.size()==3 and v.get("enabled") is bool and (g is float or g is int) and is_finite(g) and g>=-80 and g<=0 else {}
static func pcm(file:String)->Dictionary:
	if file=="":return {}
	var f=FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()<44 or f.get_length()>16*1024*1024:return {}
	var b=f.get_buffer(f.get_length());f.close()
	if b.slice(0,4).get_string_from_ascii()!="RIFF" or b.slice(8,12).get_string_from_ascii()!="WAVE" or b.decode_u32(4)+8!=b.size():return {}
	var p=12;var chans=0;var bits=0;var hz=0;var align=0;var count=-1
	while p+8<=b.size():
		var kind=b.slice(p,p+4).get_string_from_ascii();var n=b.decode_u32(p+4);p+=8
		if p+n>b.size():return {}
		if kind=="fmt ":
			if chans!=0 or n<16 or b.decode_u16(p)!=1:return {}
			chans=b.decode_u16(p+2);hz=b.decode_u32(p+4);bits=b.decode_u16(p+14);align=b.decode_u16(p+12)
			if chans not in [1,2] or hz<4000 or hz>192000 or bits not in [8,16] or align!=chans*(bits/8) or b.decode_u32(p+8)!=hz*align:return {}
		elif kind=="data":
			if count!=-1:return {}
			count=n
		p+=n+(n%2)
	if p!=b.size() or align==0 or count<=0 or count%align!=0:return {}
	return {"channels":chans,"frames":count/align,"hz":hz}
func setup(world)->void:
	w=world;voice=AudioStreamPlayer.new();add_child(voice);w.map_changed.connect(refresh);w.visibility_changed.connect(_visible)
	refresh(w._current_id)
func _visible()->void:
	if is_instance_valid(w):refresh(w._current_id)
func _clear()->void:
	if is_instance_valid(voice):voice.stop();voice.stream=null
func refresh(id:String)->void:
	_clear();last_map=id
	status={"map":id,"state":"silent","bound":"","source_count":0,"playing":false}
	if not is_instance_valid(w) or not w.is_visible_in_tree() or not w._m.get("external",false) or w._tour:return
	var c=cfg()
	if c.is_empty():status.state="invalid_local_settings";return
	if not c.enabled:status.state="disabled";return
	var scan=w._m.get("ambient",{})
	if scan.get("status","")!="typed":status.state="unsupported_objects";return
	var xs=scan.cues;status.source_count=xs.size()
	if xs.size()!=1:status.state="no_unique_loop";return
	status.bound=xs[0].file;status.raw_xy=xs[0].raw_xy;status.raw_tail=xs[0].raw_tail
	var file=w._s.locate(status.bound)
	if file=="":status.state="missing_original";return
	var info=pcm(file)
	if info.is_empty():status.state="invalid_or_unsupported_pcm";return
	var s=AudioStreamWAV.load_from_file(file)
	if not s or s.mix_rate!=info.hz or s.stereo!=(info.channels==2) or absf(s.get_length()*s.mix_rate-info.frames)>1.:status.state="decode_rejected";return
	s.loop_mode=AudioStreamWAV.LOOP_FORWARD;s.loop_begin=0;s.loop_end=info.frames
	voice.volume_db=c.local_gain_db;voice.stream=s;voice.play()
	status.state="local_room_loop";status.playing=voice.playing;status.frames=info.frames
func _exit_tree()->void:_clear()
