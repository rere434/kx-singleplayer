extends "res://tests/journey_ui.gd"
var checked:Array=[]
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("STORY_UI ",JSON.stringify({"passed":passed,"failures":failures,"path":checked}));quit(0 if failures.is_empty() else 1)
func source_btn(w):
	var j=w.find_child("QuestJournalHost",true,false);j.open_journal()
	var b=j.page.find_child("OpenRewardingStory",true,false)
	if b==null:return null
	b.pressed.emit();return j
func run()->void:
	root.size=Vector2i(1120,730)
	var iso=OS.get_environment("KX_STORY_UI_HOME").simplify_path()
	if not ck(iso.is_absolute_path() and iso.get_file().begins_with("kx-story-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(iso+"/") and not FileAccess.file_exists(SLOT),"separate fresh profile"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(DirAccess.dir_exists_absolute(external) and await start_host(),"real app map source"):finish();return
	var w=ui.world_view;var j=source_btn(w)
	if not ck(j!=null and j.story_page.visible and j.story_page.names.item_count==3 and j.story_page.nav.disabled and j.story_page.act.disabled,"list 3, no cross-map navigation or acceptance from notebook"):finish();return
	j.story_page.hide()
	if not ck(pick_map("5topure05-01"),"pick source cave"):finish();return
	var before=JSON.parse_string(JSON.stringify(ui.profile))
	var exp=int(before.xp);var lv=int(before.level);var sum=0
	for i in 6:
		j=source_btn(w)
		if not ck(j!=null and j.story.status(ui.profile).stage==i,"correct phase "+str(i)):finish();return
		var page=j.story_page
		var row=j.story.status(ui.profile).row;var expected=["4176","4175","4175","4177","4177","4176"][i]
		if not ck(j.track.text.begins_with("剧情") and page.visible and not page.nav.disabled and page.act.disabled and page.terms.text.contains("12630") and page.terms.text.contains("15156"),"real rewards shown separately from local award"):finish();return
		page.nav.pressed.emit()
		if not ck(not page.visible and w.state().poi_npc_id==expected and j.story.status(ui.profile).stage==i,"route alone cannot write any stage "+str(i)):finish();return
		for t in 1300:
			if w.state().steps_left==0:break
			w._process(.05)
		if not ck(w.can_talk_source_quest(),"physical original NPC in valid range "+str(i)):finish();return
		var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;w._unhandled_key_input(e)
		if not ck(page.visible and not page.act.disabled,"F opens paid story once reached, not old clue dialog"):finish();return
		page.act.pressed.emit()
		if not ck(j.story.status(ui.profile).stage==i+1 and disk().profile.source_story_contract.stage==i+1,"commit persisted "+str(i)+": "+page.notice.text):finish();return
		j._story_confirm(i)
		if not ck(j.story.status(ui.profile).stage==i+1,"stale submit ignored "+str(i)):finish();return
		if i%2==1:sum+=int(row.actual_xp)
		var state=j.story.status(ui.profile);checked.append([i+1,expected,state.bag.get("2011200",0),state.receipts.size(),int(ui.profile.level),int(ui.profile.xp)])
		if not ck(int(ui.profile.level)*100+int(ui.profile.xp)==lv*100+exp+sum and int(state.bag.get("2011200",0))==(1 if i==0 else 0),"XP and visible quest item count "+str(i)):finish();return
		page.hide()
		if i==0 or i==3:
			if not ck(await reload_host(),"cold restart mid-chain "+str(i)):finish();return
			w=ui.world_view
			if not ck(w.state().map=="5topure05-01","resumed on proper map"):finish();return
	if not ck(await reload_host(),"restart after third award"):finish();return
	w=ui.world_view;j=source_btn(w);var last=j.story.status(ui.profile)
	if not ck(j.track.text.contains("已结算") and last.done and last.receipts.size()==3 and last.bag.is_empty() and j.story_page.act.disabled and j.story_page.nav.disabled and sum==378,"three one-time awards, no repeat after reopening"):finish();return
	var after=JSON.parse_string(JSON.stringify(disk().profile));after.erase("source_story_contract");after.xp=before.xp;after.level=before.level
	ck(after==before and not disk().profile.has("source_clue_earring"),"not legacy practice, no fabricated silver/pet XP/bag entries")
	finish()
