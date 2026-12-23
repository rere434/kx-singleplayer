extends "res://tests/school_row_reaction_host.gd"
const SourceInit=preload("res://fx/initiative_presentation.gd")
func observe(stage,prior:Array)->Array:
	var out:Array=[];var known:Array=[];var limit=Time.get_ticks_msec()+22000
	while is_instance_valid(stage) and Time.get_ticks_msec()<limit:
		ui.auto_t.stop()
		for t in stage.tips:
			if prior.any(func(x):return is_same(x,t)) or known.any(func(x):return is_same(x,t)):continue
			known.append(t);out.append([t.id,t.text])
		if not stage.present_gate.active:break
		await process_frame
	return out
func diagnostic(tag:String,details={})->bool:
	printerr("ROW_FX_HOST_STEP ",tag," ",JSON.stringify(details));return false
func actual_spell(id:String)->bool:
	ui.home();await process_frame;await process_frame;var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return diagnostic("real original arena")
	var s=ui.sim;var stage=ui.stage;var fx=stage.sk_fx;var primary="enemy1";var h=s.units.hero1;var sk=s._skill(id);var pet=s.units.get("pet1",{})
	var until=Time.get_ticks_msec()+10000
	while stage.size.x<160 and Time.get_ticks_msec()<until:ui.auto_t.stop();await process_frame
	var old_mp=int(h.mp);var old_pet_mp=int(pet.get("mp",0));var hp={};var legal=s.targets(id)
	for k in legal:hp[k]=int(s.units[k].hp)
	var hud=stage.get_node("BattleHUD")
	if int(sk.rank)!=12 or not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") or hud.chosen!=id or stage._target_at(stage._foot(primary))!=primary:return diagnostic("actual learned UI target",{"skill":sk,"legal":legal,"stage":str(stage.size)})
	var old=stage.tips.duplicate();var cues=[];var gaps=[];var snd=int(fx.issued_sounds)
	fx.action_cue.connect(func(x,ph,code):
		if x==id:cues.append([ph,code]))
	fx.asset_missing.connect(func(x,field,key,_why):
		if x==id:gaps.append([field,key]))
	var ev=s.act(id,primary);if not ev.ok:return diagnostic("true paid action",ev)
	var actual=ev.events.filter(func(z):return z.kind=="damage" and z.skill==id)
	if actual.is_empty():return diagnostic("true initial victims",ev)
	var want=actual.map(func(z):return z.target)
	if int(h.mp)!=old_mp-int(sk.cost) or not actual.all(func(z):return int(z.rank)==12 and hp[z.target]-int(s.units[z.target].hp)==int(z.amount)):return diagnostic("actual HP/MP",actual)
	ui.handle_turn(ev)
	var slots=fx._queue.filter(func(z):return str(z.id)==id and z.ph=="hit")
	if not ck(slots.size()==(3 if id==L.HURRICANE else 1) and slots.all(func(q):return q.impact.contacts.map(func(x):return x.id)==want) and stage.toast.contains("12阶"),"actual source grade schedule only true recipients"):return false
	if id==L.HURRICANE:
		if not ck(int(pet.mp)==old_pet_mp and actual.all(func(z):return z.actor=="pet1" and z.source_pet_key==pet.source_pet_id and z.source_pet_uid==pet.assist_uid) and stage.toast.contains("缺4组原演出") and not stage.toast.contains("缺原音"),"true same main animal, native sound enabled and exact missing art"):return false
	else:
		if not ck(actual.size()==3 and stage.toast.contains("缺3组原演出") and stage.toast.contains("缺原音"),"true high-rank three ground target source and missing exact media"):return false
	var actual_tips=await observe(stage,old)
	for z in actual:
		if actual_tips.count([str(z.target),"−%d"%int(z.amount)])!=1:return diagnostic("actual single numeric receipt",{"event":z,"tips":actual_tips})
	if not ck(cues.filter(func(q):return q[0]=="hit").size()==(3 if id==L.HURRICANE else 1) and fx.issued_sounds==snd+(1 if id==L.HURRICANE else 0),"exact original phase count and real native sound once"):return false
	evidence={"skill":id,"grade":12,"events":ev.events,"tips":actual_tips,"source_cues":cues,"missing_media":gaps,"main_body":pet.get("source_appearance"),"main_original_mesh":bool(stage.loaded.get("pet1",false))}
	return await return_noaward(before)
func actual_reaction()->bool:
	ui.home();await process_frame;await process_frame;var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return diagnostic("real original arena")
	var s=ui.sim;var hero=s.units.hero1;var stage=ui.stage;var fx=stage.sk_fx;var cue_count=0
	if not hero.has(Row.MARK) or hero[Row.MARK].rank!=12 or L.INITIATIVE in hero.skills:return diagnostic("real learned passive")
	var fake_casts=[];fx.action_cue.connect(func(x,ph,code):
		if x==L.INITIATIVE:fake_casts.append([ph,code]))
	var attempts=0
	for i in 55:
		if not await wait_act():return diagnostic("real opportunity wait")
		var u=s.units[s.actor]
		var near=u.side=="enemy" and u.get(C.MELEE,false)
		var old=stage.tips.duplicate()
		var mana=int(hero.mp)
		var ev=s.act("attack","hero1") if near else s.act("defend",u.id)
		if near:attempts+=1
		if not ev.ok:return diagnostic("real actor action",ev)
		var key=ev.events.filter(func(z):return z.kind=="initiative_strike")
		var hit=ev.events.filter(func(z):return z.kind=="damage" and z.skill==L.INITIATIVE)
		ui.handle_turn(ev)
		if key.is_empty() or hit.is_empty():continue
		var actual_tips=await observe(stage,old)
		var hit_label=[str(u.id),"先发 −%d"%int(hit[0].amount)]
		var first=actual_tips.find(hit_label)
		var incoming=ev.events.filter(func(z):return z.kind=="damage" and z.skill=="attack" and z.actor==u.id)
		var note=actual_tips.filter(func(q):return q[0]=="hero1" and str(q[1]).begins_with("先发制人"))
		if not ck(key.size()==1 and hit.size()==1 and first>=0 and actual_tips.count(hit_label)==1 and note.size()==1 and str(note[0][1]).contains("缺本人原弓动作") and not SourceInit.own_bow(stage.actors.hero1) and fake_casts.is_empty() and int(hero.mp)==mana,"true qualified rank-XII passive; actual missing own bow, no source stub"):return false
		if not ck(incoming.is_empty() or actual_tips.find(["hero1","−%d"%int(incoming[0].amount)])>first,"actual preemptive result precedes actual surviving ordinary attack"):return false
		evidence={"actual_attempts":attempts,"events":ev.events,"tips":actual_tips,"native_fake_cues":fake_casts}
		return await return_noaward(before)
	return diagnostic("no actual natural proc in valid opportunities",{"attempts":attempts})
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [2,4,5] and h.get_file().begins_with("kx-row-reaction-host-fx-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"actual isolated paid grade-XII file"):done();return
	var id=L.FLAME if sid==2 else L.HURRICANE if sid==4 else L.INITIATIVE
	var p=disk().profile
	var known=p.get("penglai_lessons" if sid==2 else "martial_lessons",{}).get("known",{})
	if not ck(p.created_role.school_id==sid and p.level>=185 and p.wins>=4 and known.get(id,0)==12 and await start_host(),"actual earned role, legal learned grade 12 cold startup"):done();return
	await create_timer(.2).timeout
	ck(await actual_reaction() if sid==5 else await actual_spell(id),"actual original presentation and formal no-award bytes preserved")
	done()
