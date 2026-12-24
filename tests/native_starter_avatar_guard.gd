extends SceneTree
## Tiny Arena binding harness; no full application, save, battle or reward.
const Arena=preload("res://app/arena.gd")
const Native=preload("res://units/native_starter_models.gd")
const Source=preload("res://game/source_encounters.gd")
var errors=[];var passed=0;var actual={}
func ck(b:bool,msg:String):
	if b:passed+=1
	else:errors.append(msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=1:quit(2);return
	var stage=Arena.new();root.add_child(stage);stage.set_process(false);stage._appearance_root=a[0]
	var seat="enemy1";var i=1
	for look in ["480","101"]:
		seat="enemy"+str(i);i+=1
		stage._bind_avatar({"id":seat,"side":"enemy","source_appearance":"monster_"+look,"source_type":""})
		var av=stage.actors[seat];av.set_process(false)
		ck(stage.loaded[seat] and av.has_source_action(401) and av.play_source_action(401),"real unchanged normal Arena body "+look)
		var info=av.info()
		ck(info.native and info.path=="c3/monster/"+look+"/401.c3" and info.parts[0].path=="c3/monster/"+look+"/1" and info.parts[0].bone_slots>1,"exact original ordinary ground/attack paths "+look)
		actual[look]={"path":info.path,"frames":info.frames,"bones":info.parts[0].bone_slots,"vertices":info.parts[0].vertices}
	# In the authorized sample none of the six exact originals exists, so
	# normal Arena must not report a fake body as loaded.
	var source=Source.new();source.root_path=a[0]
	for look in Native.SPEC:
		var q=source._check_model(look)
		if q.ok:continue
		var spec=Native.SPEC[look];seat="pet1"
		if stage.actors.has(seat):
			stage.actors[seat].free();stage.actors.erase(seat);stage.starter_faces.erase(seat)
		stage._bind_avatar({"id":seat,"side":"ally","source_appearance":"monster_"+look,"source_type":spec.type,"starter_portrait_look":look})
		var av=stage.actors[seat];av.set_process(false)
		ck(not stage.loaded[seat] and not av.info().native and av.last_error!="","exact native starter missing, never borrowed "+look)
		ck(q.get("missing",[]).size()>0,"strict source encounter exact missing "+look)
	stage.free()
	print("NATIVE_STARTER_AVATAR_GUARD "+JSON.stringify({"passed":passed,"errors":errors,"legacy_actual_arena_bindings":actual}))
	quit(0 if errors.is_empty() else 1)
