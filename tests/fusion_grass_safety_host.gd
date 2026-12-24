extends "res://tests/fusion_grass_host.gd"
## Separate immutable real checkpoints; never create donations or currency by editing the seed.
func run():
	var seed="";var office=OS.get_cmdline_user_args().has("--actual-officer")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-grass-safety-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated cloned real source checkpoint"):done();return
	var bytes=FileAccess.get_file_as_bytes(seed);var source_hash=FileAccess.get_sha256(seed)
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(bytes);f.close()
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	if not ck(await start_seed(),"real game world, existing actual role"):done();return
	if office:
		var assigned:Dictionary=ui.profile.get("local_pet_offices",{}).get("roles",{}).get("102",{})
		var donor=str(assigned.get("key",""));var key="";var raw=ui.profile.pets.get(donor,{})
		if not ck(raw.get("type_id","")=="101000" and raw.level>=50 and raw.birth6.uid==assigned.uid and not raw.deployed,"genuine independent office102 record and owned source UID"):done();return
		for other in ui.profile.pets:
			var r=ui.profile.pets[other]
			if other!=donor and r.type_id==raw.type_id and r.level==1 and not ui.growth.fusion_policy.assigned_donor(ui.profile,other,r):key=other;break
		if not ck(key!="" and click("捕兽与出征"),"separate personally hatched same-species main exists") or not await grow(key,30):done();return
		if not ck(click("返回探索"),"back at actual world"):done();return
		var a=altar_main(key);var row=null
		if a!=null:
			for b in a.find_children("*","Button",true,false):
				if b.get_meta("pet_id","")==donor:row=b;break
		var evidence_before=FileAccess.get_sha256(SLOT);var before=disk().profile
		var q=ui.growth.fusion_preview(ui.profile,key,donor,"",true)
		if not ck(row!=null and row.disabled and row.tooltip_text.contains("任职") and not btn(row) and q.code=="assigned","real still-serving same-kind officer shown disabled and refused by core") or not ck(before==disk().profile and before.local_pet_offices.roles["102"]==assigned and before.pets.has(donor) and FileAccess.get_sha256(SLOT)==evidence_before,"disabled selection changes no bytes, serving individual retained"):done();return
		evidence={"real_office":"102","actual_same_species":"101000","main_level":int(before.pets[key].level),"serving_level":int(raw.level),"donor_uid":raw.birth6.uid,"actual_donor_disabled":true}
	elif OS.get_cmdline_user_args().has("--settled-cold"):
		var after=disk().profile;var receipt=after.get(Immortal.GRASS_KEY,{})
		var rr=receipt.get("last_use",{})
		if not ck(receipt.get("count",-1)==1 and receipt.get("used",-1)==1 and rr.get("fusion_count",-1)==6 and rr.get("quantity",-1)==1 and after.fusion_grass==0 and not after.inventory.has(Grass.REAL) and Grass.actual(after,ui.source)==0,"real cold sixth exact original physical grass ledger and UID bound"):done();return
		var main_pet="";var donor=""
		for k in after.pets:
			var p=after.pets[k]
			if p.get("birth6",{}).get("uid","")==rr.pet and not p.deployed and p.get("fusion_daily",{}).get("used",-1)==6:main_pet=k
		if not ck(main_pet!="" and after.pets[main_pet].type_id=="402700","same real reserve snow monkey survived sixth before cold reopen"):done();return
		for k in after.pets:
			if k==main_pet:continue
			var q=ui.growth.fusion_preview(ui.profile,main_pet,k,"",true)
			if q.code=="grass" and q.daily_used==6 and q.grass_cost==1:donor=k;break
		var a=select_pair(main_pet,donor)
		if not ck(donor!="" and a!=null and not click("幻化") and FileAccess.get_sha256(SLOT)==source_hash,"cold seventh requires new grass, no silent replay or donor loss"):done();return
		evidence={"previous_free":5,"confirmed_sixth":rr.fusion_count,"physically_consumed":rr.quantity,"actual_held":0,"seventh_blocked":true,"reserve_unchanged_uid":rr.pet}
	else:
		var key="";var donor=""
		for k in ui.profile.pets:
			var pet=ui.profile.pets[k]
			if pet.type_id=="402700" and int(pet.get("fusion_daily",{}).get("used",0))==5:key=k
		if not ck(key!="" and Grass.actual(ui.profile,ui.source)==1 and ui.profile.fusion_grass==0,"real purchased grass, five previously confirmed for same individual"):done();return
		for k in ui.profile.pets:
			var q=ui.growth.fusion_preview(ui.profile,key,k,"",true)
			if q.ok and int(q.grass_cost)==1 and int(q.grass_real)==1:donor=k;break
		var a=select_pair(key,donor)
		if not ck(a!=null and donor!="" and int(ui.profile.pets[donor].level)>=20,"actual selected paid sixth preview"):done();return
		var before=disk().profile;var disk_hash=FileAccess.get_sha256(SLOT)
		if not ck(click("幻化") and a.armed and click("取消") and not a.armed,"actual paid sixth confirmation cancelled before consuming") or not ck(disk().profile==before and ui.profile==before and FileAccess.get_sha256(SLOT)==disk_hash and before.inventory[Grass.REAL]==1 and before.get(Immortal.GRASS_KEY,{}).get("used",-1)==0 and before.pets.has(donor),"cancel leaves frozen bytes, physical grass, both pets, and wallet unchanged"):done();return
		evidence={"canceled_ordinal":6,"held_after_cancel":1,"daily_used":5,"snapshot_unchanged":true}
	if not ck(FileAccess.get_sha256(seed)==source_hash,"original cold input bytes not modified"):done();return
	done()
