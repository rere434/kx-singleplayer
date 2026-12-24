extends "res://tests/direct_spirit_egg_host.gd"
const BRIDGE_PRICES={"10100110":2,"10200110":2,"10401800":3}
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("BRIDGED_SPIRIT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-bridged-eggs-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(seed) and not FileAccess.file_exists(SLOT),"isolated copy of real ten-wins save"):done();return
	var initial=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var before=FileAccess.get_sha256(seed)
	if not ck(initial.wins==10 and initial.pets.size()==16 and DirectWallet.ledger(initial).balance==48 and not initial.has(Packs.DIRECT_KEY),"real prior spending-independent currency and hatches"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100});write_opt(Hatch.OVER,{"seconds":1})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and click("捕兽与出征") and click("孵化所"),"actual player hatch UI cold entry"):done();return
	var panel=await hatch_view();panel.spirit_btn.pressed.emit();await process_frame
	var w=panel.direct_popup;var remaining=48;var units=[]
	if not ck(is_instance_valid(w) and w.selection.item_count>=9 and Packs.DIRECT_BRIDGED.all(func(e):return w.model.direct_rows.has(e)),"six original reserve + three explicit playable bridges"):done();return
	for e in Packs.DIRECT_BRIDGED:
		if not ck(choose_direct(w,e) and w.quote.price==BRIDGE_PRICES[e],"source price and original face "+e):done();return
		w.confirm.pressed.emit();await process_frame;remaining-=int(BRIDGE_PRICES[e])
		if not ck(disk().profile.inventory.get(e)==1 and DirectWallet.ledger(disk().profile).balance==remaining,"real paid purchase "+e):done();return
	w.close_btn.pressed.emit();await process_frame
	for e in Packs.DIRECT_BRIDGED:
		panel=await hatch_view()
		if not ck(panel!=null and choose_hatch(panel,e) and panel.face.texture!=null,"actual icon with paid held option "+e):done();return
		panel.buy_btn.pressed.emit();var q=panel.quote_data.duplicate(true)
		if not ck(q.price==0 and q.count==1,"no double charge on source-priced purchase "+e):done();return
		panel.confirm_btn.pressed.emit();await process_frame
		var job=ui.profile.egg_hatch.job.duplicate(true)
		if not ck(not job.is_empty() and job.held and job.pet.type_id==Packs.EGGS[e].type,"paid egg consumed for original species "+e):done();return
		var end=Time.get_ticks_msec()+7000
		while panel.service.remaining()>0 and Time.get_ticks_msec()<end:await process_frame
		panel.refresh();panel.claim_btn.pressed.emit();await process_frame
		var p=ui.profile.pets.get(job.id,{})
		if not ck(not p.is_empty() and p.birth6.uid==job.pet.birth6.uid and ui.book.egg_catalog.combat_pet(p).get("source_appearance")==p.avatar,"real held birth and verified full original body "+e):done();return
		units.append({"key":job.id,"uid":p.birth6.uid,"type":p.type_id,"look":p.avatar})
		if units.size()<3:scan_view(ui.body,"capture_page").select_tab(4);await process_frame
	if not ck(DirectWallet.ledger(disk().profile).balance==41 and disk().profile.gold==initial.gold and disk().profile.pets.size()==19 and not disk().profile.has("local_immortal_office_pack_purchases"),"three direct births do not require purchasing a 50-immortal pack or affect silver"):done();return
	if not ck(click("返回探索") and await reload_world(),"cold purchased and hatched group"):done();return
	var seen=[]
	for row in units:
		if not ck(click("捕兽与出征") and click("出征"),"normal roster tab"):done();return
		var page=scan_view(ui.body,"capture_page")
		for member in page.system.field_party(ui.profile):
			var key=str(member.id)
			if key=="starter":continue
			page.picked_pet=key;page.refresh()
			if not ck(click("召回到储备"),"actual old deployed seat released"):done();return
			if page.btn_recall.text=="仍要召回":click("仍要召回")
		page.picked_pet=row.key;page.refresh()
		if not ck(not page.btn_deploy.disabled and click("让它出征") and ui.profile.pets[row.key].deployed and ui.profile.pets[row.key].birth6.uid==row.uid,"same paid individual selected for true deployment "+row.type):done();return
		if not ck(click("返回探索") and click("进入斗法"),"ordinary battle "+row.type):done();return
		var slot=""
		for k in ["pet1","pet2"]:
			if ui.sim.units.get(k,{}).get("source_pet_id")==row.key:slot=k
		var limit=Time.get_ticks_msec()+10000
		while slot!="" and not ui.stage.loaded.get(slot,false) and Time.get_ticks_msec()<limit:await process_frame
		if not ck(slot!="" and ui.sim.units[slot].source_type==row.type and ui.sim.units[slot].source_appearance==row.look and ui.stage.loaded.get(slot,false) and ui.stage.actors[slot].unit_id==row.look,"paid pet used its actual original loaded battle actor "+row.type):done();return
		var sk=ui.sim.units[slot].skills
		if not ck((sk.is_empty() if row.type=="200110" else "6101360" in sk),"original innate skill only; no free school lesson "+row.type):done();return
		seen.append({"type":row.type,"actor":row.look,"slot":slot,"skills":sk.duplicate()})
		if not ck(click("返回地图") and ui.screen=="world","actual exit without claiming victory or cash"):done();return
	if not ck(disk().profile.wins==10 and DirectWallet.ledger(disk().profile).balance==41 and FileAccess.get_sha256(seed)==before,"three controlled fight entries do not grant invented wins or funds"):done();return
	evidence={"original_paid_total":7,"earned_remaining":41,"actual_actors":seen,"original_uids":units,"roster":19};done()
