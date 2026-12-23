extends RefCounted
## Source-bound full-map environment policy. Server lighting/combat/spawn algorithms are not reconstructed.
const Reader=preload("res://world/source_reader.gd")
const Role=preload("res://game/role_creation.gd")
const CFG="res://rules/native_daynight.json"
const LOCAL="user://native_daynight.local.json"
const PHASES=["day","nightfall","night","dawn"]
const NAMES={"day":"白昼","nightfall":"黄昏","night":"夜晚","dawn":"黎明"}
var reader=Reader.new()
var domains={}
var by_map={}
var audio={}
var rows_count=0
var source_sections=0
var invalid_count=0
var settings={}
var why=""
static func config()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.native-daynight/1":return {}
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
	for k in ["enabled","sound_enabled","phase_bgm_enabled"]:
		if not b.get(k) is bool:return {}
	for k in PHASES:
		var field=k+"_seconds"
		if not Role._exact_int(b.get(field),1,86400):return {}
		b[field]=int(b[field])
	if not Role._exact_int(b.get("clock_offset_seconds"),-864000,864000) or not b.get("clock_mode") in ["wall","session","fixed"] or not b.get("fixed_phase") in PHASES:return {}
	b.clock_offset_seconds=int(b.clock_offset_seconds)
	for range_ in [["fixed_progress",0.,1.],["sound_gain_db",-60.,0.],["tint_strength",0.,1.]]:
		var v=b.get(range_[0])
		if not (v is int or v is float) or not is_finite(float(v)) or v<range_[1] or v>range_[2]:return {}
		b[range_[0]]=float(v)
	return b
func ini(ref:String,allow_multi_sound:bool=false)->Dictionary:
	var b=reader._bytes(ref,8*1024*1024)
	if b.is_empty() or b.find(0)>=0:return {}
	var out={};var section="";var ambiguous={}
	for raw in b.get_string_from_ascii().split("\n",false):
		var s=raw.strip_edges()
		if s.begins_with("[") and s.ends_with("]"):
			section=s.substr(1,s.length()-2).to_lower()
			if section=="" or out.has(section):return {}
			out[section]={}
		elif section!="" and s.contains("="):
			var i=s.find("=");var key=s.left(i).strip_edges().to_lower()
			if out[section].has(key):
				if not allow_multi_sound:return {}
				# Source attack events often list several alternatives. They are not a
				# uniquely resolvable phase cue; keep other unambiguous sound sections.
				ambiguous[section]=true
			out[section][key]=s.substr(i+1).strip_edges()
	for k in ambiguous:out.erase(k)
	return out
static func argb(s:String)->Dictionary:
	var x=s.trim_prefix("0x").trim_prefix("0X")
	if x.length()!=8 or not x.is_valid_hex_number():return {}
	var a=x.hex_to_int()
	return {"raw":x.to_upper(),"alpha":(a>>24)&255,"color":Color(float((a>>16)&255)/255.,float((a>>8)&255)/255.,float(a&255)/255.,1.)}
func map_stem(s:String)->String:
	var file=s.replace("\\","/").to_lower()
	if not file.begins_with("map/map/") or file.count("/")!=2 or not file.ends_with(".dmap") or not reader._safe(file):return ""
	return file.get_file().get_basename()
func sound_ref(s:String)->String:
	var q=s.replace("\\","/").to_lower()
	return q if reader._safe(q) and q.count("/")==1 and ((q.begins_with("sound/") and q.ends_with(".wav")) or (q.begins_with("music/") and q.ends_with(".ogg"))) else ""
