extends RefCounted
## Original positive map permission and exact jump motion/voice binding. Distance, frame pace and obstacle policy remain local.
const L=preload("res://world/daylight_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const CFG="res://rules/native_jump.json"
const LOCAL="user://native_jump.local.json"
const MOTION=130
var reader
var settings={}
var maps={}
var gates={}
var events={}
var sounds={}
var curves={}
var ranks={}
var why=""
var root=""
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.native-jump/1":return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if not b.has(k) or k=="schema":return {}
			b[k]=o[k]
	for k in ["enabled","sound_enabled","require_visible_tiles"]:
		if not b.get(k) is bool:return {}
	# Ground proof is non-optional: changing this key cannot permit missing terrain.
	if not b.require_visible_tiles:return {}
	for v in [["max_cells",1,8],["animation_fps",12,60],["missing_prop_radius",0,2]]:
		if not Role._exact_int(b.get(v[0]),v[1],v[2]):return {}
		b[v[0]]=int(b[v[0]])
	var gain=b.get("sound_gain_db")
	if not (gain is int or gain is float) or not is_finite(float(gain)) or gain< -60 or gain>0:return {}
	return b
func no(s:String)->Dictionary:return {"ok":false,"message":s}
func fail(s:String)->bool:why=s;return false
func open(source:String)->bool:
	root=source;settings=config();maps={};gates={};events={};sounds={};curves={};ranks={}
	if settings.is_empty() or not settings.enabled:return fail("本机跳跃参数无效或已关闭。")
	var reader_helper=L.new();reader=reader_helper.reader;reader.open(source)
	var tab=reader_helper.ini("ini/GameMap.dat")
	if tab.is_empty():return fail("缺原地图跳跃许可字段。")
	for id in tab:
		var row=tab[id];var stem=reader_helper.map_stem(str(row.get("file","")))
		if stem=="" or not str(id).is_valid_int():continue
		if not maps.has(stem):maps[stem]=[]
		maps[stem].append(id)
		var raw=str(row.get("jump",""))
		if raw.is_valid_int() and str(int(raw))==raw and int(raw)>=0 and int(raw)<=10000:gates[id]=int(raw)
	var event_bytes=reader._bytes("ini/ActionSound.ini",2*1024*1024)
	var invalid={}
	for ln in event_bytes.get_string_from_ascii().split("\n",false):
		var a=ln.strip_edges().split("=",true,1)
		if a.size()!=2:continue
		var key=a[0].to_lower()
		if not key in ["0001.999.0130","0003.999.0130"]:continue
		if events.has(key):invalid[key]=true
		events[key]=a[1].strip_edges().to_lower()
	for key in invalid:events.erase(key)
	# Actual source M_Jump links action130 to jump, rather than trusting filename guessing.
	for key in events.keys():
		if events[key]!="sound/m_jump":events.erase(key)
	if events.is_empty():return fail("未核实际人物原跳跃动作音事件。")
	var soundrows=reader_helper.ini("ini/SoundRes.ini",true)
	for key in soundrows:
		var v=reader_helper.sound_ref(str(soundrows[key].get("sound","")))
		if v.ends_with(".wav"):sounds[key]=v
	curves=reader_helper.ini("ini/ActionCtrl.ini")
	var skillbytes=reader._bytes("ini/LivingSkillType.ini",2*1024*1024)
	for ln in skillbytes.get_string_from_ascii().split("\n",false):
		var a=ln.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()>1 and a[0].is_valid_int() and int(a[0])>=1000101 and int(a[0])<=1000109 and not ranks.has(a[0]):ranks[a[0]]=Array(a)
	why="原地图许可与原跳跃动作事件已核；格数和动画播放节拍为本机规则。"
	return not gates.is_empty()
func binding(w:Dictionary)->Dictionary:
	if not w.get("external",false) or w.get("tour",false):return no("仅原正式地图可跳。")
	var ids=maps.get(str(w.map),[]);var known=str(w.get("known_travel_domain",""))
	if ids.is_empty():return no("原地景无跳跃许可记录。")
	if known!="":
		if not known in ids or not gates.has(known):return no("明确到达域未与原跳跃表一致。")
		return {"ok":true,"allowed":gates[known]>0,"domains":[known],"raw":[gates[known]],"domain":known}
	var allow=-1;var raw=[]
	for id in ids:
		if not gates.has(id):return no("同地景有无法核实的跳跃字段。")
		var value=int(gates[id]);var this_allow=1 if value>0 else 0
		if allow>=0 and allow!=this_allow:return no("同地景原域存在允许和禁跳，须从明确原入口进入。")
		allow=this_allow;raw.append(value)
	return {"ok":true,"allowed":allow==1,"domains":ids.duplicate(),"raw":raw,"domain":""}
func action(avatar)->Dictionary:
	if not is_instance_valid(avatar) or not avatar.unit_id in ["player_0001","player_0003"]:return no("当前没有真实源人物模型。")
	var body=avatar.unit_id.trim_prefix("player_")
	var key=body+".999.0130"
	if not events.has(key):return no("此人物原跳跃动作事件缺失。")
	var rel=avatar._anim_dir.split("/")
	if rel.size()!=3 or rel[0]!="c3" or rel[1]!=body or rel[2].length()!=3 or not rel[2].is_valid_int():return no("无法核原动作组。")
	# Existing avatar decoder checks all actual body/head/hair/equipped-weapon motion slots.
	if not avatar.has_source_action(MOTION):return no("该人物与现有武器的原130动作未能全部匹配；不借其他角色动作。")
	var clip=avatar._clips.get("source:130",{})
	if not Role._exact_int(clip.get("frames"),2,300):return no("原跳跃动作帧数异常。")
	var points=[Vector2.ZERO];var c=curves.get("%05d%s%04d"%[int(body),rel[2],MOTION],{})
	var n=int(c.get("section","0"));var verified=n>=1 and n<=12
	if verified:
		for i in n:
			var t=str(c.get("timepercent"+str(i),""));var m=str(c.get("movepercent"+str(i),""));var scale=str(c.get("scalepercent"+str(i),""))
			if not t.is_valid_int() or not m.is_valid_int() or scale!="100" or int(t)<=points[-1].x*100. or int(t)>100 or int(m)<points[-1].y*100. or int(m)>100:verified=false;break
			points.append(Vector2(float(t)/100.,float(m)/100.))
		if points[-1]!=Vector2.ONE:verified=false
	if not verified:points=[Vector2.ZERO,Vector2.ONE]
	var voice=str(sounds.get(events[key],""));var path=reader.locate(voice) if voice!="" and settings.sound_enabled else ""
	var fd=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if fd==null or fd.get_length()<44 or fd.get_length()>16*1024*1024:path=""
	return {"ok":true,"motion":MOTION,"frames":int(clip.frames),"source":str(clip.src),"duration":float(clip.frames-1)/float(settings.animation_fps),"curve":points,"original_curve":verified,"sound_token":events[key],"sound_ref":voice,"sound_path":path}
static func move_fraction(plan:Dictionary,t:float)->float:
	var x=clampf(t,0.,1.);var points=plan.curve
	for i in range(1,points.size()):
		if x<=points[i].x:return lerpf(points[i-1].y,points[i].y,inverse_lerp(points[i-1].x,points[i].x,x))
	return 1.
func known_ground(w,pt:Vector2)->bool:
	if not w._m.get("missing_layers",[]).is_empty():return false
	var count=0
	for layer in w._m.layers:
		var q=(pt-Vector2(layer.offset))/128.
		var at=Vector2i(q.floor())
		if at.x<0 or at.y<0 or at.x>=int(layer.cols) or at.y>=int(layer.rows):continue
		var idx=int(layer.ids[at.y*int(layer.cols)+at.x])
		if idx==65535:continue
		var path=str(layer.files.get(idx,""))
		if path=="" or w._s.texture(path)==null:return false
		count+=1
	return count>0
func prop_clear(w,at:Vector2i)->bool:
	for missing in w._m.get("missing_prop_cells",[]):
		var delta=(at-missing).abs()
		if maxi(delta.x,delta.y)<=int(settings.missing_prop_radius):return false
	for obj in w._m.get("props",[]):
		var delta=(at-Vector2i(obj.at)).abs()
		if maxi(delta.x,delta.y)<=int(settings.missing_prop_radius) and w._s.texture(obj.path)==null:return false
	return true
func path(w,target:Vector2i)->Dictionary:
	if settings.is_empty():return no("跳跃调参未建立。")
	var info=w.state();var permission=binding(info)
	if not permission.ok:return permission
	if not permission.allowed:return no("此原域 jump=0，禁止跳跃。")
	if info.engaged or info.steps_left!=0 or not w._feet.is_equal_approx(w._xy(w._cell)):return no("请站定，斗法或工作中不可跳跃。")
	var at:Vector2i=w._cell;var delta=target-at;var n=maxi(absi(delta.x),absi(delta.y))
	if n<1 or n>int(settings.max_cells):return no("本机单次跳跃最多%d格且必须有不同落点。"%int(settings.max_cells))
	if not w._valid(target):return no("落点不可行走。")
	var cells=[at];var prev=at
	for i in range(1,n+1):
		var current=at+Vector2i((Vector2(delta)*float(i)/n).round())
		if not w._can_step(prev,current):return no("路径跨越封闭边界/障碍。")
		if not prop_clear(w,current) or not known_ground(w,w._xy(current)) or not known_ground(w,(w._xy(prev)+w._xy(current))*.5):return no("沿途原地形或附近物件尚缺，不能跳入未显示区域。")
		cells.append(current);prev=current
	if not prop_clear(w,at) or not known_ground(w,w._xy(at)):return no("当前格原地形未完整。")
	return {"ok":true,"start":at,"target":target,"cells":cells,"permission":permission}
