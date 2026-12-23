extends "res://tests/equipment_dragon_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_DRAGON_HIGH_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func make12(pg)->bool:
	# The actual legal M50 default store only sells 1–3. For a real 12th
	# soul use two separate original 2+2→4, then 4+4→12 candidate successes.
	# Test seed selects a known valid result, never grants a free item.
	for i in 2:
		pick_n(pg,2)
		if not action(pg,pg.buy) or not action(pg,pg.buy) or not actual_fuse(pg,2,true,4):return false
	return actual_fuse(pg,4,true,12)
func high_seconds(seconds:int):
	var f=FileAccess.open(Dragon.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"protection_12_13_seconds":seconds}));f.close()
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-dragon-high-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated exact verified M50 copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var id="121071";var charm="110023";var weapon="431123"
	if not ck(int(old.wins)==22 and int(old.gold)==2150 and State.record(old,charm).dragon.rank==2 and State.record(old,weapon).dragon.rank==3 and State.record(old,id).uid==2 and not State.record(old,id).has("binding") and not old.inventory.has("5000012"),"actual M50 22-win predecessor, no high-grade grant"):finish();return
	if not ck(await start_host() and open_bag(),"cold actual source host"):finish();return
	var pg=dragon_open()
	if not ck(pg!=null and pg.system.source.current(true),"actual original complete dragon source"):finish();return
	var before=State.record(ui.profile,id).duplicate(true);var base=model(ui.profile).units.hero1;var balance=int(ui.profile.gold)
	if not ck(make12(pg) and stock(ui.profile,12)==1 and stock(ui.profile,2)==0 and stock(ui.profile,4)==0 and int(ui.profile.gold)==balance-80,"real 4 paid 2nd rank souls, 3 original candidate fusions produce an actual 12th; no fixture item"):finish();return
	pg.tabs.current_tab=0;pick_n(pg,12)
	if not ck(pick_g(pg,id) and action(pg,pg.inlay) and stock(ui.profile,12)==0,"actual first high inlay"):finish();return
	var marked=State.record(disk().profile,id);var stamp=marked.binding.duplicate(true);var a=marked.duplicate(true);a.erase("binding");a.erase("dragon")
	if not ck(marked.dragon.rank==12 and marked.uid==2 and marked.has("binding") and int(stamp.release_at)==0 and same_native(a,before) and not ui.profile.inventory.has(Bond.BIND),"original auto-bind without consuming permanent symbol; old UID/+2/gems/wear retained"):finish();return
	ck(delta(model(ui.profile).units.hero1,base)==pg.system.source.record(12).stats,"true 12th rank five-dimensional effect on existing wearer")
	var bond=Bond.new();var configured=bond.setup(external,ui.book)
	ck(configured and bond.preview(ui.profile,"unbind",id,Bond.now()).code=="dragon","local safety gate cannot remove necessary high-soul binding while installed")
	# Default first extraction carries genuine three-day deadline.
	var raw=FileAccess.get_file_as_bytes(SLOT);pg.extract.pressed.emit()
	ck(pg.confirm.visible and pg.system.pending.q.delay==259200 and raw==FileAccess.get_file_as_bytes(SLOT),"original default three day protection confirmation")
	pg.confirm.pressed.emit();var ledger=State.inspect(disk().profile)
	var locks=ledger.get(State.DRAGON_PROTECTION,{}).get("5000012",[])
	if not ck(locks.size()==1 and int(locks[0].until)-int(locks[0].issued)==259200 and stock(ui.profile,12)==1 and same_native(State.record(ui.profile,id).binding,stamp) and not State.record(ui.profile,id).has("dragon"),"real extract produces one protected loose object and preserves original permanent equipment binding"):finish();return
	var first_deadline=int(locks[0].until)
	await continue_after_extract(pg,id,charm,weapon,stamp,first_deadline)
