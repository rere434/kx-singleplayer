extends SceneTree
## Actual production enrollment/withdrawal UI and real paid source UID. A one-second
## optional local course setting is used ONLY in the isolated test run.
const S=preload("res://game/pet_classroom.gd")
const Disk=preload("res://app/persistence.gd")
const Paradise=preload("res://game/pet_paradise.gd")
var profile={};var world={};var slot=Disk.slot_path(1);var sha=""
var page;var passed=0;var failed=[];var writes=0
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:failed.append(t)
	print("CLASS_CHECK ",t," ",v);return v
func writer(candidate:Dictionary)->Dictionary:
	writes+=1;var r=Disk.write_json_if_sha(slot,Disk.pack_slot(candidate,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func done():
	if is_instance_valid(page):page.free()
	print("CLASS_DONE ",JSON.stringify({"passed":passed,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"wallet":S.Wallet.ledger(profile).get("balance"),"writes":writes}))
	quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-classroom-proof-") and not FileAccess.file_exists(slot),"isolated slot"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sha=FileAccess.get_sha256(slot)
	var u=Disk.unpack_slot(Disk.read_json(slot).value);profile=u.profile;world=u.world
	var key="hatched_10";var pet=profile.pets[key].duplicate(true);var uid=S.uid_of(pet);var size=profile.pets.size();var balance=int(S.Wallet.ledger(profile).balance)
	if not ck(balance==48 and S.Star.effective(pet)==15 and pet.total_stars==0 and not profile.has(S.KEY),"actual earned 48 and real 15★ offline assessed egg pet"):done();return
	var logic=S.new()
	if not ck(logic.prepare(source),"actual 12005 original increment table and explicit 3-source fees"):print(logic.error);done();return
	ck(logic.points.size()==5 and logic.points["1"].size()==2401 and logic.points["5"][2400]==100 and logic.settings.duration_seconds==2700,"exact original full 5x2401 and default45min")
	ck(S.npc_identity(source),"actual 4882 NPC, map1000, cell266,232; physical city not claimed reachable")
	# The explicit local duration setting is accelerated only for this test.
	f=FileAccess.open(S.LOCAL,FileAccess.WRITE);f.store_string('{"duration_seconds":4}');f.close()
	root.size=Vector2i(1120,665);page=preload("res://app/pet_classroom_page.gd").new();root.add_child(page);page.size=Vector2(1080,620);page.persist_profile=writer;page.setup(profile,source,null,true)
	await process_frame
	print("CLASS_SOURCE ",page.logic.error," ",page.candidates)
	if not ck(page.logic.error=="" and key in page.candidates,"actual page enumerates real eligible owned reserve pet"):done();return
	page.wrap.find_child("ClassPet_"+key,true,false).pressed.emit();await process_frame
	if not ck(not page.enroll_btn.disabled,"actual enrolled quote available"):print(page.note.text);done();return
	page.enroll_btn.pressed.emit();await process_frame
	ck(page.verify.visible and writes==0,"visible confirmation; no early debit")
	page.verify.get_cancel_button().pressed.emit();page.verify.hide();await process_frame
	ck(profile.pets.has(key) and S.Wallet.ledger(profile).balance==balance and writes==0,"cancel no debit/no custody")
	page.enroll_btn.pressed.emit();await process_frame
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(slot)+".writing")
	page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot)+".writing")
	ck(S.Wallet.ledger(profile).balance==balance and profile.pets[key]==pet and not profile.has(S.KEY),"actual write lock no debit/no moved pet")
	page.enroll_btn.pressed.emit();page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var d=page.logic.ledger(profile)
	if not ck(not d.is_empty() and not profile.pets.has(key) and d.active[key].pet==pet and S.Wallet.ledger(profile).balance==38,"actual 48→38 and physically escrow same complete pet"):print(page.feedback);done();return
	ck(S.Custody.occupied(profile)==size and S.Custody.conflict(profile,key,uid,"single").contains("幻兽课堂"),"escrow reserves roster slot and blocks duplicate release")
	var space=preload("res://game/pet_roster_space.gd")
	var carrying=space.inspect(profile,24)
	ck(carrying.ok and carrying.n==size and profile.pets.size()==size-1 and carrying.limit>=size,"actual paid active class retains a carrying slot under the dynamic policy")
	# Controlled boundary copy, never a player edit: an original legacy floor
	# equal to actual occupied count must remain full even while a pet studies.
	var full_boundary=profile.duplicate(true);full_boundary.erase(space.KEY)
	ck(space.inspect(full_boundary,size).n==size and not space.room(full_boundary,size).ok and space.room(full_boundary,size).get("full",false),"a class must not create a free legacy carrying slot")
	var broken=profile.duplicate(true);broken[S.KEY].active=42
	ck(not space.inspect(broken,24).ok and not space.room(broken,24).ok,"broken classroom custody cannot open fake room")
	var check=S.Journal.project(profile,page.logic.births)
	ck(check.individuals.any(func(r):return r.uid==uid and r.location=="classroom" and r.verified),"journal displays actual classroom custody")
	ck(page.logic.preview(profile,key,"2",S.now()).ok==false and page.logic.return_pet(profile,key,false,S.now(),writer).ok==false,"active cannot re-enroll or claim early")
	# Actual early withdrawal; employ current time, never advance the clock.
	var result=page.logic.return_pet(profile,key,true,S.now(),writer)
	if not ck(result.ok and profile.pets[key]==pet and page.logic.ledger(profile).records[uid].quality["1"]==0 and S.Wallet.ledger(profile).balance==38,"actual early return no reward/refund same pet"):print(result);done();return
	page.selected=key;page.course="2";page.active_view=false;page.rebuild()
	page.enroll_btn.pressed.emit();page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	d=page.logic.ledger(profile)
	if not ck(d.active.has(key) and S.Wallet.ledger(profile).balance==28,"second actual 38→28 paid course, different quality"):print(page.feedback);done();return
	await create_timer(4.5).timeout
	page.active_view=true;page.page_index=0;page.rebuild();await process_frame
	var b=page.wrap.find_child("ClassReturn_"+key,true,false)
	if not ck(b!=null and b.text=="领取","real configured timer expired, actual claim button"):done();return
	b.pressed.emit();page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile;d=page.logic.ledger(cold)
	print("CLASS_COLD ",JSON.stringify({"pet":cold.pets.get(key,{})==pet,"record":d.get("records",{}).get(uid,{}),"active":d.get("active"),"wallet":S.Wallet.ledger(cold).get("balance")}))
	var qual=d.get("records",{}).get(uid,{}).get("quality",{})
	var exact_quality=qual.size()==5 and int(qual.get("2",-1))==100
	for k in ["1","3","4","5"]:exact_quality=exact_quality and int(qual.get(k,-1))==0
	if not ck(cold.pets[key]==pet and d.active.is_empty() and exact_quality and int(d.records[uid].count)==2 and int(S.Wallet.ledger(cold).balance)==28,"cold same UID/whole pet, knowledge+100, twice counted, 28 spirit"):print(page.feedback);done();return
	ck(not page.logic.return_pet(cold,key,false,S.now(),writer).ok,"duplicate completion refused")
	var limit=cold.duplicate(true);limit[S.KEY].records[uid].count=5
	ck(not page.logic.preview(limit,key,"3",S.now()).ok,"daily 5 gate (isolated boundary fixture, no payment)")
	var capped=cold.duplicate(true);capped[S.KEY].records[uid].quality["2"]=2400
	ck(not page.logic.preview(capped,key,"2",S.now()).ok,"2400 cap gate (isolated boundary fixture, no payment)")
	var malformed=cold.duplicate(true);malformed[S.KEY].records[uid].quality["1"]=101
	ck(page.logic.ledger(malformed).is_empty(),"malformed quality not silently repaired")
	var foreign=cold.duplicate(true);foreign.created_role.name="别的角色"
	ck(page.logic.ledger(foreign).is_empty(),"owner guard")
	ck(S.Custody.occupied(cold)==size and S.Wallet.ledger(cold).purchase.kind=="pet_class_fee","restored occupied slot and typed non-item wallet receipt")
	ck(space.inspect(cold,24).ok and space.inspect(cold,24).n==size,"class return still occupies exactly one original slot in the dynamic space policy")
	done()
