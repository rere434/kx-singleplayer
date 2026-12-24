extends "res://tests/ordinary_capture_host.gd"
var tg;var br;var hud;var where="boot";var log_={}
func finish():
	if where!="complete" and failures.is_empty():failures.append("early "+where)
	if is_instance_valid(ui):ui.free();ui=null
	print("FIELD_CAPTURE_TUG ",JSON.stringify({"passed":passed,"failures":failures,"where":where,"evidence":log_,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func at():
	var p=ui.stage._chest("enemy1")
	return p
func vp(p:Vector2)->Vector2:return ui.stage.get_global_transform_with_canvas()*p
func mouse(p:Vector2,button:int,pressed_:bool):
	var e=InputEventMouseButton.new();e.button_index=button;e.pressed=pressed_;e.position=vp(p);e.global_position=e.position;e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed_ and button==MOUSE_BUTTON_LEFT else 0
	root.push_input(e,true)
func motion(p:Vector2,down:bool):
	var e=InputEventMouseMotion.new();e.position=vp(p);e.global_position=e.position;e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0;root.push_input(e,true)
func gesture(from:Vector2,d:Vector2):
	motion(from,false);mouse(from,MOUSE_BUTTON_LEFT,true);motion(from+d,true);mouse(from+d,MOUSE_BUTTON_LEFT,false)
func snapshot()->Array:return [FileAccess.get_sha256(SLOT),br.sys.ticket(),br.sys.rng.state]
func host()->bool:
	if is_instance_valid(ui):ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var deadline=Time.get_ticks_msec()+300000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
	return ui.scan_result.get("ok",false) and not ui.block_save
func run():
	root.size=Vector2i(1280,780);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-field-tug-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"entirely empty isolated slot"):finish();return
	if not ck(await host() and ui.screen=="creation","normal original character creation"):finish();return
	var f=view(ui.body,"created");if not ck(f!=null,"creation form in main host"):finish();return
	f.name_input.text="捕兽小韵";f.name_input.text_changed.emit("捕兽小韵")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.profile.get("wins")==0 and ui.profile.get("gold")==0,"new ordinary character, no granted winnings"):finish();return
	if not ck(choose_map("southgate") and click("进入斗法") and await wait_for_owner(),"real original South Gate enemy encounter; actual owner's turn"):finish();return
	hud=ui.stage.get_node("BattleHUD");br=hud.wild_capture;tg=ui.stage.get_node_or_null("CaptureTug");where="input"
	if not ck(tg!=null and tg.source_verified and br.sys.choices()==["enemy1","enemy2"] and hud.modes=="order","verified native client r10 and existing field permits"):finish();return
	await process_frame;var p:Vector2=at();var step=Vector2(29,34);var before=snapshot();var issue0=tg.issue
	motion(p,false);mouse(p,MOUSE_BUTTON_LEFT,true)
	if not ck(tg.held=="enemy1" and hud.modes=="order" and snapshot()==before,"true viewport press grabs legal wild unit, no roll/payment on press"):finish();return
	motion(p+step,true);if not ck(tg.state=="release" and snapshot()==before,"down-right drag has visible armed feedback only"):finish();return
	var esc=InputEventKey.new();esc.keycode=KEY_ESCAPE;esc.pressed=true;root.push_input(esc,true)
	if not ck(tg.held=="" and tg.state=="cancelled" and snapshot()==before and tg.issue==issue0,"Esc cancels before release without advancing RNG"):finish();return
	gesture(p,Vector2(-33,-30));if not ck(tg.state=="cancelled" and snapshot()==before,"wrong direction does not capture or advance turn"):finish();return
	gesture(p,Vector2(52,1));if not ck(tg.state=="cancelled" and snapshot()==before,"horizontal move is not lower-right"):finish();return
	# New default short-click attacks. Exercise the original configurable select-only path explicitly here;
	# full default enemy damage and settlement are independently tested by direct_attack_click_host.gd.
	var direct=ui.stage.get_node("DirectAttackClick");var was_enabled=direct.config.enabled;direct.config.enabled=false
	gesture(p,Vector2.ZERO)
	direct.config.enabled=was_enabled
	if not ck(tg.issue==issue0 and snapshot()==before,"legacy select-only mode never secretly catches or attacks"):finish();return
	gesture(ui.stage._chest("hero1"),step);if not ck(tg.held=="" and tg.issue==issue0 and snapshot()==before,"friendly has no direct capture"):finish();return
	motion(p,false);mouse(p,MOUSE_BUTTON_LEFT,true);motion(p+step,true);mouse(p+step,MOUSE_BUTTON_RIGHT,true)
	if not ck(tg.held=="" and snapshot()==before,"right cancel while dragging leaves real battle unchanged"):finish();return
	where="failure/success";br.sys.rng.seed=roll(br.sys.chance(ui.sim.units.enemy1),false);var before_f=FileAccess.get_sha256(SLOT);var ticket=br.sys.ticket()
	gesture(p,step)
	if not ck(tg.issue==issue0+1 and br.response.get("code")=="miss" and ui.sim.units.has("enemy1") and br.sys.ticket()!=ticket and FileAccess.get_sha256(SLOT)==before_f,"first genuine capture misses: unchanged inventory, target stays, owner spends one turn"):finish();return
	if not ck(await wait_for_owner() and br.sys.choices().has("enemy1"),"actual other units resolve, owner has a valid next attempt"):finish();return
	p=at();br.sys.rng.seed=roll(br.sys.chance(ui.sim.units.enemy1),true);var gold=ui.profile.gold
	var before_write=snapshot();var lk=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lk)==OK,"deliberate isolated write lock, no data edited"):finish();return
	gesture(p,step);DirAccess.remove_absolute(lk)
	if not ck(br.response.get("code")=="disk" and ui.sim.units.has("enemy1") and snapshot()==before_write,"refused disk write restores RNG/turn/target and saved bytes"):finish();return
	gesture(p,step)
	if not ck(br.response.get("code")=="caught" and br.response.get("ok",false) and not ui.sim.units.has("enemy1") and ui.sim.units.has("enemy2") and ui.profile.gold==gold and ui.profile.wins==0,"real next capture removes only chosen wild enemy, no farmed kill or extra money"):finish();return
	var key=br.response.pet_id;var animal=disk().profile.capture.cages[key].pet;var uid=animal.birth6.uid;var sha=FileAccess.get_sha256(SLOT)
	mouse(p+step,MOUSE_BUTTON_LEFT,false)
	if not ck(disk().profile.capture.cages.size()==1 and FileAccess.get_sha256(SLOT)==sha and animal.birth6.acquired.monster_id=="10033" and animal.type_id=="100110","duplicate release cannot mint a second provable source individual"):finish();return
	if not ck(click("返回地图") and await host() and disk().profile.capture.cages[key].pet.birth6.uid==uid,"cold process reopens map with same actual wild sea lion UID and no reward"):finish();return
	log_={"monster":"10033","type":"100110","uid":uid,"earned_coin":gold,"fresh_hero":"捕兽小韵","tested":"real Godot viewport push_input; deterministic RNG for failure/success only"}
	where="complete";finish()
