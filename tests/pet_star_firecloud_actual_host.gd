extends "res://tests/journey_ui.gd"
## True previously acquired 21star Firecloud. One short actual encounter;
## legitimate QA commands, normal unmodified RNG. No repeated battles or
## reroll to manufacture the only probabilistic passive's occurrence.
const F=preload("res://game/pet_star_firecloud.gd")
const Star=preload("res://game/local_star_assessment.gd")
var outcome={}
var receipts=[]
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_STAR_FIRECLOUD_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"outcome":outcome}))
	quit(0 if failures.is_empty() else 1)
func ready()->bool:
	var until=Time.get_ticks_msec()+16000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		await process_frame
	return not ui.battle_presentation_blocked()
func run():
	root.size=Vector2i(1280,800)
	var prior="";var sha="";var home=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prior-file="):prior=a.trim_prefix("--prior-file=")
		if a.begins_with("--prior-sha="):sha=a.trim_prefix("--prior-sha=")
	if not ck(home.get_file().begins_with("kx-firecloud-star-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and sha.length()==64 and FileAccess.get_sha256(SLOT)==sha and FileAccess.get_sha256(prior)==sha,"earlier real 30-win immutable archive to isolated actual host"):finish();return
	var old=disk().profile;var key=""
	for k in old.pets:
		if old.pets[k].get("type_id")==F.TYPE and old.pets[k].get("deployed",false):key=k;break
	if not ck(key!="" and Star.effective(old.pets[key])==21 and old.pets[key].total_stars==0 and Star.mode_enabled(old) and old.pets[key].origin=="ordinary_local","real locally assessed 21star earlier owned capture, no new paid rank"):finish();return
	var uid=old.pets[key].birth6.uid
	if not ck(await start_host() and click("进入斗法"),"actual full cold main app original ordinary realm"):finish();return
	var s=ui.sim;var who=""
	for slot in ["pet1","pet2"]:
		if s.units.get(slot,{}).get("source_pet_id")==key:who=slot
	if not ck(who!="" and ui.stage.loaded.get(who,false) and ui.stage.actor_sources.get(who)==F.BODY and ui.stage.actors[who].has_source_action(401),"same authentic owned original101 body compatible401"):finish();return
	var u=s.units[who];var p=F.state(u)
	if not ck(not p.is_empty() and p.source_stars==21 and p.source_uid==uid and p.facts.hand_id==F.A and p.facts.proc_id==F.L1 and p.chance==10 and p.mana_choice.pct==0 and p.mp_delta==0,"actual same original individual 21star: +10 hand and I human 10/20 chance conflict, no60+ MP"):finish();return
	if not ck(not u.skills.any(func(x):return F.FACT.has(x)) and F.accuracy(u,"attack").points==10.,"no false passive active skills or extra accuracy root"):finish();return
	var done_attack=false;var genuine=false;var attack_proof={};var in_calls=0
	for i in 20:
		if s.result!="" or u.hp<=0 or done_attack:break
		if not await ready():break
		ui.auto_t.stop();ui.automated=false
		var actor=s.actor;var id="defend";var target=actor
		if actor==who:
			var options=s.targets("attack")
			if options.is_empty():break
			id="attack";target=str(options[0])
		var pre=s.snapshot();var z=s.act(id,target)
		if not ck(z.ok,"actual legal QA command "+actor+"/"+id):finish();return
		receipts.append({"snapshot":pre,"events":z.events.duplicate(true),"action":id,"target":target})
		if id=="attack":
			done_attack=true;in_calls+=1
			var h=z.events.filter(func(x):return x.kind=="damage" and x.skill=="attack" and x.actor==who and x.target==target)
			if h.size()==1:
				var e=h[0];var a=e.get("pet_star_hit",{});var b=e.get("pet_star_human",{})
				if not ck(not a.is_empty() and a.proof.uid==uid and a.proof.id==F.A and a.proof.points==10. and not b.is_empty() and b.source_uid==uid and b.id==F.L1 and b.chance==10 and b.client_chance==20 and b.guide_chance==10 and b.extra_pct==20 and b.scope=="primary_basic_only" and b.proc==(b.roll<=10) and b.after==b.pre_pipeline_base+b.pre_pipeline_extra and b.pre_pipeline_extra==(roundi(b.pre_pipeline_base*.2) if b.proc else 0),"actual one ordinary hit, hand and actual chance roll with exact one pipeline bonus-or-miss receipt"):finish();return
				genuine=true
				attack_proof={"amount":e.amount,"human":b,"hand":a}
			else:
				# A true native evade is not retried. Record actual event and
				# do not assert a post-evade proc check was made.
				var ev=z.events.filter(func(x):return x.kind=="evade" and x.actor==who and x.target==target)
				if not ck(h.is_empty() and ev.size()==1 and not ev[0].has("pet_star_human"),"actual natural evade, no extra proc roll or manufactured damage"):finish();return
				attack_proof={"evade":ev[0]}
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false
		if id=="attack":
			outcome.motion=ui.stage.actors[who].info()
			ck(outcome.motion.native and str(outcome.motion.path).ends_with("/101/401.c3"),"actual original own ordinary animation401, no invented secondary move")
		await process_frame
	if not ck(done_attack and in_calls==1 and await ready(),"exactly one natural RNG attack in one actual short fight"):finish();return
	outcome.merge({"has_positive_contact":genuine,"attack":attack_proof,"source":p.duplicate(true),"legal_actions":receipts.size()})
	var f=FileAccess.open("user://firecloud-star-actions.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"outcome":outcome,"receipts":receipts},"",true));f.close()
	if s.result=="":
		ck(click("返回地图") and disk().profile.wins==old.wins and disk().profile.gold==old.gold and disk().profile.pets[key]==old.pets[key] and FileAccess.get_sha256(prior)==sha,"no new reward, same true 21star individual and unchanged private prior")
	outcome.receipt_sha=FileAccess.get_sha256("user://firecloud-star-actions.json")
	finish()
