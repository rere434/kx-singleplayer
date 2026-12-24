extends "res://tests/family_hatch_host.gd"
const A=preload("res://game/hatch_appraisal.gd")
const BAY="人形系:0"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("MATURE_EGG_APPRAISAL_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func open_view(family:String):
	var w=await open_family();if not w:return null
	w.tabs[family].pressed.emit();w.find_child("FamilyDirectAppraiser",true,false).pressed.emit();await process_frame
	return w.mature_appraiser
func run():
	root.size=Vector2i(1280,800);var seed="";var home=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-mature-only-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"new disposable area, read-only source"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var sha=FileAccess.get_sha256(seed);var j=p[Family.KEY].slots[BAY];var uid=j.pet.birth6.uid
	if not ck(p.wins==10 and p.gold==520 and p.pets.size()==22 and p[Family.KEY].slots.size()==9 and j.pet.name=="炒王" and not p[A.KEY].receipts.has(uid) and p.pets.values().all(func(x):return x.type_id!=j.pet.type_id) and p.get("singleplayer_home",{}).get("pets",{}).is_empty(),"only original unappraised 炒王 bay, no same-species reference in roster or home"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"real 5670 local map -> incubator"):done();return
	var v=await open_view("人形系")
	if not ck(v!=null and v.selection.uid==uid and v.select.item_count==1 and v.species.item_count==1 and v.portrait.texture!=null and v.result.text.contains("尚未鉴定") and not v.result.text.contains("初始攻击："),"direct selection works without reference, true local portrait and no revealed six values"):done();return
	v.fee.pressed.emit()
	if not ck(v.offer.ok and v.offer.selected==[uid] and v.offer.fee==100 and v.price.text.contains("100银两"),"transparent estimate and this single UID"):done();return
	var oldsha=FileAccess.get_sha256(SLOT);v.cancel.pressed.emit()
	if not ck(v.offer.is_empty() and FileAccess.get_sha256(SLOT)==oldsha,"cancel read-only"):done();return
	v.group.pressed.emit();if not ck(v.offer.selected==[uid],"direct one-species batch includes only the sole matching mature individual"):done();return
	lock_now();v.commit.pressed.emit();unlock()
	if not ck(v.price.text.contains("保存失败") and FileAccess.get_sha256(SLOT)==oldsha and ui.profile.gold==520,"write failure retains exact unappraised status and all silver"):done();return
	v.fee.pressed.emit();v.commit.pressed.emit();var actual=disk().profile;var result=v.result.text
	if not ck(actual.gold==420 and actual[A.KEY].receipts.has(uid) and actual[A.KEY].receipts.size()==p[A.KEY].receipts.size()+1 and DirectWallet.ledger(actual).balance==14 and actual[Family.KEY]==p[Family.KEY] and actual.pets==p.pets and v.fee.disabled and v.group.disabled,"paid once: 520->420 silver, all 9 bays/22 pets/14 earned spirit untouched"):done();return
	for k in v.FIELDS.size():
		if not ck(result.contains("%s：%d"%[v.TITLES[k],int(j.pet.birth6.born[v.FIELDS[k]])]),"visible exact six from this egg: "+v.FIELDS[k]):done();return
	v.fee.pressed.emit()
	if not ck(v.offer.is_empty() and disk().profile.gold==420,"already inspected cannot bill twice"):done();return
	var w=v.parent_view;v.queue_free();await process_frame;w.queue_free();await process_frame
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"cold first inspection"):done();return
	v=await open_view("人形系")
	if not ck(v!=null and v.selection.uid==uid and v.result.text==result and v.fee.disabled,"same individual, same actual numbers in cold UI before collection"):done();return
	w=v.parent_view;v.queue_free();await process_frame;w.pick_cell(0);w.claim.pressed.emit();var collected=disk().profile
	if not ck(collected.pets.size()==23 and collected.pets.get(j.id,{}).get("birth6",{}).get("uid")==uid and not collected[Family.KEY].slots.has(BAY) and collected.gold==420 and collected.pets[j.id].birth6.born==j.pet.birth6.born and collected[A.KEY].receipts.has(uid),"user claims actual egg after appraisal: same UID/values, no rebill; 22->23"):done();return
	w.queue_free();await process_frame
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"cold second inspection after receipt"):done();return
	v=await open_view("人形系");var all=v.service.subjects(ui.profile)
	if not ck(v.select.item_count==0 and all[uid].where=="roster" and A.known(v.service.record(ui.profile),all[uid]) and all[uid].born==j.pet.birth6.born and ui.profile.gold==420 and FileAccess.get_sha256(seed)==sha,"no ghost egg or lost identity after cold release"):done();return
	evidence={"slot":ProjectSettings.globalize_path(SLOT),"species":j.pet.name,"uid":uid,"six":j.pet.birth6.born,"gold":[520,420],"earned_spirit":14,"roster":[22,23],"paid_eggs":[9,8]};done()
