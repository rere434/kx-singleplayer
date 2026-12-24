extends "res://tests/adventure_first_pet.gd"
const Keys=preload("res://game/role_emote_shortcuts.gd")
var b;var w;var hud
func finish():
	if is_instance_valid(ui):ui.free()
	print("FIELD_ACTION_KEYS ",JSON.stringify({"passed":passed,"failures":failures}));quit(0 if failures.is_empty() else 1)
func get_context():
	w=ui.world_view;hud=w.get_node("ExplorationHUD");b=hud.field_keys
func keypress(k:int,alt=false,echo=false):
	var e=InputEventKey.new();e.keycode=int(KEY_F1)+k-1;e.pressed=true;e.alt_pressed=alt;e.echo=echo;hud._input(e)
func ordinary_confirm(enabled:bool):
	var f=FileAccess.open("user://interaction_policy.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"confirm_ordinary":enabled}));f.close()
func choose(k:int,code:int):
	if not b.win.visible:b.launch.pressed.emit()
	b.buttons[k].pressed.emit()
	b.choice.select(b.choice.get_item_index(code));b.choice.item_selected.emit(b.choice.selected)
func run():
	root.size=Vector2i(1280,760);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var hh=OS.get_environment("HOME")
	if not ck(hh.get_file().begins_with("kx-field-keys-") and ProjectSettings.globalize_path(SLOT).begins_with(hh+"/") and FileAccess.file_exists(SLOT)==("--cold" in OS.get_cmdline_user_args()),"isolated slot"):finish();return
	if "--cold" in OS.get_cmdline_user_args():await cold();finish();return
	if "--shushan" in OS.get_cmdline_user_args():await shu();finish();return
	if not ck(await new_adventure(),"real new ordinary formal role"):finish();return
	get_context()
	var limit=Time.get_ticks_msec()+15000
	while not disk().profile.has("local_person_achievements") and Time.get_ticks_msec()<limit:await process_frame
	var old=disk().profile;var fee=int(old.gold);var hash_=FileAccess.get_sha256(SLOT)
	if not ck(not old.has(Keys.KEY) and Keys.state(old).slots.is_empty() and b!=null and b.launch.get_meta("original_control","")=="Main_ShortcutBtn" and b.slot_icons.size()==8,"original four-state shortcut button, eight original F labels, no default rewrite"):finish();return
	b.launch.pressed.emit()
	if not ck(b.choice.selected<0 and b.apply.disabled and b.advice.text.contains("默认"),"female has no proven action, existing default clear"):finish();return
	keypress(2);if not ck(ui.screen=="world" and b.win.visible,"settings swallows F2 without opening pets"):finish();return
	b.cancel.pressed.emit();w.leader_next();choose(2,190)
	if not ck(not b.apply.disabled and b.choice.get_selected_id()==190 and w._actor.unit_id=="player_0003","current male seven real actions available; choose greet"):finish();return
	ordinary_confirm(true);b.apply.pressed.emit()
	if not ck(not b.pending.is_empty() and FileAccess.get_sha256(SLOT)==hash_,"explicit ordinary-confirm opt-in preview no write"):finish();return
	b.cancel.pressed.emit()
	if not ck(b.pending.is_empty() and not b.win.visible and FileAccess.get_sha256(SLOT)==hash_,"cancel no write"):finish();return
	ordinary_confirm(false);choose(2,190);b.apply.pressed.emit()
	if not ck(Keys.state(disk().profile).slots=={"2":190} and b.advice.text.contains("已保存") and hud.bottom[1][0].tooltip_text.contains("招呼"),"actual per-role F2 saved and current caption surfaced"):finish();return
	b.cancel.pressed.emit();hash_=FileAccess.get_sha256(SLOT)
	keypress(2,true);keypress(2,false,true)
	if not ck(ui.screen=="world" and w._actor.action=="idle","modifier and autorepeat do not fire field action or menu"):finish();return
	var input=LineEdit.new();hud.add_child(input);input.grab_focus();keypress(2)
	if not ck(w._actor.action=="idle","editing focus does not trigger F action"):finish();return
	input.release_focus();input.free();keypress(2)
	if not ck(ui.screen=="world" and w._actor.action=="emote:000:190" and w.emote_receipt.src=="c3/0003/000/190.c3" and FileAccess.get_sha256(SLOT)==hash_ and disk().profile.gold==fee,"bound F2 plays exact actual clip zero reward/writes"):finish();return
	w.leader_next();keypress(2)
	if not ck(w._actor.unit_id=="player_0001" and ui.screen=="world" and w.emote_ms==0 and FileAccess.get_sha256(SLOT)==hash_,"unavailable new body refuses, not mapped to F2 pets action"):finish();return
	if not ck(click("幻兽与装备") and ui.screen=="pets","former F2 menu remains clickable"):finish();return
	if not ck(click("返回探索") and await reload_host(),"cold reload real slot"):finish();return
	get_context()
	if not ck(Keys.state(ui.profile).slots=={"2":190} and hud.bottom[1][0].get_node("KeyMarker").text.contains("招呼"),"actual cold store retains explicit binding and labels"):finish();return
	if w._actor.unit_id!="player_0003":w.leader_next()
	keypress(2)
	if not ck(w._actor.action=="emote:000:190","bound key works after cold reload"):finish();return
	choose(3,160);b.apply.pressed.emit();b.cancel.pressed.emit()
	if not ck(Keys.state(disk().profile).slots=={"2":190,"3":160},"second independent slot saves"):finish();return
	choose(2,190);b.undo.pressed.emit();b.cancel.pressed.emit();keypress(2)
	if not ck(ui.screen=="pets" and Keys.state(disk().profile).slots=={"3":160},"cleared slot resumes true F2 menu; other slot intact"):finish();return
	if not ck(click("返回探索"),"return from true pet menu"):finish();return
	get_context();b.launch.pressed.emit();b.reset.pressed.emit();var snap=FileAccess.get_sha256(SLOT);b.cancel.pressed.emit()
	if not ck(Keys.state(disk().profile).slots.size()==1 and FileAccess.get_sha256(SLOT)==snap,"cancel reset all preserves bindings"):finish();return
	b.launch.pressed.emit();b.reset.pressed.emit();b.reset.pressed.emit();b.cancel.pressed.emit()
	if not ck(not disk().profile.has(Keys.KEY) and int(disk().profile.gold)==fee,"confirmed reset restores old save layout and silver unchanged"):finish();return
	var bad=old.duplicate(true);bad[Keys.KEY]={"v":1,"owner":Keys.owner(bad),"slots":{"02":190}}
	if not ck(not Keys.state(bad).ok and not Keys.propose(bad,2,0).ok,"noncanonical stored slot never silently rewritten"):finish();return
	bad[Keys.KEY].slots={"2":190.5};ck(not Keys.state(bad).ok,"fractional original code rejected")
	bad[Keys.KEY].slots={"2":190};bad[Keys.KEY].owner="another";ck(not Keys.state(bad).ok,"cross-role record rejected")
	if not ck(click("进入斗法") and ui.screen=="battle" and not is_instance_valid(ui.world_view),"no field shortcut host or menu in actual combat"):finish();return
	finish()

func shu():
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<t:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"open actual new character form"):return
	var form=view(ui.body,"created");if not ck(form!=null,"real creator"):return
	form.school_buttons[1].pressed.emit();form.body_buttons[1].pressed.emit();form.name_input.text="竹中剑";form.name_input.text_changed.emit("竹中剑")
	if not ck(click("核对创建信息") and click("确认新建并保存"),"real male Shushan created with its own original starter"):return
	get_context()
	t=Time.get_ticks_msec()+15000
	while not disk().profile.has("local_person_achievements") and Time.get_ticks_msec()<t:await process_frame
	var start=FileAccess.get_sha256(SLOT)
	choose(8,190)
	if not ck(Keys.reserved(ui.profile,8) and int(Role.get_role(ui.profile).school_id)==1 and b.apply.disabled and b.advice.text.contains("御剑") and w._actor.unit_id=="player_0003","Shushan F8 stays unassignable and explicitly labelled"):return
	b.act("bind");if not ck(b.pending.is_empty() and FileAccess.get_sha256(SLOT)==start and not Keys.propose(ui.profile,8,190).ok,"direct and UI F8 requests leave real save unchanged"):return
	ordinary_confirm(true);choose(7,190);b.apply.pressed.emit()
	if not ck(not b.pending.is_empty() and bool(b.pending.sha==start),"true F7 pending with current save revision"):return
	w.leader_next();b.apply.pressed.emit()
	if not ck(not ui.profile.has(Keys.KEY) and FileAccess.get_sha256(SLOT)==start,"changed actor refuses pending action"):return
	w.leader_next();b.shut();choose(7,190);b.apply.pressed.emit()
	# Independent normal player setting writes a genuine persisted change to the very same slot.
	# Do not patch/fabricate saves; travel by real gameplay then use official save.
	for dd in w.DIRS:
		if w._valid(w._cell+dd) and w._can_step(w._cell,w._cell+dd):
			if not w.move_to_cell(w._cell+dd,false,true):return
			break
	while not w._route.is_empty():await process_frame
	ui.save()
	if not ck(FileAccess.get_sha256(SLOT)!=start,"normal physical movement + manual save commits a newer revision"):return
	b.apply.pressed.emit()
	if not ck(not disk().profile.has(Keys.KEY) and b.advice.text.contains("改变"),"stale F7 confirmation refuses overwrite"):return
	ordinary_confirm(false);b.shut();choose(7,190);b.apply.pressed.emit()
	ck(Keys.state(disk().profile).slots=={"7":190} and not Keys.state(disk().profile).slots.has("8"),"other ShuShan slots can commit without reserving whole bar")

func cold():
	if not ck(await start_host(),"fresh Godot process resumed the genuine copied F2 binding; no new role"):return
	get_context()
	if not ck(Keys.state(ui.profile).slots=={"2":190} and Keys.owner(ui.profile)=="寻宠者/player_0001/6","same real owner and stored original action"):return
	var old=ui.profile.duplicate(true)
	if w._actor.unit_id!="player_0003":w.leader_next()
	var before=FileAccess.get_sha256(SLOT)
	keypress(2)
	if not ck(ui.screen=="world" and w._actor.action=="emote:000:190" and w.emote_receipt.src=="c3/0003/000/190.c3","real cold F2 dispatch on saved character"):return
	ck(FileAccess.get_sha256(SLOT)==before and Trial.same_data(old,ui.profile),"playing preference changed neither bytes nor inventory/experience")
