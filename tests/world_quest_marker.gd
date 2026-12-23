extends SceneTree
const World=preload("res://world/kx_world.gd")
var failures:Array=[]
func check(v:bool,s:String)->void:
	if not v:failures.append(s);printerr("FAIL ",s)
func _initialize()->void:call_deferred("run")
func run()->void:
	var w=World.new()
	w.size=Vector2(1024,720)
	w.set_avatar_enabled(false)
	root.add_child(w)
	var args:=OS.get_cmdline_user_args()
	check(not w.set_quest_cell([0,0]),"no map")
	check(w.setup(args[0] if not args.is_empty() else "", "bamboo"),"open map")
	var pos=w.state().cell.duplicate()
	var portal=w.state().portal.duplicate()
	check(w.set_quest_cell(JSON.parse_string(JSON.stringify(portal)),"委托：采药"),"valid JSON coords")
	check(w.state().quest_cell==portal and w.state().quest_note=="委托：采药","query")
	check(w._quest_tag.visible and w._quest_tag.text.contains("采药"),"in-view label appears")
	check(not w.save_state().has("quest_cell"),"host owns journal")
	w._process(0.1)
	check(w.state().cell==pos and w.state().steps_left==0 and not w.state().engaged,"no movement or fight")
	var key:=InputEventKey.new()
	key.pressed=true;key.keycode=KEY_G
	w._unhandled_key_input(key)
	check(w._caption.text.contains("当前格"),"optional local coordinates")
	key.keycode=KEY_M
	w._unhandled_key_input(key)
	check(w._mini,"map still toggles")
	for bad in [[0.1,1],[0,0] if w.state().map=="fixture" else [-1,0],["1",1],Vector2(INF,0),[1],[10000000,10000000]]:
		check(not w.set_quest_cell(bad) and w.state().quest_cell.is_empty() and not w._quest_tag.visible,"reject nonreach / invalid "+str(bad))
	var impassable:=Vector2i(-1,-1)
	for y in int(w._m.rows):
		for x in int(w._m.cols):
			if not w._valid(Vector2i(x,y)):
				impassable=Vector2i(x,y);break
		if impassable.x>=0:break
	check(impassable.x>=0 and not w.set_quest_cell(impassable),"in-grid wall rejected")
	check(w.set_quest_cell(Vector2i(pos[0],pos[1])) and w.state().quest_note=="委托地点","default title")
	check(w.set_quest_cell(null) and not w._quest_tag.visible,"explicit clear")
	check(w.set_quest_cell([]) and w.set_quest_cell(""),"empty clears")
	w.set_quest_cell(pos)
	var next="southgate" if not args.is_empty() else "fixture"
	check(w.switch_map(next) and w.state().quest_cell.is_empty() and not w._quest_tag.visible,"map change clears mark")
	check(failures.is_empty(),"all tests")
	if failures.is_empty():print("WORLD_QUEST_MARKER_PASS")
	root.remove_child(w);w.free()
	quit(1 if not failures.is_empty() else 0)
