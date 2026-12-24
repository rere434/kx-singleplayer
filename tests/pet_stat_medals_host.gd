extends "res://tests/experience_native_host.gd"
const Medal=preload("res://game/pet_stat_medals.gd")
const Sim=preload("res://game/battle_sim.gd")
var stage="start"
func complete():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_MEDAL_HOST ",JSON.stringify({"checks":passed,"failed":failures,"stage":stage,"live":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800)
	var key="";var slot="";var cold=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):slot=a.trim_prefix("--verified-slot=")
		if a.begins_with("--pet-key="):key=a.trim_prefix("--pet-key=")
		if a=="--cold":cold=true
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-medal-source-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(slot) and key!="" and slot.simplify_path()!=ProjectSettings.globalize_path(SLOT).simplify_path(),"isolated genuine input"):complete();return
	var src=FileAccess.get_sha256(slot)
	if not cold:
		if not ck(not FileAccess.file_exists(SLOT),"new private slot"):complete();return
		var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(slot));f.close()
	if not ck(await start_host(),"normal application loads exact loose assets and normal save"):complete();return
	var prior=disk().profile;var pet=prior.pets.get(key,{})
	if not ck(not pet.is_empty() and int(prior.wins)>0 and pet.deployed and pet.type_id=="200110" and Journal.proof(pet).get("route")=="ordinary_local" and pet.attrs.spd==139,"true ordinary acquired and deployed wild pet"):complete();return
	var b=ui.growth.initials;var cfg=Medal.rules();var r=Medal.inspect(prior,key,b,cfg)
	if not ck(r.ok and r.names==["敏捷"] and r.uid==pet.birth6.uid and r.facts.agi.born==112 and r.facts.agi.current==112 and r.facts.agi.cap==112 and not r.facts.agi.growth_known and not r.facts.has("luck"),"real independent 112/112 optimum; only initial agility"):complete();return
	if not cold:
		if not ck(click("捕兽与出征"),"normal roster UI entry"):complete();return
		var pg=page()
		if not ck(pg!=null,"actual capture screen"):complete();return
		pg.select_tab(2)
		for i in pg.pet_picker.item_count:
			if pg.pet_picker.get_item_metadata(i)==key:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i)
		if not ck(pg.picked_pet==key and not pg.medal_button.disabled,"select genuine pet in normal picker"):complete();return
		pg.medal_button.pressed.emit();await process_frame
		var w=pg.get_node_or_null("PetStatMedalWindow")
		if not ck(w!=null and w.visible and w.fact.uid==r.uid and w.rows.size()==5 and w.rows.agi.text.contains("+1%") and w.rows.agi.tooltip_text.contains("敏捷") and not w.rows.def.text.contains("已满"),"real detail window, individual mark and source tooltip"):complete();return
		w.close_requested.emit();await process_frame
		if not ck(click("返回探索"),"detail closes and returns, no inventory mutation"):complete();return
	var plain=Sim.new().setup(ui.book);var copy=prior.duplicate(true)
	# Isolated negative controls only; never save fabricated fields or call that earned progress.
	copy.pets[key].birth6.current.agi=111;copy.pets[key].birth6.born.agi=111
	plain.start(copy,14);var control={}
	for s in ["pet1","pet2"]:
		if plain.units.has(s) and plain.units[s].source_pet_id==key:control=plain.units[s]
	if not ck(not control.is_empty() and control.spd==139 and not control.has(Medal.UNIT),"one-below source max has no medal"):complete();return
	if not ck(click("进入斗法"),"normal application enters original fight"):complete();return
	var live={}
	for s in ["pet1","pet2"]:
		if ui.sim.units.has(s) and ui.sim.units[s].source_pet_id==key:live=ui.sim.units[s]
	if not ck(not live.is_empty() and live[Medal.UNIT].uid==r.uid and live[Medal.UNIT].initial==["敏捷"] and live[Medal.UNIT].base=={"spd":139} and live[Medal.UNIT].added=={"spd":1} and live.spd==140,"real pet 139→140, matching same UID"):complete();return
	for stat in ["max_hp","hp","max_mp","mp","atk","def"]:
		if not ck(live[stat]==control[stat] and ui.sim.units.hero1[stat]==plain.units.hero1[stat],"no splash to another stat or the owner: "+stat):complete();return
	if not ck(not ui.sim.units.hero1.has(Medal.UNIT) and ui.sim.units.hero1.spd==plain.units.hero1.spd and not ui.sim.units.enemy1.has(Medal.UNIT),"no owner or enemy bonus"):complete();return
	var fresh=live.duplicate(true);Medal.apply_entry(fresh,prior,key,pet,b,cfg)
	if not ck(fresh==live,"repeat entry cannot double bonus"):complete();return
	copy=prior.duplicate(true);copy.pets.other=pet.duplicate(true)
	if not ck(not Medal.inspect(copy,key,b,cfg).ok and not Medal.inspect(copy,"other",b,cfg).ok,"duplicate identity refuses both"):complete();return
	copy=prior.duplicate(true);copy.pets[key].birth6.row_sha256="wrong"
	if not ck(not Medal.inspect(copy,key,b,cfg).ok,"wrong species contract cannot claim a medal"):complete();return
	copy=prior.duplicate(true);copy.pets[key].birth6.born.agi=110
	if not ck(Medal.inspect(copy,key,b,cfg).get("facts",{}).get("agi",{}).get("initial")==true,"eligibility evaluates valid current initial, not necessarily original birth roll"):complete();return
	if not ck(not Medal.inspect(prior,key,b,{}).ok and not Medal.inspect(prior,key,b,{"enabled":false}).ok,"bad or disabled local setting does not grant bonus"):complete();return
	# All-five arithmetic fixture is separate from the actually earned single speed medal.
	# This private in-memory negative/boundary branch is never saved or counted as real pets.
	copy=prior.duplicate(true)
	for k in Medal.KEYS:copy.pets[key].birth6.current[k]=r.facts[k].cap
	var fixture={"id":"pet1","source_pet_id":key,"source_type":pet.type_id,"side":"ally","hp":260,"max_hp":260,"mp":150,"max_mp":150,"atk":200,"def":99,"spd":139}
	var expected={"max_hp":2,"max_mp":1,"atk":2,"def":0,"spd":1}
	Medal.apply_entry(fixture,copy,key,copy.pets[key],b,cfg)
	if not ck(fixture.get(Medal.UNIT,{}).get("added",{})==expected and fixture.hp==262 and fixture.max_hp==262 and fixture.mp==151 and fixture.max_mp==151 and fixture.def==99,"arithmetic fixture only: five independent +1% floor, sub-100 remains zero integer; preserve current/max"):complete();return
	var win={"id":"pet2","source_pet_id":key,"source_type":pet.type_id,"side":"ally","hp":260,"max_hp":260,"mp":150,"max_mp":150,"atk":200,"def":99,"spd":139};var mapped=cfg.duplicate(true);mapped.rounding="nearest"
	Medal.apply_entry(win,copy,key,copy.pets[key],b,mapped)
	if not ck(win.get(Medal.UNIT,{}).get("added",{})=={"max_hp":3,"max_mp":2,"atk":2,"def":1,"spd":1},"optional local nearest rounding, does not alter permanent source"):complete();return
	if not ck(disk().profile.pets==prior.pets and FileAccess.get_sha256(slot)==src,"real ordinary entry never writes +1 to permanent pet or source slot"):complete();return
	stage="cold" if cold else "live";measures={"wins":int(prior.wins),"type":pet.type_id,"uid":r.uid,"born_initial":r.facts.agi.born,"current_initial":r.facts.agi.current,"cap":r.facts.agi.cap,"computed_spd":[int(control.spd),int(live.spd)],"template_growth_used":false,"screenshot_claim":false};complete()
