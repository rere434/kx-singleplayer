extends "res://tests/school_healing_ranks_host.gd"
const L=preload("res://game/school_row_reaction_lessons.gd")
const Row=preload("res://game/school_row_reaction.gd")
const C=preload("res://game/school_counter.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("ROW_REACTION_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func buy_grade(pg,id:String,tier:int,sid:int)->bool:
	if sid==2:return grade(pg,id,tier)
	if not click(str(pg.model.rows[id].name)) or pg.pick!=id:return false
	var old=int(disk().profile.gold);var fee=int(pg.model.cfg.fees[id]) if tier==1 else int(pg.model.rank_for(id).fee(id,tier))
	if not click("预览修习" if tier==1 else "预览升阶") or not click("确认修习" if tier==1 else "确认升阶"):return false
	return int(disk().profile.martial_lessons.known.get(id,0))==tier and int(disk().profile.gold)==old-fee
func actual_spell(id:String)->bool:
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return false
	var s=ui.sim;var h=s.units.hero1;var sk=s._skill(id);var mp=h.mp
	if sk.rank!=12:return false
	var legal=s.targets(id);var primary="enemy1"
	if primary not in legal:return false
	var hp={};for k in legal:hp[k]=s.units[k].hp
	var hud=ui.stage.get_node("BattleHUD");var pet=s.units.get("pet1",{});var old_pet_mp=int(pet.get("mp",0))
	if not click("法术") or not click(str(sk.name)+"　·　"+str(sk.cost)+" 法力") or hud.chosen!=id:return false
	var ev=s.act(id,primary)
	if not ev.ok or h.mp!=mp-sk.cost:return false
	ui.handle_turn(ev)
	var hits=ev.events.filter(func(z):return z.kind=="damage" and z.skill==id)
	var target_count=mini(2,int(sk.targets)) if id==L.HURRICANE else mini(3,int(sk.targets))
	if hits.size()!=target_count or ev.events[0].target_count!=target_count:return false
	for z in hits:
		if int(z.rank)!=12 or hp[z.target]-int(s.units[z.target].hp)!=int(z.amount) or z.target_body!=s.units[z.target].source_appearance:return false
		if id==L.HURRICANE:
			if z.actor!=pet.id or z.source_pet_key!=pet.source_pet_id or z.source_pet_uid!=pet.assist_uid or z.source_body!=pet.source_appearance or z.target=="enemy3":return false
		elif z.actor!=h.id or z.ghost_bonus:return false
	if id==L.HURRICANE and (old_pet_mp!=pet.mp or ev.events[0].row_targets!=hits.map(func(z):return z.target)):return false
	evidence[id]={"events":ev.events,"hero_MP":[mp,h.mp],"main_appearance":pet.get("source_appearance"),"main_stars":pet.get("assist_stars",-1),"main_source_rendered":bool(ui.stage.loaded.get("pet1",false))}
	return await return_noaward(before)
func actual_reaction()->bool:
	ui.home();var before=FileAccess.get_file_as_bytes(SLOT)
	if not await fresh_arena():return false
	var s=ui.sim;var hero=s.units.hero1
	if L.INITIATIVE in hero.skills or not hero.has(Row.MARK) or hero[Row.MARK].rank!=12 or not s.targets(L.INITIATIVE).is_empty():
		printerr("REACTION_MARK ",hero.get(Row.MARK), " actor=",s.actor," hero_skills=",hero.skills);return false
	# Ordinary legal enemy actions aimed at real live hero. RNG is not
	# overridden: try real incoming opportunities until one actual proc.
	var attempts=0;var receipt={}
	for i in 45:
		if not await wait_act():
			printerr("REACTION_WAIT ",s.actor," ",s.result," ",attempts);return false
		var u=s.units[s.actor]
		var do_attack=u.side=="enemy" and u.get(C.MELEE,false)
		var ev={};var mana=hero.mp;var hp0=int(u.hp)
		if do_attack:
			attempts+=1;ev=s.act("attack","hero1")
		else:ev=s.act("defend",u.id)
		if not ev.ok:printerr("REACTION_ACT ",ev);return false
		ui.handle_turn(ev)
		var first=ev.events.filter(func(z):return z.kind=="initiative_strike")
		if do_attack:print("REACTION_TRY ",attempts," events ",JSON.stringify(ev.events)," hero/mp ",mana,"/",hero.mp," ready ",hero.get(Row.MARK))
		if first.is_empty():continue
		var hit=ev.events.filter(func(z):return z.kind=="damage" and z.skill==L.INITIATIVE)
		var cast=ev.events.filter(func(z):return z.kind=="cast" and z.skill=="attack" and z.actor==u.id)
		if first.size()!=1 or hit.size()!=1 or (cast.size()!=1 and int(u.hp)>0) or first[0].actor!=hero.id or first[0].target!=u.id or first[0].phase!="before_basic" or first[0].rank!=12 or hero.mp!=mana:return false
		if ev.events.find(first[0])>=ev.events.find(hit[0]) or (not cast.is_empty() and ev.events.find(hit[0])>=ev.events.find(cast[0])) or int(hit[0].amount)<=0 or hp0<=int(u.hp):return false
		receipt={"attempts":attempts,"events":ev.events,"attacker_hp":[hp0,int(u.hp)],"hero_mana":[mana,hero.mp]}
		break
	if receipt.is_empty():printerr("REACTION_EMPTY ",attempts);return false
	evidence[L.INITIATIVE]=receipt
	return await return_noaward(before)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path();var sid=0;var resume="--resume-earned" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	if not ck(sid in [2,4,5] and home.get_file().begins_with("kx-row-reaction-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and FileAccess.file_exists(SLOT)==resume,"isolated actual slot"):done();return
	var id=L.FLAME if sid==2 else L.HURRICANE if sid==4 else L.INITIATIVE
	var keys=["200022"] if sid==2 else ["400028","400033"] if sid==4 else ["501001","501003","500011","500052"]
	var settings=FileAccess.open("user://rules.local.json",FileAccess.WRITE);settings.store_string('{"level_xp":1,"reward_gold":2000}');settings.close()
	if resume:
		if not ck(await start_host() and int(ui.profile.created_role.school_id)==sid and int(ui.profile.level)>=185 and int(ui.profile.wins)>=4 and click("本门修习"),"prior actually earned private copied cold save"):done();return
	else:
		ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+150000
		while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
		if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual source startup"):done();return
		var frm=form(ui.body);frm.school_buttons[sid].pressed.emit();frm.body_buttons[0].pressed.emit();frm.name_input.text="本门真修";frm.name_input.text_changed.emit("本门真修")
		if not ck(click("冒险开局") and click("核对创建信息") and click("确认新建并保存") and ui.profile.level==13,"actual formal new character"):done();return
		for n in 4:
			if not ck(await earn(),"actually earned ordinary fight "+str(n+1)):done();return
		if not ck(ui.profile.level==193 and ui.profile.gold==8000 and click("本门修习"),"actual silver and XP"):done();return
	var pg=support_page()
	if not ck(pg!=null and pg.tabs.has(id) and pg.tabs[id].icon!=null,"actual original skill tree and original icon"):done();return
	var store=pg.model.store_key()
	for pre in keys:
		if int(disk().profile.get(store,{}).get("known",{}).get(pre,0))>0:continue
		if not ck(study_label(pg,pre,"治疗系" if pre=="200022" else str(pg.model.rows[pre].name)),"actual source prerequisite "+pre):done();return
	# Preserve exact I learned state for source visual checks, only in this
	# isolated private test HOME. Never edit the original save or user data.
	var n=int(disk().profile.get(store,{}).get("known",{}).get(id,0))
	for tier in range(n+1,13):
		if not ck(buy_grade(pg,id,tier,sid),"actual source paid grade "+str(tier)):done();return
		if tier==1:
			var f=FileAccess.open("user://m50-earned-rank-I.json",FileAccess.WRITE)
			f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
	if not ck(click("返回探索") and await reload_host(),"actual learned XII cold reload"):done();return
	evidence.learned=disk().profile[store].known;evidence.level=ui.profile.level;evidence.gold=ui.profile.gold;evidence.wins=ui.profile.wins
	if not ck(await actual_reaction() if id==L.INITIATIVE else await actual_spell(id),"actual cold live source combat and no reward save mutation"):done();return
	done()
