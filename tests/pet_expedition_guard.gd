extends SceneTree
## Source rows and actual production views with true station/source account. Test-only
## explicit 4-second/local deterministic chance modes, not original timings or success odds.
const S=preload("res://game/pet_expedition.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var slot=Disk.slot_path(1);var sha=""
var page;var passed=0;var failed=[];var writes=0
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:failed.append(t)
	print("SECRET_CHECK ",t," ",v);return v
func writer(candidate:Dictionary)->Dictionary:
	writes+=1;var r=Disk.write_json_if_sha(slot,Disk.pack_slot(candidate,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func done():
	if is_instance_valid(page):page.free()
	print("SECRET_DONE ",JSON.stringify({"passed":passed,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"gold":p.get("gold"),"writes":writes,"secret":p.get(S.KEY,{})}));quit(0 if failed.is_empty() else 1)
func now()->int:return int(Time.get_unix_time_from_system())
func policy(denom:int)->void:
	var f=FileAccess.open(S.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"time_divisor":225,"probability_denominator":denom,"star_bonus_bp_per_star":0}));f.close()
func mount(source:String)->void:
	if is_instance_valid(page):page.free()
	page=preload("res://app/pet_expedition_page.gd").new();root.add_child(page);page.size=Vector2(1100,640);page.persist_profile=writer;page.setup(p,source,null,true)
func choose_pet(key:String)->bool:
	var n=page.wrap.find_child("SecretPet_"+key,true,false)
	if n==null:return false
	n.button_pressed=true
	return not page.start_btn.disabled
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-secret-proof-") and not FileAccess.file_exists(slot),"isolated actual slot"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sha=FileAccess.get_sha256(slot)
	var u=Disk.unpack_slot(Disk.read_json(slot).value);p=u.profile;world=u.world
	var key="hatched_21";var old_pet=p.pets[key].duplicate(true);var gold=int(p.gold);var inv=p.inventory.duplicate(true)
	var logic=S.new()
	if not ck(logic.prepare(source) and logic.ready(),"actual original full 290 task,310 stars and 17 reward IDs,9 stone grades"):print(logic.error);done();return
	var r=logic.rows["1"]
	ck(r.name=="龙宫水帘洞" and r.max_pets==1 and r.duration_raw==15 and r.base_chance_raw==2500 and r.family_bonus_raw["海洋系"]==500 and r.chance_coins==3 and r.chance_parcels=={"2014870":1} and logic.items["2014870"]=="霸王鳄蛋宠礼包","exact original task1 own source facts")
	ck(logic.settings.seconds_per_raw==60 and logic.settings.base_coins==1 and logic.settings.probability_denominator==10000 and S.duration(r,logic.settings)==900,"default explicitly local time/coin/probability interpretation")
	var b=logic.camp;var station=b.station_quote(p,"roster",key)
	if not ck(station.ok and b.station(p,station,now(),writer).ok,"actual same original Bubu stationed under true owner"):done();return
	var q=logic.preview(p,"1",[key],now())
	if not ck(q.ok and q.chance==3000+S.Star.effective(old_pet)*10 and q.duration==900,"default real family+500 and local star step preview, no dispatch"):print(q);done();return
	policy(1)
	root.size=Vector2i(1120,665);mount(source);await process_frame
	if not ck(page.logic.ready() and choose_pet(key),"actual selected own camp pet in production source task row"):print(page.logic.error,page.feedback);done();return
	page.start_btn.pressed.emit();await process_frame;ck(page.confirm.visible,"actual start confirmation")
	page.confirm.get_cancel_button().pressed.emit();page.confirm.hide();await process_frame
	ck(not p.has(S.KEY) and p.inventory==inv,"cancel no new record/reward")
	page.start_btn.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var d=page.logic.ledger(p)
	if not ck(d.active.size()==1 and d.coins==0 and d.parcels.is_empty(),"actual timed dispatch; no premature reward"):print(page.feedback);done();return
	var uid=d.active.keys()[0];var a=d.active[uid]
	ck(int(a.chance)==10000 and int(a.roll)<10000 and int(a.end)-int(a.start)==4,"explicit test 100% chance and actual configured 4 sec duration")
	ck(not page.logic.camp.return_quote(p,key).ok and not page.logic.preview(p,"2",[key],now()).ok,"same stationed UID locked against return or simultaneous exploration")
	ck(not page.logic.settlement_quote(p,uid,false,int(a.start)).ok,"strict early claim guard")
	await create_timer(4.5).timeout;page.rebuild();await process_frame
	var claim=page.wrap.find_child("SecretSettle_"+uid,true,false)
	if not ck(claim!=null and claim.text=="领取","actual elapsed task -> recruit collection button"):done();return
	claim.pressed.emit();await process_frame
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(slot)+".writing")
	page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot)+".writing")
	ck(page.logic.ledger(p).active.has(uid) and page.logic.ledger(p).coins==0,"actual CAS lock refuses award, task retained")
	page.wrap.find_child("SecretSettle_"+uid,true,false).pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile;d=page.logic.ledger(cold)
	if not ck(d.active.is_empty() and int(d.coins)==4 and int(d.earned)==4 and int(d.stones.get("0",0))==1 and int(d.parcels.get("2014870",0))==1 and d.last.result=="success" and cold.inventory==inv and int(cold.gold)==gold,"cold successful base1+actual original3 coin, independent stone+real untouched original parcel, no bag/gold gift"):print(page.feedback);done();return
	ck(not page.logic.settlement_quote(cold,uid,false,now()).ok and page.logic.camp.return_quote(cold,key).ok,"receipt cannot double claim, actual same camp pet unlocked")
	# Independent explicit near-zero local chance policy so base-only is deterministic, not an injected RNG.
	policy(1000000000);mount(source);await process_frame
	if not ck(choose_pet(key),"same actual placed UID may explore again after completion"):done();return
	page.start_btn.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	d=page.logic.ledger(p);uid=d.active.keys()[0];a=d.active[uid]
	ck(int(a.chance)==0,"explicit test local zero extra chance")
	await create_timer(4.5).timeout;page.rebuild();await process_frame
	page.wrap.find_child("SecretSettle_"+uid,true,false).pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	d=page.logic.ledger(p)
	if not ck(int(d.coins)==5 and int(d.stones.get("0",0))==2 and int(d.parcels.get("2014870",0))==1 and d.last.result=="base","actual base-only completed exploration still awards base coin/stone, not another parcel"):print(page.feedback);done();return
	# Actual intermediate cancellation uses original abandon gold, independent of chance.
	var long_id=""
	for task in page.logic.rows:
		if page.logic.rows[task].duration_raw==1200:long_id=task;break
	if not ck(long_id!="","original long task exists"):done();return
	page.mode="list";page.selected=long_id;page.keys=[];page.rebuild();await process_frame
	if not ck(choose_pet(key),"actual original long exploration choice"):done();return
	page.start_btn.pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	d=page.logic.ledger(p);uid=d.active.keys()[0]
	var cost=page.logic.settlement_quote(p,uid,true,now()).get("fee",-1)
	page.wrap.find_child("SecretSettle_"+uid,true,false).pressed.emit();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	cold=Disk.unpack_slot(Disk.read_json(slot).value).profile;d=page.logic.ledger(cold)
	if not ck(d.active.is_empty() and int(d.coins)==5 and int(d.stones.get("0",0))==2 and int(d.parcels.get("2014870",0))==1 and int(cold.gold)==gold-cost and d.last.result=="aborted","actual source-priced abandon, no new rewards, same coin/stone/parcel ledger"):print(page.feedback,cost);done();return
	ck(page.logic.camp.ledger(cold).stationed[key].pet==old_pet and page.logic.camp.return_quote(cold,key).ok,"cold same original pet fully preserved and release allowed")
	ck(int(d.completed)==2 and int(d.aborted)==1 and cold.inventory==inv,"cold independent reward ledger exact completed/aborted counters")
	done()
