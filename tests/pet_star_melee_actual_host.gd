extends "res://tests/journey_ui.gd"
## Actual cold saved owned original body, original stats/stars and genuine RNG.
## QA picks lawful enemy attacks on the pet, not a natural enemy AI claim;
## stop after a short single encounter, no synthetic guaranteed proc.
const T=preload("res://game/pet_star_melee.gd")
const C=preload("res://game/school_counter.gd")
const A=preload("res://game/school_accuracy.gd")
const P=preload("res://fx/native_counter_presentation.gd")
var receipts=[]
var motions=[]
var outcome={}
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_STAR_MELEE_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"outcome":outcome,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func record_native_motion(who:String,target:String,clip:String):
	motions.append({"actor":who,"target":target,"clip":clip})
func save_receipts():
	var f=FileAccess.open("user://pet-star-melee-actions.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"actions":receipts,"motions":motions},"",true));f.close()
func wait_ready()->bool:
	var limit=Time.get_ticks_msec()+15000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<limit:
		ui.auto_t.stop();ui.automated=false
		await process_frame
	return not ui.battle_presentation_blocked()
func run():
	root.size=Vector2i(1280,800)
	var sha="";var prior="";var sid=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--prior-file="):prior=arg.trim_prefix("--prior-file=")
		if arg.begins_with("--prior-sha="):sha=arg.trim_prefix("--prior-sha=")
		if arg.begins_with("--species="):sid=arg.trim_prefix("--species=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-star-melee-actual-") and T.SPEC.has(sid) and sha.length()==64 and FileAccess.get_sha256(prior)==sha and FileAccess.get_sha256(SLOT)==sha,"actual earlier private archive to isolated host "+str([sid,sha.length(),FileAccess.get_sha256(prior),FileAccess.get_sha256(SLOT),ProjectSettings.globalize_path(SLOT),OS.get_cmdline_user_args()])):finish();return
	var old=disk().profile;var key=""
	for k in old.pets:
		if old.pets[k].get("type_id")==sid and old.pets[k].get("deployed",false):key=k;break
	if not ck(key!="" and old.pets[key].get("total_stars")==0 and not old.pets[key].has("local_initial_star"),"existing genuine deployed 0star individual, no free stars"):finish();return
	var uid=old.pets[key].birth6.uid
	if not ck(await start_host(),"actual full cold app and original source import"):finish();return
	if not ck(click("进入斗法") and not ui.sim.battle_id.is_empty(),"actual ordinary battle entry"):finish();return
	ui.auto_t.stop();ui.automated=false
	var s=ui.sim;var who=""
	for u in s.units.values():
		if u.get("source_pet_id")==key:who=u.id
	if not ck(who in ["pet1","pet2"],"actual same owned battle seat"):finish();return
	var u=s.units[who];var stamp=T.state(u)
	if not ck(not stamp.is_empty() and stamp.stars==0 and stamp.source_uid==uid and stamp.source_key==key and stamp.accuracy==5 and stamp.counter==(5 if sid=="401800" else 0),"true same individual and actual ordinary star entry: "+str(stamp)):finish();return
	if not ck(ui.stage.loaded.get(who,false) and ui.stage.actor_sources.get(who)==T.SPEC[sid][1] and ui.stage.actors[who].has_source_action(401),"verified actual original body and motion401 (not portrait): "+str([ui.stage.loaded.get(who,false),ui.stage.actor_sources.get(who),ui.stage.actors[who].has_source_action(401)])):finish();return
	if sid=="401800" and not ck(u.get(C.MELEE,false),"actual Chief original pure-MOTI close-range criterion"):finish();return
	ui.stage.counter_motion.connect(record_native_motion)
	if not ck(not T.A1 in u.skills and not T.C1 in u.skills,"no fake passive cast buttons"):finish();return
	var own_hit=false;var proc=false;var hits=0;var counter_roots=0;var stepped=0
	for i in 66:
		if s.result!="" or u.hp<=0 or own_hit and (sid=="211300" or proc or hits>=8):break
		if not await wait_ready():break
		ui.auto_t.stop();ui.automated=false
		var actor=s.actor;var pre=s.snapshot();var looks=ui.stage.actor_sources.duplicate()
		var id="defend";var target=actor
		if actor==who and not own_hit:
			id="attack";target=str(s.targets(id)[0])
		elif s.units[actor].side=="enemy":
			if sid=="401800" and u.hp>0 and s.units[actor].get(C.MELEE,false) and who in s.targets("attack"):
				id="attack";target=who
		var z=s.act(id,target) # genuine normal command, controlled QA target selections; unchanged natural RNG
		if not ck(z.ok,"legal actual battle command "+actor+"/"+id):finish();return
		stepped+=1
		for j in z.events.size():
			var e=z.events[j]
			if e.get("actor")==who and e.has("pet_star_hit") and e.get("skill")=="attack":
				if not ck(e.pet_star_hit.proof.uid==uid and e.pet_star_hit.proof.percent==5 and e.pet_star_hit.proof.points==5. and e.pet_star_hit.final_evade_chance==clampf(float(e.pet_star_hit.core_chance)+float(e.pet_star_hit.school_dodge)-float(e.pet_star_hit.total_accuracy),0.,100.),"actual normal source +5 in accepted damage term"):finish();return
				own_hit=true
			if e.get("actor")==actor and e.get("target")==who and actor!=who and e.get("skill")=="attack" and e.kind=="damage" and e.amount>0:hits+=1
			if e.get("actor")==who and e.kind=="counter_attack":
				if sid=="401800":
					if not ck(e.skill==T.C1 and e.pet_star_counter==true and e.source_pet_uid==uid and e.proc_roll<=5 and P.result_index(pre,looks,z.events,j)>=0,"actual true 5% proc and authentic result receipt"):finish();return
					proc=true;counter_roots+=1
			if e.get("actor")==who and e.kind=="counter_attack" and e.get("skill")==T.C1 and sid=="211300":
				ck(false,"0star monkey cannot own pursuit");finish();return
		receipts.append({"snapshot":pre,"actor":actor,"action":id,"target":target,"events":z.events.duplicate(true)})
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false
		await process_frame
	if not ck(await wait_ready() and own_hit,"actual accepted real-body attack carried new exact source +5 term"):finish();return
	if proc:
		if not ck(motions.any(func(m):return m.actor==who and str(m.clip).ends_with("/401.c3")),"actual original body401 in counter motion receipt; not another pet's or raw disabled901"):finish();return
	# No retry/reroll storm; an honest non-proc in eight eligible losses is recorded.
	if sid=="401800":ck(hits>0 and (proc or counter_roots==0),"observed actual positive hits and real natural result, no forced RNG")
	outcome={"species":sid,"uid":uid,"seat":who,"source_body":u.source_appearance,"accuracy_actual":own_hit,"positive_incoming_hits":hits,"native_proc":proc,"native_counter_count":counter_roots,"motion401":motions,"actions":stepped,"original_stars":old.pets[key].total_stars,"qa_lawful_enemy_selection":true}
	save_receipts()
	if s.result=="":
		ck(click("返回地图"),"exit partial battle without awarding victory")
		var now=disk().profile
		ck(now.wins==old.wins and now.gold==old.gold and now.pets[key].total_stars==old.pets[key].total_stars and now.pets[key].birth6==old.pets[key].birth6,"no old profile changes in wins/earnings/identity/stars")
	ck(FileAccess.get_sha256(prior)==sha,"original private archive unchanged")
	outcome.receipts_sha=FileAccess.get_sha256("user://pet-star-melee-actions.json")
	finish()
