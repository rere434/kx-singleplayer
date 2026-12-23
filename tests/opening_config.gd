extends SceneTree
const Create=preload("res://app/creation_page.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var passes=0;var failures=[];var attempts=0
func ck(v,message):
	if v:passes+=1
	else:failures.append(message)
func _initialize():call_deferred("run")
func put(s:String):
	var f=FileAccess.open("user://role_creation.local.json",FileAccess.WRITE);f.store_string(s);f.close()
func run():
	var h=OS.get_environment("HOME");var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-opening-config-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/"):quit(2);return
	root.size=Vector2i(1280,800)
	var b=Book.new();b.setup();var growth=Growth.new().setup(b)
	put('{"opening":{"default":"experience"},"starter":{"hp":925}}')
	var c=Create.new();root.add_child(c)
	var setup=c.setup(source,growth,func(_p,_w):attempts+=1;return {"ok":false})
	ck(setup.ok and c.service.opening_default=="experience" and c.opening=="experience" and c.mode_buttons.experience.button_pressed and c.mode_summary.text.contains("4只") and c.mode_summary.text.contains("教学Lv.30") and c.mode_summary.text.contains("Lv.20"),"actual local config applied and full teaching levels exposed")
	ck(c.service.policy.hp==925,"old starter numeric override remains")
	c.name_input.text="试开局";c.name_input.text_changed.emit("试开局");c.next.pressed.emit();ck(c.confirm.visible and attempts==0,"read-only review with experience default")
	c.mode_buttons.adventure.pressed.emit();ck(c.opening=="adventure" and c.mode_summary.text.contains("Lv.1 / 0星") and not c.confirming and attempts==0,"override does not prevent explicit adventure choice or auto-write")
	c.free()
	put('{"opening":{"default":"invalid"}}')
	var invalid=Role.new();ck(not invalid.load_local(source).ok and invalid.schools.is_empty() and not invalid.policy_error.is_empty(),"invalid local default refuses to create")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://role_creation.local.json"))
	var restored=Role.new();ck(restored.load_local(source).ok and restored.opening_default=="adventure","no override restores actual project default")
	print("OPENING_CONFIG "+JSON.stringify({"passed":passes,"failed":failures}));quit(0 if failures.is_empty() else 1)
