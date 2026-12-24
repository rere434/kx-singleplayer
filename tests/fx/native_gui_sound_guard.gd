extends SceneTree
## Original GUI.ini numeric parent/child identity, original WAV playback, the
## normal Godot GUI press+release path. Controlled small viewport, no full game.
const Gui=preload("res://audio/native_gui_sound.gd")
const Resolver=preload("res://audio/source_action_sound.gd")
const Slot=preload("res://app/source_slot_button.gd")
class Host extends Control:
	var source=""
	var actions:Array=[]
var scene:Host
var check:Dictionary={}
func _initialize():call_deferred("run")
func ck(k:String,ok:bool)->bool:
	check[k]=ok
	if not ok:printerr("GUI_SOUND_FAIL ",k)
	return ok
func finish():
	print("NATIVE_GUI_SOUND_GUARD ",JSON.stringify({"passed":check.values().count(true),"failed":check.keys().filter(func(k):return not check[k]),"checks":check}))
	quit(0 if not false in check.values() else 1)
func button(x:int,label:String,action:Callable,as_slot:=true)->BaseButton:
	var b=Slot.new() if as_slot else Button.new()
	b.text=label;b.position=Vector2(x,50);b.size=Vector2(130,55);scene.add_child(b);b.pressed.connect(action)
	return b
func motion(pos:Vector2):
	var e=InputEventMouseMotion.new();e.position=pos;e.global_position=pos;root.push_input(e,true);await process_frame
