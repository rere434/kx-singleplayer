extends SceneTree
## Mount actual production controls; use a copy of previously earned rank11+silver slot.
const P=preload("res://game/pet_paradise.gd")
const Disk=preload("res://app/persistence.gd")
var profile={};var world={};var page;var slot=Disk.slot_path(1);var sha=""
var passed=0;var failed=[];var visits=0;var writes=0
func _initialize():call_deferred("run")
func ck(v:bool,label:String)->bool:
	if v:passed+=1
	else:failed.append(label)
	print("PARADISE_CHECK ",label," ",v)
	return v
func writer(candidate:Dictionary)->Dictionary:
	writes+=1;var r=Disk.write_json_if_sha(slot,Disk.pack_slot(candidate,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func done():
	print("PARADISE_DONE ",JSON.stringify({"passed":passed,"failed":failed,"visits":visits,"writes_attempted":writes,"slot":ProjectSettings.globalize_path(slot),"gold":profile.get("gold"),"receipt":profile.get(P.KEY,{})}))
	if is_instance_valid(page):page.free()
	quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-paradise-") and not FileAccess.file_exists(slot),"isolated copy, not user slot"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sha=FileAccess.get_sha256(slot)
	var unpack=Disk.unpack_slot(Disk.read_json(slot).value);profile=unpack.profile;world=unpack.world
	var before=profile.duplicate(true);var start=int(profile.gold)
	root.size=Vector2i(1120,665);page=preload("res://app/pet_paradise_page.gd").new();root.add_child(page);page.size=Vector2(1080,630);page.persist_profile=writer;page.fusion_requested.connect(func():visits+=1);page.setup(profile,source)
	await process_frame
	if not ck(page.logic.rows.size()==7 and not page.logic.rows.has("4") and page.logic.authority(profile).ok and not profile.has(P.KEY),"actual source7 + actual earned rank11 owner"):done();return
	ck(page.logic.rows["1"].raw==[1000000,130,1,0,0,0,0,0] and page.logic.fee("1")==100 and start>=100,"source raw price/all conditions and local fee")
	ck(not page.build_button.disabled and page.enter_button.disabled and page.raw_art_count==0,"missing true DDS visibly schematic; first building cannot bypass")
	for key in ["3","5","8"]:
		page.buttons[key].pressed.emit();await process_frame
		ck(page.build_button.disabled and page.enter_button.disabled and not page.logic.quote(profile,key).ok,"unsupported "+key+" no charge or entry")
	page.buttons["2"].pressed.emit();await process_frame
	ck(not page.build_button.disabled and page.enter_button.disabled and page.logic.classroom_ready(),"actual original classroom source gives separately gated remote class building")
	page.buttons["6"].pressed.emit();await process_frame
	ck(not page.build_button.disabled and page.enter_button.disabled and page.logic.barracks_ready(),"actual four-family custody source gives separately gated camp building")
	page.buttons["7"].pressed.emit();await process_frame
	ck(page.build_button.disabled and page.enter_button.disabled and page.logic.quote(profile,"7").message.contains("先建真实兵营"),"unbuilt barracks blocks premature expedition payment")
	page.buttons["1"].pressed.emit()
	var mortal=profile.duplicate(true);mortal.erase(P.Rank.KEY)
	ck(not page.logic.quote(mortal,"1").ok,"mortal denied")
	var low=profile.duplicate(true);low.level=129
	ck(not page.logic.quote(low,"1").ok,"130 level gate")
	var poor=profile.duplicate(true);poor.gold=99
	ck(not page.logic.quote(poor,"1").ok,"insufficient earned silver")
	page.build_button.pressed.emit();await process_frame
	ck(page.verify.visible and writes==0 and FileAccess.get_sha256(slot)==sha,"visible second confirmation; no early writes")
	page.verify.get_cancel_button().pressed.emit();page.verify.hide();await process_frame
	ck(profile==before and writes==0 and page.pending.is_empty(),"cancel exact state")
	page.build_button.pressed.emit();await process_frame
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(slot)+".writing")
	page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot)+".writing")
	ck(profile==before and writes==1 and FileAccess.get_sha256(slot)==sha,"actual writer lock leaves entire profile unchanged")
	page.build_button.pressed.emit();await process_frame
	page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var current=Disk.unpack_slot(Disk.read_json(slot).value).profile
	var stable=current.duplicate(true);stable.erase(P.KEY);stable.gold=before.gold
	if not ck(int(current.gold)==start-100 and stable==before and writes==2 and page.logic.can_open(current,"1").ok,"actual earned balance paid once; all other profile data identical"):done();return
	var reopened=P.new();reopened.prepare(source)
	ck(reopened.can_open(current,"1").ok and not reopened.quote(current,"1").ok,"cold receipt access; duplicate buy denied")
	ck(page.build_button.disabled and not page.enter_button.disabled,"paid controls show entry only")
	page.enter_button.pressed.emit();await process_frame
	ck(visits==1 and writes==2 and FileAccess.get_sha256(slot)==sha,"actual remote entry emits existing fusion, no new writes")
	var copied=current.duplicate(true);copied.created_role.name=" অন্য";ck(not reopened.can_open(copied,"1").ok,"foreign owner cannot reuse receipt")
	var q=current.duplicate(true);q[P.KEY].buildings["1"].silver=1
	ck(reopened.ledger(q).is_empty() and not reopened.can_open(q,"1").ok,"tampered amount blocks access without rewriting")
	# Actual separately funded second remote building and distinct persistent receipt.
	page.classroom_requested.connect(func():visits+=1)
	page.buttons["2"].pressed.emit();await process_frame
	page.build_button.pressed.emit();await process_frame
	page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var last=Disk.unpack_slot(Disk.read_json(slot).value).profile
	var r=reopened.ledger(last)
	ck(int(last.gold)==start-200 and r.buildings.size()==2 and r.buildings["1"].uid!=r.buildings["2"].uid and reopened.can_open(last,"2").ok,"actual second separate100 silver, two distinct UIDs and cold open")
	page.enter_button.pressed.emit();await process_frame
	ck(visits==2 and writes==3 and FileAccess.get_sha256(slot)==sha,"actual remote classroom button, no tuition before enrollment")
	page.barracks_requested.connect(func():visits+=1)
	page.buttons["6"].pressed.emit();await process_frame
	page.build_button.pressed.emit();page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var camp=Disk.unpack_slot(Disk.read_json(slot).value).profile;var cs=reopened.ledger(camp)
	ck(int(camp.gold)==start-300 and cs.buildings.size()==3 and cs.buildings["6"].uid not in [cs.buildings["1"].uid,cs.buildings["2"].uid] and reopened.can_open(camp,"6").ok,"actual independent third100 silver and distinct cold camp receipt")
	page.enter_button.pressed.emit();await process_frame
	ck(visits==3 and writes==4 and FileAccess.get_sha256(slot)==sha,"actual camp entry with no new fee or expedition reward")
	page.expedition_requested.connect(func():visits+=1)
	page.buttons["7"].pressed.emit();await process_frame
	if not ck(not page.build_button.disabled and page.logic.expedition_ready(),"actual verified expedition source after paid camp"):done();return
	page.build_button.pressed.emit();page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var exp=Disk.unpack_slot(Disk.read_json(slot).value).profile;var es=reopened.ledger(exp)
	ck(int(exp.gold)==start-400 and es.buildings.size()==4 and reopened.can_open(exp,"7").ok and not exp.has("local_pet_expedition_v1"),"actual fourth separately paid100 silver without granting any expedition income")
	page.enter_button.pressed.emit();await process_frame
	ck(visits==4 and writes==5 and FileAccess.get_sha256(slot)==sha,"actual expedition entry only, no hidden reward")
	done()
