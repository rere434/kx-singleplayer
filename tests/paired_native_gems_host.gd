extends "res://tests/paired_twin_host.gd"
const Experience=preload("res://game/xp_gem_reward.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_NATIVE_GEMS ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func pick_original(pg,id:String)->bool:
	for i in pg.gem_picker.item_count:
		if pg.gem_picker.get_item_metadata(i)==id:
			pg.gem_picker.select(i);pg.gem_picker.item_selected.emit(i);return pg.chosen_gem==id
	return false
func hurt(s)->int:
	var v=s.units.hero1;var old=int(v.hp);s._apply([],s.units.enemy1,v,"attack",1000);return old-int(v.hp)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(h.get_file().begins_with("kx-paired-gems-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual 24-win game save only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var ring="140030";var ear="151054"
	if not ck(p.wins==24 and Gear.worn(p,"ring")==ring and Gear.worn(p,"ear")==ear and State.record(p,ring).uid==7 and State.record(p,ear).uid==4 and Pair.inspect(p).slots=={"ring":"6","ear":"8"} and p.gold>=300,"source paid distinct #7/#4 equipped; other real pieces #6/#8 separate, no grants"):finish();return
	if not ck(await start_host() and open_bag(),"real 5670 equipment host"):finish();return
	var u=bag();var d=dialog(u,"ring")
	if not ck(actu(d,"rest:6") and not Pair.inspect(ui.profile).slots.has("ring"),"remove original second ring without changing its marker/gem/soul"):finish();return
	await close_dialog(u);d=dialog(u,"ear")
	if not ck(actu(d,"rest:8") and not Pair.inspect(ui.profile).slots.has("ear"),"remove ordinary second earring and preserve UID8"):finish();return
	await close_dialog(u)
	var baseline=model(ui.profile);var speed=int(baseline.units.hero1.spd);var raw=hurt(baseline);var xp_before=Experience.capture(ui.profile,ui.book)
	var pg=open_socket();var gold0=int(ui.profile.gold)
	if not ck(pg!=null and choose(pg,ring) and perform(pg,pg.drill_button) and perform(pg,pg.open_button) and pick_original(pg,"8001016") and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button),"actual #7 buys initial original drill and original +50 speed gem; no direct save edits"):finish();return
	if not ck(choose(pg,ring) and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and pick_original(pg,"8001010"),"actual second normal drill and correct original 5% XP gem selection"):finish();return
	pg.second_slot.pressed.emit()
	if not ck(pg.selected_hole==2 and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and State.record(ui.profile,ring).socket.gem2=="8001010","second ring hole receives real 5% experience, separate from original speed gem"):finish();return
	if not ck(choose(pg,ear) and perform(pg,pg.drill2_button) and perform(pg,pg.open2_button) and pick_original(pg,"8001007"),"real +9 earring #4 preserves its original +250 mana while opening second hole"):finish();return
	pg.second_slot.pressed.emit()
	if not ck(pg.selected_hole==2 and perform(pg,pg.gem_button) and perform(pg,pg.inlay_button) and State.record(ui.profile,ear).socket.gem=="8001019" and State.record(ui.profile,ear).socket.gem2=="8001007" and click("返回人物背包"),"ear-only native 2% reduction in second hole, first hole unchanged"):finish();return
	var spent=gold0-int(ui.profile.gold);var primary=model(ui.profile);var vec=stats(primary.units.hero1);var hit=hurt(primary);var main_xp=Experience.capture(ui.profile,ui.book)
	if not ck(vec[4]==speed+50 and raw==1000 and hit==980 and main_xp.raw_percent==xp_before.raw_percent+5 and spent==50+2*76+3*24,"real primary effects and all 274 silver spent once per source-material purchase"):finish();return
	u=bag();u.show_purchase(ring);u.clear_wear.pressed.emit();d=dialog(u,"ring")
	if not ck(actu(d,"marked:"+ring) and Pair.inspect(ui.profile).slots.get("ring","")=="7","same +9 original ring moves into native secondary with two original materials"):finish();return
	await close_dialog(u);u.show_purchase(ear);u.clear_wear.pressed.emit();d=dialog(u,"ear")
	if not ck(actu(d,"marked:"+ear) and Pair.inspect(ui.profile).slots.get("ear","")=="4","same +9 original earring with two gems moves into secondary"):finish();return
	await close_dialog(u);var q=ui.profile;var held=Pair.inspect(q)
	if not ck(held.pieces["7"].mark.socket.gem=="8001016" and held.pieces["7"].mark.socket.gem2=="8001010" and held.pieces["6"].mark.socket.gem==State.MANA_GEM and not held.pieces["8"].has("mark") and Gear.worn(q,"ring")=="" and Gear.worn(q,"ear")=="","two other same-slot objects unaffected; neither real pair counted twice"):finish();return
	var invalid=q.duplicate(true);invalid[Pair.KEY].pieces["7"].mark.socket.gem="8001007"
	if not ck(Pair.inspect(invalid).is_empty() and not Experience.capture(invalid,ui.book,true).ok,"per-slot mismatch rejects ear reduction on a ring before any reward"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"actual cold encounter with both worn secondary items"):finish();return
	var after=ui.sim.units.hero1;var receipt=after.get(Experience.KEY,{});var hits=0
	for row in receipt.get("items",[]):
		if row.id==ring and row.slot=="ring_2" and row.uid==7 and row.gems==[{"hole":2,"stone":"8001010","percent":5}]:hits+=1
	if not ck(stats(after)==vec and hurt(model(ui.profile))==980 and after.socket_reduce_pct==2 and receipt.raw_percent==main_xp.raw_percent and hits==1 and not ui.sim.units.hero2.has(Experience.KEY),"same speed/MP/damage/XP as primary: actual ring_2/#7/hole 2 receipt exactly once, never companion"):finish();return
	var old=ui.profile.duplicate(true);var step=int(ui.book.values.level_xp);var base=int(ui.book.values.reward_xp);var pct=int(receipt.raw_percent)
	if not ck(await auto_win() and disk().profile.wins==25 and click("返回地图"),"actual 25th win, returns to map"):finish();return
	var next=disk().profile;var got=(int(next.level)-int(old.level))*step+int(next.xp)-int(old.xp)
	var computed=Experience.compute(base,pct,receipt.cap,receipt.rounding)
	if not ck(computed.ok and got==base+computed.bonus and int(next.gold)==int(old.gold)+int(ui.book.values.reward_gold) and Pair.inspect(next).slots=={"ring":"7","ear":"4"},"actual persisted hero-only reward incl 5% extra source slot; ordinary silver unchanged"):finish();return
	measures={"wins":int(next.wins),"spent":spent,"first_only_five_stats":vec,"speed_before":speed,"normal_hit_before":raw,"normal_hit_after":hit,"ordinary_personal_xp_base":base,"ordinary_personal_xp_paid":got,"all_xp_gems_percent":pct,"new_xp_gem_percent":5,"ring_uid":7,"ear_uid":4};finish()
