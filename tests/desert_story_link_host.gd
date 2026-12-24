extends "res://tests/task_overview_host.gd"
## A genuine cave save + an explicitly authored local route terrain fixture;
## check exact domain travel, not original desert graphics or earned rewards.
const Link=preload("res://quests/local_routes/desert_story_link.gd")
const Handoff=preload("res://quests/handoff/contract.gd")
const Travel=preload("res://game/local_travel.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("DESERT_LINK_DONE ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations,"authored_desert_only":true,"original_desert_verified":false}));quit(0 if failures.is_empty() else 1)
func dispatch_ready():
	var m=journal().npc_dispatch
	if not m.win.visible:m.open()
	var i=-1
	for k in m.plans.size():
		if m.plans[k].id=="3561":i=k
	if i<0:return null
	if m.selected!="3561":m.listing.select(i);m.listing.item_selected.emit(i)
	if not await wait_until(func():return m.reading=="" and m.requested=="",180000):return null
	return m
func walk()->bool:
	for i in 12000:
		if ui.world_view.state().steps_left==0:return true
		ui.world_view._process(.05)
	return false
# Visiting the actual original logical map triggers a separate existing
# discovery achievement, but it is only READY/unclaimed. Do not mistake
# this old system for a quest reward or suppress it in user code.
func unchanged_rewards(a:Dictionary,b:Dictionary)->bool:
	var x=a.duplicate(true);var y=b.duplicate(true)
	var xa=x.get("local_person_achievements",{});var ya=y.get("local_person_achievements",{})
	x.erase("local_person_achievements");y.erase("local_person_achievements")
	if not Compare.same_data(x,y) or xa.is_empty() or ya.is_empty():return false
	for k in xa:
		if k!="records" and not Compare.same_data(xa[k],ya.get(k)):return false
	for k in xa.records:
		if not Compare.same_data(xa.records[k],ya.records.get(k)):return false
	for k in ya.records:
		if not xa.records.has(k):
			var r=ya.records[k]
			if r.get("state")!="ready" or int(r.get("claimed",-1))!=0 or int(r.get("xp",-1))!=0 or int(r.get("points",-1))!=0:return false
	return true
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path();var input="";var crossed=false;var baseline_file=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--original="):input=a.trim_prefix("--original=")
		elif a=="--resume-crossed":crossed=true
		elif a.begins_with("--baseline="):baseline_file=a.trim_prefix("--baseline=")
	if not ck(home.get_file().begins_with("kx-desert-link-proof-") and FileAccess.file_exists(SLOT),"isolated genuine earlier cave slot in authored local fixture"):done();return
	var old=Link.new()
	ck(not old.prepare(input,"",{Link.C:Link.CAVE,Link.D:Link.DESERT},{Link.D:[Vector2i(103,166)]}) and old.why.contains("newdesert.dmap"),"actual reduced original source remains locked for missing desert, no bypass")
	# Synthetic large walkable grid: old hard 20k BFS would stop far before goal.
	var mask=PackedByteArray();mask.resize(240*180);mask.fill(1)
	var g={"cols":240,"rows":180,"grid":mask}
	var route=Travel.path(g,Vector2i(2,2),Vector2i(235,175))
	ck(not route.is_empty() and route[-1]==Vector2i(235,175) and route.size()==233,"large authored collision grid proves no arbitrary 20k cutoff")
	mask[1]=0;mask[240]=0;g.grid=mask
	ck(Travel.path(g,Vector2i(0,0),Vector2i(1,1)).is_empty(),"same no corner cut in densely indexed path")
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	if crossed:
		await resume_crossed(baseline_file);return
	if not ck(await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000) and ui.screen=="world" and ui.world_view.state().map==Link.CAVE,"actual prior saved character resumes existing real cave without new slot"):done();return
	var baseline=disk().profile
	if not ck(show_row("npc_dispatch") and press(overview().open_btn),"actual same existing original task journal dispatch entry"):done();return
	var m=await dispatch_ready()
	if not ck(m!=null and m._loaded().readiness().ok and m.links.get("3561")!=null and m.links["3561"].ready and m.act.disabled and not m.nav.disabled and m.nav.text.contains("行旅站"),"reviewed original 3561 known target, authored desert bridge ready, no premature quest accept"):
		if m!=null:print(m.body.text);print(m.links.get("3561").why if m.links.get("3561")!=null else "missing link")
		done();return
	ck(not m.links["3561"].native.proof.proof("10089-0").ok and m.links["3561"].native.by_file[Link.DESERT].size()==2,"actual source alias not original reciprocal R gate")
	var d=m.links["3561"].decision(ui.world_view,Link.D)
	if not ck(d.mode=="walk" and d.ok and press(m.nav) and walk() and m.links["3561"].decision(ui.world_view,Link.D).mode=="cross","actual original cave walk to local visible station, no direct map warp"):done();return
	m=await dispatch_ready()
	if not ck(m!=null and not m.nav.disabled and m.nav.text.contains("确认") and press(m.nav) and m.selector.visible,"actual explicit cross-domain dialog at physical station"):done();return
	m.selector.get_cancel_button().pressed.emit();await process_frame
	ck(ui.world_view.state().map==Link.CAVE and unchanged_rewards(baseline,disk().profile),"cancel leaves actual cave and prior character")
	m.nav.pressed.emit()
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("isolated failure lock");lock.close()
	m.selector.get_ok_button().pressed.emit();m.selector.hide();await process_frame
	ck(ui.world_view.state().map==Link.CAVE and unchanged_rewards(baseline,disk().profile),"isolated write failure refuses transfer, no state or reward changed")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	m.nav.pressed.emit();m.selector.get_ok_button().pressed.emit();m.selector.hide();await process_frame
	if not ck(ui.world_view.state().map==Link.DESERT and ui.world_view.state().known_travel_domain==Link.D and disk().world.logical_arrival==Link.D and unchanged_rewards(baseline,disk().profile),"explicit confirmed local entry to AUTHORED desert selects exact 2080, no task receipt or XP"):done();return
	# After entry the genuine source objective requires actual local walking/F.
	# Do not commit any quest reward on this artificial floor.
	if not ck(not m.nav.disabled and m.act.disabled and press(m.nav) and walk() and ui.world_view.can_talk_source_quest(),"original exact NPC marker reachable on authored terrain, no remote accept"):done();return
	var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;ui.world_view._unhandled_key_input(e);await process_frame
	ck(m.win.visible and not m.act.disabled and m.contact_phase==0 and not ui.profile.get(Handoff.KEY,{}).has("3561") and unchanged_rewards(baseline,disk().profile),"actual F enables original acceptance, not executed on fixture")
	# Transfer receipt must preserve exact alias on cold start, not require new role.
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	ck(await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000) and ui.screen=="world" and ui.world_view.state().map==Link.DESERT and ui.world_view.state().known_travel_domain==Link.D and unchanged_rewards(baseline,disk().profile),"cold same slot retains explicit 2080 logical domain and no earned flag")
	stations.append({"actual_cave":true,"authored_desert":true,"original_descriptor":true,"logical_domain":"2080","no_reward":true});done()
