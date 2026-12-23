extends RefCounted
## Only cosmetic/audio and desktop preferences. Never opens a character slot,
## extracts a source file, or changes simulation settings.
const FILE="user://player_preferences.json"
const MUSIC="KXMusic"
const SFX="KXSound"
const Disk=preload("res://app/persistence.gd")
const Role=preload("res://game/role_creation.gd")
static var _active={}
static func defaults()->Dictionary:
	return {"format":"kx.player-preferences/1","music":100,"sound":100,"names":true,"battle_hint":true,"window":"current"}
static func validate(x)->bool:
	if not x is Dictionary or x.size()!=defaults().size() or x.get("format")!="kx.player-preferences/1":return false
	return Role._exact_int(x.get("music"),0,100) and Role._exact_int(x.get("sound"),0,100) and x.get("names") is bool and x.get("battle_hint") is bool and x.get("window") in ["current","1024x768","1920x1080"]
static func read()->Dictionary:
	var d=DirAccess.open("user://")
	if d==null or d.is_link(FILE.get_file()) or d.dir_exists(FILE.get_file()):return {"ok":false,"prefs":defaults(),"note":"设置路径不可用；未覆盖文件。"}
	if not d.file_exists(FILE.get_file()):return {"ok":true,"prefs":defaults(),"note":""}
	var f=FileAccess.open(FILE,FileAccess.READ)
	if not f or f.get_length()>4096:return {"ok":false,"prefs":defaults(),"note":"本机设置文件过大或不可读；使用默认值。"}
	var a=JSON.parse_string(f.get_as_text())
	if not validate(a):return {"ok":false,"prefs":defaults(),"note":"本机设置格式无效；使用默认值。确认保存才替换。"}
	a.music=int(a.music);a.sound=int(a.sound)
	return {"ok":true,"prefs":a,"note":""}
static func current()->Dictionary:
	if _active.is_empty():_active=read().prefs
	return _active.duplicate(true)
static func bus_name(name:String)->String:
	assert(name in [MUSIC,SFX])
	var i=AudioServer.get_bus_index(name)
	if i<0:
		AudioServer.add_bus();i=AudioServer.bus_count-1;AudioServer.set_bus_name(i,name);AudioServer.set_bus_send(i,"Master")
	return name
static func apply(p:Dictionary)->void:
	if not validate(p):return
	_active=p.duplicate(true)
	for row in [[MUSIC,p.music],[SFX,p.sound]]:
		var i=AudioServer.get_bus_index(bus_name(row[0]));var value=clampi(int(row[1]),0,100)
		AudioServer.set_bus_volume_db(i,linear_to_db(maxf(.0001,value/100.)))
		AudioServer.set_bus_mute(i,value==0)
static func window_size(p:Dictionary)->Vector2i:
	match p.get("window"):
		"1024x768":return Vector2i(1024,768)
		"1920x1080":return Vector2i(1920,1080)
	return Vector2i.ZERO
static func can_window(p:Dictionary)->bool:
	var v=window_size(p)
	if v==Vector2i.ZERO or DisplayServer.get_name()=="headless":return true
	var monitor=DisplayServer.screen_get_size()
	return v.x<=monitor.x and v.y<=monitor.y
static func apply_window(p:Dictionary)->void:
	if DisplayServer.get_name()!="headless" and window_size(p)!=Vector2i.ZERO and can_window(p):DisplayServer.window_set_size(window_size(p))
static func initialize()->Dictionary:
	var r=read();apply(r.prefs);apply_window(r.prefs);return r
static func save(p:Dictionary)->Dictionary:
	if not validate(p):return {"ok":false,"message":"设置值无效，未保存。"}
	if not can_window(p):return {"ok":false,"message":"当前显示器不能容纳所选原窗口尺寸，未保存。"}
	var d=DirAccess.open("user://")
	if d==null:return {"ok":false,"message":"本机文件夹不可用。"}
	for ext in ["",".bak",".next",".writing"]:
		var path=FILE.get_file()+ext
		if d.is_link(path) or d.dir_exists(path):return {"ok":false,"message":"设置有链接、目录或正在写入，未覆盖。"}
	var r=Disk.write_json(FILE,p)
	if r.ok:apply(p);apply_window(p)
	return r