func edge(pos:Vector2,down:bool,mouse:=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=mouse;e.pressed=down;e.button_mask=(1<<(mouse-1)) if down else 0
	root.push_input(e,true);await process_frame
func click(pos:Vector2,mouse:=MOUSE_BUTTON_LEFT):
	await motion(pos);await edge(pos,true,mouse);await edge(pos,false,mouse)
func service():
	return scene.get_node_or_null(Gui.NODE)
func refs()->Array:
	return service().resolver.receipts.filter(func(row):return row.played).map(func(row):return row.ref) if service()!=null else []
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not ck("provided original user resource root",source!="" and DirAccess.dir_exists_absolute(source)):finish();return
	ck("exact numeric ID and original context; duplicate/conflicting/unapproved control all excluded",Gui.parse_controls("[130-1507]\nAniSection=Main_TaskBtn\nClickSound=22\n[999-1507]\nAniSection=Main_TaskBtn\nClickSound=22\n[130-1013]\nAniSection=Main_PetOfficialBtn\nClickSound=34\nClickSound=34\n[145-1096]\nAniSection=Chat_FaceBtn\nClickSound=22")=={"130-1507":"22"})
	ck("duplicate GUI sections fail closed",Gui.parse_controls("[130-1507]\nAniSection=Main_TaskBtn\nClickSound=22\n[130-1507]\nAniSection=Main_TaskBtn\nClickSound=22").is_empty())
	var groups=Resolver.parse_sections("[2]\nSound=sound/Object_Click.wav\n[22]\nSound=sound/../XX.wav\n[34]\nSound=sound/shop_open.wav\n[34]\nSound=sound/Choice.wav\n[022]\nSound=sound/Mission_open.wav\n[sound/example]\nSound=sound/Choice.wav",true)
	ck("numeric SoundRes matches only canonical explicit sections; duplicate and traversal reject",groups.rows=={"2":["sound/object_click.wav"]} and groups.bad.size()==2)
	scene=Host.new();scene.source=source;root.add_child(scene);scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var task_cb=func():scene.actions.append("task")
	var office_cb=func():scene.actions.append("office")
	var face_cb=func():scene.actions.append("face")
	var other_cb=func():scene.actions.append("unbound")
	var task=button(15,"任务",task_cb)
	var offices=button(155,"官职",office_cb)
	var face=button(295,"动作",face_cb,false)
	var other=button(435,"公共关闭",other_cb)
	ck("three authorized bindings only, actual button callbacks preserved",Gui.wire(task,scene,source,"130-1507","Main_TaskBtn",task_cb) and Gui.wire(offices,scene,source,"130-1013","Main_PetOfficialBtn",office_cb) and Gui.wire(face,scene,source,"145-1096","Chat_FaceBtn",face_cb) and not Gui.wire(other,scene,source,"999-1507","Main_TaskBtn",other_cb) and not Gui.wire(other,scene,source,"130-1507","Public_CloseBtn",other_cb))
	ck("repeat wire rejected",not Gui.wire(task,scene,source,"130-1507","Main_TaskBtn",task_cb))
	await process_frame
	await motion(Vector2(60,70))
	ck("hover no service/prepare/audio or business callback",service()==null and scene.actions.is_empty())
	await edge(Vector2(60,70),true);await motion(Vector2(60,160));await edge(Vector2(60,160),false)
	ck("cancelled press outside no sound or callback",service()==null and scene.actions.is_empty())
	await click(Vector2(60,70),MOUSE_BUTTON_RIGHT)
	ck("right click not globally reassigned",service()==null and scene.actions.is_empty())
	await click(Vector2(60,70))
	if not ck("actual task click loads exact original proof+PCM once",service()!=null and scene.actions==["task"] and refs()==["sound/mission_open.wav"]):finish();return
	var s=service();var actual_actions=s.resolver.actions.duplicate()
	ck("original 5670 default GUI.ini same three numeric controls",actual_actions=={"130-1507":"22","130-1013":"34","145-1096":"2"})
	ck("actual source SHA receipt",s.resolver.receipts[0].sha256==FileAccess.get_sha256(s.audio.source_root.path_join(s.audio.inventory["sound/mission_open.wav"])))
	offices.disabled=true;await click(Vector2(205,70));offices.disabled=false
	ck("disabled button does not play or act",refs().size()==1 and scene.actions==["task"])
	await click(Vector2(205,70));await click(Vector2(345,70))
	ck("exact original officer and emote click both once",refs()==["sound/mission_open.wav","sound/shop_open.wav","sound/object_click.wav"] and scene.actions==["task","office","face"])
	ck("original sound playback uses same actual SFX volume bus",s.audio._voices.all(func(v):return v.bus=="KXSound"))
	await click(Vector2(490,70))
	ck("public close original callback works, no borrowed click sound",refs().size()==3 and scene.actions.back()=="unbound")
	task_cb.call()
	ck("existing shortcut action is not relabelled as click",scene.actions.back()=="task" and refs().size()==3)
	# Same semantic button appears in a new HUD after old panel destruction;
	# the scene-owned audio player can finish, but callback is bound once.
	offices.free();await process_frame
	offices=button(155,"官职",office_cb);Gui.wire(offices,scene,source,"130-1013","Main_PetOfficialBtn",office_cb)
	await click(Vector2(205,70))
	ck("rebuilt HUD original single click and persistent owner player",service()==s and refs().size()==4 and scene.actions.back()=="office")
	# Remove explicit source group as controlled missing-source condition.
	var before=refs();s.resolver.sections.erase("2")
	await click(Vector2(345,70))
	ck("missing explicit numeric group silent, existing emote window action still works",refs()==before and scene.actions.back()=="face" and not s.resolver.receipts.back().played and s.resolver.receipts.back().state=="unresolved")
	scene.source="stale selection"
	var old_n=s.resolver.receipts.size()
	await click(Vector2(60,70))
	ck("stale source binding cannot play with new root",s.resolver.receipts.size()==old_n and scene.actions.back()=="task")
	ck("actual production HUD and emote wire exact context only",FileAccess.get_file_as_string("res://world/exploration_hud.gd").contains('GuiSound.wire(b,host,w._root,"130-1507"') and FileAccess.get_file_as_string("res://world/exploration_hud.gd").contains('GuiSound.wire(b,host,w._root,"130-1013"') and FileAccess.get_file_as_string("res://world/role_emote_window.gd").contains('GuiSound.wire(launcher,hud.host,w._root,"145-1096","Chat_FaceBtn"'))
	scene.free();finish()
