extends "res://tests/paired_native_gems_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_REFINED_DRAGON ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-paired-refine-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual 25-win source slot only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if OS.get_environment("KX_M70_VERIFY_PAID")=="yes":await resume_paid();return
	var p=disk().profile;var id="140030";var second=Pair.inspect(p);var rank7=second.get("pieces",{}).get("7",{}).get("mark",{});var silver=int(p.gold)
	if not ck(p.wins==25 and second.slots.ring=="7" and second.slots.ear=="4" and rank7.rank==9 and rank7.socket.gem2=="8001010" and silver>=400,"genuinely earned +9 ring with speed/XP and independent ear"):finish();return
	if not ck(await start_host() and open_bag(),"real map and equipment page"):finish();return
	var baseline=model(ui.profile);var base=stats(baseline.units.hero1);var original_power=int(baseline.units.hero1.dragon_recorded_battle_power);var d=dialog(bag(),"ring")
	if not ck(actu(d,"rest:7") and actu(d,"return:7") and State.record(ui.profile,id).uid==7,"return same UID into ordinary smith custody without creating any extra piece"):finish();return
	await close_dialog(bag());var pg=refine_open()
	if not ck(pg!=null and pick_refine(pg,id) and pg.system.source.stat_for(id)=="atk" and int(pg.system.cfg.columns.atk)==3,"original ring type and official-confirmed attack refine column"):finish();return
	var attempts=0;var rate=int(pg.system.cfg.local_stone_silver)
	while not State.record(ui.profile,id).has("refine") and attempts<10 and int(ui.profile.gold)>=rate+12:
		if not purchase_refine(pg):break
		attempts+=1;pg.refine.pressed.emit()
		if not pg.confirm.visible:break
		pg.confirm.pressed.emit()
	var r=State.record(ui.profile,id).get("refine",{})
	if not ck(r.get("rank",0)==1 and r.stat=="atk" and r.column==3 and attempts>0 and silver-int(ui.profile.gold)==attempts*rate and click("返回人物背包"),"actual original 65% refine; real stones bought/consumed, first star and fixed native attack value"):finish();return
	pg=dragon_open()
	if not ck(pg!=null and pick_g(pg,id),"real Dragon Soul interface for original #7"):finish();return
	pick_n(pg,1)
	if not ck(action(pg,pg.buy) and action(pg,pg.inlay) and State.record(ui.profile,id).dragon.stats==[50,10,12,7,5] and State.record(ui.profile,id).dragon.battle_power==1 and silver-int(ui.profile.gold)==attempts*rate+12 and click("返回人物背包"),"buy real source rank-1 soul for local 12 silver; five native stats and +1 battle power separately"):finish();return
	var u=bag();u.show_purchase(id);u.wear.pressed.emit()
	var as_main=model(ui.profile);var vec=stats(as_main.units.hero1);var mark=State.record(ui.profile,id).duplicate(true)
	if not ck(vec==[base[0]+50,base[1]+10,base[2]+12+int(r.value),base[3]+7,base[4]+5] and int(as_main.units.hero1.dragon_recorded_battle_power)==original_power+1,"new original primary stat deltas exactly match real refine plus one physical dragon soul"):finish();return
	u.clear_wear.pressed.emit();d=dialog(u,"ring")
	if not ck(actu(d,"marked:"+id) and Pair.inspect(ui.profile).slots.ring=="7" and same_native(Pair.inspect(ui.profile).pieces["7"].mark,mark),"physically move the complete +9/two gems/refine/dragon and prior wear to native second position"):finish();return
	await close_dialog(u);var current=ui.profile;var bad=current.duplicate(true);bad[Pair.KEY].pieces["7"].mark.refine.value+=1
	if not ck(Pair.battle_issue(bad,ui.book)!="","actual source rejects fabricated original refine rank value before entering second-slot battle"):finish();return
	bad=current.duplicate(true);bad[Pair.KEY].pieces["7"].mark.dragon.stats[2]+=9
	if not ck(Pair.battle_issue(bad,ui.book)!="","actual source rejects fabricated original +attack for a dragon soul"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and stats(ui.sim.units.hero1)==vec and int(ui.sim.units.hero1.dragon_recorded_battle_power)==original_power+1,"cold actual ordinary battle pays the same five stats and recorded power once, not to the companion"):finish();return
	var old=int(ui.profile.wins)
	if not ck(await auto_win() and click("返回地图") and disk().profile.wins==old+1 and open_bag(),"actual 26th victory with marked secondary ring"):finish();return
	u=bag();d=dialog(u,"ring");var after=Pair.inspect(ui.profile).pieces["7"].mark.duplicate(true);var sibling=Pair.inspect(ui.profile).pieces["6"].mark
	if not ck(after.uid==7 and same_native(after.refine,mark.refine) and same_native(after.dragon,mark.dragon) and same_native(after.socket,mark.socket) and int(after.wear)>int(mark.wear) and not sibling.has("refine") and not sibling.has("dragon") and not Pair.inspect(ui.profile).pieces["8"].has("mark") and actu(d,"rest:7") and actu(d,"return:7") and same_native(State.record(ui.profile,id),after),"same-ID old #6 had no new refinement/dragon; returning used #7 preserves all fields exactly"):finish();return
	measures={"wins":old+1,"uid":7,"refine_attempts":attempts,"silver_per_stone":rate,"refine_attack":int(r.value),"dragon_original":[50,10,12,7,5],"dragon_power":1,"base_stats":base,"new_stats_both_slots":vec};finish()

