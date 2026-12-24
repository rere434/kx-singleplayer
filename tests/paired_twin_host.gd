extends "res://tests/paired_marked_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_TWIN_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var home=OS.get_environment("HOME");root.size=Vector2i(1280,800)
	if not ck(home.get_file().begins_with("kx-paired-twin-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual 23-win transfer slot only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var p=disk().profile;var id="140030";var original=State.record(p,"141044").duplicate(true);var money=int(p.gold)
	if not ck(p.wins==23 and money>7100 and State.record(p,id).uid==6 and State.record(p,id).rank==0 and Pair.inspect(p).pieces["7"].id==id and Pair.inspect(p).slots.get("ring","")=="" and original.uid==5 and original.rank==9 and original.has("soul"),"already paid-for two identical original #6 and #7, independent of +9 bound #5; no testing grants"):finish();return
	if not ck(await start_host() and open_bag(),"real original equipment screen"):finish();return
	var u=bag();var ap=open_add()
	if not ck(ap!=null and Ordinary.config().tier_prices["9"]==3500 and stone(ap,id,9) and int(ui.profile.gold)==money-3500 and State.record(ui.profile,id).uid==6 and State.record(ui.profile,id).rank==9 and click("返回人物背包"),"first same-ID item #6 consumes actual 3500 silver +9 package"):finish();return
	var socket=open_socket()
	if not ck(socket!=null and choose(socket,id) and perform(socket,socket.drill_button) and perform(socket,socket.open_button) and choose(socket,id) and perform(socket,socket.gem_button) and perform(socket,socket.inlay_button) and State.record(ui.profile,id).socket.gem==State.MANA_GEM and click("返回人物背包"),"first same-ID item #6 alone purchases and receives the true mana gem/hole"):finish();return
	var pg=attach_open()
	if not ck(pg!=null and pick_attach(pg,id,State.SOUL_BASIC) and action(pg,pg.buy_btn) and action(pg,pg.roll_btn) and State.record(ui.profile,id).has("soul") and click("返回人物背包"),"first same-ID item alone receives original weighted paid affix"):finish();return
	u=bag();var d=dialog(u,"ring");var first=State.record(ui.profile,id).duplicate(true)
	if not ck(actu(d,"swap:7") and Pair.inspect(ui.profile).pieces["6"].mark.uid==6 and State.record(ui.profile,id).uid==7 and State.record(ui.profile,id).rank==0 and not State.record(ui.profile,id).has("soul") and not State.record(ui.profile,id).has("socket") and int(ui.profile.inventory[id])==1,"explicit atomic identity exchange: #6 now in reserve with its own hole and affix; ordinary #7 is independently addressable for upgrading"):finish();return
	await close_dialog(u);ap=open_add();var before_second=int(ui.profile.gold)
	if not ck(ap!=null and stone(ap,id,9) and int(ui.profile.gold)==before_second-3500 and State.record(ui.profile,id).uid==7 and State.record(ui.profile,id).rank==9 and not State.record(ui.profile,id).has("socket") and click("返回人物背包"),"separate second #7 also buys actual 3500 silver original +9, never copies first gem"):finish();return
	u=bag();u.show_purchase(id);u.wear.pressed.emit();var single=stats(model(ui.profile).units.hero1)
	d=dialog(u,"ring")
	if not ck(actu(d,"wear:6") and Pair.inspect(ui.profile).slots.ring=="6" and Gear.worn(ui.profile,"ring")==id and State.record(ui.profile,id).uid==7 and State.record(ui.profile,id).rank==9 and same_native(Pair.inspect(ui.profile).pieces["6"].mark,first),"two actual +9 rings with identical type ID; original UID7 in first, original UID6 in second"):finish();return
	var twins=stats(model(ui.profile).units.hero1);var affix=first.soul;var soul_mp=0
	for a in affix.attrs:
		if a.stat=="mp":soul_mp+=int(a.value)
	if not ck(twins[2]>single[2] and twins[1]-single[1]==250+soul_mp and same_native(State.record(ui.profile,"141044"),original),"only #6 adds one real +250 gem and its own accepted affix; original #5 never changed"):finish();return
	await close_dialog(u)
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and stats(ui.sim.units.hero1)==twins and await auto_win() and click("返回地图") and disk().profile.wins==24 and open_bag(),"actual 24th victory after cold load with two independent +9 physical twins"):finish();return
	u=bag();d=dialog(u,"ring");var due=Pair.prepare(ui.profile,ui.book,"repair","","6");var old=State.record(ui.profile,id).duplicate(true)
	if not ck(due.ok and actu(d,"repair:6") and same_native(State.record(ui.profile,id),old) and int(Pair.inspect(ui.profile).pieces["6"].mark.wear)==0 and Pair.inspect(ui.profile).pieces["6"].mark.socket.get("gem")==State.MANA_GEM and due.payment.cost>0,"one paid secondary repair, no heal/gem/affix spill to same-ID primary"):finish();return
	measures={"wins":24,"same_item_id":id,"uids":[7,6],"both_ranks":[9,9],"only_gem_owner":6,"only_soul_owner":6,"native_addition_packages_silver":7000,"repair_charge":due.payment.cost,"single_stats":single,"double_stats":twins};finish()
