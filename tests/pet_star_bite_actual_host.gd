extends "res://tests/direct_spirit_egg_host.gd"
## Actual prior earned save. One actual egg purchase, real elapsed
## incubation, normal wins, confirmed opt-in initial star assessment.
## Legal QA battle commands preserve HP, MP, RNG and identity.
const REND=preload("res://game/pet_star_bite.gd")
const RP=preload("res://fx/pet_star_bite_presentation.gd")
const LocalStarPolicy=preload("res://game/local_star_assessment.gd")
const J=preload("res://game/pet_journal.gd")
const EGG="10401800"
var proof={}
var receipts=[]
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("STAR_REND_ACTUAL ",JSON.stringify({"passed":passed,"failed":failures,"proof":proof,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func freeze(name_:String):
	var f=FileAccess.open("user://"+name_+".json",FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
	print("STAR_REND_CHECKPOINT ",name_," ",FileAccess.get_sha256("user://"+name_+".json")," ",JSON.stringify(proof))
func record():
	var f=FileAccess.open("user://star-rend-actions.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(receipts,"",true));f.close()
func choose_roster(pg,key:String)->bool:
	for i in pg.pet_picker.item_count:
		if str(pg.pet_picker.get_item_metadata(i))==key:
			pg.pet_picker.select(i);pg.pet_picker.item_selected.emit(i)
			return pg.picked_pet==key
	return false
func wait_media()->bool:
	var until=Time.get_ticks_msec()+16000
	while ui.battle_presentation_blocked() and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		await process_frame
	return not ui.battle_presentation_blocked()
func ordinary_win()->bool:
	var s=ui.sim;var until=Time.get_ticks_msec()+120000
	while s.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		var z=s.auto_step()
		if not z.get("ok",false):return false
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false
		await process_frame
	if not await wait_media():return false
	ui.refresh_battle()
	return s.result=="win" and s.battle_id in disk().profile.claimed
func select_world_map(id:String)->bool:
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not pick_map(id):return false
	if ui.world_view.get_node("ExplorationHUD").drawer.visible:click("×")
	return ui.world_view.state().map==id
func which(s,key:String)->String:
	for slot in ["pet1","pet2"]:
		if s.units.get(slot,{}).get("source_pet_id")==key:return slot
	return ""
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME");var seed="";var sha=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		if a.begins_with("--prior-sha="):sha=a.trim_prefix("--prior-sha=")
	if not ck(home.get_file().begins_with("kx-star-rend-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and sha.length()==64 and FileAccess.get_sha256(seed)==sha,"actual original archive, separate HOME and no overwritten slot"):done();return
	var orig=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var main=""
	for k in orig.pets:
		if orig.pets[k].get("type_id")=="401800" and orig.pets[k].deployed:main=k
	if not ck(main!="" and orig.pets[main].level==1 and LocalStarPolicy.effective(orig.pets[main])==0 and orig.pets.starter.deployed and orig.pets.size()<24 and DirectWallet.ledger(orig).balance>=3 and orig.experience_curve_v1.denominator==10000 and orig.experience_curve_v1.numerator==1,"genuine previously obtained Chief, old local XP scale and enough earned balance"):done();return
	var uid=orig.pets[main].birth6.uid
	# Exact original archived test-local settings; no star, skill, stat, or
	# battle RNG override. Defaults for all new features.
	for key in ["rules.local.json","egg_hatch.local.json","immortal_vessel.local.json"]:
		var src=seed.get_base_dir().path_join(key)
		if not ck(FileAccess.file_exists(src),"prior existing local QA configuration "+key):done();return
		var o=FileAccess.open("user://"+key,FileAccess.WRITE);o.store_buffer(FileAccess.get_file_as_bytes(src));o.close()
	if not ck(Hatch.rules().seconds==1,"original archive used explicit 1s local incubation"):done();return
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"real cold main realm, original hatch page"):done();return
	var panel=await hatch_view()
	if not ck(panel!=null and not panel.spirit_btn.disabled,"actual original egg dedicated shop"):done();return
	panel.spirit_btn.pressed.emit();await process_frame
	var w=panel.direct_popup
	var prior=disk().profile
	if not ck(is_instance_valid(w) and choose_direct(w,EGG) and w.quote.price==3 and w.model.facts[EGG].type_id=="401800","only exact original price 3, Chief egg and face"):done();return
	w.confirm.pressed.emit();await process_frame
	var paid=disk().profile;var wallet=DirectWallet.ledger(paid)
	if not ck(wallet.balance==DirectWallet.ledger(prior).balance-3 and paid.inventory[EGG]==1 and paid.gold==prior.gold and paid.wins==prior.wins and paid.pets==prior.pets,"actual one paid transaction; no fabricated wins, pet or silver"):done();return
	proof.prior_sha=sha;proof.egg=EGG;proof.spirit_before=DirectWallet.ledger(prior).balance;proof.spirit_after=wallet.balance
	freeze("rend-one-purchase")
	w.close_btn.pressed.emit();await process_frame
	panel=await hatch_view()
	if not ck(panel!=null and choose_hatch(panel,EGG) and panel.face.texture!=null,"same held original egg, actual original portrait"):done();return
	panel.buy_btn.pressed.emit()
	if not ck(panel.quote_data.price==0 and panel.quote_data.seconds==1 and panel.quote_data.count==1,"no second charge, actual one-second test-local elapsed interval"):done();return
	panel.confirm_btn.pressed.emit();await process_frame
	var job=ui.profile.egg_hatch.job.duplicate(true)
	if not ck(not job.is_empty() and job.held and job.pet.type_id=="401800" and not ui.profile.inventory.has(EGG),"actual original held egg consumed exactly once"):done();return
	var until=Time.get_ticks_msec()+9000
	while panel.service.remaining()>0 and Time.get_ticks_msec()<until:await process_frame
	panel.refresh()
	if not ck(not panel.claim_btn.disabled,"real time elapsed"):done();return
	panel.claim_btn.pressed.emit();await process_frame
	var donor=str(job.id);var h=disk().profile;var d=h.pets.get(donor,{})
	if not ck(not d.is_empty() and donor!=main and d.birth6.uid==job.pet.birth6.uid and d.birth6.uid!=uid and d.type_id=="401800" and d.level==1 and LocalStarPolicy.effective(d)==0 and h[J.KEY].individuals[d.birth6.uid].wins==0 and ui.book.egg_catalog.combat_pet(d).get("source_appearance")=="monster_480","actual independent hatched UID, no free wins or stars, exact body"):done();return
	var duid=d.birth6.uid
	proof.main={ "key":main,"uid":uid,"born":h.pets[main].birth6.born }
	proof.donor={ "key":donor,"uid":duid,"born":d.birth6.born }
	freeze("rend-actual-hatch")
	var pv=ui.growth.initials.preview(ui.profile.pets[main],[ui.profile.pets[donor]],ui.book.values)
	var pre=ui.growth.star_policy.offer(ui.profile,ui.profile.pets[main],ui.growth.initials.inspect(ui.profile.pets[main]),pv.get("after",{}),true) if pv.get("ok",false) else {}
	proof.forecast={"gains":pv.get("gains",{}),"not_applied":true,"after_stars":pre.get("next_effective",-1)}
	if not ck(pv.get("ok",false) and pre.get("write",false) and pre.next_effective>=10 and not LocalStarPolicy.mode_enabled(ui.profile),"actual random pair yields valid >10-star estimate only; no stars written: "+str(proof.forecast)):done();return
	var pg=scan_view(ui.body,"capture_page");pg.select_tab(2)
	if not ck(choose_roster(pg,"starter") and click("召回到储备"),"actual reserve starter to free one seat"):done();return
	if ui.profile.pets.starter.deployed:
		if not ck(click("仍要召回"),"confirm actual recall"):done();return
	if not ck(not ui.profile.pets.starter.deployed and choose_roster(pg,donor) and click("让它出征") and ui.profile.pets[donor].deployed and ui.profile.pets[main].deployed,"both independent original Chiefs actually deploy"):done();return
	if not ck(click("返回探索") and select_world_map("bamboo") and click("进入斗法"),"ordinary realm battle for genuine experience"):done();return
	for key in [main,donor]:
		var who=which(ui.sim,key)
		if not ck(who!="" and ui.stage.loaded.get(who,false) and ui.stage.actor_sources[who]=="monster_480" and ui.sim.units[who].birth_source_uid==ui.profile.pets[key].birth6.uid,"actual same UID native battle body "+key):done();return
	var nw=int(disk().profile.wins)
	if not ck(await ordinary_win(),"genuine ordinary battle win, once-only receipt"):done();return
	var trained=disk().profile
	if not ck(trained.wins==nw+1 and trained.pets[main].level>=30 and trained.pets[donor].level>=20 and trained.pets[main].birth6.uid==uid and trained.pets[donor].birth6.uid==duid and trained[J.KEY].individuals[duid].wins>0,"legitimate natural XP satisfies fusion levels: "+str([trained.wins,trained.pets[main].level,trained.pets[donor].level])):done();return
	proof.trained={"wins":trained.wins,"main_level":trained.pets[main].level,"donor_level":trained.pets[donor].level}
	freeze("rend-trained")
	if not ck(click("返回地图") and click("捕兽与出征") and click("出征"),"actual reserve donor before fusion"):done();return
	pg=scan_view(ui.body,"capture_page")
	if not ck(choose_roster(pg,donor) and click("召回到储备"),"actual exact donor reserve, not duplicate"):done();return
	if ui.profile.pets[donor].deployed:
		if not ck(click("仍要召回"),"confirm donor recall"):done();return
	if not ck(not ui.profile.pets[donor].deployed and click("返回探索") and click("幻兽与装备"),"normal initial-value altar"):done();return
	var altar=ui.body.get_child(0);var selected=altar.focus==main
	if not selected:
		for i in altar.chooser.item_count:
			if str(altar.chooser.get_item_metadata(i))==main:
				altar.chooser.select(i);altar.chooser.item_selected.emit(i);selected=altar.focus==main;break
	if not ck(selected and not altar.star_opt and not LocalStarPolicy.mode_enabled(ui.profile),"exact main, default no local star evaluation"):done();return
	var donor_selected=false
	for b in altar.find_children("*","Button",true,false):
		if b.get_meta("pet_id","")==donor and b.text.begins_with("选择 ") and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();donor_selected=true;break
	if not ck(donor_selected and altar.chosen==[donor] and click("启用单机初值评星（可选）"),"real choice of exact donor and explicit local scoring opt-in"):done();return
	var quote=ui.growth.fusion_preview(ui.profile,main,donor,"",true)
	if not ck(quote.ok and quote.local_star.write and quote.local_star.next_effective>=10 and quote.grass_cost==0 and not LocalStarPolicy.mode_enabled(disk().profile),"actual positive quote, no free/injected stars, no grass charge"):done();return
	if not ck(click("幻化") and click("确认消耗副宠并幻化"),"actual one-time same-species fusion and score confirmation"):done();return
	var retained=disk().profile;var pet=retained.pets[main]
	if not ck(LocalStarPolicy.mode_enabled(retained) and LocalStarPolicy.effective(pet)==quote.local_star.next_effective and LocalStarPolicy.effective(pet)>=10 and pet.total_stars==0 and pet.birth6.uid==uid and pet.birth6.born==orig.pets[main].birth6.born and pet.level==trained.pets[main].level and not retained.pets.has(donor) and retained.wins==trained.wins and retained.gold==trained.gold,"same true UID, one consumed donor, earned local effective stars only, not original star overwrite"):done();return
	proof.confirmed={"live_stars":LocalStarPolicy.effective(pet),"ordinary_stars":pet.total_stars,"score":LocalStarPolicy.saved(pet).score,"donor_consumed":true,"local_assessment":true}
	freeze("rend-earned-stars")
	if not ck(click("返回探索") and click("进入斗法"),"real ordinary battle after earned star state"):done();return
	var s=ui.sim;var who=which(s,main)
	if not ck(who!="" and s.units[who].get(REND.KEY,{}).get("id")==REND.II and REND.II in s.units[who].skills and not REND.I in s.units[who].skills and ui.stage.loaded.get(who,false) and ui.stage.actors[who].has_source_action(901) and s.units[who].mp>=1000,"actual root-II availability, same original body901, enough real MP: "+str(s.units.get(who,{}).get("mp"))):done();return
	# Legal QA commands: all others defend, target chosen from real living
	# enemies. Never edit enemy health, turn, stats, seed or outcome.
	var casted=false;var plan={};var ticks=0;var applied=false;var action_count=0
	for i in 48:
		if s.result!="" or s.units[who].hp<=0 or casted and (not applied or ticks>=3):break
		if not await wait_media():break
		var actor=s.actor;var sid="defend";var target=actor
		var u=s.units[who]
		if actor==who and not casted:
			var options=s.targets(REND.II)
			if not options.is_empty():
				sid=REND.II;target=str(options[0])
				for t in options:
					if s.units[t].hp>s.units[target].hp:target=t
		var ss=s.snapshot().duplicate(true);var looks=ui.stage.actor_sources.duplicate();var z=s.act(sid,target)
		if not ck(z.ok,"actual legal QA battle action "+actor+"/"+sid):done();return
		receipts.append({"snapshot":ss,"events":z.events.duplicate(true),"action":sid,"target":target});action_count+=1
		if sid==REND.II:
			var idx=-1
			for j in z.events.size():
				if z.events[j].kind=="cast" and z.events[j].skill==sid:idx=j;break
			if not ck(idx>=0,"actual original root-II cast event"):done();return
			var e=z.events[idx]
			plan=RP.plan(ss,looks,z.events,idx,ui.stage.sk_fx.describe(sid,1))
			if not ck(not plan.is_empty() and plan.motion==901 and plan.delay==1.8 and e.mp_cost==1000 and e.trait_tier==2 and e.source_uid==uid and e.source_body=="monster_480" and e.damage_pct==75 and e.bleed_pct==10,"actual exact-source own 901 plan and genuine 1000MP, actual damage75, bleed10: "+str(plan)):done();return
			casted=true
			applied=z.events.any(func(x):return x.kind=="bleed_apply" and x.get("active_skill")==sid and x.source_uid==uid and x.turns==3)
		for j in z.events.size():
			var e=z.events[j]
			if e.get("phase")=="rend_tick" and e.kind=="damage" and e.skill==REND.II:
				if not ck(RP.tick_ok(ss,looks,z.events,j) and e.source_uid==uid and e.bleed_pct==10,"authentic same target 10% maxHP tick"):done();return
				ticks+=1
		record()
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false
		if sid==REND.II:
			var a=ui.stage.actors[who];var info=a.info()
			# Inspect actual production avatar after dispatch, not inferred from
			# parsed source route or another unit's standing pose.
			proof.motion=info
			proof.playback_toast=ui.stage.toast
		await process_frame
	if not ck(casted and not plan.is_empty(),"one real paid root-II action; no forced additional RNG"):done();return
	proof.cast={"plan":plan,"actual_bleed_applied":applied,"actual_ticks":ticks,"legal_actions":action_count,"receipt_sha":FileAccess.get_sha256("user://star-rend-actions.json")}
	if s.result=="":
		ck(click("返回地图") and disk().profile.wins==retained.wins and disk().profile.gold==retained.gold,"verification encounter exited, no invented settlement")
	ck(FileAccess.get_sha256(seed)==sha,"original real funding archive unchanged")
	done()