## Resume only the already-earned 26-win checkpoint and its 25-win backup; don't rebuy stones or repeat combat.
func resume_paid():
	var p=disk().profile;var old=JSON.parse_string(FileAccess.get_file_as_string(SLOT+".bak")).profile
	var id="140030";var pre=Pair.inspect(old).pieces["7"].mark;var now=Pair.inspect(p).pieces["7"].mark
	if not ck(p.wins==26 and old.wins==25 and now.uid==7 and int(now.wear)>int(pre.wear) and same_native(now.refine,pre.refine) and same_native(now.dragon,pre.dragon) and same_native(now.socket,pre.socket),"read actual victory write and its before image; +10 wear, same proper rank, hole, gem, refine and dragon across JSON numbers"):finish();return
	if not ck(await start_host() and open_bag(),"actual earned 26-win slot cold opens without repeating paid work"):finish();return
	var u=bag();var d=dialog(u,"ring");var paid=Pair.inspect(ui.profile).pieces["7"].mark.duplicate(true);var leave=Pair.inspect(ui.profile).pieces["6"].duplicate(true);var silver=int(ui.profile.gold)
	var native_gate=Pair.battle_issue(ui.profile,ui.book)
	if not ck(native_gate=="","deep current active-slot native data admitted before stats: "+native_gate):finish();return
	var hits=stats(model(ui.profile).units.hero1);var plain=ui.profile.duplicate(true);plain[Pair.KEY].pieces["7"].mark.erase("refine");plain[Pair.KEY].pieces["7"].mark.erase("dragon");var low=stats(model(plain).units.hero1)
	if not ck(hits==[low[0]+50,low[1]+10,low[2]+12+int(paid.refine.value),low[3]+7,low[4]+5] ,"actual cold stat delta before any inventory change: "+str(hits)+" vs "+str(low)):finish();return
	if not ck(actu(d,"rest:7") and not Pair.inspect(ui.profile).slots.has("ring"),"rest same physical piece: "+d.result.text):finish();return
	if not ck(actu(d,"return:7"),"explicit return of same physical piece: "+d.result.text):finish();return
	if not ck(same_native(State.record(disk().profile,id),paid) and not Pair.inspect(ui.profile).pieces.has("7") and same_native(Pair.inspect(ui.profile).pieces["6"],leave) and not leave.mark.has("refine") and not leave.mark.has("dragon") and not Pair.inspect(ui.profile).pieces["8"].has("mark") and ui.profile.wins==26 and int(ui.profile.gold)==silver,"same exact #7 returned and adjacent same-ID #6 untouched; no extra charge/battle"):finish();return
	measures={"resumed":true,"wins":26,"uid":int(paid.uid),"rank":int(paid.rank),"mana_speed_xp_holes":paid.socket,"refine_attack":int(paid.refine.value),"dragon_stats":paid.dragon.stats,"delta_wear":int(now.wear)-int(pre.wear),"ordinary_return_quantity":ui.profile.inventory[id],"baseline":low,"with_refine_and_dragon":hits};finish()
