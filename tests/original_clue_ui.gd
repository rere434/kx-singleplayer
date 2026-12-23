extends "res://tests/journey_ui.gd"
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("ORIGINAL_CLUE_UI_TEST ",JSON.stringify({"passed":passed,"failed":failures,"stages":stations,"headless":DisplayServer.get_name()=="headless"}))
	quit(0 if failures.is_empty() else 1)
func key(w,k)->void:
	var event=InputEventKey.new();event.keycode=k;event.pressed=true;w._unhandled_key_input(event)
func talk(w,npc:String)->bool:
	key(w,KEY_O)
	var v=w._poi_dialog
	var limit=Time.get_ticks_msec()+25000
	while not v._loaded and Time.get_ticks_msec()<limit:await process_frame
	if not ck(v._loaded,"live map source index ready"):return false
	var domain_i=-1
	for i in range(1,v._domain.item_count):
		if str(v._domain.get_item_metadata(i))=="10089":domain_i=i;break
	if not ck(domain_i>0,"exact domain in O menu"):return false
	v._domain.select(domain_i);v._domain.item_selected.emit(domain_i)
	var row_i=-1
	for i in v._detail.size():
		var r=v._detail[i]
		if r.kind=="原NPC图标" and str(r.npc_id)==npc and not r.get("quests",[]).is_empty():row_i=i;break
	if not ck(row_i>=0,"anchored original npc "+npc):return false
	var row=v._detail[row_i];v._list.select(row_i);v._list.item_selected.emit(row_i)
	var old=w.state().cell
	if not ck(v.mark_selection() and w.state().cell==old and not w.state().engaged,"mark never moves player"):return false
	var pos=Vector2i(row.cell[0],row.cell[1])
	if maxi(absi(old[0]-pos.x),absi(old[1]-pos.y))>1:
		if not ck(not w.request_source_quest(),"not allowed until contact"):return false
	if not ck(w.move_to_cell(pos),"normal pathfinder "+npc):return false
	# Only advance ordinary map movement; never write cell / call quest handler ourselves.
	for _i in 1000:
		if w.state().steps_left==0:break
		w._process(.05)
	if not ck(w.state().cell==row.cell and w.can_talk_source_quest(),"actually reached "+npc):return false
	key(w,KEY_F)
	return true
func run()->void:
	root.size=Vector2i(1280,800)
	var isolation=OS.get_environment("KX_CLUE_UI_HOME").simplify_path()
	if not ck(isolation.is_absolute_path() and isolation.get_file().begins_with("kx-clue-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(isolation+"/") and OS.get_environment("HOME").simplify_path()==isolation and not FileAccess.file_exists(SLOT) and not FileAccess.file_exists("user://connection.json"),"refuse unsafe/nonempty profile"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path() and DirAccess.dir_exists_absolute(external),"external input"):finish();return
	if not ck(await start_host(),"real source to original map picker"):finish();return
	if not ck(pick_map("5topure05-01") and ui.journey.summary().status=="idle","free roam cave independent of authored four-map quest"):finish();return
	var before=JSON.parse_string(JSON.stringify(ui.profile))
	for i in 4:
		var npc:String=["4176","4175","4175","4177"][i];var w=ui.world_view
		if i!=2:
			if not await talk(w,npc):finish();return
		var page=w.get_node_or_null("SourceQuestReadout")
		if not ck(page!=null and page.visible and not page._commit.disabled and page._phase==i,"map signal opens at verified node phase "+str(i)):finish();return
		if i==0:
			var j=w.find_child("QuestJournalHost",true,false)
			if not ck(page._back.texture!=null and page._close.icon!=null and page._commit.icon!=null and page._story.visible and page._summary.text.contains("未核实"),"real source speech frame and icons, no misassigned appearance"):finish();return
			await process_frame
			var body_extent=Rect2(Vector2.ZERO,Vector2(page._design_size))
			print("NPC_RECT ",JSON.stringify({"page":str(body_extent),"title":str(page._title.get_global_rect()),"summary":str(page._summary.get_global_rect()),"commit":str(page._commit.get_global_rect()),"goal":str(page._goal.get_rect())}))
			if not ck(page._summary.get_rect().size.y<50 and body_extent.encloses(page._commit.get_global_rect()) and page._goal.size.y>20,"title and action row fit compact speech window rather than overflow"):finish();return
			var before_click=JSON.stringify(ui.profile)
			page._more.pressed.emit()
			if not ck(page._details.visible and page._source.text.contains("不是逐句NPC台词"),"detail distinguishes original description from missing exact speech"):finish();return
			page._more.pressed.emit();page._story.pressed.emit()
			if not ck(not page.visible and j!=null and j.story_page.visible and not j.story_page.act.disabled and before_click==JSON.stringify(ui.profile),"verified dialogue opens the rewarding story but does not accept or award"):finish();return
			j.story_page.hide();key(w,KEY_F)
			if not ck(page.visible and not j.story_page.visible,"one modal only when returning to this NPC"):finish();return
		var label=page._commit.text
		page._commit.pressed.emit()
		if not ck(disk().profile.source_clue_earring.phase==i+1 and disk().profile.source_clue_earring.earring==(1 if i==0 else 0),"one local saved transition "+str(i)):finish();return
		stations.append({"phase":i+1,"npc":npc,"cell":w.state().cell,"action":label})
		if i!=1:page.hide()
		if i==0:
			if not ck(await reload_host() and ui.profile.source_clue_earring.phase==1 and ui.profile.source_clue_earring.earring==1 and ui.world_view.state().map=="5topure05-01","reload during delivery"):finish();return
	if not ck(await reload_host() and ui.profile.source_clue_earring.phase==4,"completed local clue survives restart"):finish();return
	if not await talk(ui.world_view,"4177"):finish();return
	var completed=ui.world_view.get_node("SourceQuestReadout")
	if not ck(completed._commit.disabled and completed._phase==4,"finished readout cannot repay or advance"):finish();return
	var after=JSON.parse_string(JSON.stringify(disk().profile))
	after.erase("source_clue_earring")
	ck(after==before,"no original completion flag, leveling, XP, real inventory, currency, pet or journey changes")
	finish()