func resume_crossed(baseline_file:String)->void:
	var old=JSON.parse_string(FileAccess.get_file_as_string(baseline_file)).profile
	if not ck(await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000) and ui.screen=="world" and ui.world_view.state().map==Link.DESERT and ui.world_view.state().known_travel_domain==Link.D and unchanged_rewards(old,disk().profile),"cold prior actual cross receipt selects 2080, only independent unclaimed discovery possible; no quest award"):done();return
	if not ck(show_row("npc_dispatch") and press(overview().open_btn),"actual existing task menu in cold new domain"):done();return
	var m=await dispatch_ready()
	if not ck(m!=null and m._loaded().readiness().ok and m.act.disabled and not m.nav.disabled and press(m.nav) and walk() and ui.world_view.can_talk_source_quest(),"actual prior cold explicit domain gives exact original NPC waypoint, no remote accept"):done();return
	var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;ui.world_view._unhandled_key_input(e);await process_frame
	if not ck(m.win.visible and not m.act.disabled and m.contact_phase==0 and not ui.profile.get(Handoff.KEY,{}).has("3561") and unchanged_rewards(old,disk().profile),"actual F native task entry at original ID, test does not commit reward on artificial floor"):done();return
	# Reproduce the real issue: selecting physical terrain alone leaves the
	# shared original alias unproved. The explicit local bridge gives a way
	# back via the unique cave rather than enabling the original quest here.
	m.cancel()
	if not ck(ui.select_world_map(Link.DESERT) and ui.world_view.state().known_travel_domain=="","ordinary physical selection deliberately loses exact alias"):done();return
	m=await dispatch_ready()
	var bridge=m.links.get("3561") if m!=null else null
	if not ck(m!=null and bridge!=null and bridge.decision(ui.world_view,Link.D).mode=="via_cave" and not m.nav.disabled and m.act.disabled and m.nav.text.contains("先到古洞"),"wrong/blank shared alias cannot accept; explicit cave route visible"):done();return
	m.cancel()
	# Multi-hunt uses the same original link, without an actual defeat.
	journal().multi_hunt.open();var h=journal().multi_hunt
	if not ck(await wait_until(func():return h.reading=="" and h.requested=="",180000) and h.q!=null and h.q.src.readiness().targets_ready and h.q.src.readiness().entry_ready and h.link!=null and h.link.ready and h.act.disabled and h.go.text.contains("先到古洞"),"original two-target source and same exact alias guard in multi-hunt page (authored floor only)"):
		if h.q!=null:print(h.info.text);print(h.hint.text);print(h.link.why if h.link!=null else "missing link")
		done();return
	ck(unchanged_rewards(old,disk().profile),"no actual quest reward, gear or XP persisted by either original page")
	stations.append({"actual_cave":true,"authored_desert":true,"existing_cross_cold":true,"wrong_alias_blocked":true,"no_quest_reward":true});done()
