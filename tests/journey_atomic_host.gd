extends "res://tests/breeder_host.gd"
## Genuine fresh private game. --expect-broken reproduces old behavior only.
## Disk blockers and alternate writer's own valid world-position change are deliberate QA fixtures,
## not fabricated player rewards, not edits to any actual user's slot or source.
const Disk=preload("res://app/persistence.gd")
var broken=false
var facts={}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("JOURNEY_ATOMIC_HOST ",JSON.stringify({"repro_old":broken,"passed":passed,"failed":failures,"evidence":facts}));quit(0 if failures.is_empty() else 1)
func bytes()->PackedByteArray:return FileAccess.get_file_as_bytes(SLOT)
func same_live(p:Dictionary)->bool:return Compare.same_data(ui.profile,p)
func status_()->String:return ui.journey.summary().status
func create()->bool:
	if not await boot() or ui.screen!="creation":return false
	var f=form(ui.body)
	if f==null or not f.service.schools.has(4):return false
	if f.chosen!=4:f.school_buttons[4].pressed.emit()
	if f.leader!=0:f.body_buttons[0].pressed.emit()
	f.name_input.text="四境稽核";f.name_input.text_changed.emit("四境稽核")
	return click("核对创建信息") and click("确认新建并保存") and R.opening_mode(ui.profile)=="adventure" and ui.profile.gold==0 and ui.profile.pets.size()==1
func settle_walk()->void:
	var w=ui.world_view
	await wait_until(func():return w.state().steps_left==0,45000)
	var until=Time.get_ticks_msec()+450
	while Time.get_ticks_msec()<until:await process_frame
func cold(status:String)->bool:
	return await boot() and ui.screen=="world" and status_()==status
func check_outcome(label:String,expected_live:bool,old_live:bool,stable:bool)->bool:
	facts[label]={"live_unchanged":expected_live,"old_live_leak":old_live,"file_unchanged":stable,"state":status_()}
	return ck(stable and (old_live if broken else expected_live),label+" : "+JSON.stringify(facts[label]))
