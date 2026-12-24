extends SceneTree
const Space=preload("res://game/pet_roster_space.gd")
const Disk=preload("res://app/persistence.gd")
const Page=preload("res://app/capture_page.gd")
const Cap=preload("res://game/capture_system.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var count=0;var errors=[];var written=0;var dirty=0;var dpath=Disk.slot_path(1);var rev="";var world={};var ver=""
func ck(ok:bool,n:String)->bool:
	count+=1
	if not ok:errors.append(n);printerr("SPACE_FAIL ",n)
	return ok
func save(c:Dictionary)->Dictionary:
	var r=Disk.write_json_if_sha(dpath,Disk.pack_slot(c,world,ver),rev)
	if r.ok:written+=1;rev=r.sha256
	return r
func end():print("PET_CARRY_SPACE ",JSON.stringify({"checks":count,"failures":errors,"successful_unlock_writes":written,"unexpected_second_save_signals":dirty}));quit(0 if errors.is_empty() else 1)
func _initialize():call_deferred("run")
func run():
	var source="";var path="";var cold=false
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):source=x.trim_prefix("--asset-root=")
		elif x.begins_with("--earned-legacy-slot="):path=x.trim_prefix("--earned-legacy-slot=")
		elif x=="--cold":cold=true
	if not ck(FileAccess.file_exists(path) and ProjectSettings.globalize_path(dpath)!=path and DirAccess.dir_exists_absolute(source),"private separate normal earned role / client source required"):end();return
	var original=Disk.read_json(path);var raw=original.get("value",{});var old=Disk.unpack_slot(raw);var digest=FileAccess.get_sha256(path)
	if not ck(old.ok and not old.profile.has(Space.KEY) and old.profile.level>=130 and old.profile.wins>=1 and old.profile.created_role.opening_mode=="adventure","actual previous-version high-level battle-earned adventure slot, not a constructed character"):end();return
	if not cold:
		if not ck(not Disk.slot_artifacts(dpath) and Disk.write_first_slot(dpath,raw).ok,"test user-data fresh; initialize private copy only"):end();return
	var r=Disk.read_json(dpath);var live=Disk.unpack_slot(r.value);var p=live.profile
	if not ck(live.ok,"production decoder accepts actual saved role"):end();return
	world=live.world;rev=r.sha256;ver=r.value.asset_version
	var v=Space.inspect(p,24)
	if cold:
		if not ck(v.ok,"cold expansion record accepted: "+str(v.get("message",""))):end();return
		ck(v.ok and v.opened==18 and v.limit==31 and int(v.state.floor)==24 and v.state.mode=="legacy_floor","independent process: legacy floor remains 24; 18 real separate receipts yield31")
		var before=old.profile.duplicate(true);var after=p.duplicate(true);after.erase(Space.KEY)
		ck(before==after and p.gold==old.profile.gold and p.pets==old.profile.pets,"nothing changed except explicit new expansion ledger; no payment / pet movement / XP")
		ck(Cap.formation(p)==Cap.formation(old.profile),"no new active combatants")
		var ptr=Disk.read_json(Disk.slot_path(2));var new_role=Disk.unpack_slot(ptr.value)
		ck(new_role.ok and new_role.profile.created_role.opening_mode=="adventure" and Space.inspect(new_role.profile,24).get("limit",-1)==13,"separate new guided character remains initially 13 through normal cold load")
		ck(FileAccess.get_sha256(path)==digest,"original private source intact");end();return
	if not ck(v.ok and v.limit==24 and v.opened==0 and not p.has(Space.KEY),"old save read-only: no assumed original unlocks; no shrunk capacity"):end();return
	var roles=Role.new();var rb=Book.new();rb.setup();var growth=Growth.new().setup(rb)
	if not ck(roles.load_local(source).ok and not roles.schools.is_empty(),"real source schools and original role definitions loaded"):end();return
	var newone=roles.candidate(growth,2,0,"竹桥空间","adventure");var experience=roles.candidate(growth,2,0,"旧趣空间","experience")
	if not ck(newone.ok and experience.ok,"actual original-source character creation, both entry modes"):end();return
	var fresh=newone.profile
	ck(Space.inspect(fresh,24).limit==13 and int(fresh.level)<30 and Space.inspect(experience.profile,24).limit==24,"new story13 with actual starter, experience keeps24")
	ck(not Space.preview(fresh,24,0).ok and not Space.preview(fresh,24,1).ok,"a role below Lv30 cannot prematurely unlock")
	ck(Disk.write_first_slot(Disk.slot_path(2),Disk.pack_slot(fresh,newone.world,r.value.asset_version)).ok,"new guided role separately persisted for real cold read")
	var q=Space.preview(p,24,0);var prior=p.duplicate(true)
	ck(q.ok and not Space.confirm(p,24,q,func(_c):return {"ok":false}).ok and prior==p and writes_unchanged(),"disk failure / no actual write / no fake unlock")
	for ind in [1,8,9,17]:
		ck(not Space.preview(p,24,ind).ok and p==prior,"no jumping ahead to grid "+str(ind))
	var badstate=p.duplicate(true);badstate[Space.KEY]=Space.initial(Space.identity(p),"legacy_floor",24);badstate[Space.KEY].opened_at=[1]
	ck(not Space.room(badstate,24).ok and not Space.preview(badstate,24,1).ok and badstate.pets==p.pets,"malformed saved receipt disallows additions; never removes existing animals")
	var over=fresh.duplicate(true)
	while over.pets.size()<14:over.pets["shape-control"+str(over.pets.size())]=fresh.pets.starter.duplicate(true)
	ck(not Space.room(over,24).ok and over.pets.size()==14,"over-capacity controlled legacy inconsistency preserved; no new admission")
	var ui=Page.new();root.add_child(ui);root.size=Vector2i(1120,665);ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.persist_profile=save
	ui.profile_changed.connect(func():dirty+=1)
	if not ck(ui.setup(p,source,Cap.new()).ok,"real production capture screen attaches"):end();return
	ui.tabs[2].pressed.emit();await process_frame
	var grid=ui.roster_space
	ck(grid.slots.size()==18 and grid.slots[0].is_visible_in_tree() and ui.carry_count.text.contains("/ 24"),"actual two visible rows of nine; old floor shown")
	grid.slots[9].pressed.emit();ck(not grid.dialog.visible and grid.note.text.contains("前面"),"out-of-order click explains why; no write")
	grid.slots[0].pressed.emit();ck(grid.dialog.visible and grid.dialog.dialog_text.contains("免费"),"actual two-step confirmation")
	grid.dialog.canceled.emit();grid.dialog.hide();ck(written==0 and not p.has(Space.KEY),"cancel leaves old save untouched")
	var last_q={}
	for i in 18:
		grid.slots[i].pressed.emit()
		if not ck(grid.dialog.visible and grid.ticket.index==i and grid.ticket.min_level==[30,30,30,50,50,60,60,70,70,80,80,90,90,100,100,110,120,130][i],"exact original grid & threshold "+str(i)):end();return
		last_q=grid.ticket.duplicate(true);grid.dialog.confirmed.emit();grid.dialog.hide()
		var s=Space.inspect(p,24)
		if not ck(s.ok and s.opened==i+1 and s.limit==maxi(24,14+i) and written==i+1 and p.gold==old.profile.gold and p.pets==old.profile.pets,"one atomic zero-cost actual persistence "+str(i)):end();return
		ck(not Space.confirm(p,24,last_q,save).ok and written==i+1 and dirty==0,"duplicate prompt rejected, no second save "+str(i))
	ck(Space.inspect(p,24).limit==31 and ui.carry_count.text.contains("/ 31") and p.get("capture")==old.profile.get("capture"),"all eighteen clicks shown in the production roster")
	ck(Cap.formation(p)==Cap.formation(old.profile) and digest==FileAccess.get_sha256(path) and written==18 and dirty==0,"original source, actual combat seats, and currency untouched")
	end()
func writes_unchanged()->bool:return written==0 and FileAccess.get_sha256(dpath)==rev
