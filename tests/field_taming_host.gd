extends "res://tests/captured_individuals.gd"
const FieldTest=preload("res://game/field_taming.gd")
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("FIELD_TAMING_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"results":measures}));quit(0 if failures.is_empty() else 1)
func seed_for(event,hit:bool)->int:
	var rr=RandomNumberGenerator.new()
	for i in 256:
		rr.seed=i
		if (rr.randi_range(0,9999)<event.chance())==hit:return i
	return -1
func run()->void:
	root.size=Vector2i(1280,760)
	var tmp=OS.get_environment("KX_TAMING_TMP");if not ck(tmp.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(tmp+"/") and not FileAccess.file_exists(SLOT),"isolated, no old save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(await launch_new(),"create a real named character from login, not fixture"):finish();return
	await process_frame;await process_frame
	var w=ui.world_view;var f=w.get_node_or_null("FieldTamingMarker")
	if not ck(f!=null and f.logic.source_ready and f.actor.unit_id=="monster_101" and f.tag.visible,"verified originals + real 101 present at local forest target "+(str(f.logic.reason) if f else "missing")):finish();return
	var l=f.logic;var st=w.state();var d=ui.profile.duplicate(true)
	if not ck(pick_map("southgate"),"switch to real south gate with the same account before capture"):finish();return
	await process_frame
	ck(not f.tag.visible and not f.box.visible and not l.begin(w.state(),ui.profile,"10022").ok,"in different original map the marker and actual capture actions both disappear")
	if not ck(pick_map("bamboo"),"back to real bamboo, not a forced teleport to the target"):finish();return
	await process_frame
	ck(l.issuer.verified["200110"].monster_id=="10022" and l.issuer.verified["200110"].name=="火云老道" and st.external,"specific native species, Monster and exterior file")
	ck(w.is_reachable_cell(l.Cell) and w.is_reachable_cell(l.Animal) and st.cell==[22,22] and st.portal==[21,17],"event and actor cells reachable, not native portal or spawn")
	ck(not l.begin(st,ui.profile,"10022").ok and ui.profile==d,"initially too far and cannot catch with direct action")
	ck(click("火云老道 · 前往驯宠") and not f.box.visible and w.state().steps_left>0,"real onscreen target button starts normal path, not remote catch window")
	w._process(.02);ck(not l.at_place(w.state()),"still moving does not grant permission")
	var n=0
	while w.state().steps_left>0 and n<200:w._process(.1);n+=1
	await process_frame
	if not ck(w.state().cell==[25,22] and click("与火云老道相遇") and f.box.visible,"arrived in original traversable grid then manually open encounter"):finish();return
	ck(l.begin(w.state(),ui.profile,"10033").code=="species","other animal or boss identifier does not reuse this target")
	var invalid=w.state().duplicate(true)
	for pair in [["known_travel_domain","11330"],["source","other"],["map","southgate"],["engaged",true],["tour",true],["external",false],["steps_left",1]]:
		var v=invalid.duplicate(true);v[pair[0]]=pair[1];ck(not l.at_place(v),"reject wrong map / root / active state: "+str(pair[0]))
	var physical="[202]\nFile=map/map/bamboo.DMap\n"
	ck(FieldTest.domain_proof(physical) and not FieldTest.domain_proof(physical+"[901]\nFile=map/map/bamboo.DMap\n") and not FieldTest.domain_proof(physical+"[202]\nFile=map/map/other.DMap\n"),"same filename on two logical map IDs or duplicate blocks: disabled")
	var pf=ui.profile.duplicate(true);var serial=int(pf.get("capture",{}).get("serial",0))
	l.rng.seed=seed_for(l,false)
	ck(click("捕捉火云老道") and f.latest.code=="miss" and ui.profile==pf and not ui.profile.has(l.Key),"real miss does not consume silver / pets / bags or record collection")
	ck(click("安抚火云老道") and click("安抚火云老道") and l.chance()==9000 and f.pacify.disabled,"two voluntary turns, local chance 40→65→90; cannot increase further")
	var before=ui.profile.duplicate(true);l.rng.seed=seed_for(l,true);var ss=l.rng.state
	ui.block_save=true;ck(click("捕捉火云老道") and f.latest.code=="disk" and l.active and l.rng.state==ss and ui.profile==before,"failed disk transaction consumes nothing, retains attempt and same roll")
	ui.block_save=false
	if not ck(click("捕捉火云老道") and f.latest.code=="caught" and f.box.visible and f.attempt.disabled,"retry success commits single specific encounter on actual map"):finish();return
	var kid=f.latest.pet_id;var pv=disk().profile;var b=pv.capture.cages[kid].pet.birth6
	ck(int(pv.capture.serial)==serial+1 and b.acquired.route=="bamboo_field_contract" and b.acquired.monster_id=="10022" and b.born.size()==6 and same_six(b.born,b.current),"cage persisted with exactly one new receipt, genuine species and six individual values")
	ck(int(pv.gold)==int(pf.gold) and int(pv.wins)==int(pf.wins) and pv.pets.size()==pf.pets.size() and not l.eligible(pv),"no ordinary reward, party unchanged, once only")
	ck(click("离开委托") and not f.tag.visible,"completion dismissible with no second spawn")
	if not ck(await reload_host(),"cold app restart"):finish();return
	w=ui.world_view;f=w.get_node("FieldTamingMarker");await process_frame
	ck(w.state().cell==[25,22] and not f.tag.visible and ui.profile.capture.cages[kid].pet.birth6.uid==b.uid,"actual location, same cage and UID survive cold reload; no duplicate reward")
	if not ck(click("捕兽与出征"),"existing pet inventory entrance available"):finish();return
	var c=view(ui.body,"taming_requested");c.select_tab(1)
	ck(c.cage_stats.text.contains("幸运") and click_access("放出") and ui.profile.pets[kid].origin=="bamboo_field_contract","actual cage UI shows 6, opening retains field provenance")
	if not ck(await reload_host(),"cold reload again after opening cage"):finish();return
	ck(ui.profile.pets[kid].birth6.uid==b.uid and same_six(ui.profile.pets[kid].birth6.born,b.born) and not ui.profile.capture.cages.has(kid),"release never re-rolls and never leaves an extra cage")
	var tmp_rule=FieldTest.new();ck(tmp_rule.configure({"enabled":false}) and tmp_rule.cfg.enabled==false and not tmp_rule.configure({"chance_bp":10000.2}) and not tmp_rule.configure({"species":"boss"}) and not tmp_rule.configure({"enabled":1}),"strict local policy enable/disable; no arbitrary species or probabilities")
	var settings=FileAccess.open(FieldTest.Patch,FileAccess.WRITE);settings.store_string('{"enabled":false}');settings.close()
	var off=FieldTest.new();ck(not off.setup(external,ui.growth.initials) and off.reason.contains("关闭") and not off.begin(ui.world_view.state(),ui.profile,"10022").ok,"actual user:// override can disable whole encounter without deleting existing pet")
	measures={"map":"202 / bamboo","player_cell":[25,22],"animal_cell":[26,22],"original_egg":"2060 / dragon / 119,123","monster":"10022","type":"200110","appearance":"101","steps":n,"chance_bp":[4000,6500,9000],"acquired":kid}
	finish()
