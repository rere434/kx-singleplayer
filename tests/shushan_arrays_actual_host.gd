extends "res://tests/native_egg_pack_host.gd"
const Arrays=preload("res://game/school_shushan_arrays.gd")
const Office=preload("res://game/pet_offices.gd")
const Feed=preload("res://game/pet_feed.gd")
const Stars=preload("res://game/local_star_assessment.gd")
var receipts=[]
func done():
	if failures.is_empty() and not evidence.has("final"):ck(false,"actual requested qualification/tuition and combat not yet complete")
	if is_instance_valid(ui):ui.free();ui=null
	print("SHUSHAN_ARRAYS_ACTUAL ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func save_stage(tag:String):
	var f=FileAccess.open("user://"+tag+".json",FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
	print("ARRAY_CHECKPOINT ",tag," ",FileAccess.get_sha256(SLOT))
func enroll_grade(id:String,n:int)->bool:
	var page=null
	for q in ui.body.find_children("*","Control",true,false):
		if q.has_method("tree_point"):page=q;break
	if page==null:return false
	var r=page.model.rank_row(id,n)
	if r.is_empty() or not click(page.model.rows[id].name) or page.pick!=id:return false
	var p=disk().profile;var fee=int(page.model.cfg.fees[id]) if n==1 else page.model.rank_for(id).fee(id,n)
	if not click("预览修习" if n==1 else "预览升阶") or not click("确认修习" if n==1 else "确认升阶"):
		printerr("ARRAY_LESSON ",id," ",n," ",page.model.check(ui.profile,id));return false
	var t=disk().profile
	return int(t.gold)==int(p.gold)-fee and int(t.martial_lessons.known[id])==n
func btn(b)->bool:
	if b==null or not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:return false
	b.pressed.emit();return true
func grow(key:String,min_:int)->bool:
	var pg=null
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "feed_popup" in n:pg=n;break
	if pg==null:return false
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==key:pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i);break
	if pg.picked_pet!=key or not btn(pg.feed_button):return false
	var w=pg.feed_popup;var p=disk().profile;var birth=p.pets[key].birth6.duplicate(true);var doses=0
	while int(ui.profile.pets[key].level)<min_ and doses<10:
		if not btn(w.ball_tab) or not btn(w.ball_purchase) or not btn(w.confirm):return false
		var q=w.service.check(ui.profile,key,"feed",Feed.BALL)
		if not q.ok or not btn(w.ball_feed) or not btn(w.confirm):return false
		doses+=1;await process_frame
	w.close();await process_frame
	var t=disk().profile
	return ck(t.pets[key].birth6==birth and t.pets[key].level>=min_ and not t.pets[key].deployed and int(t.gold)==int(p.gold)-18*doses,"actual paid same reserve XP balls "+key)
func choose_pair(main:String,donor:String):
	if ui.screen=="world" and not click("幻兽与装备"):return null
	var a=ui.body.get_child(0)
	if a==null or not "chooser" in a:return null
	for i in a.chooser.item_count:
		if a.chooser.get_item_metadata(i)==main:a.chooser.select(i);a.chooser.item_selected.emit(i);break
	if a.focus!=main:return null
	for b in a.find_children("*","Button",true,false):
		if b.get_meta("pet_id","")==donor and b.text.begins_with("选择 ") and btn(b):return a
	return null
func best_pair(mains:Array,donors:Array)->Dictionary:
	var best={};var model=ui.growth
	for k in mains:
		for d in donors:
			if k==d or not ui.profile.pets.has(k) or not ui.profile.pets.has(d):continue
			var main=ui.profile.pets[k];var donor=ui.profile.pets[d];var q=model.initials.preview(main,[donor],ui.book.values)
			if not q.ok or q.total<=0:continue
			var st=model.star_policy.offer(ui.profile,main,model.initials.inspect(main),q.after,true)
			if not st.get("write",false):continue
			var score=Stars.score(q.after,model.initials.inspect(main).bounds,model.star_policy.cfg)
			if not score.is_empty() and int(score.score)>int(best.get("score",-1)):best={"main":k,"donor":d,"score":int(score.score),"stars":int(st.next_effective)}
	return best
func step_cmd(id:String,target:String)->Dictionary:
	var until=Time.get_ticks_msec()+30000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if ui.battle_presentation_blocked():return {}
	var z=ui.sim.act(id,target)
	if z.ok:ui.handle_turn(z)
	ui.auto_t.stop();ui.automated=false
	return z
func hero_turn_real()->bool:
	var until=Time.get_ticks_msec()+90000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		if ui.sim.actor=="hero1":return true
		if ui.sim.actor.begins_with("enemy"):
			var z=ui.sim.auto_step()
			if not z.ok:return false
			ui.handle_turn(z)
		else:
			var z=ui.sim.act("defend",ui.sim.actor)
			if not z.ok:return false
			ui.handle_turn(z)
		await process_frame
	return false
func fight(n:int,stars:int)->bool:
	var prior=disk().profile
	if not ck(click("进入斗法") and await hero_turn_real(),"genuine normal owner turn grade "+str(n)):return false
	var sim=ui.sim;var u=sim.units.hero1;var off=Arrays.office(u)
	if not ck(not off.is_empty() and off.stars==stars and off.uid==prior[Office.KEY].roles["111"].uid,"same actual held UID in battle office proof"):return false
	var used=[]
	for id in ["100706","100705","100740","100741"]:
		if not await hero_turn_real():return false
		var proof=sim.snapshot();var legal=sim.targets(id);var sk=sim._skill(id)
		if stars<int(sk.stars_required):
			if not ck(legal.is_empty(),"actual lower star refusal "+id):return false
			continue
		if not ck(not legal.is_empty() and int(sk.rank)==n and sk.cost<=u.mp,"genuine exact learned grade, legal owned caster "+id):return false
		var z=await step_cmd(id,legal[0]);var c=z.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id);var bs=z.get("events",[]).filter(func(e):return e.kind=="buff" and e.skill==id)
		if not ck(z.get("ok",false) and c.size()==1 and bs.size()==c[0].target_count and c[0].rank==n and c[0].office_uid==off.uid and c[0].mp_before-c[0].mp_after==sk.cost and bs.all(func(e):return e.rank==n and e.target_body==sim.units[e.target].source_appearance) and not z.events.any(func(e):return e.kind=="damage" and e.skill==id),"genuine formation full ally receipt "+id):return false
		receipts.append({"snapshot":proof,"events":z.events.duplicate(true)})
		used.append(id);await process_frame
	if not ck(not used.is_empty(),"at least one actual qualified formation used"):return false
	ui.auto_t.stop();ui.automated=false;var until=Time.get_ticks_msec()+30000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:await process_frame
	if ui.battle_presentation_blocked():return false
	for i in 300:
		if sim.result!="":break
		var z=sim.auto_step()
		if not z.ok:return false
		if i%20==19:await process_frame
	if not ck(sim.result=="win","true ordinary victory after array substitutions"):return false
	ui.refresh_battle();until=Time.get_ticks_msec()+30000
	while not sim.battle_id in disk().profile.claimed and Time.get_ticks_msec()<until:await process_frame;ui.refresh_battle()
	if not ck(sim.battle_id in disk().profile.claimed and int(disk().profile.wins)==int(prior.wins)+1 and click("返回地图"),"actual reward once and return"):return false
	evidence["used_"+str(n)]=used
	var f=FileAccess.open("user://m72-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"",true));f.close()
	return true
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed="";var resume=OS.get_cmdline_user_args().has("--resume-hatched")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-m72-shushan-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"isolated genuine prior school1 field archive"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var sha=FileAccess.get_sha256(seed)
	if not ck(p.created_role.school_id==1 and p.wins>0 and p.level>=180 and p.level<=250 and p.martial_lessons.known.has("100001"),"genuine old same-school learner"):done();return
	if resume:
		if not ck(p.get(Immortal.PACK_KEY,{}).get("counts",{}).get(P10)==1 and p.pets.keys().filter(func(k):return p.pets[k].type_id=="402700").size()==11 and int(p.inventory.get(E10,0))==0 and p.get("egg_hatch",{}).get("job",{}).is_empty(),"actual prior ten hatched UIDs and paid pack, retain exhausted first pet and all actual previous debits"):done();return
	else:
		if not ck(not p.has(Immortal.PACK_KEY),"new run no previously purchased snow eggs"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt("user://presentation.local.json",{"mode":"fast"})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	write_opt(Hatch.OVER,{"seconds":1})
	write_opt(Feed.LOCAL,{"ball_xp":2400}) # explicit test acceleration; original 18 silver and daily 5 preserved
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"real original cold world"):done();return
	var snow=[];var uids=[]
	if resume:
		for key in ui.profile.pets:
			var pet=ui.profile.pets[key]
			if key.begins_with("hatched_") and pet.type_id=="402700" and not pet.deployed:
				uids.append(pet.birth6.uid)
				if int(pet.get(Feed.KEY,{}).get("total",0))<5:snow.append(key)
		if not ck(snow.size()>=8 and uids.size()==10,"preserve every hatched individual; exclude legally exhausted today's feeder, don't reset daily count"):done();return
	else:
		if not ck(open_vessel(),"real original time-earned currency"):done();return
		var v=vessel();var m=v.model
		if not ck(await wait_energy(25),"actual enough runtime coin earned"):done();return
		v.timer_btn.pressed.emit();await process_frame
		var balance=m.ledger(ui.profile,Immortal.Rest.now()).balance
		v.panel.find_child("ImmortalCatalogTab",true,false).pressed.emit()
		if not ck(balance>=25 and select_good(v,P10) and not v.pot_btn.disabled and m.pack_ready(ui.profile,P10,ui.growth),"real original ten-egg pack verified stock and wallet"):done();return
		v.pot_btn.pressed.emit();await process_frame
		if not ck(disk().profile.inventory.get(P10)==1 and m.ledger(ui.profile,Immortal.Rest.now()).balance==balance-10,"actual exact ten-coin purchase"):done();return
		v.close()
		if not ck(await bag_open(P10) and choose_egg(current_bag().egg_popup,E10),"real original snow ape choice"):done();return
		current_bag().egg_popup.confirm.pressed.emit();await process_frame
		if not ck(disk().profile.inventory.get(E10)==10 and not disk().profile.inventory.has(P10) and click("返回探索") and click("捕兽与出征") and click("孵化所"),"actual opened ten held eggs; no pet gift"):done();return
		for i in range(10):
			var panel=await hatch_view()
			if not ck(panel!=null and choose_hatch(panel,E10),"actual held egg selection "+str(i+1)):done();return
			panel.buy_btn.pressed.emit()
			var q=panel.quote_data.duplicate(true)
			if not q.get("payment","")=="held_egg" or q.price!=0:done();return
			panel.confirm_btn.pressed.emit();await process_frame
			var job=disk().profile.egg_hatch.job.duplicate(true)
			if not ck(not job.is_empty() and job.held and job.paid==0,"actual one held egg consumed "+str(i+1)):done();return
			var until=Time.get_ticks_msec()+5500
			while panel.service.remaining()>0 and Time.get_ticks_msec()<until:await process_frame
			panel.refresh()
			if not ck(not panel.claim_btn.disabled,"actual hatching complete"):done();return
			panel.claim_btn.pressed.emit();await process_frame
			var pet=disk().profile.pets.get(job.id,{})
			if not ck(not pet.is_empty() and pet.type_id=="402700" and not pet.deployed and pet.birth6.uid==job.pet.birth6.uid and not pet.birth6.uid in uids,"true unique original reserve snow ape "+str(i+1)):done();return
			snow.append(job.id);uids.append(pet.birth6.uid)
			if i<9:
				scan_view(ui.body,"capture_page").select_tab(4);await process_frame
		save_stage("m72-ten-real-snow-apes")
	var q=best_pair(snow,snow)
	if not ck(not q.is_empty(),"actual positive best preview, no reroll"):done();return
	var main=str(q.main);var donor=str(q.donor)
	if not ck((ui.screen=="world" or click("返回探索")) and click("捕兽与出征"),"actual reserve feeding entry"):done();return
	if not ck(await grow(main,30),"real main reserve reached level30 within source daily limit"):done();return
	for key in snow:
		if key!=main and not ck(await grow(str(key),20),"real donor reached level20 within source daily limit "+key):done();return
	if not ck(click("返回探索"),"return after actual paid reserve leveling"):done();return
	var initial_uid=disk().profile.pets[main].birth6.uid;var used=[];var iterations=0
	while iterations<5 and Stars.effective(ui.profile.pets[main])<20:
		q=best_pair([main],snow.filter(func(k):return k!=main and not k in used and ui.profile.pets.has(k)))
		if q.is_empty():break
		donor=str(q.donor);var a=choose_pair(main,donor)
		if not ck(a!=null,"actual altar candidate chosen "+donor):done();return
		if not a.star_opt and not ck(click("启用单机初值评星（可选）"),"explicit default local star policy opt-in"):done();return
		var before=disk().profile;var r=ui.growth.fusion_preview(ui.profile,main,donor,"",true)
		if not ck(r.ok and r.grass_cost==0 and r.local_star.write and r.total>0 and click("幻化") and click("确认消耗副宠并幻化"),"actual positive free same-species fusion "+str(iterations+1)):done();return
		var after=disk().profile
		if not ck(after.pets[main].birth6.uid==initial_uid and not after.pets.has(donor) and after.pets[main].total_stars==0 and Stars.effective(after.pets[main])==int(r.local_star.next_effective),"one genuine donor consumed, real frozen local star score not edited"):done();return
		used.append(donor);iterations+=1
	var stars=Stars.effective(disk().profile.pets[main]);evidence.qualification={"key":main,"uid":initial_uid,"stars":stars,"actual_fusions":iterations,"consumed":used,"native_uids":uids}
	save_stage("m72-earned-stars")
	if not ck(click("返回探索") and click("幻兽官职"),"actual office window"):done();return
	var page=ui.body.find_child("PetOffices",true,false)
	if not ck(page!=null and page.role_buttons.has("111") and not page.role_buttons["111"].disabled,"real source111 available"):done();return
	page.role_buttons["111"].pressed.emit();await process_frame
	if not ck(page.pick_buttons.has(main),"same genuine level30 reserve eligible"):done();return
	page.pick_buttons[main].pressed.emit();page.confirm.pressed.emit();await process_frame
	if not ck(disk().profile[Office.KEY].roles["111"].uid==initial_uid,"actual persisted original officer same pet UID"):done();return
	save_stage("m72-real-appointment")
	if not ck(click("返回地图") and click("本门修习"),"actual original school tuition entry"):done();return
	var silver=disk().profile.gold
	for id in Arrays.IDS:
		if not ck(enroll_grade(id,1),"actual paid grade I "+id):done();return
	save_stage("m72-paid-I")
	if not ck(click("返回探索"),"return source map"):done();return
	if stars>=12 and not await fight(1,stars):done();return
	if not ck(click("本门修习"),"actual four upper rank entry"):done();return
	for id in Arrays.IDS:
		for n in range(2,13):
			if not ck(enroll_grade(id,n),"actual paid "+id+":"+str(n)):done();return
	save_stage("m72-paid-XII")
	if not ck(click("返回探索") and await reload_world(),"cold real paid rank and officer reload"):done();return
	if stars>=12 and not await fight(12,stars):done();return
	evidence.final={"test_ball_xp":2400,"stars":stars,"learned":disk().profile.martial_lessons.known,"wins":disk().profile.wins,"gold":disk().profile.gold,"prior_silver":silver,"missing_gates":Arrays.IDS.filter(func(id):return stars<int(Arrays.FACT[id].stars))}
	ck(FileAccess.get_sha256(seed)==sha,"actual seed never modified")
	done()
