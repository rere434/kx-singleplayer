extends "res://tests/original_vital_earned_host.gd"
const ID="500052"
const Ranks2=preload("res://game/school_coop_ranks.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("SHADOW_RANKS_ACTUAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func use_shadow(tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"actual cold ordinary owner turn "+str(tier)):return false
	var s=ui.sim;var u=s.units.hero1;var pet=s.units.pet1;var sk=s._skill(ID);var old_mp=u.mp;var pet_mp=pet.mp
	var legal=s.targets(ID)
	if not ck(sk.rank==tier and sk.cost==Ranks2.SPEC[ID].mp[tier-1] and sk.percent==Ranks2.SPEC[ID].damage[tier-1] and pet.source_pet_id=="captured_1" and pet.source_appearance=="monster_101" and ui.stage.loaded.get("pet1",false) and legal.size()>=2,"actual original captured main and precise rank"):return false
	var r=await actual_cmd(ID,legal.back());var events=r.get("events",[])
	var casts=events.filter(func(e):return e.kind=="cast" and e.skill==ID)
	var hits=events.filter(func(e):return e.kind=="damage" and e.skill==ID)
	if not ck(r.ok and casts.size()==1 and casts[0].rank==tier and old_mp-u.mp==sk.cost and pet.mp==pet_mp and hits.size()==2 and hits.all(func(e):return e.actor=="pet1" and e.amount>0),"actual source damage, payer, rank and two contacts"):return false
	var proof=casts[0].get("shadow_office",{})
	if not ck(proof.get("role")=="115" and proof.stars==0 and proof.uid!=casts[0].main_pet_uid and proof.bp==0 and proof.hits.all(func(e):return e.base==e.boosted),"actual separate zero-star officer preserved, source percent not overwritten"):return false
	result_log[str(tier)]={"cost":sk.cost,"percent":sk.percent,"hits":hits,"cast":casts[0],"owner_level":ui.profile.level}
	if not ck(await real_finish() and click("返回地图"),"actual won and returned map at rank "+str(tier)):return false
	return true
func run():
	root.size=Vector2i(1280,800);sid_=5;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m58-shadow-ranks-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual paid I, distinct captured main"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host(),"real cold source and previously paid I"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==5 and p.level>=193 and p.martial_lessons.known.get(ID)==1 and p.pets.captured_1.birth6.uid!="" and p.pets.captured_1.deployed and not p.pets.starter.deployed and p.local_pet_offices.roles["115"].uid==p.pets.starter.birth6.uid,"source actual prior owner and individual receipt"):finish();return
	if not await use_shadow(1):finish();return
	if not ck(disk().profile.level>=199 and disk().profile.wins==p.wins+1 and click("本门修习"),"naturally reaches source199 gate before XII and actually earned money"):finish();return
	var pg=panel_()
	if not ck(pg!=null and pg.model.rank_for(ID).limit.get(ID)==12 and pg.tabs[ID].icon!=null,"actual original school board and XII"):finish();return
	var paid_before=disk().profile.gold
	for tier in range(2,13):
		if not ck(enroll(pg,ID,tier),"actual paid and saved rank "+str(tier)):finish();return
		print("SHADOW_PAID ",tier," silver=",disk().profile.gold)
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host() and disk().profile.martial_lessons.known[ID]==12,"cold XII and no further offered grade"):finish();return
	grade_save("m58-earned-shadow-XII");result_log.xii_file=FileAccess.get_sha256(SLOT);result_log.spent=paid_before-disk().profile.gold
	print("SHADOW_XII_SHA ",result_log.xii_file)
	if not await use_shadow(12):finish();return
	result_log.final={"gold":ui.profile.gold,"wins":ui.profile.wins,"level":ui.profile.level,"rank":disk().profile.martial_lessons.known[ID],"same_captured_main":disk().profile.pets.captured_1.birth6.uid==p.pets.captured_1.birth6.uid}
	finish()
