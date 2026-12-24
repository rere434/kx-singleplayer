extends "res://tests/task_overview_host.gd"
## Cold copy of genuine earned 3600; missing original desert cannot accept 3561.
const H=preload("res://quests/handoff/contract.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("WAYPOINT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-waypoint-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"actual isolated prior save"):done();return
	var bytes=FileAccess.get_file_as_bytes(SLOT)
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	if not ck(await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000) and ui.screen=="world" and ui.world_view.state().map=="5topure05-01","actual previously earned character in original cave"):done();return
	if not ck(show_row("npc_dispatch") and press(overview().open_btn),"native task journal opens actual dispatch panel"):done();return
	var m=journal().npc_dispatch
	if not ck(await wait_until(func():return m.reading=="" and m.requested=="",100000) and m.win.visible,"lazy actual source check"):done();return
	if not ck(m._state().get("done",false) and m.act.disabled,"previous real earned 3600 receipt remains recognized"):done();return
	var index=-1
	for i in m.plans.size():
		if m.plans[i].id=="3561":index=i
	if not ck(index>=0,"reviewed 3561 appears in existing player list"):done();return
	m.listing.select(index);m.listing.item_selected.emit(index)
	if not ck(await wait_until(func():return m.reading=="" and m.requested=="",100000) and m._loaded().facts.get("item")=="2011208" and m._loaded().facts.get("result_item")=="2011209" and m.act.disabled and m.nav.disabled and m.body.text.contains("newdesert.dmap"),"actual source input/output and missing terrain visible; locked"):done();return
	var w=ui.world_view.state();m.act.pressed.emit();m.nav.pressed.emit()
	ck(FileAccess.get_file_as_bytes(SLOT)==bytes and ui.world_view.state().cell==w.cell and not ui.profile.get(H.KEY,{}).has("3561"),"disabled live handlers cannot mutate earned slot/award")
	stations.append({"actual_cave":w.map,"prior_paid_3600":true,"original_3561_locked":true,"live_reward":false});done()
