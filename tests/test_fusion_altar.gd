extends SceneTree
# Real Godot nodes & publicly documented sample topology. Uses disposable profile only.
var ui
var checks:Dictionary={}
func _initialize():call_deferred("run")
func btn(name_:String,enabled:=true):
	return walk(ui.body,name_,enabled)
func walk(n:Node,t:String,w:bool):
	if n is Button and n.text==t and (not w or not n.disabled) and n.is_visible_in_tree():return n
	for c in n.get_children():
		var b=walk(c,t,w)
		if b!=null:return b
	return null
func hit(s:String)->bool:
	var a=btn(s)
	if a==null:return false
	a.pressed.emit();return true
func mark(id:String,v:bool):checks[id]=v
func run():
	var args=OS.get_cmdline_user_args()
	var base=OS.get_environment("KX_ALTAR_TEST")
	if base=="" or not ProjectSettings.globalize_path("user://").begins_with(base+"/") or FileAccess.file_exists("user://slot-01.json"):quit(3);return
	if args.size()!=1 or not args[0].begins_with("--source="):quit(2);return
	root.size=Vector2i(1280,760);ui=load("res://app/main.tscn").instantiate();root.add_child(ui);ui.choose_directory(args[0].trim_prefix("--source="))
	var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false):ui.free();quit(4);return
	ui.pet_page();await process_frame
	var altar=ui.body.get_child(0);var p:Dictionary=ui.profile;var before=p.duplicate(true)
	mark("real animated selected pet 101",is_instance_valid(altar.stage_art) and altar.stage_art.unit_id=="monster_101" and altar.stage_art.action=="idle" and altar.stage_art.playing)
	mark("full figure fits altar at this viewport",altar.stage_art.position.y-altar.stage_art.height_px>=0 and altar.stage_art.position.y<=altar.portrait.size.y)
	var actual=altar.face("feed1");mark("original matching face texture loaded",actual!=null and actual.get_width()==64 and actual.get_height()==64)
	mark("dedicated model mappings distinct",altar.face("pet2")!=null and altar.face("pet2")!=actual)
	mark("real lattice blanks",btn("1  未放入",false)!=null and btn("4  星级未解锁",false)!=null)
	mark("empty selection cannot spend",btn("幻化")==null and p==before)
	mark("select auxiliary without spending",hit("选择 火云老道·副宠") and p==before and altar.chosen==["feed1"])
	mark("slot clear",hit("1  火云老道·副宠") and altar.chosen.is_empty() and p==before)
	hit("选择 火云老道·副宠");mark("irreversible preview pending",hit("幻化") and p==before)
	mark("cancel protects all state",hit("取消") and p==before)
	hit("幻化");mark("confirmed consumes only selected",hit("确认消耗副宠并幻化") and not p.pets.has("feed1") and p.pets.has("pet2") and p.pets.pet1.attrs.atk==211 and FileAccess.file_exists("user://slot-01.json"))
	mark("equipment opens separately",hit("装备与战利品") and btn("返回幻化炉")!=null)
	mark("exit equipment back to altar",hit("返回幻化炉") and btn("幻化",false)!=null)
	print("ALTAR_UI ",JSON.stringify(checks));ui.free();await process_frame;quit(1 if false in checks.values() else 0)
