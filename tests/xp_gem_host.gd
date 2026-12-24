extends "res://tests/gem_fusion_host.gd"
const XP=preload("res://game/xp_gem_reward.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("XP_GEM_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-xp-gem-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated previous natural M41 host only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var weapon="431013";var robe="133001";var prior=disk().profile
	if not ck(int(prior.wins)==18 and int(prior.gold)==20 and State.record(prior,weapon).uid==1 and State.record(prior,weapon).rank==2 and State.record(prior,weapon).socket.gem=="8001004" and State.record(prior,weapon).socket.gem2=="8001016" and State.record(prior,robe).socket.gem=="8001021" and State.record(prior,robe).uid==2,"exact earned M41 checkpoint, no injected resources"):finish();return
	if not ck(await start_host() and await duel() and open_bag() and int(ui.profile.wins)==19 and int(ui.profile.gold)==92,"one actual ordinary victory buys experience gem before any effect"):finish();return
	var deltas=[]
	var values=[["8001010",5,2],["8001011",8,3],["8001012",10,4]]
	for index in values.size():
		var val=values[index];var id=val[0];var pg=open_socket()
		if not ck(pg!=null and pg.system.facts.materials.size()==26 and choose(pg,weapon) and set_gem(pg,id),"actual native XP gem grade "+str(index+1)):finish();return
		pg.second_slot.pressed.emit()
		if not ck(perform(pg,pg.gem_button) and perform(pg,pg.replace_button) and State.record(disk().profile,weapon).uid==1 and State.record(disk().profile,weapon).rank==2 and State.record(disk().profile,weapon).socket.gem== "8001004" and State.record(disk().profile,weapon).socket.gem2==id and not ui.profile.inventory.has(id),"actual same UID replace second hole with XP tier "+str(index+1)):finish();return
		if not ck(click("返回人物背包") and select_bag(weapon) and bag().detail.text.contains("升级经验 +%d%%"%val[1]) and click("返回探索") and click("进入斗法"),"original item tooltip and actual ordinary fight "+str(index+1)):finish();return
		var proof=ui.sim.units.hero1.get(XP.KEY,{})
		if not ck(proof.get("ok",false) and int(proof.get("raw_percent",0))==val[1] and proof.items.size()==1 and proof.items[0].uid==1 and not ui.sim.units.hero2.has(XP.KEY) and ui.sim.units.hero1.socket_weapon_damage==250,"only actually equipped owner second socket captures original XP, first damage remains"):finish();return
		var old=ui.profile.duplicate(true);var step=int(ui.book.values.level_xp);var pet_step=int(ui.book.values.pet_level_xp);var reward=int(ui.book.values.reward_xp);var pet_xp=int(ui.book.values.pet_xp)
		if not ck(await auto_win(),"actual ordinary victory with XP gem "+str(index+1)):finish();return
		var next=disk().profile
		var gained=(int(next.level)-int(old.level))*step+int(next.xp)-int(old.xp)
		var pet_gain=(int(next.pets.starter.level)-int(old.pets.starter.level))*pet_step+int(next.pets.starter.xp)-int(old.pets.starter.xp)
		if not ck(gained==reward+int(val[2]) and pet_gain==pet_xp and int(next.gold)==int(old.gold)+72 and next.wins==int(old.wins)+1,"actual persisted owner only +%d; pet and silver remain base"%val[2]):finish();return
		deltas.append({"rate":val[1],"xp":gained,"extra":val[2],"pet_xp":pet_gain,"gold":next.gold})
		if not ck(click("返回地图") and open_bag(),"return actual world after ordinary pay"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold original high XP gem after three natural wins"):finish();return
	ck(ui.sim.units.hero1[XP.KEY].raw_percent==10 and ui.sim.units.hero1[XP.KEY].items[0].uid==1 and ui.sim.units.hero1.socket_weapon_damage==250 and State.record(ui.profile,robe).socket.gem=="8001021" and State.record(ui.profile,weapon).rank==2,"actual cold same source XP, both prior weapon/robe states")
	measures={"continued_from_wins":18,"wins":ui.profile.wins,"actual_tiers":deltas,"uid":1,"weapon":weapon,"weapon_damage":250,"robe_uid":2}
	finish()
