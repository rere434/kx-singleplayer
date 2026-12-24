extends "res://tests/mature_egg_custody_host.gd"
const Interaction=preload("res://app/interaction_policy.gd")
const Keeper=preload("res://game/city_pet_keeper.gd")
func finish():
	if stage!="complete" and failures.is_empty():failures.append("early host return")
	if is_instance_valid(ui):ui.free();ui=null
	print("CITY_KEEPER_HOST ",JSON.stringify({"passed":passed,"failed":failures,"stage":stage,"actual":measures}));quit(0 if failures.is_empty() else 1)
func policy(on:bool):
	var f=FileAccess.open(Keeper.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"allow_offsite_test_counter":on}));f.close()
func kiosk():
	if ui.screen=="world" and not click("幻兽与装备"):return null
	if ui.screen!="pets" or not click("公共幻兽仓库"):return null
	return ui.body.get_node_or_null("CityPetKeeper")
func fire(w,b,key:String,op:String)->bool:
	if b.disabled:return false
	b.pressed.emit()
	if w.confirm.visible or w.token!=0:return false
	return w.note.text.begins_with("已"+op) and (ui.profile.pets.has(key)==(op=="取出"))
func run():
	root.size=Vector2i(1280,810);stage="seed"
	var h=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):source_slot=a.trim_prefix("--verified-slot=")
	if not ck(h.get_file().begins_with("kx-city-keeper-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(source_slot),"private genuine recorded slot only"):finish();return
	sha=FileAccess.get_sha256(source_slot);var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(source_slot));f.close()
	f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150}));f.close()
	f=FileAccess.open(preload("res://game/immortal_vessel.gd").LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100}));f.close()
	home_opts({"registration_level":1,"gold_divisor":100000,"build_time_divisor":144000})
	if not ck(await start_host(),"actual full-source ordinary host launch on save copy"):finish();return
	var old=ui.profile.duplicate(true);var sh=FileAccess.get_sha256(SLOT);var a="hatched_10";var b="hatched_11";var c="hatched_12";var chef="hatched_30"
	if not ck(old.pets.size()==24 and old[House.KEY].pets.has("hatched_21") and old[Family.KEY].slots.size()==6 and old.local_pet_offices.roles["130"].key==chef and old.local_spirit_shop.balance==14,"actual existing 24 carried, one in private home, paid eggs, chef, 14 earned currency"):finish();return
	var live=ui.world_view.state()
	if not ck(not Keeper.at_npc(live,ui.world_view.can_talk_source_quest(false)),"not physically beside original NPC in sample"):finish();return
	var w=kiosk()
	if not ck(w!=null and w.api.anchor and not w.api.onsite and not w.api.access("npc") and not w.api.access("offsite") and w.store_buttons[a].disabled and w.cards.get_child_count()==10,"four sources agree, real menu read-only, 10 slots on page, mode cannot impersonate original NPC"):finish();return
	w.next.pressed.emit();w.next.pressed.emit()
	if not ck(w.page_index==2 and w.next.disabled and w.cards.get_child_count()==10 and FileAccess.get_sha256(SLOT)==sh,"30 places three pages; read only does not write"):finish();return
	policy(true);w.go_back.pressed.emit();w=kiosk();stage="guard"
	if not ck(w!=null and w.api.access("offsite") and not w.store_buttons[a].disabled and w.take_buttons.is_empty(),"explicit opt-in local counter; old private home does not populate city"):finish();return
	if not ck(w.store_buttons[a].get_parent().get_child(1).texture!=null,"real pet face texture found from local species to ANI to image"):finish();return
	for bad in [[a,a],[a,chef],[a,"starter"],[a,"lost"]]:
		if not ck(not w.api.quote(ui.profile,w.entry,"deposit",bad).ok and FileAccess.get_sha256(SLOT)==sh,"all-or-nothing rejection: "+str(bad)):finish();return
	for container in ["house","barracks","classroom","cage"]:
		var probe=old.duplicate(true);var real=old.pets[a].duplicate(true)
		if container=="house":probe[House.KEY].pets["other"]=real
		if container=="barracks":probe.local_pet_barracks_v1={"stationed":{"other":{"pet":real}}}
		if container=="classroom":probe.local_pet_classroom_v1={"active":{"other":{"pet":real}}}
		if container=="cage":probe.capture.cages["other"]={"pet":real}
		if not ck(not w.api.make(probe,w.entry,"deposit",[a]).ok and FileAccess.get_sha256(SLOT)==sh,"other-place same UID protected: "+container):finish();return
	var ticket=w.api.quote(ui.profile,w.entry,"deposit",[a])
	var failed=w.api.commit(ui.profile,ticket.get("token",-1),func(_p):return {"ok":false})
	if not ck(ticket.ok and not failed.ok and FileAccess.get_sha256(SLOT)==sh and ui.profile.pets.has(a),"failed atomic persistence preserves original individual"):finish();return
	var copt=FileAccess.open(Interaction.LOCAL_FILE,FileAccess.WRITE);copt.store_string('{"confirm_ordinary":true}');copt.close()
	w.store_buttons[a].pressed.emit();w.confirm.canceled.emit();w.confirm.hide();DirAccess.remove_absolute(ProjectSettings.globalize_path(Interaction.LOCAL_FILE))
	if not ck(FileAccess.get_sha256(SLOT)==sh and ui.profile.pets.has(a),"confirm canceled doesn't transfer"):finish();return
	if not ck(fire(w,w.store_buttons[a],a,"存入") and disk().profile[Keeper.KEY].pets[a]==old.pets[a],"real single deposit preserves every field"):finish();return
	if not ck(fire(w,w.take_buttons[a],a,"取出") and disk().profile.pets[a]==old.pets[a],"real single withdrawal of exact same individual"):finish();return
	stage="batch";w.mark(true,w.pet_binding("deposit",a,ui.profile.pets[a]));w.mark(true,w.pet_binding("deposit",b,ui.profile.pets[b]));w.batch.deposit.pressed.emit()
	if not ck(not w.confirm.visible and w.token==0 and not ui.profile.pets.has(a) and not ui.profile.pets.has(b),"two explicitly marked real UID, one direct action"):finish();return
	if not ck(ui.profile.pets.size()==22 and disk().profile[Keeper.KEY].pets=={a:old.pets[a],b:old.pets[b]} and ui.profile[House.KEY]==old[House.KEY],"two stored with unrelated house/offices untouched"):finish();return
	var journal=preload("res://game/pet_journal.gd").project(ui.profile,ui.growth.initials)
	if not ck(journal.individuals.any(func(x):return x.location=="city" and x.key==a and x.uid==old.pets[a].birth6.uid),"journal labels actual current city custody"):finish();return
	w.go_back.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and disk().profile[Keeper.KEY].pets[a]==old.pets[a],"cold engine rebuilt host: location, birth and all stats preserved"):finish();return
	var fam=await family_ui()
	if not ck(fam!=null,"actual original paid incubation UI entered"):finish();return
	fam.tabs["海洋系"].pressed.emit()
	for i in [4,5]:
		fam.pick_cell(i);fam.claim.pressed.emit();await process_frame
		if not ck(ui.profile.pets.has(old[Family.KEY].slots["海洋系:"+str(i)].id),"legitimate paid mature pet fills freed slot "+str(i)):finish();return
	if not ck(await leave_family(fam) and ui.profile.pets.size()==24,"back in world genuinely at dynamic capacity"):finish();return
	w=kiosk();var fullsha=FileAccess.get_sha256(SLOT);w.take_buttons[a].pressed.emit()
	if not ck(not w.confirm.visible and FileAccess.get_sha256(SLOT)==fullsha and ui.profile[Keeper.KEY].pets[a]==old.pets[a] and w.note.text.contains("公共仓"),"full after paid hatches: original UID stays in bank; not silently lost"):finish();return
	if not ck(fire(w,w.store_buttons[c],c,"存入") and fire(w,w.take_buttons[a],a,"取出"),"deposit another genuine reserve then re-claim SAME original UID"):finish();return
	var end=disk().profile
	if not ck(end.pets.size()==24 and end.pets[a]==old.pets[a] and end[Keeper.KEY].pets=={b:old.pets[b],c:old.pets[c]} and end.gold==old.gold and end.local_spirit_shop==old.local_spirit_shop and end.local_pet_offices==old.local_pet_offices and FileAccess.get_sha256(source_slot)==sha,"both storage containers, individual progress, wallet and officer remain distinct"):finish();return
	measures={"sample_onsite":false,"npc":"1000:1670@301,235","actual_paid_hatches":2,"roster":[24,22,24,23,24],"public_uids":[old.pets[b].birth6.uid,old.pets[c].birth6.uid],"private_home_held":end[House.KEY].pets.size(),"unchanged_spirit":end.local_spirit_shop.balance};stage="complete";finish()
