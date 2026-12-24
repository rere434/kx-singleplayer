extends "res://tests/family_hatch_host.gd"
const R=preload("res://game/hatch_repurchase.gd")
const AP=R.App
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("FAMILY_REPURCHASE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func open_view():
	var w=await open_family()
	if not w:return null
	w.tabs[WATER].pressed.emit();w.find_child("OpenHatchRepurchase",true,false).pressed.emit();await process_frame
	return w.repurchase_window
func choose(v,sk:String)->bool:
	for i in v.species.item_count:
		v.species.select(i);v.species.item_selected.emit(i)
		for k in v.individuals.item_count:
			if v.individuals.get_item_metadata(k)==sk:v.individuals.select(k);v.individuals.item_selected.emit(k);return true
	return false
func run():
	root.size=Vector2i(1280,800);var seed="";var home=OS.get_environment("HOME")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-repurchase-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"disposable profile only"):done();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var sk="海洋系:2";var job=p[Family.KEY].slots[sk];var uid=job.pet.birth6.uid
	if not ck(p.gold==520 and p.pets.size()==22 and p[Family.KEY].slots.size()==9 and p[AP.KEY].receipts.has(uid) and DirectWallet.ledger(p).balance==14 and not p.has(R.KEY),"already played, actual 2 appraisals / 9 eggs / 14 earned spirit"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"normal 5670 host world to incubator"):done();return
	var v=await open_view()
	if not ck(v!=null and v.service.original_ok and v.original_buttons.size()==5 and v.original_buttons.all(func(b):return b.disabled) and choose(v,sk) and v.identity.text.contains(uid) and v.prepare_btn.disabled and not v.service.quote(ui.profile,sk).ok,"real interface, only true Bubu UID and original five disabled controls; default mode read-only"):done();return
	write_opt(R.OVER,{"mode":"allow_all"});if not ck(R.mode()=="" and not v.service.quote(ui.profile,sk).ok,"malformed mode never permits treatment"):done();return
	write_opt(R.OVER,{"mode":"local_same_species_repurchase"});var q=v.service.quote(ui.profile,sk)
	if not ck(q.ok and q.buy.egg==BOBO and q.buy.total==2 and q.uid==uid,"native original paid Bubu repurchase quote: "+str(q.get("message"))):done();return
	var un=ui.profile[Family.KEY].slots.keys().filter(func(k):return k!=sk and k.begins_with(WATER+":"))
	if not ck(not un.is_empty() and un.all(func(k):return not v.service.quote(ui.profile,k).ok),"unappraised other Bubu cannot be culled"):done();return
	var old=FileAccess.get_sha256(SLOT)
	for kind in ["appointed","equipped","manual_lock","new_flag","max_roll","deployed","leveled","new_branch"]:
		var c=ui.profile.duplicate(true);var j=c[Family.KEY].slots[sk]
		if kind=="appointed":c["local_pet_offices"]={"active":{"role":j.id}}
		elif kind=="equipped":c["pet_gear"]={"held_by":uid}
		elif kind=="manual_lock":j.pet["locked"]=true
		elif kind=="new_flag":j.pet["unrecognized_field"]=true
		elif kind=="max_roll":j.pet.birth6.born.hp=j.pet.birth6.source.used_bounds.hp[1];j.pet.birth6.current.hp=j.pet.birth6.born.hp
		elif kind=="deployed":j.pet.deployed=true
		elif kind=="leveled":j.pet.level=2
		elif kind=="new_branch":c["future_unknown_feature"]={"attached":[uid]}
		if not ck(not v.service.quote(c,sk).ok and FileAccess.get_sha256(SLOT)==old,"conservative pure refusal: "+kind):done();return
	v.reset();v.prepare_btn.pressed.emit();v.confirm_btn.pressed.emit()
	if not ck(v.quote.ok and v.confirm_btn.disabled and disk().profile[Family.KEY].slots[sk].id==job.id and disk().profile.gold==520 and FileAccess.get_sha256(SLOT)==old,"unacknowledged confirmation read-only"):done();return
	v.cancel_btn.pressed.emit();if not ck(v.quote.is_empty() and FileAccess.get_sha256(SLOT)==old,"cancel preserves exact archive and old individual"):done();return
	v.prepare_btn.pressed.emit();v.check.button_pressed=true;lock_now();v.confirm_btn.pressed.emit();unlock()
	if not ck(v.notice.text.contains("保存失败") and FileAccess.get_sha256(SLOT)==old and not ui.profile.has(R.KEY),"failed actual save atomically retains old egg/coins; "+v.notice.text):done();return
	v.confirm_btn.pressed.emit();var out=disk().profile
	if not ck(out.has(R.KEY) and v.notice.text.contains("永久退出") and out[Family.KEY].slots.size()==9 and out.pets==p.pets and DirectWallet.ledger(out).balance==12 and out.gold==520 and out.inventory==p.inventory and FileAccess.get_sha256(SLOT+".bak")==old,"single actual fee 14 -> 12, 520 gold, other inventory/roster unchanged; "+v.notice.text):done();return
	var next=out[Family.KEY].slots[sk];var audit=out[R.KEY].entries[uid]
	if not ck(next.id!=job.id and next.pet.type_id==job.pet.type_id and next.pet.birth6.uid!=uid and next.due-next.started==10800 and not out[AP.KEY].receipts.has(next.pet.birth6.uid) and audit.original_pet==job.pet and audit.new_uid==next.pet.birth6.uid and audit.price==2,"fresh own UID from real receipt / exact bay and old snapshot / new offline timer / not appraised"):done();return
	if not ck(out[Family.KEY].slots.keys().all(func(k):return k==sk or out[Family.KEY].slots[k]==p[Family.KEY].slots[k]) and not v.service.exchange(out,q).ok and not v.service.archive(out).is_empty(),"neighbor bays unchanged, old quote/UID cannot be used twice"):done();return
	var w=v.parent_view;v.queue_free();await process_frame;w.queue_free();await process_frame
	if not ck(click("返回探索") and await reload_world() and click("捕兽与出征") and click("孵化所"),"cold reopen through normal UI"):done();return
	v=await open_view()
	if not ck(v!=null and v.note.text.contains("归档1只") and not v.service.archive(ui.profile).is_empty() and not v.service.quote(ui.profile,sk).ok and ui.profile[Family.KEY].slots[sk].pet.birth6.uid==next.pet.birth6.uid and FileAccess.get_sha256(seed)==sha,"cold save preserves paid replacement/archive; unready replacement cannot repeat; original seed unchanged"):done();return
	evidence={"old_id":job.id,"new_id":next.id,"slot":sk,"old_uid":uid,"new_uid":next.pet.birth6.uid,"species":next.pet.name,"paid":audit.price,"wallet":[14,12],"silver":520,"pet_roster":out.pets.size(),"slots":out[Family.KEY].slots.size(),"seconds":int(next.due-next.started),"profile":ProjectSettings.globalize_path(SLOT)};done()
