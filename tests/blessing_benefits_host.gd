extends "res://tests/online_practice_host.gd"
const B=preload("res://game/blessing_experience.gd")
var seen=[]
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("BLESSING_BENEFITS_HOST "+JSON.stringify({"passed":passed,"failed":failures,"actual":evidence,"battles":seen}));quit(0 if failures.is_empty() else 1)
func auto_win_here()->bool:
	if not click("自动 / 手动"):return false
	var t=Time.get_ticks_msec()+60000
	while ui.sim.result=="" and Time.get_ticks_msec()<t:
		ui.auto_t.timeout.emit();await process_frame
	return ui.sim.result=="win"
func actual_win(daily:bool,rested:bool)->bool:
	var before=ui.profile.duplicate(true)
	if not click("进入斗法") or not await auto_win_here():return false
	var snap=ui.sim.snapshot();var base=Yuan.split(before,snap,int(ui.book.values.reward_xp))
	if not base.ok:return false
	var bonus=floori(float(base.hero)*.2);var ds=int(base.hero) if daily else 0;var rs=int(base.hero) if rested else 0
	var amount=int(base.hero)+bonus+ds+rs
	var after=disk().profile
	var plan=XP.preview(before,"hero",int(before.level),int(before.xp),amount,int(ui.book.values.level_xp),130 if base.bound else 250)
	var q=Yuan.status(before);var q2=Yuan.status(after)
	var yn=true
	if base.bound:
		var r=q.data;var new_=q2.data;yn=int(new_.level)==int(r.level)+(int(r.xp)+int(base.yuan))/int(r.basis) and int(new_.xp)==(int(r.xp)+int(base.yuan))%int(r.basis)
	var pet_ok=true;var pet_gain=0
	for id in before.pets:
		if id not in ui.growth.actual_pet_ids(before,snap):continue
		var old=before.pets[id]
		var xp=int(ui.book.values.pet_xp) if ui.growth.adventure_pet_xp_status(before,old).eligible else 0
		if xp>0:
			var p=Practice.Pet.preview(old,xp,ui.book.values,before)
			pet_ok=pet_ok and p.ok and after.pets[id].xp==p.xp and after.pets[id].level==p.level
			pet_gain+=xp
		else:pet_ok=pet_ok and after.pets[id].xp==old.xp and after.pets[id].level==old.level
	var yes=plan.ok and after.level==plan.level and after.xp==plan.xp and yn and pet_ok and after.wins==before.wins+1 and after.gold==before.gold+int(ui.book.values.reward_gold)
	seen.append({"base_hero":base.hero,"bless":bonus,"daily":ds,"rest":rs,"actual_hero":amount,"base_yuan":base.yuan,"ordinary_pet":pet_gain,"matched":yes})
	return yes and click("返回地图")
