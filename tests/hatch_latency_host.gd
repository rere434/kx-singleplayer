extends "res://tests/adventure_first_pet.gd"
# Actual normal-play timing, not a synthetic full client or graphics FPS benchmark.
var intervals={}
func add(k:String,us:int):
	if not intervals.has(k):intervals[k]=[]
	intervals[k].append(float(us)/1000.)
func timed_click(k:String,label:String)->bool:
	var t=Time.get_ticks_usec();var yes=click(label);add(k,Time.get_ticks_usec()-t);return yes
func ready(panel)->bool:
	return panel.service.index!=null and panel.service.index.phase=="ready" and panel.service.quote().ok
func wait_ready(panel,k:String)->bool:
	var start=Time.get_ticks_usec()
	var last=start
	while not ready(panel) and Time.get_ticks_usec()-start<30000000:
		await process_frame
		var t=Time.get_ticks_usec();add(k+"_frame",t-last);last=t
	add(k,Time.get_ticks_usec()-start);return ready(panel)
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	var stats={}
	for k in intervals:
		var a=intervals[k].duplicate();a.sort()
		stats[k]={"n":a.size(),"median":(a[(a.size()-1)/2]+a[a.size()/2])*.5,"max":a[-1]}
		if not k.ends_with("_frame"):stats[k].values_ms=intervals[k]
	print("HATCH_LATENCY ",JSON.stringify({"passed":passed,"errors":failures,"samples_ms":stats,"result":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(h.get_file().begins_with("kx-latency-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated actual source"):finish();return
	var f=FileAccess.open(Hatch.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"seconds":3}));f.close()
	if not ck(await new_adventure(),"actual new adventure"):finish();return
	if not ck(click("进入斗法") and await auto_win() and click("返回地图") and int(ui.profile.gold)==72,"actual first battle wins72"):finish();return
	await process_frame
	var idx=ui.book.egg_catalog
	var st=Time.get_ticks_usec()
	for i in 12:await process_frame
	add("ordinary_idle_12_frames",Time.get_ticks_usec()-st)
	if not ck(idx.phase=="new","no index workload on ordinary exploration before open"):finish();return
	if not ck(timed_click("cold_pet_page","捕兽与出征") and timed_click("cold_open","孵化所"),"cold open real hatch tab"):finish();return
	var pg=page();var panel=pg.hatch_panel
	if not ck(await wait_ready(panel,"cold_ready"),"cold source and selected ready"):finish();return
	var old=ui.profile.duplicate(true)
	for i in 3:
		if not ck(click("出征") and timed_click("tab_reopen","孵化所"),"switch tab"):finish();return
	for i in 3:
		if not ck(click("返回探索") and click("捕兽与出征") and timed_click("page_reopen","孵化所"),"warm page reopen"):finish();return
		pg=page();panel=pg.hatch_panel
		if not ck(await wait_ready(panel,"warm_ready"),"warm ready"):finish();return
	for i in 3:
		if not ck(timed_click("rescan","重新检查资料") and await wait_ready(panel,"rescan_ready"),"explicit rescan ready"):finish();return
	for i in 6:
		st=Time.get_ticks_usec();panel._process(1.01);add("refresh_empty",Time.get_ticks_usec()-st)
	if not ck(Trial.same_data(ui.profile,old),"all browsing read only"):finish();return
	var chosen=-1
	for i in panel.species_picker.item_count:
		if str(panel.species_picker.get_item_metadata(i).type_id)=="200110":chosen=i;break
	st=Time.get_ticks_usec();panel.species_picker.select(chosen);panel.species_picker.item_selected.emit(chosen);add("choose_firecloud",Time.get_ticks_usec()-st)
	if not ck(await wait_ready(panel,"selection_ready") and panel.service.selected=="200110" and timed_click("preview","核对购蛋") and timed_click("confirm","确认购蛋") and int(ui.profile.gold)==32,"actual paid once"):finish();return
	var job=ui.profile.egg_hatch.job.duplicate(true)
	for i in 6:
		st=Time.get_ticks_usec();panel._process(1.01);add("refresh_pending",Time.get_ticks_usec()-st)
	if not ck(click("返回探索") and await reload_host(),"cold resume actual saved egg"):finish();return
	if not ck(click("捕兽与出征") and timed_click("cold_pending_open","孵化所"),"show pending after reload"):finish();return
	pg=page();panel=pg.hatch_panel
	var limit=Time.get_ticks_msec()+30000
	var wait_start=Time.get_ticks_usec();var last=wait_start
	while panel.claim_btn.disabled and Time.get_ticks_msec()<limit:
		await process_frame
		var t=Time.get_ticks_usec();add("pending_ready_frame",t-last);last=t
	add("pending_ready",Time.get_ticks_usec()-wait_start)
	if not ck(not panel.claim_btn.disabled and timed_click("claim",panel.claim_btn.text) and ui.profile.pets.has(job.id) and Trial.same_data(ui.profile.pets[job.id].birth6,job.pet.birth6),"claim same individual"):finish();return
	measures={"real_ready":ui.book.egg_catalog.summary().states.get("ready",0),"original_sample":true,"gold":ui.profile.gold,"uid":job.pet.birth6.uid}
	finish()