func continue_after_extract(pg,id:String,charm:String,weapon:String,stamp:Dictionary,first_deadline:int):
	if not ck(make12(pg) and stock(ui.profile,12)==2 and Dragon.protected_count(State.inspect(ui.profile),12,Bond.now())==1 and Dragon.free_count(State.inspect(ui.profile),12,Bond.now())==1,"separate second real 12th generated; only original extracted item protected"):finish();return
	ck(pg.system.preview(ui.profile,"fuse",12).code=="protected" and not pg.system.preview(ui.profile,"fuse",18).ok,"one protected plus one free cannot fuse; maximum original rank cannot fuse")
	# Re-inlay explicitly consumes the protected one first, not the free one.
	pg.tabs.current_tab=0;pick_n(pg,12);pick_g(pg,id)
	if not ck(action(pg,pg.inlay) and stock(ui.profile,12)==1 and Dragon.protected_count(State.inspect(ui.profile),12,Bond.now())==0 and same_native(State.record(ui.profile,id).binding,stamp),"actual protected piece re-inlays, untouched earned free copy and old binding"):finish();return
	# Test-only duration override for new extraction; historical deadline not
	# edited. Production remains the default three/five/seven days.
	if not ck(click("返回人物背包"),"return to apply explicit isolated timing policy"):finish();return
	high_seconds(2);pg=dragon_open();pick_g(pg,id);pick_n(pg,12)
	if not ck(pg.system.preview(ui.profile,"extract",12,id).delay==2 and action(pg,pg.extract),"new short protection in isolated policy only"):finish();return
	var next=State.inspect(disk().profile)[State.DRAGON_PROTECTION]["5000012"][0];var deadline=int(next.until)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dragon.OVER))
	ck(deadline-int(next.issued)==2 and first_deadline>deadline and Dragon.config().protection_12_13_seconds==259200,"old original deadline verified; new request fixed duration and default restored")
	await real_wait(deadline)
	var free=State.inspect(ui.profile)
	if not ck(Dragon.free_count(free,12,Bond.now())==2 and Dragon.protected_count(free,12,Bond.now())==0 and click("返回人物背包"),"elapsed real local deadline releases only that exact physical loose unit"):finish();return
	pg=dragon_open();pick_n(pg,12)
	if not ck(actual_fuse(pg,12,true,13) and stock(ui.profile,13)==1 and stock(ui.profile,12)==0 and not State.inspect(ui.profile).get(State.DRAGON_PROTECTION,{}).has("5000012"),"actual now-safe two loose 12s fuse to official allowed13, old expiry records normalized atomically"):finish();return
	# Make another two actual 12th grade stones and fuse them for a second
	# real 13th. Then verify official 13→14 is deterministic, not a random
	# low-rank candidate assumption.
	if not ck(make12(pg) and make12(pg) and actual_fuse(pg,12,true,13) and stock(ui.profile,13)==2,"second 13th from paid low materials, same original fusion chain"):finish();return
	pg.tabs.current_tab=1;pick_n(pg,13)
	var q=pg.system.preview(ui.profile,"fuse",13)
	if not ck(q.ok and q.chance_bp==10000 and q.pool==[14] and action(pg,pg.fuse) and stock(ui.profile,14)==1 and stock(ui.profile,13)==0,"actual official 100% 13→14 path, no random outcome fixture"):finish();return
	pg.tabs.current_tab=0;pick_g(pg,id);pick_n(pg,14)
	if not ck(action(pg,pg.inlay) and State.record(ui.profile,id).dragon.rank==14 and same_native(State.record(ui.profile,id).binding,stamp) and stock(ui.profile,14)==0,"actual 14th original inlay, preserves bound physical UID2"):finish();return
	var high=State.record(ui.profile,id).duplicate(true)
	var plain=ui.profile.duplicate(true);plain[State.KEY].pieces[id].erase("dragon")
	if not ck(delta(model(ui.profile).units.hero1,model(plain).units.hero1)==pg.system.source.record(14).stats and pg.system.preview(ui.profile,"extract",14,id).delay==432000 and DragonSource.protection_seconds(16)==604800,"actual 14th raw effect, 5-day preview, 7-day raw source rule"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold real battle with original high-rank physical gear"):finish();return
	plain=ui.profile.duplicate(true);plain[State.KEY].pieces[id].erase("dragon")
	if not ck(delta(ui.sim.units.hero1,model(plain).units.hero1)==high.dragon.stats and ui.sim.units.hero1.socket_weapon_damage==250 and State.record(ui.profile,id).uid==2 and State.record(ui.profile,charm).dragon.rank==2 and State.record(ui.profile,weapon).dragon.rank==3,"cold actual high source effects and previous independent source sockets intact"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==23,"actual ordinary battle victory with high soul"):finish();return
	var end=disk().profile
	ck(end.wins==23 and State.record(end,id).uid==2 and State.record(end,id).dragon.rank==14 and same_native(State.record(end,id).binding,stamp),"actual final saved UID, high soul and automatic binding persist")
	measures={"original_12_auto_bind":true,"original_3_day_protection":259200,"isolated_2_seconds_actual_wait":2,"free_vs_protected_distinguished":true,"actual_fused_12_to_13_twice":true,"actual_guaranteed_13_to_14":true,"actual_14th_stats":high.dragon.stats,"actual_high_uid":2,"original_5_day_preview":432000,"original_7_day_definition":604800,"wins":end.wins}
	finish()
