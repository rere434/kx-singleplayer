extends "res://tests/adventure_first_pet.gd"
const Boss=preload("res://game/local_world_boss.gd")
const Potion=preload("res://game/double_experience_potion.gd")
const XP=preload("res://game/experience_progression.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("LOCAL_WORLD_BOSS "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func cfg(path:String,d:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func ordinary_win()->bool:return click("进入斗法") and await auto_win() and click("返回地图")
func host_panel():return ui.world_view.find_child("LocalWorldBossHost",true,false) if ui.screen=="world" else null
func begin_boss()->bool:
	var h=host_panel()
	if h==null or not h.entry.visible:return false
	h.entry.pressed.emit()
	if not h.opened or h.start.disabled:return false
	h.start.pressed.emit()
	return ui.screen=="battle" and not ui.local_boss_session.is_empty()
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-world-boss-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated fresh formal profile"):finish();return
	cfg("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":20})
	cfg(Boss.LOCAL,{"chance_bp":10000,"daily_limit":2})
	if not ck(await new_adventure() and ui.profile.has(XP.KEY) and not ui.profile.inventory.has(Potion.ID) and not ui.profile.has(Boss.KEY),"actual original world with no free potion or artificial offer"):finish();return
	var source_model=Boss.new()
	if not ck(source_model.prepare(ui.source),"actual original Boss25189→841100→look101 and original robust skeletal clips: "+source_model.why):finish();return
	if not ck(await ordinary_win(),"true first native field ordinary victory"):finish();return
	var p=disk().profile;var t=p.get(Boss.KEY,{}).get("ticket",{})
	if not ck(p.wins==1 and p.gold==72 and t.get("state")=="offered" and t.parent in p.claimed and t.companion=="412600" and not p.inventory.has(Potion.ID),"one saved optional offer from actual original field win only, not pre-award"):finish();return
	var first=t.id
	if not ck(begin_boss() and ui.sim.units.enemy1.source_type=="841100" and ui.stage.loaded.enemy1 and ui.stage.actors.enemy1.unit_id=="monster_101" and ui.sim.units.enemy2.source_type=="412600","actual original boss/model and explicitly local ordinary company in real arena"):finish();return
	if not ck(ui.sim.battle_id=="local-original-boss/"+first and ui.stage.get_node("BattleHUD").wild_capture==null and disk().profile[Boss.KEY].ticket.state=="engaged","independent ticket and cannot capture original boss via ordinary route"):finish();return
	ui.stage.get_node("BattleHUD").leave_btn.pressed.emit()
	if not ck(ui.screen=="world" and disk().profile.wins==1 and disk().profile.gold==72 and disk().profile[Boss.KEY].ticket.state=="spent" and not disk().profile.inventory.has(Potion.ID),"abandon unfinished original boss consumes only offer; no ordinary or potion reward"):finish();return
	if not ck(await ordinary_win(),"second actual normal victory creates second optional challenge"):finish();return
	p=disk().profile;t=p[Boss.KEY].ticket
	if not ck(t.id!=first and t.state=="offered" and p[Boss.KEY].offered==2 and p.wins==2 and p.gold==144,"second distinct daily opportunity with unique ordinary parent"):finish();return
	var second=t.id
	# Cold restart before challenge: original saved offer remains, not re-rolled.
	ui.free();ui=null;await process_frame;ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var deadline=Time.get_ticks_msec()+95000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<deadline:await process_frame
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	if not ck(opened and ui.screen=="world" and ui.profile[Boss.KEY].ticket.id==second and host_panel().entry.visible,"cold restart original pending ticket unchanged"):finish();return
	if not ck(begin_boss() and ui.sim.battle_id=="local-original-boss/"+second and ui.stage.loaded.enemy1 and ui.stage.loaded.enemy2,"actual second original boss challenge"):finish();return
	p=disk().profile;var expected=XP.preview(p,"hero",int(p.level),int(p.xp),90,100,250)
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test save lock");lock.close()
	if not ck(await auto_win(),"actual battle auto commands defeat original animated boss"):finish();return
	if not ck(ui.sim.units.enemy1.hp==0 and disk().profile[Boss.KEY].ticket.state=="engaged" and not disk().profile.inventory.has(Potion.ID) and disk().profile.wins==2 and disk().profile.gold==144,"actual victory while write locked no claim or XP/gold/wins"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	var retry=ui.stage.get_node("BattleHUD").find_child("RetryOriginalBoss",true,false)
	if not ck(retry!=null and retry.visible,"actual pending boss reward retry"):finish();return
	retry.pressed.emit()
	var after=disk().profile
	if not ck(after[Boss.KEY].ticket.state=="won" and after[Boss.KEY].ticket.paid==90 and after.inventory[Potion.ID]==1 and after.wins==2 and after.gold==144 and int(after.level)==expected.level and int(after.xp)==expected.xp and after.pets==p.pets,"actual boss only XP90 + one original bottle, no duplicate ordinary silver/pet/win"):finish();return
	ui.refresh_battle();ck(disk().profile.inventory[Potion.ID]==1 and disk().profile[Boss.KEY].ticket.paid==90,"actual victory refresh cannot replay reward")
	ui.stage.get_node("BattleHUD").leave_btn.pressed.emit()
	if not ck(ui.screen=="world" and not host_panel().entry.visible and click("幻兽与装备") and click("装备与战利品"),"same original map restored and genuine earned original bottle in bag"):finish();return
	var bag=null
	for x in ui.body.find_children("*","VBoxContainer",true,false):
		if x.has_method("_set_model"):bag=x;break
	if not ck(bag!=null and bag.owned.has(Potion.ID),"natural boss-earned source ID appears in actual bag (no fixture)"):finish();return
	bag.show_purchase(Potion.ID);var i=bag.owned.find(Potion.ID)%40
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;bag._right_click(ev,i);await process_frame
	var h=ui.world_view.find_child("DoubleExperienceHost",true,false)
	if not ck(h!=null and h.opened,"actual earned bottle opens use confirmation"):finish();return
	h.confirm.pressed.emit();await process_frame
	p=disk().profile;expected=XP.preview(p,"hero",int(p.level),int(p.xp),90,100,250)
	if not ck(not p.inventory.has(Potion.ID) and p[Potion.KEY].end-p[Potion.KEY].start==900,"truly earned bottle consumed normally, original status persisted"):finish();return
	if not ck(await ordinary_win(),"third true ordinary win under actually acquired potion"):finish();return
	after=disk().profile
	if not ck(after.wins==3 and after.gold==216 and int(after.level)==expected.level and int(after.xp)==expected.xp and after[Boss.KEY].offered==2 and after[Boss.KEY].ticket.id==second and after[Boss.KEY].ticket.state=="won" and not host_panel().entry.visible,"actual doubled normal hero XP, daily offer cap prevents further boss, no second potion"):finish();return
	measures={"native_Boss":Boss.BOSS,"type":Boss.TYPE,"model":Boss.LOOK,"ordinary_wins":after.wins,"silver":after.gold,"actual_boss_xp":90,"actual_potion_earned_and_used":1,"offers":after[Boss.KEY].offered,"fixture_probability":10000,"original_source_stats_known":false}
	finish()