func use_large_bag()->bool:
	var bag=bag_page()
	if bag==null or not Pot.LARGE_ID in bag.owned:return false
	bag.show_purchase(Pot.LARGE_ID)
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;bag._right_click(ev,bag.owned.find(Pot.LARGE_ID)%40)
	await process_frame
	return ui.screen=="world"
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME");var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	if not ck(h.get_file().begins_with("kx-blessing-benefits-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated copied actually earned M48 save"):done();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if not ck(old is Dictionary and old.profile.wins>=6 and old.profile[Practice.KEY].claimed==3 and old.profile[Practice.KEY].id==Star,"test input is actual M48 earned/consumed blessing/claims"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000})
	write_opt(Mall.LOCAL,{"chance_pct":100,"award":200,"daily_cap":400})
	write_opt(Pot.LOCAL,{"large_duration_seconds":8})
	write_opt(Practice.Rest.LOCAL,{"rest_seconds":1,"apply_yuan_hero_share":true})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+160000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<t:await process_frame
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	if not ck(opened and ui.profile.has(Practice.KEY) and not ui.profile.has(B.KEY),"actual cold saved role and no daily receipt"):done();return
	var m=B.cached(ui.source)
	if not ck(m!=null and m.cfg.battle_pct==20 and m.cfg.daily_duration_seconds==3600 and m.practice.inspect(ui.profile,Practice.Rest.now()).active,"three real source blessing evidence, exact state1 and old M48 signature valid"):done();return
	var copy=ui.profile.duplicate(true);copy.erase(Practice.KEY)
	ck(not m.grant(copy,Practice.Rest.now()).ok,"no remaining blessing cannot grant")
	ck(B.stage(ui.profile.duplicate(true),ui.source,false,45,false).bless==0 and B.stage(ui.profile.duplicate(true),ui.source,true,45,true).bless==0,"nonordinary and exclusive breeder not boosted")
	if not ck(await actual_win(false,false),"actual ordinary source hero share +20%, Yuan and pet unchanged"):done();return
	if not ck(click("灵石商店"),"actual earned additional spirit mall entry"):done();return
	var pg=shop()
	if not ck(buy(pg,Pot.LARGE_ID) and buy(pg,Pot.LARGE_ID),"real purchase two original large potion items"):done();return
	pg.back_requested.emit()
	if not ck(await use_large_bag(),"actual potion right click from bag"):done();return
	var ph=ui.world_view.find_child("DoubleExperienceHost",true,false)
	if not ck(ph.opened and ph.plan.duration==8,"test-only shortened actual large potion; production remains1 hour"):done();return
	ph.confirm.pressed.emit();await process_frame
	var potion=disk().profile[Pot.KEY].duplicate(true)
	if not ck(not m.grant(ui.profile,Practice.Rest.now()).ok and ui.profile.inventory[Pot.LARGE_ID]==1 and not ui.profile.has(B.KEY),"daily grant blocked by actual old potion, no alteration"):done();return
	var deadline=Time.get_ticks_msec()+15000
	while Practice.Rest.now()<int(potion.end) and Time.get_ticks_msec()<deadline:await process_frame
	if not ck(open_practice() and not host().daily_btn.disabled,"after existing potion expires direct daily UI opens"):done();return
	var pane=host();var before=disk().profile
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test lock");lock.close();pane.daily_btn.pressed.emit()
	var lock_proof={"new_daily":ui.profile.has(B.KEY),"disk_daily":disk().profile.get(B.KEY,{})==before.get(B.KEY,{}),"potion_equal":disk().profile[Pot.KEY]==potion};print("BLESSING_LOCK_PROOF ",JSON.stringify(lock_proof));ck(not lock_proof.new_daily and lock_proof.disk_daily and lock_proof.potion_equal,"real write failure preserves day and previous potion exactly")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"));pane.daily_btn.pressed.emit();await process_frame
	var grant=disk().profile
	if not ck(grant.has(B.KEY) and int(grant[B.KEY].end)-int(grant[B.KEY].start)==3600 and grant[Pot.KEY]==potion and grant.inventory[Pot.LARGE_ID]==1 and pane.daily_btn.disabled,"actual first daily grant full1h, no item/gold/old duration change, same day blocked"):done();return
	var d=grant[B.KEY];var wall=int(d.start)
	ck(m.status(grant,wall-1).ok==false and m.status(grant,int(d.end)).remain==0,"exact daily expiry and clock rollback")
	var fixture=grant.duplicate(true);fixture[B.KEY].end=wall+1;fixture[B.KEY].last=wall
	ck(not m.grant(fixture,wall+1).ok,"isolated one-second expired same-day receipt still cannot regrant")
	pane.close()
	if not ck(await use_large_bag() and not ui.world_view.find_child("DoubleExperienceHost",true,false).opened and disk().profile.inventory[Pot.LARGE_ID]==1,"actual second potion blocked by running daily shared state1 before consume"):done();return
	if not ck(await actual_win(true,false),"actual next normal win bless20 + daily100 on unboosted person, no multiplicative bonus or pet/Yuan extra"):done();return
	var rh=ui.world_view.find_child("LocalRestHost",true,false)
	if rh==null:rh=ui.world_view.get_node("ExplorationHUD").rest_host
	rh.toggle();rh.begin_btn.pressed.emit();deadline=Time.get_ticks_msec()+6000
	while rh.opened and Time.get_ticks_msec()<deadline:await process_frame
	if not ck(ui.profile[Practice.Rest.KEY].state=="finished","test duration genuine independent rest completed"):done();return
	if not ck(await actual_win(true,true),"actual third normal win additive 20+100+100 on same base share, no fake XP"):done();return
	var after=disk().profile
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);t=Time.get_ticks_msec()+150000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<t:await process_frame
	opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	if not ck(opened and ui.profile[B.KEY]==after[B.KEY] and ui.profile[Pot.KEY]==after[Pot.KEY] and ui.world_view.find_child("DoubleExperienceHost",true,false).caption.text.contains("祝福双倍"),"actual cold daily timer, old potion receipt and single status restored"):done();return
	evidence={"source_receipt":Star,"daily_seconds":3600,"active_potion_test_duration":8,"current_wins":ui.profile.wins,"remaining_potion":ui.profile.inventory[Pot.LARGE_ID],"day":ui.profile[B.KEY].day,"old_potion_retained":true,"no_stack":true}
	done()
