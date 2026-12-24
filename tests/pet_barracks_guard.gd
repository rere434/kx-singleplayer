extends SceneTree
## Actual source-reviewed species, actual roster+existing house slot, real CAS writes.
## This independent view proves custody. Paid building6 is separately tested later.
const B=preload("res://game/pet_barracks.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var slot=Disk.slot_path(1);var sha=""
var page;var passed=0;var failed=[];var writes=0
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:failed.append(t)
	print("CAMP_CHECK ",t," ",v);return v
func writer(candidate:Dictionary)->Dictionary:
	writes+=1;var r=Disk.write_json_if_sha(slot,Disk.pack_slot(candidate,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func done():
	if is_instance_valid(page):page.free()
	print("CAMP_DONE ",JSON.stringify({"passed":passed,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"gold":p.get("gold"),"writes":writes}));quit(0 if failed.is_empty() else 1)
func now()->int:return int(Time.get_unix_time_from_system())
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-barracks-proof-") and not FileAccess.file_exists(slot),"isolated actual slot copy"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sha=FileAccess.get_sha256(slot)
	var u=Disk.unpack_slot(Disk.read_json(slot).value);p=u.profile;world=u.world
	var original_gold=int(p.gold)
	var home_key="hatched_16";var carry_key="hatched_21";var home_pet=p.pets[home_key].duplicate(true);var carry_pet=p.pets[carry_key].duplicate(true)
	if not ck(home_pet.type_id=="100300" and carry_pet.type_id=="100300" and B.uid(home_pet)!=B.uid(carry_pet) and not p.has(B.KEY),"actual two distinct same original species and known home owner"):done();return
	var b=B.new()
	if not ck(b.prepare(source) and b.ready(),"original building and reviewed actual 4-family admission"):print(b.error);done();return
	print("CAMP_SOURCE ",b.admitted.size())
	if not ck(b.admitted.get("100300",{}).get("family")=="海洋系" and not b.admitted.has("402700"),"original reviewed Bubu, never guess native snowape family"):done();return
	var home=B.Home.new()
	if not ck(home.prepare(source) and not home.ledger(p).is_empty(),"original previously built private pet warehouse"):done();return
	var to_home=home.pet_transfer(p,home_key,true,now(),b.births)
	if not ck(to_home.ok and writer(to_home.profile).ok,"actual original existing warehouse transaction on true pet"):print(to_home);done();return
	p.assign(to_home.profile)
	var roster_size=p.pets.size();var occupied=B.Custody.occupied(p)
	root.size=Vector2i(1120,665);page=preload("res://app/pet_barracks_page.gd").new();root.add_child(page);page.size=Vector2(1080,630);page.persist_profile=writer;page.setup(p,source,b.births);await process_frame
	if not ck(page.logic.ready() and page.wrap.find_child("CampSpecies100300",true,false)!=null,"actual species card visible"):done();return
	page.wrap.find_child("CampSpecies100300",true,false).pressed.emit();await process_frame
	var n=page.wrap.find_child("CampPet_"+carry_key,true,false)
	if not ck(n!=null and page.wrap.find_child("CampPet_"+home_key,true,false)!=null,"actual both original roster and existing private warehouse candidates"):done();return
	n.pressed.emit();await process_frame
	if not ck(not page.put.disabled,"actual roster selection eligible"):print(page.message,page.logic.station_quote(p,"roster",carry_key));done();return
	page.put.pressed.emit();await process_frame;ck(page.confirm.visible,"actual second confirmation")
	page.confirm.get_cancel_button().pressed.emit();page.confirm.hide();await process_frame
	ck(p.pets[carry_key]==carry_pet and not p.has(B.KEY),"cancel no movement")
	page.put.pressed.emit();await process_frame
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(slot)+".writing")
	page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot)+".writing")
	ck(p.pets[carry_key]==carry_pet and not p.has(B.KEY),"actual CAS lock preserves roster")
	page.selected={"from":"roster","key":carry_key,"pet":p.pets[carry_key]};page.rebuild()
	page.put.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var d=page.logic.ledger(p)
	if not ck(not p.pets.has(carry_key) and d.get("stationed",{}).get(carry_key,{}).get("pet")==carry_pet and B.Custody.occupied(p)==occupied-1 and int(p.gold)==original_gold,"actual complete pet station, releases roster slot, no gold or other reward"):print(page.message);done();return
	ck(not page.logic.station_quote(p,"home",home_key).ok,"same species other UID refused, original warehouse remains")
	ck(B.Custody.conflict(p,carry_key,B.uid(carry_pet),"single").contains("幻兽兵营") and B.Journal.project(p,b.births).individuals.any(func(r):return r.uid==B.uid(carry_pet) and r.location=="barracks" and r.verified),"actual UID protected, journal shows separate camp")
	var cap=B.Capture.new();var space=cap.carry_view(p);var fixture=p.duplicate(true)
	if space.ok:
		while fixture.pets.size()+fixture.get("local_pet_classroom_v1",{}).get("active",{}).size()<int(space.limit):
			fixture.pets["synthetic_capacity_boundary_"+str(fixture.pets.size())]={}
	ck(not page.logic.return_quote(fixture,carry_key).ok,"full dynamic capacity boundary refuses return (not persisted)")
	page.take.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	if not ck(p.pets.get(carry_key)==carry_pet and p.pets.size()==roster_size and page.logic.ledger(p).stationed.is_empty(),"actual same UID returned to original roster"):print(page.message);done();return
	var candidate=page.wrap.find_child("CampPet_"+home_key,true,false);candidate.pressed.emit();await process_frame
	page.put.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	d=page.logic.ledger(p)
	if not ck(not p.singleplayer_home.pets.has(home_key) and d.stationed.get(home_key,{}).get("pet")==home_pet and p.pets.size()==roster_size,"actual original stored pet station directly without intermediate carry slot"):print(page.message);done();return
	page.take.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile
	var cold_logic=B.new();cold_logic.prepare(source)
	ck(cold.singleplayer_home.pets.get(home_key)==home_pet and not cold.pets.has(home_key) and cold_logic.ledger(cold).stationed.is_empty() and cold.pets.get(carry_key)==carry_pet and int(cold.gold)==original_gold,"cold exact two pets restored to original distinct bins, no charge")
	ck(cold.get("local_pet_offices")==p.get("local_pet_offices") and not cold_logic.return_quote(cold,home_key).ok,"office unchanged and repeated return refused")
	done()