func open(source:String)->bool:
	reader.open(source);settings=config();domains={};by_map={};audio={};rows_count=0;invalid_count=0;source_sections=0
	if settings.is_empty() or not settings.enabled:why="本机昼夜参数无效或关闭。";return false
	var tab=ini("ini/GameMap.dat")
	if tab.is_empty():why="原地图昼夜记录缺失或冲突。";return false
	source_sections=tab.size()
	for id in tab:
		var m=tab[id];var stem=map_stem(str(m.get("file","")))
		if stem=="" or not str(id).is_valid_int():continue
		if not by_map.has(stem):by_map[stem]=[]
		by_map[stem].append(id)
		var valid=str(m.get("switch","")) in ["0","1"] and not str(m.get("daysound","")).is_empty() and not str(m.get("nightsound","")).is_empty()
		var raw={};var colors={}
		for key in PHASES:
			var v=argb(str(m.get(key,"")))
			if v.is_empty():valid=false
			else:raw[key]=v.raw;colors[key]=v.color
		if not valid:invalid_count+=1;continue
		domains[id]={"map":stem,"switch":int(m.switch),"raw":raw,"colors":colors,"daysound":str(m.daysound).to_lower(),"nightsound":str(m.nightsound).to_lower()}
		rows_count+=1
	var soundrows=ini("ini/SoundRes.ini",true)
	for key in soundrows:
		# Bound exact source token to one legal resource path, never infer filename.
		var item=sound_ref(str(soundrows[key].get("sound","")))
		if item!="":audio[key]=item
	why="源地图昼夜色值已读取，禁止将天气推断为怪物刷表。";return rows_count>0
func bound(w:Dictionary)->Dictionary:
	if not w.get("external",false) or w.get("tour",false):return {"ok":false,"message":"预览或非原地图保持中性。"}
	var stem=str(w.get("map","")).to_lower();var known=str(w.get("known_travel_domain",""))
	var ids=by_map.get(stem,[])
	if ids.is_empty():return {"ok":false,"message":"本机原图未找到昼夜记录。"}
	if known!="":
		if not known in ids or not domains.has(known):return {"ok":false,"message":"明确到达域与地景源不符。"}
		return {"ok":true,"record":domains[known],"ids":[known],"domain":known}
	var common={}
	for id in ids:
		if not domains.has(id):return {"ok":false,"message":"同场景存在无效原域昼夜字段。"}
		if common.is_empty():common=domains[id]
		elif common!=domains[id]:return {"ok":false,"message":"同地景的原域昼夜配置有冲突，尚无确定到达域。"}
	return {"ok":true,"record":common,"ids":ids.duplicate(),"domain":""}
func cycle()->int:
	var n=0
	for key in PHASES:n+=int(settings.get(key+"_seconds",0))
	return n
func phase_at(seconds:float)->Dictionary:
	if settings.is_empty() or cycle()<=0 or not is_finite(seconds):return {}
	var n=fposmod(seconds+float(settings.clock_offset_seconds),float(cycle()))
	if settings.clock_mode=="fixed":
		n=0.
		for key in PHASES:
			if key==settings.fixed_phase:break
			n+=float(settings[key+"_seconds"])
		# At progress 1 still show that phase's terminal color, not next phase metadata.
		n+=minf(float(settings.fixed_progress),.999999)*float(settings[settings.fixed_phase+"_seconds"])
	var a=n
	for key in PHASES:
		var length=float(settings[key+"_seconds"])
		if n<length:return {"phase":key,"label":NAMES[key],"progress":n/length,"left":ceili(length-n),"clock_seconds":a,"band":"day" if key in ["day","nightfall"] else "night"}
		n-=length
	return {}
func tint(b:Dictionary,phase:Dictionary)->Color:
	if not b.get("ok",false) or b.record.switch==0 or phase.is_empty():return Color.WHITE
	var colors=b.record.colors;var t=float(phase.progress);var c:Color
	match phase.phase:
		"day":c=colors.day
		"night":c=colors.night
		"nightfall":c=colors.day.lerp(colors.nightfall,t*2.) if t<=.5 else colors.nightfall.lerp(colors.night,(t-.5)*2.)
		"dawn":c=colors.night.lerp(colors.dawn,t*2.) if t<=.5 else colors.dawn.lerp(colors.day,(t-.5)*2.)
		_:return Color.WHITE
	return Color.WHITE.lerp(c,float(settings.tint_strength))
func audio_asset(b:Dictionary,phase:Dictionary)->Dictionary:
	if not b.get("ok",false) or b.record.switch==0 or phase.is_empty() or not settings.sound_enabled:return {}
	var key=str(b.record.daysound if phase.band=="day" else b.record.nightsound)
	var rel=str(audio.get(key,""))
	var fn=reader.locate(rel) if rel!="" else ""
	var f=FileAccess.open(fn,FileAccess.READ) if fn!="" else null
	var present=f!=null and f.get_length()>=44 and f.get_length()<=64*1024*1024
	return {"token":key,"rel":rel,"path":fn if present else "","present":present,"kind":rel.get_extension()}
