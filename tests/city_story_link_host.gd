extends "res://tests/desert_story_link_host.gd"
## Real earlier role and original cave, two deliberately authored colored
## floors for the desert/city absent from cloud. No original city reward.
const City=preload("res://quests/local_routes/city_story_link.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("CITY_LINK_DONE ",JSON.stringify({"passed":passed,"failed":failures,"evidence":stations,"actual_cave":true,"authored_city_and_desert":true,"original_city_verified":false}));quit(0 if failures.is_empty() else 1)
func choose(id:String):
	var m=journal().npc_dispatch
	if not m.win.visible:m.open()
	var idx=-1
	for i in m.plans.size():
		if m.plans[i].id==id:idx=i
	if idx<0:return null
	if m.selected!=id:m.listing.select(idx);m.listing.item_selected.emit(idx)
	if not await wait_until(func():return m.reading=="" and m.requested=="",180000):return null
	return m
func f_contact():
	var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;ui.world_view._unhandled_key_input(e)
func walk_leg(dest_map:String,dom:String,baseline:Dictionary,boundary:bool)->bool:
	var m=await choose("3601")
	if not ck(m!=null and not m.nav.disabled and m.nav.text.contains("行旅站") and m.act.disabled and press(m.nav),"actual 3601 walk to next local station"):return false
	if not ck(walk() and ui.world_view.state().map!=dest_map and unchanged_rewards(baseline,disk().profile),"actually walk before each bridge; no item or XP change"):return false
	m=await choose("3601")
	if not ck(m!=null and not m.nav.disabled and m.nav.text.contains("确认") and press(m.nav) and m.selector.visible,"actual separate confirmation at next station"):return false
	var prev=ui.world_view.state()
	if boundary:
		m.selector.get_cancel_button().pressed.emit();await process_frame
		if not ck(ui.world_view.state().map==prev.map and ui.world_view.state().cell==prev.cell and unchanged_rewards(baseline,disk().profile),"cancel preserves exact current map, bag and award"):return false
		m.nav.pressed.emit()
		var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("isolated city refusal");lock.close()
		m.selector.get_ok_button().pressed.emit();m.selector.hide();await process_frame
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
		if not ck(ui.world_view.state().map==prev.map and ui.world_view.state().cell==prev.cell and unchanged_rewards(baseline,disk().profile),"CAS failure at second station leaves correct middle domain and no award"):return false
		m.nav.pressed.emit()
	m.selector.get_ok_button().pressed.emit();m.selector.hide();await process_frame
	return ck(ui.world_view.state().map==dest_map and ui.world_view.state().known_travel_domain==dom and disk().world.logical_arrival==dom and unchanged_rewards(baseline,disk().profile),"explicit arrival "+dom+" persists exact domain; originally absent map is authored terrain only")
func return_leg(bridge,dest_map:String,dom:String,baseline:Dictionary)->bool:
	var q=bridge.decision(ui.world_view,Link.C)
	if not ck(q.ok and q.mode=="walk" and bridge.route(ui.world_view,Link.C) and ui.world_view.state().steps_left>0 and walk(),"independent reverse route component really walks; not a 3602 task stage"):return false
	var now=bridge.decision(ui.world_view,Link.C)
	return ck(now.ok and now.mode=="cross" and now.to==dest_map and bridge.transfer(ui.world_view,Link.C) and ui.world_view.state().known_travel_domain==dom and disk().world.logical_arrival==dom and unchanged_rewards(baseline,disk().profile),"reverse component persists "+dom+"; never grants 3602")
func run():
	root.size=Vector2i(1280,760)
	var home=OS.get_environment("HOME").simplify_path();var original="";var baseline_file=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--original="):original=a.trim_prefix("--original=")
		elif a.begins_with("--baseline="):baseline_file=a.trim_prefix("--baseline=")
	if not ck(home.get_file().begins_with("kx-city-route-proof-") and FileAccess.file_exists(SLOT),"isolated actual previous earned3600 role, authored city/desert test roots"):done();return
	var reduced=City.new()
	ck(not reduced.prepare(original,"",{Link.C:Link.CAVE,Link.D:Link.DESERT,City.CITY_DOMAIN:City.CITY}) and reduced.why.contains("newdesert.dmap"),"real reduced user sample remains locked; no false original city bridge")
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	if not ck(await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000) and ui.screen=="world" and ui.world_view.state().map==Link.CAVE,"same earned character resumes real cave"):done();return
	var prior=JSON.parse_string(FileAccess.get_file_as_string(baseline_file)).profile if FileAccess.file_exists(baseline_file) else disk().profile
	if not ck(show_row("npc_dispatch") and press(overview().open_btn),"actual original handoff panel"):done();return
	var m=await choose("3601")
	if not ck(m!=null and m._loaded().readiness().ok and m.links.get("3601")!=null and m.links["3601"].ready and int(m._state().phase) in [0,1] and not m._state().has("blocked"),"actual 3600 receipt required, source 3601 endpoints/alias and route source passed"):
		if m!=null:print(m.body.text);print(m.hint.text)
		done();return
	# 3601 begins at the REAL cave flower steward, not either authored map.
	# A previous isolated interrupted test may already possess the actual
	# accepted receipt: cold verify it against the unchanged baseline, do not
	# consume another or fabricate a prior reward.
	if int(m._state().phase)==0:
		if not ck(m.act.disabled and not m.nav.disabled and press(m.nav) and walk() and ui.world_view.can_talk_source_quest(),"real original flower-steward contact needs physical F"):done();return
		f_contact();await process_frame
		if not ck(m.win.visible and m.contact_phase==0 and not m.act.disabled and press(m.act),"actually accept original 3601 only on genuine cave terrain"):done();return
	var accepted=disk().profile;var bag=accepted[Handoff.KEY]["3601"].bag
	if not ck(int(accepted[Handoff.KEY]["3601"].phase)==1 and bag.size()==1 and int(bag.get("2011214",0))==1 and int(accepted[Handoff.KEY]["3601"].xp)==0 and accepted.gold==prior.gold and accepted.xp==prior.xp and Compare.same_data(accepted.inventory,prior.inventory) and accepted.wins==prior.wins,"genuine cave original quest item accepted exactly once; no reward or ordinary inventory change"):done();return
	if not await walk_leg(Link.DESERT,Link.D,accepted,false):done();return
	if not await walk_leg(City.CITY,City.CITY_DOMAIN,accepted,true):done();return
	var frozen=FileAccess.get_file_as_bytes(SLOT)
	var f=FileAccess.open("user://city-arrival-proof.json",FileAccess.WRITE);f.store_buffer(frozen);f.close()
	m=await choose("3601")
	if not ck(m!=null and m.act.disabled and not m.nav.disabled and press(m.nav) and walk() and ui.world_view.can_talk_source_quest() and ui.world_view.state().poi_npc_id=="3","actual original clothing-shop marker NPC3 within authored city ground"):done();return
	f_contact();await process_frame
	if not ck(m.win.visible and m.contact_phase==1 and not m.act.disabled and unchanged_rewards(accepted,disk().profile),"F reaches original 3601 delivery; deliberately DO NOT press completion on authored city"):done();return
	m.cancel()
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	if not ck(await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),180000) and ui.screen=="world" and ui.world_view.state().map==City.CITY and ui.world_view.state().known_travel_domain==City.CITY_DOMAIN and unchanged_rewards(accepted,disk().profile),"cold exact 1000 city alias and real pending bag, no original city reward"):done();return
	if not ck(show_row("npc_dispatch") and press(overview().open_btn),"cold actual handoff resumes"):done();return
	m=await choose("3601");var bridge=m.links.get("3601") if m!=null else null
	if not ck(bridge!=null and bridge.ready and m._state().phase==1 and m.act.disabled,"city bridge cold source rechecked and pending reward locked until F"):done();return
	if not ck(press(m.nav) and walk() and ui.world_view.state().poi_npc_id=="3","cold actual clothing-shop walk before independently testing return"):done();return
	m=await choose("3602")
	if not ck(m!=null and m._state().has("blocked") and m.nav.disabled and m.act.disabled and not disk().profile[Handoff.KEY].has("3602"),"real original 3602 still requires actually paid3601; no fake previous receipt"):done();return
	m.cancel()
	if not return_leg(bridge,Link.DESERT,Link.D,accepted):done();return
	if not return_leg(bridge,Link.CAVE,Link.C,accepted):done();return
	if not ck(ui.select_world_map(City.CITY) and ui.world_view.state().known_travel_domain=="","ordinary physical map choice cannot claim 1000 shared alias"):done();return
	m=await choose("3601")
	if not ck(m!=null and m.links["3601"].decision(ui.world_view,City.CITY_DOMAIN).mode=="via_cave" and m.act.disabled and m.nav.text.contains("先到古洞") and unchanged_rewards(accepted,disk().profile),"wrong/blank city alias routes via unique cave, never original task reward"):done();return
	stations.append({"actual_cave_accept":true,"authored_destination_only":true,"city_alias_saved":"1000","two_legs":true,"reverse_component_only":true,"original_item":"2011214","original_city_reward":false,"city_arrival_slot":ProjectSettings.globalize_path("user://city-arrival-proof.json")})
	done()
