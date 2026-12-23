extends "res://tests/task_overview_host.gd"
const D=preload("res://quests/dialogue/robber.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("ROBBER_DIALOGUE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations}));quit(0 if failures.is_empty() else 1)
func total(p:Dictionary)->int:return int(p.level)*int(ui.book.values.level_xp)+int(p.xp)
func f_key():
	var e=InputEventKey.new();e.pressed=true;e.keycode=KEY_F;ui.world_view._unhandled_key_input(e)
func go_robber(category:String)->bool:
	if not ck(show_row("3603",category) and press(overview().route_btn),"master route to actual original robber"):return false
	var w=ui.world_view
	if not ck(await wait_until(func():return w.state().steps_left==0 and w.can_talk_source_quest(),60000) and w.state().poi_npc_id=="4176" and w.state().poi_cell==[52,46],"actual natural walk reaches original 4176(52,46)"):return false
	f_key();var j=journal()
	return ck(j.dialogue_page.visible and j.story_kind=="3603" and not j.dialogue_page.act.disabled and (j.story_page==null or not j.story_page.visible),"real onsite F opens single paid original dialogue, not patrol/earring")
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-robber-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated blank formal slot"):done();return
	if not ck(await boot() and ui.screen=="creation","normal --play creation"):done();return
	var f=form(ui.body)
	if not ck(f!=null and f.service.schools.has(4),"real Zen formal role"):done();return
	if f.chosen!=4:f.school_buttons[4].pressed.emit()
	if f.leader!=0:f.body_buttons[0].pressed.emit()
	f.name_input.text="听雨行者";f.name_input.text_changed.emit("听雨行者")
	if not ck(click("核对创建信息") and click("确认新建并保存") and ui.screen=="world" and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"genuine one-pet adventure, no injected rewards"):done();return
	var start=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(open_overview() and await wait_until(func():return not overview().loading and journal().dialogue!=null,120000) and select_row("3603") and row(overview(),"3603").cat=="available" and overview().prize.text.contains("13235") and overview().prize.text.contains("15882"),"actual source dialogue shown with original reward distinction"):done();return
	var h=overview()
	if not ck(press(h.open_btn) and journal().dialogue_page.visible and journal().dialogue_page.act.disabled and journal().dialogue_page.names.item_count==1 and journal().dialogue_page.body.text.contains("算命先生") and journal().dialogue_page.terms.text.contains("4979") and FileAccess.get_file_as_bytes(SLOT)==raw,"original text seen; remote and read-only UI cannot accept"):done();return
	journal().dialogue_page.hide()
	if not ck(show_row("3603","available"),"select same original contract"):done();return
	if not await map_route("5topure05-01","3603",true):done();return
	if not await go_robber("available"):done();return
	var pg=journal().dialogue_page;var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(pg.act.text=="受领本段委托" and DirAccess.make_dir_absolute(lock)==OK and press(pg.act) and not ui.profile.has(D.KEY) and FileAccess.get_file_as_bytes(SLOT)==raw,"onsite accept write failure preserves untouched old slot"):DirAccess.remove_absolute(lock);done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(pg.act) and ui.profile[D.KEY].phase==1 and disk().profile[D.KEY].phase==1 and ui.profile[D.KEY].xp==0 and total(start)==total(ui.profile),"actual first F contact plus explicit accept writes only receipt"):done();return
	var accepted=FileAccess.get_file_as_bytes(SLOT)
	if not ck(pg.act.disabled and not press(pg.act) and FileAccess.get_file_as_bytes(SLOT)==accepted,"fresh F required; consecutive confirm cannot hand in"):done();return
	pg.hide()
	if not ck(await boot() and ui.screen=="world" and ui.world_view.state().map=="5topure05-01" and ui.profile[D.KEY].phase==1 and FileAccess.get_file_as_bytes(SLOT)==accepted,"cold start after real acceptance, exactly same receipt"):done();return
	if not await go_robber("ready"):done();return
	pg=journal().dialogue_page
	if not ck(pg.act.text=="交付并领取经验" and DirAccess.make_dir_absolute(lock)==OK and press(pg.act) and ui.profile[D.KEY].phase==1 and FileAccess.get_file_as_bytes(SLOT)==accepted,"actual return-dialogue save failure does not pay"):DirAccess.remove_absolute(lock);done();return
	DirAccess.remove_absolute(lock)
	if not ck(press(pg.act) and disk().profile[D.KEY].phase==2 and disk().profile[D.KEY].xp==132 and total(ui.profile)-total(start)==132,"true second F and confirmation award exactly132 local hero XP"):done();return
	var p=disk().profile;var paid=FileAccess.get_file_as_bytes(SLOT)
	if not ck(pg.act.disabled and not press(pg.act) and p.gold==start.gold and p.wins==start.wins and Compare.same_data(p.pets,start.pets) and Compare.same_data(p.get("inventory",{}),start.get("inventory",{})) and not p.has("source_story_contract") and not p.has("native_patrol_3606") and not p.has("native_hunt_3557") and not p.has("native_hunt_3560"),"one receipt, no injected ordinary progression/items or old task flags"):done();return
	if not ck(await boot() and ui.screen=="world" and ui.profile[D.KEY].phase==2 and FileAccess.get_file_as_bytes(SLOT)==paid,"cold boot after confirmed one-time reward, unchanged bytes"):done();return
	if not ck(show_row("3603") and await wait_until(func():return not overview().loading,120000) and row(overview(),"3603").cat=="done" and overview().route_btn.disabled and press(overview().open_btn) and journal().dialogue_page.act.disabled and FileAccess.get_file_as_bytes(SLOT)==paid,"master completed receipt readable but never pays again"):done();return
	journal().dialogue_page.hide()
	if not ck(show_row("story","available") and row(overview(),"3606").cat=="available" and row(overview(),"3607").cat=="check","unrelated paid earring and patrol with unresolved original predecessor remain independent"):done();return
	stations.append({"id":3603,"original_npc":4176,"original_map":"10089","local_xp":132,"original_hero":13235,"original_yuan":15882,"ordinary_wins":0,"gold":0})
	done()
