extends "res://tests/school_control_followups_host.gd"
const Media=preload("res://fx/secondary_school.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SINGLE_CONTROL_FX_LIVE ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path();var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [3,4] and h.get_file().begins_with("kx-control-followups-host-fx-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"cold copy of previously actual learned isolated save"):done();return
	var p=disk().profile;var ids=Extra.COURSE_IDS[sid];var known=p.get("martial_lessons",{}).get("known",{})
	if not ck(p.created_role.school_id==sid and int(p.wins)==2 and int(p.level)==103 and ids.all(func(id):return int(known.get(id,0))==1),"actual school and each paid ordinary learned grade I, 2 real victories"):done();return
	if not ck(await start_host(),"actual source loaded, original learned save cold-read"):done();return
	for id in ids:
		ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
		if not ck(await fresh_arena(),"actual original three enemies and avatars "+id):done();return
		var stage=ui.stage;var fx=stage.sk_fx;var s=ui.sim;var u=s.units.hero1;var v=s.units.enemy2;var sk=s._skill(id)
		var other=int(s.units.enemy1.hp);var hp=int(v.hp);var mp=int(u.mp)
		var r=fx.describe(id,1);var beat=float(r.actions.uAtkDelay)*.001;var code=int(r.actions.uAtkAction);var exact_clip=stage.actors.hero1.has_source_action(code) if stage.loaded.hero1 else false
		var art0=fx.issued_fx;var snd0=fx.issued_sounds;var missed={"n":0};var cues={"n":0};var reports=[]
		fx.asset_missing.connect(func(sid_,field,key,_why):
			if sid_==id:missed.n+=1;reports.append([field,key]))
		fx.action_cue.connect(func(sid_,ph,_code):
			if sid_==id and ph=="hit":cues.n+=1)
		var hud=stage.get_node("BattleHUD")
		await process_frame;await process_frame
		ui.auto_t.stop()
		var menu_ok=click("法术");var button_ok=false
		if menu_ok:button_ok=click(str(sk.name)+"　·　"+str(sk.cost)+" 法力")
		await process_frame
		var selected=stage._target_at(stage._chest(v.id))
		print("M46_ACTUAL_PICK ",JSON.stringify({"id":id,"actor":s.actor,"auto":ui.automated,"busy":hud.cast_lock,"mode":hud.modes,"selected":selected,"menu_ok":menu_ok,"button_ok":button_ok,"chosen":hud.chosen,"name":sk.name,"cost":sk.cost,"legal":stage.legal,"size":str(stage.size)}))
		if not ck(menu_ok and button_ok and hud.chosen==id and selected==v.id,"actual source icon/menu and original target pointer "+id):done();return
		var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;mouse.position=stage._chest(v.id);stage._gui_input(mouse);ui.auto_t.stop()
		if not ck(int(u.mp)==mp-int(sk.cost) and int(s.units.enemy1.hp)==other and (int(v.hp)==hp if sid==3 else int(v.hp)<hp),"actual selected source spell committed once, exact MP, no false other-target hit "+id):done();return
		var pulse=fx._queue.filter(func(q):return str(q.id)==id and q.ph=="hit")
		if not ck(pulse.size()==1 and pulse[0].impact.contacts.map(func(q):return q.id)==[v.id] and is_equal_approx(float(pulse[0].time),beat) and stage.toast.contains("缺%d组原演出"%r.groups.size()),"raw actual one source hit at exact native time and explicit missing art "+id):done();return
		if not ck((stage.actors.hero1.action=="source:"+str(code) and str(stage.actors.hero1.info().path).ends_with("/%d.c3"%code)) if exact_clip else stage.toast.contains("缺动作%d"%code),"only actual own original actor clip or explicit no clip "+id):done();return
		var status=Media.control_states(v);var actual_delta=hp-int(v.hp)
		if sid==3:
			if not ck(status.has(id) and status[id]>0 and (id!="300076" or stage.null_status_verified.has(id)),"actual current control identity and verified absent lockstone state "+id):done();return
		await create_timer(beat+.12).timeout;ui.auto_t.stop()
		var label=Media.control_label(id)+" · %d回合"%int(sk.turns) if sid==3 else "−%d"%actual_delta
		var tips=stage.tips.filter(func(q):return q.id==v.id and q.text==label)
		if not ck(tips.size()==1 and cues.n==1 and fx.issued_fx==art0 and fx.issued_sounds==snd0,"single actual result at original native beat, no borrowed pixels or sound "+id):done();return
		if sid==3 and id=="300076":
			ck(not reports.any(func(q):return q[0]=="strStatusEffect"),"original NULL never tried a substitute persistent source")
		evidence[id]={"raw_beat":beat,"actual_cast_clip":exact_clip,"body":u.source_appearance,"target_body":v.source_appearance,"original_mp":sk.cost,"actual_loss":actual_delta,"current_control":Media.control_states(v),"real_receipt":label,"actual_issue_fx":fx.issued_fx-art0,"actual_issue_sound":fx.issued_sounds-snd0,"actual_missing_source":reports,"toast":stage.toast}
		if not ck(await return_noaward(before),"actual no-award exit leaves earned formal bytes unchanged "+id):done();return
	evidence.profile={"level":p.level,"silver":p.gold,"wins":p.wins,"school":sid}
	done()
