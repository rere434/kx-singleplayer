extends "res://tests/paired_high_set_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("PAIRED_SAME_TYPE_DONOR ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func pick_uid(pg,main:String,ref:String)->bool:
	var i=pg.ids.find(main);var j=pg.donor_keys.find(ref)
	if i<1 or j<1:return false
	pg.main_pick.select(i);pg.main_pick.item_selected.emit(i);pg.donor_pick.select(j);pg.donor_pick.item_selected.emit(j)
	return pg.main_id==main and pg.donor_id==ref
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800);var id="150030"
	if not ck(h.get_file().begins_with("kx-paired-same-donor-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated saved genuine completed M71 only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var original=Pair.inspect(p);var highuid=original.get("slots",{}).get("ear","");var initial=int(p.gold)
	if not ck(p.wins==29 and original.pieces.get(highuid,{}).get("mark",{}).get("rank",0)==14 and not p.inventory.has(id) and State.record(p,id).is_empty(),"actual former 29 victories; former donors do not block new same-type item UIDs"):finish();return
	var local="user://rules.local.json";var file=FileAccess.open(local,FileAccess.WRITE);file.store_string('{"reward_gold":35000}');file.close()
	if not ck(await start_host() and int(ui.book.values.reward_gold)==35000 and await duel() and int(disk().profile.gold)==initial+35000 and disk().profile.wins==30,"one isolated actual victory for 35000 test silver, no injected equipment"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(local))
	if not ck(await reload_host() and int(ui.book.values.reward_gold)==72 and open_bag(),"restore normal rewards before any equipment transaction"):finish();return
	var u=bag();var d=dialog(u,"ear")
	if not ck(actu(d,"rest:"+highuid) and not Pair.inspect(ui.profile).slots.has("ear"),"previous genuine +14 stored intact, not offered for this promotion"):finish();return
	await close_dialog(u);var preshop=int(ui.profile.gold)
	if not ck(click("饰品铺 · 单机试营业"),"actual normal shop"):finish();return
	var sg
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "shelf_buttons" in n:sg=n;break
	if not ck(sg!=null and buy_id(sg,id) and buy_id(sg,id) and ui.profile.inventory[id]==2 and int(ui.profile.gold)==preshop-2*int(sg.system.price(id)),"buy two actual exactly identical earrings, no upgrade to change their type IDs"):finish();return
	sg.back.pressed.emit();var add=open_add();var pre=int(ui.profile.gold)
	if not ck(add!=null and to_twelve(add,id) and int(ui.profile.gold)==pre-15000 and click("返回人物背包"),"first identical earring +12 via two actual full-price +11 packs"):finish();return
	var one=State.record(ui.profile,id).duplicate(true);var k=str(int(one.uid));var ref="stored:"+k
	u=bag();d=dialog(u,"ear")
	if not ck(actu(d,"marked:"+id) and Pair.inspect(ui.profile).slots.ear==k and ui.profile.inventory[id]==1 and State.record(ui.profile,id).is_empty(),"first purchased +12 physical earring rests in the second site while the other is ordinary and separate"):finish();return
	await close_dialog(u);add=open_add()
	if not ck(add!=null and to_twelve(add,id) and int(ui.profile.gold)==pre-30000 and click("返回人物背包"),"second separate actual earring +12; four full-price packs consumed, no clones"):finish();return
	var two=State.record(ui.profile,id).duplicate(true);var high=high_open()
	if not ck(high!=null and two.uid!=one.uid and high.system.preview(ui.profile,"fuse",id,ref).code=="worn" and high.system.preview(ui.profile,"fuse",id,id).code=="type" and click("返回人物背包"),"cannot consume a worn twin or choose the primary UID as its own donor"):finish();return
	u=bag();d=dialog(u,"ear");if not ck(actu(d,"rest:"+k),"owner explicitly unwears donor to its own storage slot"):finish();return
	await close_dialog(u);high=high_open()
	if not ck(pick_uid(high,id,ref) and high.system.preview(ui.profile,"fuse",id,ref).ok,"actual GUI can select two identical type IDs by their different physical numbers"):finish();return
	var quote=high.system.preview(ui.profile,"fuse",id,ref);var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(quote.uid==two.uid and quote.donor_uid==one.uid and quote.main==quote.donor and quote.fee==168 and quote.message.contains("#"+k),"preview tells exactly which physical UID will be consumed at which price"):finish();return
	high.fuse_btn.pressed.emit();high.cancel.pressed.emit()
	if not ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel writes no money, items or receipts"):finish();return
	high.fuse_btn.pressed.emit();var writer=high.persist_profile;var ticket=high.token;high.persist_profile=func(_c):return {"ok":false}
	high.confirm.pressed.emit();high.persist_profile=writer
	if not ck(raw==FileAccess.get_file_as_bytes(SLOT) and not high.system.commit(ui.profile,ticket,writer).ok,"failed save and replay leave both identical pieces exactly as before"):finish();return
	var money=int(ui.profile.gold)
	if not ck(attempt(high,false) and int(ui.profile.gold)==money-168 and same_native(Pair.inspect(ui.profile).pieces[k].mark,one) and int(State.record(ui.profile,id).uid)==int(two.uid) and ui.profile.inventory[id]==1 and State.record(ui.profile,id).advanced_add.failures==1,"unsuccessful attempt only charges its receipt; actual donor and main both remain, with prayer progress on main alone"):finish();return
	if not ck(action(high,high.clear_btn) and int(ui.profile.gold)==money-168-54 and high.system.preview(ui.profile,"fuse",id,ref).chance_bp==3200,"pay genuine 54 local silver to clear; actual raw +2% earned prayer kept"):finish();return
	if not ck(attempt(high,true),"real successful confirmed promotion from second-slot storage"):finish();return
	var final=State.record(disk().profile,id);var live=Pair.inspect(disk().profile)
	if not ck(final.rank==13 and final.uid==two.uid and final.advanced_add.promotion.donor_id==id and final.advanced_add.promotion.donor_uid==one.uid and not live.pieces.has(k) and not live.is_empty() and ui.profile.inventory[id]==1 and int(ui.profile.gold)==money-168-54-168 and int(live.pieces[highuid].mark.rank)==14,"only donor UID retired; original primary type and inventory quantity kept, earlier unrelated +14 undisturbed"):finish();return
	if not ck(click("返回人物背包") and select_bag(id) and not bag().wear.disabled,"actual newly promoted original standard earring wearable"):finish();return
	bag().wear.pressed.emit()
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and ui.sim.units.hero1.high_add_set_proof.get(13,{}).get("count",0)==1 and await auto_win() and click("返回地图") and disk().profile.wins==31,"cold 31st genuine win with original +13 on survivor alone; donor never reappears"):finish();return
	measures={"wins":31,"ordinary_reward":72,"qa_reward_once":35000,"source_type":id,"main_uid":two.uid,"consumed_uid":one.uid,"failed_fee":168,"clear_fee":54,"success_fee":168,"packs_silver":30000,"remaining_normal_quantity":disk().profile.inventory[id]};finish()
