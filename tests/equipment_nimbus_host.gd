extends "res://tests/equipment_seal_host.gd"
const Nimbus=preload("res://game/equipment_nimbus_smith.gd")
const NimbusSource=preload("res://game/equipment_nimbus_source.gd")
const Socket=preload("res://game/socket_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_NIMBUS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func nimbus_page_open():
	if not click("装备灵气 · 融合"):return null
	return ui.body.find_child("EquipmentNimbus",true,false)
func pick_pair(pg,id:String,donor:String)->bool:
	var i=pg.ids.find(id);var d=pg.ids.find(donor)
	if i<1 or d<1:return false
	pg.main_pick.select(i);pg.main_pick.item_selected.emit(i)
	pg.donor_pick.select(d);pg.donor_pick.item_selected.emit(d)
	return pg.main_id==id and pg.donor_id==donor
func do_fuse(pg)->bool:
	if pg.fuse.disabled:return false
	pg.fuse.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit()
	return pg.status.text.begins_with("已保存")
func clone_socket(s,p:Dictionary,op:String,id:String="")->bool:
	var q=s.quote(p,op,id);return q.ok and s.commit(p,q.token,func(_p):return {"ok":true}).ok
func no_charm_gems(id:String):
	var p=ui.profile.duplicate(true);var socket=p[State.KEY].pieces[id].socket;socket.gem=""
	if int(socket.holes)==2:socket.gem2=""
	return model(p).units.hero1
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-nimbus-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated M45 complete verified checkpoint copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var base="110010";var id="110011";var dest="110021"
	if not ck(int(old.wins)==17 and int(old.gold)==2843 and int(old.inventory[base])==17 and old.pets.has("fixture_seal_413200") and State.record(old,"133082").uid==1 and not State.record(old,"133082").has("seal"),"exact genuine predecessor rewarded 17 white charms; no grant to ordinary gear"):finish();return
	if not ck(await start_host() and open_bag(),"real cold host from M45, ordinary progression unchanged"):finish();return
	var pg=open_smith()
	for i in range(4):
		if not ck(mend(pg,base,id),"four genuine white-stone purchases and quality advancements "+str(i+1)):finish();return
	if not ck(int(ui.profile.inventory[id])==4 and int(ui.profile.inventory[base])==13 and int(ui.profile.gold)==2627 and State.record(ui.profile,id).is_empty() and click("返回人物背包"),"actual four ordinary same-ID good-grade physical copies, paid four 54 silver stones"):finish();return
	if not ck(select_bag(id) and not bag().wear.disabled,"true main accessory available and equip"):finish();return
	bag().wear.pressed.emit()
	var before=model(ui.profile).units.hero1.duplicate(true);var money=int(ui.profile.gold)
	pg=nimbus_page_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.art.diagnostics.Amalgamation_NimbusFuseBG.loaded and pick_pair(pg,id,id) and not pg.fuse.disabled,"exact original nimbus DDS loaded; rule table and real same-ID spare enabled"):finish();return
	var q=pg.system.preview(ui.profile,id,id,1)
	ck(q.ok and q.gain==1 and q.after==1 and q.holes==0 and not pg.system.preview(ui.profile,id,id,4).ok and not pg.system.preview(ui.profile,id,"121071",1).ok,"native +1 good grade, cannot consume main or wrong type")
	var lock=ui.profile.duplicate(true);lock.bound_items={id:true}
	ck(not pg.system.preview(lock,id,id,1).ok,"bound source is refused")
	var bytes=FileAccess.get_file_as_bytes(SLOT);pg.fuse.pressed.emit()
	ck(pg.confirm.visible and pg.system.pending.q.after==1 and bytes==FileAccess.get_file_as_bytes(SLOT),"real original panel preview has no side effect")
	pg.reject.pressed.emit();ck(bytes==FileAccess.get_file_as_bytes(SLOT),"canceled donor untouched")
	pg.fuse.pressed.emit();var writer=pg.persist_profile;var token=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(bytes==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,token,writer).ok,"failed writer and replay preserve physical auxiliary")
	if not ck(do_fuse(pg),"actual fusion of true ordinary spare"):finish();return
	var piece=State.record(disk().profile,id);var uid=int(piece.uid)
	if not ck(uid==4 and piece.nimbus.points==1 and piece.nimbus.opened_mask==0 and not piece.has("socket") and int(ui.profile.inventory[id])==3 and int(ui.profile.gold)==money and ui.profile.equipped==id and State.protected_id(ui.profile,id) and not State.pure_wear(ui.profile,id),"real one point, same selected main and exactly one true spare consumed; no made-up silver, no fake socket"):finish();return
	ck(model(ui.profile).units.hero1.max_mp==before.max_mp and model(ui.profile).units.hero1.spd==before.spd,"partial nimbus alone gives no made-up attributes")
	# Real direct tool source on a detached, clearly controlled copy only.
	var clone=ui.profile.duplicate(true);var ss=Socket.new()
	ck(ss.setup(external,ui.book.socket_source) and clone_socket(ss,clone,"buy_drill") and clone_socket(ss,clone,"open",id) and State.record(clone,id).nimbus.points==6001 and State.record(clone,id).socket.spirit==6000 and clone_socket(ss,clone,"buy_drill2") and clone_socket(ss,clone,"open2",id) and State.record(clone,id).nimbus.points==18000 and State.record(clone,id).socket.spirit==24000 and State.record(ui.profile,id).nimbus.points==1,"detached direct-tool compatibility, old proof and actual cumulative spirit distinct")
	# The hundreds/thousands of donor grind is not simulated as naturally earned.
	# Test-only boundary fixture values are clearly marked here; donor copies,
	# the two gems, real money and both next UI transactions are genuine.
	ui.profile[State.KEY].pieces[id].nimbus.points=5999;ui.save();pg.refresh(true)
	if not ck(do_fuse(pg) and State.record(ui.profile,id).nimbus.points==6000 and State.record(ui.profile,id).nimbus.opened_mask==1 and State.record(ui.profile,id).socket.holes==1 and State.record(ui.profile,id).socket.gem=="" and int(ui.profile.inventory[id])==2,"controlled 5999 threshold plus actual owned donor opens real first slot, no drill consumed"):finish();return
	if not ck(click("返回人物背包"),"return to bag"):finish();return
	var sp=open_socket()
	if not ck(sp!=null and choose(sp,id) and set_gem(sp,"8001019") and perform(sp,sp.gem_button) and perform(sp,sp.inlay_button) and State.record(ui.profile,id).socket.gem=="8001019","actual original mana gem purchased and inserted into nimbus-opened first slot"):finish();return
	if not ck(click("返回人物背包"),"return from original gem panel"):finish();return
	pg=nimbus_page_open()
	if not ck(pg!=null and pick_pair(pg,id,id),"actual one-hole nimbus panel with real first gem"):finish();return
	ui.profile[State.KEY].pieces[id].nimbus.points=17999;ui.save();pg.refresh(true)
	if not ck(do_fuse(pg) and State.record(ui.profile,id).nimbus.points==18000 and State.record(ui.profile,id).nimbus.opened_mask==3 and State.record(ui.profile,id).socket.holes==2 and State.record(ui.profile,id).socket.spirit==24000 and State.record(ui.profile,id).socket.gem=="8001019" and State.record(ui.profile,id).socket.gem2=="" and int(ui.profile.inventory[id])==1,"controlled 17999 plus actual last donor opens second slot, keeps first gem; separate old 24000 proof"):finish();return
	ck(not pg.system.preview(ui.profile,id,id,1).ok and not ui.profile.inventory.has(State.DRILL) and not ui.profile.inventory.has(State.DRILL2),"two-slot limit and no hidden consumption of drill path")
	if not ck(click("返回人物背包"),"return for second gem"):finish();return
	sp=open_socket()
	if not ck(sp!=null and choose(sp,id) and set_gem(sp,"8001016"),"actual second raw speed gem available"):finish();return
	sp.select_hole(2)
	if not ck(perform(sp,sp.gem_button) and perform(sp,sp.inlay_button) and State.record(ui.profile,id).socket.gem2=="8001016","actual second stone consumed into different physical slot"):finish();return
	var enhanced=model(ui.profile).units.hero1;var naked=no_charm_gems(id)
	ck(enhanced.max_mp==naked.max_mp+250 and enhanced.spd==naked.spd+50,"real simulator mana and speed from two native gems after nimbus route, no separate spirit stat")
	if not ck(click("返回人物背包"),"return to forge"):finish();return
	var forge_page=open_forge()
	if not ck(forge_page!=null and select_id(forge_page,id) and not forge_page.upgrade.disabled,"real grade-preserving ordinary level path"):finish();return
	forge_page.upgrade.pressed.emit();forge_page.confirm.pressed.emit()
	var mark=State.record(disk().profile,dest)
	if not ck(forge_page.latest==dest and mark.uid==uid and mark.nimbus.points==18000 and mark.nimbus.opened_mask==3 and mark.socket.gem=="8001019" and mark.socket.gem2=="8001016","actual level upgrade preserves original nimbus and both gems on UID"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle with upgraded nimbus gear"):finish();return
	var plain=no_charm_gems(dest);var hero=ui.sim.units.hero1
	if not ck(hero.max_mp==plain.max_mp+250 and hero.spd==plain.spd+50 and await auto_win() and click("返回地图"),"real cold battle two independently effective native gems and actual ordinary victory"):finish();return
	measures={"real_normal_donation_points":1,"controlled_threshold_inputs":[5999,17999],"actual_donors_consumed":3,"source_values":[1,5,20,200],"point_total":18000,"old_tool_proof":24000,"uid":uid,"from":id,"to":dest,"mana_gain":250,"speed_gain":50,"wins":ui.profile.wins,"predecessor_real_wins":17}
	finish()
