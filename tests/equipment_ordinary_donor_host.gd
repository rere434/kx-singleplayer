extends "res://tests/equipment_high_add_host.gd"
const Donor=preload("res://game/addition_donor.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_ORDINARY_DONOR_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func pair(pg,main:String,aux:String)->bool:
	pg.clear()
	if not select_tier(pg,0) or not choose(pg,main):return false
	var i=pg.ids.find(aux)
	if i<0:return false
	pg.page=i/40;pg.refresh()
	if pg.cells[i%40].disabled:return false
	pg.cells[i%40].pressed.emit();return pg.chosen==main and pg.donor==aux
func without_progress(m:Dictionary)->Dictionary:
	var n=m.duplicate(true);n.erase("rank");n.erase("points");return n
func stone(pg,id:String,rank:int)->bool:
	if not select_tier(pg,rank) or not choose(pg,id) or not buy_open_tier(pg,rank) or pg.add_button.disabled:return false
	pg.add_button.pressed.emit();pg.confirm.pressed.emit()
	return pg.status.text.begins_with("已保存") and not ui.profile.inventory.has(State.STONE)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-donor-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated exact M53 actual checkpoint only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var main="110023";var aux="110010";var aux2="110011";var wrist="121072";var weapon="431123"
	if "--resume-final" in OS.get_cmdline_user_args():
		if not ck(int(old.wins)==25 and int(old.gold)==1087 and int(old.inventory[aux])==19 and not old.inventory.has(aux2) and State.record(old,main).uid==4 and State.record(old,main).rank==2 and State.record(old,main).points==60,"resume saved actual M55 transactions, no new edits"):finish();return
		if not ck(await start_host(),"real cold host from actual completed donation"):finish();return
		await cold_proof(main,wrist,weapon);return

	if not ck(int(old.wins)==25 and int(old.gold)==1305 and int(old.inventory[aux])==21 and State.record(old,main).uid==4 and State.record(old,main).rank==1 and State.record(old,aux).uid==6 and old.equipped==main,"actual earned 25 wins, source rich main and 21 rewards, previous real +1 donor, no grants"):finish();return
	if not ck(await start_host() and open_bag(),"real host on previous genuine save"):finish();return
	var pg=open_add()
	if not ck(pg!=null and pg.art.diagnostics.Equip_SuperadditionBG.loaded and pg.art.diagnostics.Pack_BG.loaded and pair(pg,main,aux) and pg.system.donor_source.current(external,true),"native ordinary two slots and current 8 verified original source hints"):finish();return
	var q=pg.system.preview(ui.profile,"donor",main,0,aux)
	if not ck(q.ok and q.points_added==20 and q.piece.rank==1 and q.piece.points==20 and q.fee==0 and pg.add_button.disabled==false and not pg.buy_button.visible and pg.detail.text.contains("永久消耗"),"actual original same-type +1 cumulative transfer 20, no extra fee default and explicit material confirmation"):finish();return
	var orig=State.record(ui.profile,main).duplicate(true);var d=State.record(ui.profile,aux).duplicate(true)
	var p=ui.profile.duplicate(true);p.equipped=aux
	ck(pg.system.preview(p,"donor",main,0,aux).code=="worn","don't consume currently worn donor")
	p=ui.profile.duplicate(true);p[State.KEY].pieces[aux].binding=State.record(ui.profile,wrist).binding.duplicate(true)
	ck(pg.system.preview(p,"donor",main,0,aux).code=="protected","actual binding refusal")
	for k in ["dragon","socket","nimbus","soul","refine"]:
		p=ui.profile.duplicate(true);p[State.KEY].pieces[aux][k]=orig[k].duplicate(true)
		if k=="nimbus":p[State.KEY].pieces[aux].socket=orig.socket.duplicate(true)
		ck(pg.system.preview(p,"donor",main,0,aux).code=="protected","protect existing "+k+" investment")
	p=ui.profile.duplicate(true);p[State.KEY].pieces[aux].wear=State.wear_cap(pg.system.facts.row(aux))
	ck(pg.system.preview(p,"donor",main,0,aux).code=="donor","native fully damaged donor refusal")
	ck(pg.system.preview(ui.profile,"donor",main,0,main).code=="type" and pg.system.preview(ui.profile,"donor",main,0,"111010").code=="type","different type and same-id reject")
	p=ui.profile.duplicate(true);p[State.KEY].pieces.erase(aux)
	ck(pg.system.preview(p,"donor",main,0,aux).code=="donor_empty","actual raw no-contribution item cannot be wasted")
	var bytes=FileAccess.get_file_as_bytes(SLOT);pg.add_button.pressed.emit();ck(pg.confirm.visible and pg.confirm.text=="确认消耗副件" and bytes==FileAccess.get_file_as_bytes(SLOT),"actual confirmation no mutation")
	pg.cancel.pressed.emit();ck(bytes==FileAccess.get_file_as_bytes(SLOT),"cancel preserves everything")
	pg.add_button.pressed.emit();var writer=pg.persist_profile;var stale=pg.token;pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit()
	pg.persist_profile=writer
	ck(bytes==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"failed writer and stale repeat no material loss")
	if not ck(action(pg,pg.add_button) and pg.donor=="" and int(ui.profile.gold)==1305 and int(ui.profile.inventory[aux])==20 and State.record(ui.profile,aux).is_empty(),"actual first donor consumed precisely one marked physical item, 20 identical ordinary copies left"):finish();return
	var first=State.record(disk().profile,main).duplicate(true)
	if not ck(first.uid==4 and first.rank==1 and first.points==20 and same_native(without_progress(first),without_progress(orig)),"actual main original independent features retained exactly, partial progress saved"):finish();return
	if not ck(click("返回人物背包"),"return to create second real donor"):finish();return
	var smith=open_smith()
	if not ck(smith!=null and mend(smith,aux,aux2) and ui.profile.inventory[aux]==19 and ui.profile.inventory[aux2]==1 and int(ui.profile.gold)==1251 and click("返回人物背包"),"real same-type grade1 item obtained from normal reward and 54 silver quality step"):finish();return
	pg=open_add()
	if not ck(pg!=null and stone(pg,aux2,2) and stone(pg,aux2,1) and int(ui.profile.gold)==1087 and State.record(ui.profile,aux2).rank==2 and State.record(ui.profile,aux2).points==20,"actual native +2 pack 60 and +1 pack20 applied; independent second donor cumulative80"):finish();return
	if not ck(pair(pg,main,aux2),"select second actual distinct donor through existing two slot UI"):finish();return
	q=pg.system.preview(ui.profile,"donor",main,0,aux2)
	var historical=pg.system.policy.duplicate(true);historical.donor_historical_rank_limit=true
	ck(Donor.preview(ui.profile,main,aux2,historical,pg.system.facts).code=="historical_rank","explicit optional old donor rank limit, not the current default")
	var cfg=pg.system.policy.duplicate(true);cfg.max_rank=2
	ck(q.ok and q.points_added==80 and q.piece.rank==2 and q.piece.points==60 and Donor.preview(ui.profile,main,aux2,cfg,pg.system.facts).code=="cap","native full cumulative plus partial; configured lower cap would refuse overflow, not waste physical donor")
	var baseline=model(ui.profile).units.hero1.duplicate(true);var second_uid=State.record(ui.profile,aux2).uid
	if not ck(action(pg,pg.add_button) and not ui.profile.inventory.has(aux2) and State.record(ui.profile,aux2).is_empty() and int(ui.profile.gold)==1087,"actual second grade1 donor consumed, no residual copy or extra fee"):finish();return
	var final_piece=State.record(disk().profile,main).duplicate(true);var after=model(ui.profile).units.hero1
	if not ck(final_piece.uid==4 and final_piece.uid!=second_uid and final_piece.rank==2 and final_piece.points==60 and same_native(without_progress(final_piece),without_progress(orig)) and after.max_mp>baseline.max_mp,"real same marked main rank2, all other features untouched, actual combat mana rises"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host(),"cold actual host after persisted donor transactions"):finish();return
	await cold_proof(main,wrist,weapon)
func cold_proof(main:String,wrist:String,weapon:String):
	var prior=ui.profile.duplicate(true);prior[State.KEY].pieces[main].rank=1;prior[State.KEY].pieces[main].points=20
	# The real enter gate restores all lazy source proofs (notably the actual
	# right hand, higher dragon, refinement and attachment). Compare profiles
	# against that very same book, not a pre-gate model with incomplete proofs.
	if not ck(click("进入斗法"),"real battle enters after cold load"):finish();return
	var expected=model(ui.profile).units.hero1.duplicate(true);var base=model(prior).units.hero1.duplicate(true)
	var live=ui.sim.units.hero1
	print("M55_COLD_VALUES ",JSON.stringify({"expected_mp":expected.max_mp,"rank1_mp":base.max_mp,"live_mp":live.max_mp,"weapon_damage":live.get("socket_weapon_damage",-1),"weapon":State.record(ui.profile,weapon).rank,"wrist":State.record(ui.profile,wrist).dragon.rank,"main":State.record(ui.profile,main).rank,"points":State.record(ui.profile,main).points}))
	if not ck(live.max_mp==expected.max_mp and live.max_mp>base.max_mp and live.socket_weapon_damage==250 and State.record(ui.profile,wrist).dragon.rank==14 and State.record(ui.profile,weapon).rank==12 and State.record(ui.profile,main).rank==2 and State.record(ui.profile,main).points==60,"cold actual battle exact raised MP and previous high gear untouched"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==26,"actual next ordinary victory"):finish();return
	measures={"before_wins":25,"wins":ui.profile.wins,"main_uid":State.record(ui.profile,main).uid,"rank":2,"points":60,"first_points":20,"second_points":80,"ordinary_same_id_left_before_victory":19,"donor1_uid":6,"native_material_silver":120+44,"local_single_fee":0,"actual_mana_before":base.max_mp,"actual_mana_after":live.max_mp,"old_weapon_socket_damage":250,"gold":ui.profile.gold}
	finish()