func run():
	root.size=Vector2i(1280,760)
	broken=OS.get_cmdline_user_args().has("--expect-broken")
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-journey-atomic-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"real isolated blank adventure"):done();return
	if not ck(await create() and status_()=="idle","real named fresh role and original map"):done();return
	var full=ProjectSettings.globalize_path(SLOT);var lock=full+".writing";var pending=full+".next";var bak=full+".bak";var held=full+".test-bak-preserve"
	# A: preexisting .writing lock owned by the harness (not by this writer).
	var before=ui.profile.duplicate(true);var raw=bytes()
	if not ck(DirAccess.make_dir_absolute(lock)==OK and click("接取四境传笺"),"actual quest accept while independent file lock exists"):done();return
	var a=check_outcome("accept_lock",same_live(before) and status_()=="idle",status_()=="seek" and not same_live(before),bytes()==raw)
	ck(DirAccess.dir_exists_absolute(lock),"never consumes a lock belonging to another instance")
	DirAccess.remove_absolute(lock)
	if not a:done();return
	if broken and not ck(await cold("idle"),"cold restart proves old accept never saved"):done();return
	if not ck(click("接取四境传笺") and status_()=="seek" and disk().profile.journey.accepted,"normal genuine accept after release of own test lock"):done();return
	# B: a pending file from a distinct interrupted writer. It must not be consumed.
	before=ui.profile.duplicate(true);raw=bytes()
	var f=FileAccess.open(pending,FileAccess.WRITE);f.store_string("QA preexisting interrupted writer");f.close()
	if not ck(click("前往委托坐标"),"actual walk control despite pending artifact"):done();return
	await settle_walk()
	var cell=ui.world_view.state().cell
	if not ck(cell==[19,20],"normal physical walking reaches real bamboo task cell"):done();return
	var b=check_outcome("arrival_pending",same_live(before) and status_()=="seek",status_()=="ready" and not same_live(before),bytes()==raw)
	ck(FileAccess.get_file_as_string(pending)=="QA preexisting interrupted writer","preexisting next marker is untouched")
	DirAccess.remove_absolute(pending)
	if not b:done();return
	if broken and not ck(await cold("seek"),"cold restart proves old arrival never saved"):done();return
	if not ck(click("前往委托坐标"),"existing route button retries unsaved arrival"):done();return
	await settle_walk()
	if not ck(status_()=="ready" and disk().profile.journey.arrived,"actual arrival safely registered after removing blocker"):done();return
	# C: real rename failure after writing temporary content; old disk remains intact.
	before=ui.profile.duplicate(true);raw=bytes()
	if not ck(FileAccess.file_exists(bak) and DirAccess.rename_absolute(bak,held)==OK and DirAccess.make_dir_absolute(bak)==OK,"isolated test turns its own backup path into an unwritable rename target"):done();return
	if not ck(click("领取本站报酬"),"actual quest receipt under backup failure"):done();return
	var temp_left=FileAccess.file_exists(pending)
	var c=check_outcome("claim_backup_rename",same_live(before) and status_()=="ready",int(ui.profile.gold)==int(before.gold)+35 and ui.profile.journey.receipts.size()==1,bytes()==raw)
	facts.claim_backup_rename.temporary_left=temp_left
	ck(temp_left==broken,"failed writer only retains recoverable artifacts if original slot is not safe")
	DirAccess.remove_absolute(bak);DirAccess.rename_absolute(held,bak)
	# Deliberate cleanup ONLY of the fixture's own generated .next in OLD reproduction.
	if broken and temp_left and bytes()==raw:DirAccess.remove_absolute(pending)
	if not c:done();return
	if broken and not ck(await cold("ready"),"cold restart proves old quest gold/receipt never saved"):done();return
	# D: a separate legitimate write changes only position metadata for the SAME slot.
	# This is a conflict fixture, not a new reward/progression.
	before=ui.profile.duplicate(true)
	var image=disk();var newer=image.world.duplicate(true);newer.zoom=1.3
	var other=Disk.write_json(SLOT,Disk.pack_slot(image.profile,newer,str(ui.scan_result.get("version",""))))
	if not ck(other.ok and bytes()!=raw,"simulate another local instance saving same character on disk"):done();return
	var other_bytes=bytes()
	if not ck(click("领取本站报酬"),"actual quest claim after other instance committed"):done();return
	var conflict=bytes()==other_bytes and same_live(before) and status_()=="ready"
	var leak=bytes()!=other_bytes and int(disk().profile.gold)==int(before.gold)+35
	facts.stale_conflict={"refused":conflict,"old_overwrite":leak}
	if not ck(leak if broken else conflict,"stale same-slot update must never be overwritten"):done();return
	if broken:done();return
	if not ck(await cold("ready") and ui.world_view.state().map=="bamboo","normal reopen of latest legitimate slot"):done();return
	if not ck(click("领取本站报酬") and status_()=="seek" and int(disk().profile.gold)==35 and disk().profile.journey.receipts==["leaf_letter"],"actual fresh retry earns first station once"):done();return
	var paid=bytes()
	ck(not click("领取本站报酬") and bytes()==paid,"after first claim old receipt control disabled")
	# Second station is a real bound encounter; ordinary victory reward and quest win
	# must both be part of the same transaction before the separate +60 quest payout.
	if not ck(click("前往委托坐标"),"real successor route to southgate"):done();return
	await settle_walk()
	if not ck(ui.world_view.state().map=="southgate" and status_()=="battle" and disk().profile.journey.arrived,"actual second station arrived and saved"):done();return
	before=ui.profile.duplicate(true);raw=bytes()
	var won=false;var receipt=""
	for attempt in range(4):
		if not click("开始委托试炼"):break
		receipt=ui.sim.battle_id
		if not ck(ui.journey.summary().battle_bound and DirAccess.make_dir_absolute(lock)==OK,"true quest fight binds one unclaimed receipt, deliberately locks actual settlement"):done();return
		if not click("自动 / 手动") or not await wait_until(func():return ui.sim.result!="",120000):
			DirAccess.remove_absolute(lock);break
		won=ui.sim.result=="win"
		if won:break
		DirAccess.remove_absolute(lock)
		if not click("返回地图"):break
	if not ck(won,"owned ordinary timed quest battle truly won"):DirAccess.remove_absolute(lock);done();return
	ck(same_live(before) and bytes()==raw and ui.journey.summary().battle_bound and ui.stage.find_child("RetryOrdinaryReward",true,false)!=null,"blocked victory doesn't advance money, ordinary or quest receipts")
	DirAccess.remove_absolute(lock)
	if not ck(click("重试保存战利品") and int(ui.profile.wins)==int(before.wins)+1 and int(ui.profile.gold)==int(before.gold)+72 and ui.profile.journey.victories==[receipt] and ui.profile.claimed.count(receipt)==1 and status_()=="ready","same true receipt atomically saves battle and quest victory, no quest gold prepay"):done();return
	var after=ui.profile.duplicate(true);ui.refresh_battle();ck(same_live(after),"repeated battle settlement stays unchanged")
	if not ck(click("返回地图") and click("领取本站报酬") and int(disk().profile.gold)==167 and disk().profile.journey.receipts.size()==2,"separate real second quest payout +60 once"):done();return
	paid=bytes()
	if not ck(await cold("seek") and ui.world_view.state().map=="southgate" and bytes()==paid and int(ui.profile.gold)==167 and ui.profile.journey.receipts.size()==2,"cold resumed two distinct durable quest receipts"):done();return
	facts.second={"gold":ui.profile.gold,"receipts":ui.profile.journey.receipts,"ordinary_wins":ui.profile.wins,"quest_battle_receipt_count":ui.profile.journey.victories.size()}
	done()
