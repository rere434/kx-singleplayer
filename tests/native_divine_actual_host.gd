extends "res://tests/immortal_arrays_actual_host.gd"
## The source archive is a real earlier character and same original native
## starter, with actual accrued wins. No invented level/UID/HP/stars.
const D=preload("res://game/native_divine_art.gd")
const J=preload("res://game/pet_journal.gd")
const Art=preload("res://game/pet_arts.gd")
var native_uid=""
var receipts=[]
func finish():
	if is_instance_valid(ui):ui.free()
	print("NATIVE_DIVINE_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func save_mark(name_:String):
	var f=FileAccess.open("user://"+name_+".json",FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
	print("NATIVE_DIVINE_CHECKPOINT ",name_," ",FileAccess.get_sha256("user://"+name_+".json"))
func roster():
	if not click("捕兽与出征"):return null
	var pg=ui.body.find_children("*","Control",true,false).filter(func(v):return v.has_signal("taming_requested"))
	if pg.is_empty():return null
	var cap=pg[0];cap.select_tab(2)
	for i in cap.pet_picker.item_count:
		if str(cap.pet_picker.get_item_metadata(i))=="starter":
			cap.pet_picker.select(i);cap.pet_picker.item_selected.emit(i);return cap
	return null
func live_grade(n:int)->bool:
	var old=disk().profile;var journal=old[J.KEY].individuals[native_uid]
	if not ck(click("进入斗法") and ui.sim.battle_id!="" and ui.sim.units.has("pet1"),"real ordinary encounter and original starter "+str(n)):return false
	var sim=ui.sim;var u=sim.units.pet1;var v=u.get(D.KEY,{})
	if not ck(u.source_pet_id=="starter" and u.source_type=="402700" and u.source_appearance=="monster_537" and u.birth_source_uid==native_uid and u.auto_template=="local_starter" and not v.is_empty() and v.uid==native_uid and v.rank==n and v.percent==D.PCT[n-1],"same real own pet with actual learned rank "+str(n)):return false
	if not ck(D.STATS.all(func(k):return int(v.delta.get(k,-1))==roundi(float(v.base[k])*D.PCT[n-1]/100.)) and not D.ID in u.skills and not sim._skill(D.ID).has("cost") and v.status_group==D.STATUS and v.tick_group=="NULL","correct five actual pre-additive base deltas, no active costs or spell "+str(n)):return false
	var stage=ui.stage
	if not ck(stage.actor_sources.get("pet1")=="monster_537" and stage.starter_faces.has("pet1") and not stage.loaded.get("pet1",false),"current sample real original portrait fallback, no original native body claim"):return false
	if not ck(D.label(u)!="" and stage.sk_fx.active.all(func(x):return x.get("skill_id")!=D.ID),"state text only, missing original material/real model cannot draw an effect"):return false
	for e in sim.units.values():
		if e.id!="pet1" and not ck(not e.has(D.KEY),"no bonus on other party/member/enemy "+str(e.id)):return false
	receipts.append({"rank":n,"source_before":old.pets.starter.duplicate(true),"snapshot":sim.snapshot(),"profile_sha_before":FileAccess.get_sha256(SLOT),"portrait_only":true,"state_label":D.label(u)})
	var f=FileAccess.open("user://native-divine-battle-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"",true));f.close()
	if not ck(await finish_normal(),"actual ordinary battle won and atomically settled rank "+str(n)):return false
	var p=disk().profile
	if not ck(p.wins==old.wins+1 and p[J.KEY].individuals[native_uid].wins==journal.wins+1 and p.pets.starter[D.KEY].rank==n and p.pets.starter.birth6.uid==native_uid and p.pets.starter.total_stars==old.pets.starter.total_stars and p.pets.starter.birth6==old.pets.starter.birth6,"real same UID wins +1 with unchanged birth and stars (not a permanent-stat save edit)"):return false
	return ck(click("返回地图"),"return map after live grade "+str(n))
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-native-divine-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated true previous archive"):finish();return
	var sha="";var source_file=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prior-sha="):sha=a.trim_prefix("--prior-sha=")
		if a.begins_with("--prior-file="):source_file=a.trim_prefix("--prior-file=")
	if not ck(sha.length()==64 and FileAccess.get_sha256(SLOT)==sha and FileAccess.get_sha256(source_file)==sha,"actual prior archive byte-for-byte original"):finish();return
	if not ck(await start_host(),"true cold full application/source import"):finish();return
	var p=disk().profile;var old=p.duplicate(true);native_uid=p.pets.starter.birth6.uid
	if not ck(p.pets.starter.type_id=="402700" and p.pets.starter.origin=="local_native_starter" and p.pets.starter.deployed and p[J.KEY].individuals[native_uid].wins>=8 and not p.pets.starter.has(D.KEY),"already earned wins, exact owned unlearned native pet"):finish();return
	var d=ui.book.pet_arts.native
	if not ck(d.species.size()==6 and d.grades.size()==9 and d.rank_of(p.pets.starter)==0,"all source rows and original archive unlearned"):finish();return
	# Read-only controlled baseline from this prior real archive; subsequent
	# actual paid battles below are separate and truly settle.
	var b=preload("res://game/battle_sim.gd").new().setup(ui.book)
	b.start(ui.profile.duplicate(true),121)
	if not ck(b.units.has("pet1") and not b.units.pet1.has(D.KEY),"unlearned controlled baseline has no passive"):finish();return
	result_log.baseline={};for k in D.STATS:result_log.baseline[k]=b.units.pet1[k]
	var charges=0
	for n in range(1,10):
		var pg=roster()
		if not ck(pg!=null and click("研习本宠神技" if n==1 else "进修仙神附体") and pg.art_confirm.visible and pg.art_quote.skill==D.ID and pg.art_quote.native_rank==n,"actual UI confirmation grade "+str(n)):finish();return
		var prior=disk().profile;var q=pg.art_quote.duplicate(true);var cash=prior.gold
		if n==1:
			pg.art_confirm.get_cancel_button().pressed.emit();await process_frame
			if not ck(FileAccess.get_sha256(SLOT)==sha and click("研习本宠神技"),"cancel actual lesson, no save/deduction"):finish();return
		pg.art_confirm.get_ok_button().pressed.emit();await process_frame;await process_frame
		var after=disk().profile
		if not ck(after.pets.starter.get(D.KEY,{}).get("rank")==n and after.pets.starter[D.KEY].uid==native_uid and after.gold==cash-q.fee and after.pets.starter.attrs==prior.pets.starter.attrs and after.pets.starter.birth6==prior.pets.starter.birth6 and after.pets.starter.total_stars==prior.pets.starter.total_stars,"paid only this individual's rank, no permanent attributes/stars "+str(n)):finish();return
		var other_same=true
		for key in prior.pets:
			if key!="starter" and prior.pets[key]!=after.pets[key]:other_same=false
		if not ck(other_same,"no change to other original same species or Monkey rank "+str(n)):finish();return
		charges+=q.fee;save_mark("native-divine-paid-"+str(n))
		if not ck(click("返回探索"),"return world after actual payment"):finish();return
		if n==9 and not ck(await reload_host() and ui.book.pet_arts.native.rank_of(ui.profile.pets.starter)==9,"actual IX cold loaded"):finish();return
		if n in [1,9] and not await live_grade(n):finish();return
	var final_=disk().profile
	ck(final_.wins==old.wins+2 and final_[J.KEY].individuals[native_uid].wins==old[J.KEY].individuals[native_uid].wins+2 and final_.pets.starter[D.KEY].rank==9 and final_.local_immortal_progress_v1==old.local_immortal_progress_v1 and FileAccess.get_sha256(source_file)==sha,"two actual paid ranks' real wins; previous earned ascension unchanged; original archive unchanged")
	save_mark("native-divine-final")
	result_log.final={"uid":native_uid,"charges":charges,"paid_1_to_9":true,"receipt_sha":FileAccess.get_sha256("user://native-divine-battle-receipts.json"),"final_sha":FileAccess.get_sha256(SLOT),"real_wins":2}
	finish()
