extends "res://tests/task_overview_host.gd"
## Cold copy of an actually created character. Proves visible locked entry; no pretend original NPC acceptance.
const Q=preload("res://quests/multi_hunt/quest.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("MULTI_HUNT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func boot()->bool:
	if is_instance_valid(ui):ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	return await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000)
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-multi-hunt-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"actual isolated prior save"):done();return
	var bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01","actual previously earned character in original cave"):done();return
	if not ck(show_row("multi_hunt") and press(overview().open_btn),"native master task journal opens actual multi-hunt panel"):done();return
	var m=journal().multi_hunt
	if not ck(await wait_until(func():return m.reading=="" and m.requested=="",100000) and m.win.visible,"lazy real source check completed"):done();return
	var s=m._state();var w=ui.world_view.state()
	if not ck(s.get("targets_ready",false) and not s.get("entry_ready",true) and m.counts.text.contains("荧光猫") and m.counts.text.contains("保镖鸡") and m.info.text.contains("newdesert.dmap") and m.act.disabled and m.go.disabled,"3558 displays both exact target counts but missing original map locks all actions"):done();return
	m.act.pressed.emit();m.go.pressed.emit()
	if not ck(FileAccess.get_file_as_bytes(SLOT)==bytes and ui.world_view.state().cell==w.cell and not ui.profile.has(Q.KEY),"disabled actual handler cannot create live progress"):done();return
	m.list.select(1);m.list.item_selected.emit(1)
	if not ck(await wait_until(func():return m.reading=="" and m.requested=="",100000) and m._state().get("targets_ready",false) and not m._state().get("entry_ready",true) and m.counts.text.contains("鲶鱼精") and not m.counts.text.contains("鲶鱼卫") and m.act.disabled,"3559 uses precise original template name and remains locked"):done();return
	m.act.pressed.emit()
	ck(FileAccess.get_file_as_bytes(SLOT)==bytes and not ui.profile.has(Q.KEY),"no live original multi-hunt reward or task receipt paid")
	stations.append({"actual_cave":w.map,"two_target_panel_locked":true,"one_target_panel_locked":true,"source_target_ready":true,"live_reward":false})
	done()
