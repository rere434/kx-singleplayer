extends "res://tests/adventure_first_pet.gd"
const Auto=preload("res://game/local_autopatrol.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("AUTO_PATROL "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func opts(x):
	var f=FileAccess.open(Auto.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(x));f.close()
func until_mode(c,m:String,limit:int=20000)->bool:
	var end=Time.get_ticks_msec()+limit
	while c.active and c.mode!=m and Time.get_ticks_msec()<end:await process_frame
	return c.active and c.mode==m
func run():
	root.size=Vector2i(1280,760)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-autopatrol-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"actual empty isolated role slot"):finish();return
	if not ck(await new_adventure(),"fresh actual original world"):finish();return
	opts({"walk_steps":6,"max_battles":4})
	var c=ui.local_auto_patrol
	if not ck(c!=null and not c.active and c.button.visible and c.source_art.Fight_StartRunBtn!=null and c.source_art.Fight_StopRunBtn!=null and c.source_art.Fight_AutofightBG!=null,"default off, original three native UI art pieces"):finish();return
	var origin=ui.world_view.state().cell
	c.button.pressed.emit()
	if not ck(c.active and c.mode=="walking","explicit button only, source proof and actual eligible normal area: "+c.why+" / "+str(c.plan.why)):finish();return
	var end=Time.get_ticks_msec()+9000
	while c.active and c.total_steps<1 and Time.get_ticks_msec()<end:await process_frame
	if not ck(c.active and c.total_steps>=1 and ui.world_view.state().cell!=origin and ui.screen=="world","actual first safe step, before any triggered combat: "+c.why):finish();return
	c.button.pressed.emit();await create_timer(1.4).timeout
	if not ck(not c.active and ui.screen=="world" and int(ui.profile.wins)==0,"explicit stop stops future walk/auto encounter; no reward"):finish();return
	print("AUTO_PATROL actual first stop passed")
	c.button.pressed.emit()
	if not ck(await until_mode(c,"battle"),"actual six distinct legal cells then normal battle: "+c.why):finish();return
	var first=c.battle_id
	if not ck(c.total_steps>=6 and ui.sim.result=="" and ui.automated and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2 and ui.battle_map_id=="bamboo","real original opponent models, actual normal automatic game timer"):finish();return
	print("AUTO_PATROL actual first battle ",first)
	var started=Time.get_ticks_msec()
	end=started+110000
	while c.active and c.completed<2 and Time.get_ticks_msec()<end:await process_frame
	if not ck(c.active and c.completed==2 and int(ui.profile.wins)==2 and int(ui.profile.gold)==144 and ui.profile.claimed.size()==2 and first in ui.profile.claimed and ui.profile.claimed[0]!=ui.profile.claimed[1] and ui.screen=="world" and c.mode=="walking","two actual timed ordinary wins, each source receipt saved, real world resumes: "+c.why+" / "+str(ui.profile.wins)):finish();return
	ck(c.total_steps>=12 and int(disk().profile.gold)==144 and int(disk().profile.wins)==2,"both real wins persisted and distinct physical walks")
	measures={"wins":c.completed,"silver":disk().profile.gold,"walk_steps":c.total_steps,"timed_seconds":float(Time.get_ticks_msec()-started)/1000.,"receipts":disk().profile.claimed.size()}
	c.button.pressed.emit();await create_timer(.8).timeout
	if not ck(not c.active and ui.screen=="world" and int(disk().profile.wins)==2,"stop ongoing repeated patrol by explicit original stop button"):finish();return
	opts({"walk_steps":6,"max_distinct_items":1})
	c.button.pressed.emit()
	ck(not c.active and c.why.contains("背包"),"configured bag cap prevents another fight")
	opts({"walk_steps":6,"max_battles":4})
	c.button.pressed.emit()
	if not ck(await until_mode(c,"battle"),"manual stop also available during an active real encounter"):finish();return
	c.battle_stop.pressed.emit()
	if not ck(not c.active and not ui.automated and ui.screen=="battle" and ui.sim.result=="" and disk().profile.wins==2,"stop automatic commands without force winning, escaping, spending medicine or reviving"):finish();return
	var left=click("返回地图")
	if not ck(left and ui.screen=="world","manual return after stopping, screen "+ui.screen):finish();return
	print("AUTO_PATROL starting cold reload")
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var cold_end=Time.get_ticks_msec()+95000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<cold_end:await process_frame
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	if not ck(opened and ui.screen=="world" and ui.local_auto_patrol!=null and not ui.local_auto_patrol.active and int(disk().profile.wins)==2,"cold reload default off; no pending reward or autorun: "+str([opened,ui.screen,ui.scan_result.get("ok"),ui.block_save])):finish();return
	finish()
