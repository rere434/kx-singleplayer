extends "res://tests/trio_branch_host.gd"
const Space=preload("res://game/pet_roster_space.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("NEW_ADVENTURE_CARRY_HOST ",JSON.stringify({"passed":passed,"failures":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-space-earned-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"fresh separate actual role required"):done();return
	var f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string('{"level_xp":1}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+90000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual asset startup and creation"):done();return
	var form_=form(ui.body);form_.school_buttons[5].pressed.emit();form_.body_buttons[0].pressed.emit();form_.name_input.text="逐格真修";form_.name_input.text_changed.emit("逐格真修")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13 and Space.inspect(ui.profile,24).get("limit")==13,"actual Lv13,13 initial slots, a single starter"):done();return
	if not ck(await earn(),"win real ordinary encounter with accelerated XP per level only"):done();return
	var victory=disk().profile;var lvl=int(victory.level);var balance=int(victory.gold)
	if not ck(lvl>=30 and lvl<70 and victory.wins==1 and balance==72 and click("捕兽与出征"),"one genuine encounter unlocks character-level opportunity, not slots automatically"):done();return
	var page_=null
	for child in ui.body.find_children("*","Control",true,false):
		if child.has_method("pick_cage_card"):page_=child;break
	if not ck(page_!=null and page_.roster_space!=null and page_.carry_count.text.contains("/ 13"),"actual production roster view and funding"):done();return
	var grid=page_.roster_space;var n=0;var cutoff=Space.config().levels
	for i in 18:
		if int(cutoff[i])>lvl:break
		grid.slots[i].pressed.emit()
		if not ck(grid.dialog.visible and grid.ticket.after==14+i,"real confirmation grows exactly one seat "+str(i)):done();return
		grid.dialog.confirmed.emit();grid.dialog.hide();n+=1
		var current=disk().profile;var check=Space.inspect(current,24)
		if not ck(check.ok and check.limit==13+n and check.opened==n and current.gold==balance and current.pets==victory.pets,"persisted once, free / no pet added or removed "+str(i)):done();return
	if not ck(n>=3 and n<9,"some level-qualified second-echelon seats; higher ones genuinely locked"):done();return
	var before=FileAccess.get_sha256(SLOT);grid.slots[n].pressed.emit()
	ck(not grid.dialog.visible and grid.note.text.contains("需人物") and FileAccess.get_sha256(SLOT)==before,"next unqualified slot cannot commit")
	evidence={"actual_level":lvl,"wins":1,"gold":balance,"opened":n,"capacity":13+n,"active":preload("res://game/capture_system.gd").formation(ui.profile).size()}
	done()
