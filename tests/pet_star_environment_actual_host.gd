extends "res://tests/journey_ui.gd"
## Same real earlier earned 18★ Chief. Do not modify world clock, phase,
## saved statistics, current HP/RNG, or open a second fight to seek the night.
const R=preload("res://game/pet_star_environment.gd")
const S=preload("res://game/pet_star_melee.gd")
const Star=preload("res://game/local_star_assessment.gd")
var outcome={}
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_STAR_ENV_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"result":outcome}))
	quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800)
	var prior="";var sha="";var home=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prior-file="):prior=a.trim_prefix("--prior-file=")
		if a.begins_with("--prior-sha="):sha=a.trim_prefix("--prior-sha=")
	if not ck(home.get_file().begins_with("kx-star-env-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and sha.length()==64 and FileAccess.get_sha256(prior)==sha and FileAccess.get_sha256(SLOT)==sha and not FileAccess.file_exists("user://native_daynight.local.json"),"actual earlier archive isolated, unchanged original default wall mode"):finish();return
	var p=disk().profile;var old_win=p.wins;var key=""
	for k in p.pets:
		if p.pets[k].get("type_id")==R.CHIEF and p.pets[k].get("deployed",false):key=k;break
	if not ck(key!="" and Star.effective(p.pets[key])==18 and p.pets[key].total_stars==0 and Star.mode_enabled(p),"same genuine local score, no gifted stars"):finish();return
	var old=p.pets[key].duplicate(true)
	if not ck(await start_host() and ui.world_view.state().map=="bamboo","actual prior original bamboo and original day/night model"):finish();return
	var world=ui.world_view;var light=world.get_node_or_null("OriginalDaylight");var live=world.daylight_status();var before=light.battle_snapshot()
	if not ck(live.enabled and live.ids==["202"] and R.band_ok(before) and before.map=="bamboo" and before.clock=="wall" and before.ids==["202"],"actual current original bamboo domain, daylight band read before entry"):finish();return
	if not ck(click("进入斗法") and ui.screen=="battle" and not ui.sim.battle_id.is_empty(),"real ordinary encounter, source day/night bound at actual entry"):finish();return
	var s=ui.sim;var who=""
	for slot in ["pet1","pet2"]:
		if s.units.get(slot,{}).get("source_pet_id")==key:who=slot
	if not ck(who!="" and ui.stage.loaded.get(who,false) and ui.stage.actor_sources.get(who)=="monster_480" and ui.stage.actors[who].has_source_action(401),"same actual owned original rendered body"):finish();return
	var u=s.units[who];var proof=u.get(R.KEY,{});var entry=s.battle_environment
	if not ck(R.band_ok(entry) and entry.map=="bamboo" and entry.ids==["202"] and not proof.is_empty() and proof.source_uid==old.birth6.uid and proof.source_stars==18 and proof.environment==entry and proof.speed_pct==1 and proof.night_pct==(2 if entry.band=="night" else 0),"genuine actual current band and same 18star original speed"):finish();return
	var pct=proof.night_pct
	if not ck(proof.after.atk==proof.base.atk+R.delta(proof.base.atk,pct,proof.policy.rounding) and proof.after.def==proof.base.def+R.delta(proof.base.def,pct,proof.policy.rounding) and proof.after.spd==proof.base.spd+R.delta(proof.base.spd,pct+1,proof.policy.rounding) and u.atk==proof.after.atk and u.def==proof.after.def and u.spd==proof.after.spd,"actual combat entry attributes and additive single-base speed, not permanent save"):finish();return
	if not ck(not u.skills.any(func(x):return R.FACT.has(x)) and S.state(u).accuracy==10 and S.state(u).counter==10,"passive roots never active; existing accuracy/pursuit not duplicated"):finish();return
	var immutable=proof.duplicate(true);var receipts=[]
	for i in 6:
		if s.result!="":break
		ui.auto_t.stop();ui.automated=false
		var until=Time.get_ticks_msec()+15000
		while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
		if ui.battle_presentation_blocked():break
		var id=s.actor;var pre=s.snapshot();var z=s.act("defend",id)
		if not ck(z.ok,"legal actual QA defense, no forced action/time"):finish();return
		receipts.append({"snapshot":pre,"events":z.events.duplicate(true)})
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false
		await process_frame
	if not ck(s.battle_environment==entry and s.units[who][R.KEY]==immutable and s.units[who].spd==proof.after.spd,"actual repeated turns keep exact frozen entry, no iteration multipliers"):finish();return
	outcome={"entry":entry,"before_displayed_phase":live.phase,"before_displayed_band":live.band,"proof":proof,"actual_legal_turns":receipts.size()}
	var file=FileAccess.open("user://star-env-actual.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"outcome":outcome,"receipts":receipts},"",true));file.close()
	if not ck(click("返回地图") and disk().profile.wins==old_win and disk().profile.pets[key]==old and FileAccess.get_sha256(prior)==sha,"ordinary verification exited without new victory, original profile/UID not mutated"):finish();return
	outcome.receipts_sha=FileAccess.get_sha256("user://star-env-actual.json")
	finish()
