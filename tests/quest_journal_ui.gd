extends "res://tests/journey_ui.gd"
var shots=""
var ns=0
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("QUEST_JOURNAL_TEST ",JSON.stringify({"passed":passed,"failures":failures,"stages":stations,"pictures":ns,"driver":DisplayServer.get_name()}))
	quit(0 if failures.is_empty() else 1)
func picture(n:String,v:Viewport=null)->void:
	if DisplayServer.get_name()=="headless" or shots=="":return
	var screen=v if v!=null else root
	for _ix in 4:await process_frame
	await RenderingServer.frame_post_draw
	var im:Image=screen.get_texture().get_image()
	if ck(im!=null and im.get_width()>400 and im.get_height()>250 and im.save_png(shots.path_join(n+".png"))==OK,"saved raster "+n):ns+=1
func clues_from_overview(j)->bool:
	var h=j.overview
	if not is_instance_valid(h) or not h.visible or not h.objects.has("clues"):return false
	h.objects["clues"].select(0);h.tree.item_selected.emit()
	if h.selected!="clues" or h.open_btn.disabled:return false
	h.open_btn.pressed.emit()
	return j.page.visible and not h.visible
func run()->void:
	root.size=Vector2i(1120,730)
	var iso=OS.get_environment("KX_JOURNAL_UI_HOME").simplify_path()
	if not ck(iso.is_absolute_path() and iso.get_file().begins_with("kx-journal-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(iso+"/") and not FileAccess.file_exists(SLOT),"exclusive test profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
		if a.begins_with("--shot-dir="):shots=a.trim_prefix("--shot-dir=")
	if not ck(DirAccess.dir_exists_absolute(external),"external root"):finish();return
	if shots!="" and not ck(DirAccess.dir_exists_absolute(shots),"existing private screenshot dir"):finish();return
	if not ck(await start_host(),"main scene to real map"):finish();return
	var w=ui.world_view;var j=w.find_child("QuestJournalHost",true,false)
	if not ck(j!=null and j.model.phase()==0 and is_instance_valid(j.page),"live journal attached"):finish();return
	var orig=JSON.parse_string(JSON.stringify(ui.profile))
	var e=InputEventKey.new();e.pressed=true;e.alt_pressed=true;e.keycode=KEY_Q
	j._unhandled_key_input(e);await process_frame
	var p=j.page
	if not ck(clues_from_overview(j),"Alt+Q overview to explicit old no-reward clue"):finish();return
	if not ck(p.visible and p.tab=="available" and p.selected.id=="3548" and p.go.disabled,"Alt+Q reads local availability; cross-map denied"):finish();return
	if not ck(p.skin.count>=7,"real skin multiple DDS loaded"):finish();return
	p.select_tab("archive")
	if not ck(p.listing.item_count>=4 and p.go.disabled,"multiple original rows, archive is not quest acceptance"):finish();return
	for idx in range(p._choices.size()):
		if p._choices[idx].id=="3752":p.listing.select(idx);p.listing.item_selected.emit(idx);break
	if not ck(p.selected.id=="3752" and p.info.text.contains("ALT+Q") and p.go.disabled,"opening tutorial indexed, no arbitrary teleport"):finish();return
	await picture("journal-archive",p);p.hide()
	if not ck(pick_map("5topure05-01"),"explicit selection, not a free journal warp"):finish();return
	var hudbutton
	for b in w.find_children("*","BaseButton",true,false):
		if b.tooltip_text.begins_with("打开任务手册"):hudbutton=b;break
	if not ck(hudbutton!=null,"original task HUD button"):finish();return
	hudbutton.pressed.emit();await process_frame
	if not ck(clues_from_overview(j),"original HUD to no-reward clue"):finish();return
	if not ck(p.visible and not p.go.disabled,"native task button opens/navigates on correct map"):finish();return
	await picture("journal-available",p);await picture("journal-world")
	for i in 4:
		if i>0:
			j._sync(true)
			if i==1:j.step_btn.pressed.emit()
			else:
				hudbutton.pressed.emit();await process_frame
				if not ck(clues_from_overview(j),"next original HUD to old no-reward clue"):finish();return
				if not ck(p.visible and not p.go.disabled,"journal in next state "+str(i)):finish();return
		if i!=1:p.go.pressed.emit()
		var npc=["4176","4175","4175","4177"][i]
		if not ck(w.state().poi_npc_id==npc and not p.visible,"blue original flag, no remote progress "+str(i)):finish();return
		if not ck(j.model.phase()==i,"route not completion "+str(i)):finish();return
		for _t in 1400:
			if w.state().steps_left==0:break
			w._process(.05)
		if not ck(w.can_talk_source_quest(),"path physically reaches original NPC "+str(i)):finish();return
		var ev=InputEventKey.new();ev.keycode=KEY_F;ev.pressed=true;w._unhandled_key_input(ev)
		var card=w.get_node_or_null("SourceQuestReadout")
		if not ck(card!=null and card.visible and not card._commit.disabled,"F opens the non-journal nearby action "+str(i)):finish();return
		if i==0:
			var blocker=ProjectSettings.globalize_path(SLOT)+".writing"
			var old_raw=FileAccess.get_file_as_bytes(SLOT);var old_profile=ui.profile.duplicate(true)
			if not ck(DirAccess.make_dir_absolute(blocker)==OK,"external lock at real no-award NPC"):finish();return
			card._commit.pressed.emit()
			var broken=OS.get_cmdline_user_args().has("--expect-broken")
			var stable=FileAccess.get_file_as_bytes(SLOT)==old_raw
			var unchanged=preload("res://quests/bamboo_trial/trial.gd").same_data(old_profile,ui.profile) and j.model.phase()==0 and not card._commit.disabled
			var leaked=j.model.phase()==1 and ui.profile.has("source_clue_earring")
			print("CLUE_ATOMIC_LOCK ",JSON.stringify({"file_same":stable,"live_unchanged":unchanged,"old_leak":leaked}))
			DirAccess.remove_absolute(blocker)
			if not ck(stable and (leaked if broken else unchanged),"no-award clue is not advanced before writing"):finish();return
			if broken:finish();return
		card._commit.pressed.emit();card.hide()
		j._sync(true)
		var ids=j.model.rows_for("done").map(func(a):return a.id)
		var active=j.model.rows_for("active").map(func(a):return a.id)
		stations.append([i+1,npc,ids,active])
		if not ck(j.model.phase()==i+1 and int(disk().profile.source_clue_earring.phase)==i+1,"only local clue transition saved "+str(i)):finish();return
		if i==0:
			if not ck(active==["3548"] and ids==[],"accepted first only"):finish();return
		if i==1:
			if not ck(active==[] and ids==["3548"] and j.model.rows_for("available")[0].id=="3549","second not accepted by first completing"):finish();return
	hudbutton.pressed.emit();await process_frame
	if not ck(clues_from_overview(j),"reopen completed no-reward clue"):finish();return
	if not ck(p.tab=="done" and p.listing.item_count==2 and p.go.disabled and j.step_btn.disabled,"two finished rehearsals; navigation and rewards disabled"):finish();return
	await picture("journal-done",p)
	var after=JSON.parse_string(JSON.stringify(disk().profile));after.erase("source_clue_earring");ck(after==orig,"No online or authored quest, money, XP, inventory, pet changes")
	if not ck(await reload_host(),"reads state after full app reload"):finish();return
	j=ui.world_view.find_child("QuestJournalHost",true,false)
	ck(j.model.phase()==4 and j.model.rows_for("done").size()==2 and not j.can_route(),"classifications stable after reload")
	finish()
