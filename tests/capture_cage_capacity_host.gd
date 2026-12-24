extends "res://tests/ordinary_capture_host.gd"
const Space=preload("res://game/capture_cage_space.gd")
var ids=[];var uids=[];var phase="boot"
func finish():
	if phase!="done" and failures.is_empty():failures.append("early "+phase)
	if is_instance_valid(ui):ui.free();ui=null
	print("CAGE_CAPACITY_HOST ",JSON.stringify({"phase":phase,"passed":passed,"errors":failures,"keys":ids,"uids":uids,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,810);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-cage-capacity-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"private new correct user directory"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+120000;while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"real source-backed creation screen"):finish();return
	var form=view(ui.body,"created");form.name_input.text="松桥";form.name_input.text_changed.emit("松桥")
	if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and disk().profile[Space.KEY].limit==5,"ordinary adventure receives five unlocked cells through genuine creation"):finish();return
	if not ck(choose_map("southgate"),"choose original admitted encounter"):finish();return
	for i in 5:
		phase="capture"+str(i+1)
		if not ck(click("进入斗法") and await wait_for_owner(),"real battle: normal owner turn "+str(i)):finish();return
		var bridge=ui.stage.get_node("BattleHUD").wild_capture
		if not ck(bridge!=null and "enemy1" in bridge.sys.choices(),"same real southern sea lion catchable "+str(i)):finish();return
		bridge.sys.rng.seed=roll(bridge.sys.chance(ui.sim.units.enemy1),true)
		if not ck(click("捕捉"),"visible capture action "+str(i)):finish();return
		step_target("enemy1")
		if not ck(bridge.response.get("code")=="caught","ordinary catch creates an actual new specimen "+str(i)):finish();return
		var id=bridge.response.pet_id;var batch=disk().profile.capture.cages[id];var uid=batch.pet.birth6.uid
		if not ck(uid not in uids and id not in ids and batch.pet.birth6.type_id=="100110" and batch.pet.birth6.acquired.receipt==batch.battle_id,"uniquely identified sourced birth "+str(i)):finish();return
		ids.append(id);uids.append(uid)
		if not ck(await auto_win() and int(disk().profile.wins)==i+1 and click("返回地图"),"normal win pays and reopens eligibility, no grants "+str(i)):finish();return
		print("CAGE_PROGRESS ",i+1," gold=",disk().profile.gold)
	if not ck(await reload_host() and click("进入斗法") and await wait_for_owner(),"cold host returns to real field for sixth attempt"):finish();return
	var br=ui.stage.get_node("BattleHUD").wild_capture;var before=FileAccess.get_sha256(SLOT)
	if not ck(br.sys.condition().contains("牢笼已满") and br.sys.choices().is_empty() and not click("捕捉") and before==FileAccess.get_sha256(SLOT),"sixth real battle rejected before a fee, turn, or new individual"):finish();return
	if not ck(click("返回地图") and click("捕兽与出征"),"open actual cages to free one place"):finish();return
	var cp=view(ui.body,"taming_requested");cp.select_tab(1)
	if not ck(cp.cage_grid.columns==5 and cp.cage_grid.get_child_count()==10 and cp.cage_capacity_label.text.contains("5 / 5"),"five genuine captured specimens and five explicitly locked cells, not ten open spaces"):finish();return
	var button_;for b in cp.cage_grid.find_children("*","Button",true,false):
		if b.get_meta("release_cage_id","")==ids[3]:button_=b;break
	if not ck(button_!=null and not button_.disabled,"fourth occupied cell has its own release button"):finish();return
	cp.pick_cage_card(ids[0]);button_.pressed.emit();var issued=disk().profile
	if not ck(issued.pets[ids[3]].birth6.uid==uids[3] and issued.capture.cages.size()==4 and issued.capture.cages.has(ids[0]) and cp.cage_capacity_label.text.contains("4 / 5"),"released chosen tile rather than currently selected first one; no redraw reroll"):finish();return
	var stale=FileAccess.get_sha256(SLOT);cp.open_tile(ids[3],"does not exist",uids[3])
	if not ck(FileAccess.get_sha256(SLOT)==stale,"stale occupied tile never moves a different specimen"):finish();return
	if not ck(click("返回探索") and click("进入斗法") and await wait_for_owner(),"new capture after freeing one place"):finish();return
	br=ui.stage.get_node("BattleHUD").wild_capture;br.sys.rng.seed=roll(br.sys.chance(ui.sim.units.enemy1),true)
	if not ck(click("捕捉"),"fifth free spot admits one"):finish();return
	step_target("enemy1");var key=br.response.get("pet_id","");var rear=disk().profile
	if not ck(br.response.get("code")=="caught" and key not in ids and rear.capture.cages.size()==5 and rear.capture.cages[key].pet.birth6.uid not in uids and rear.gold==issued.gold,"fresh, different animal fills exactly one freed slot"):finish();return
	phase="done";finish()
