extends "res://tests/equipment_convert_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("SEAL_FIELDGUIDE_HOST ",JSON.stringify({"checks":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME");root.size=Vector2i(1280,800);var id="150030"
	if not ck(h.get_file().begins_with("kx-seal-guide-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"only the isolated genuine 31-win profile"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(await start_host() and disk().profile.wins==31 and State.record(disk().profile,id).rank==13 and open_bag() and click("装备封印 · 幻兽"),"real cold user entry: 31 victories and actual +13 earring"):finish();return
	var pg=ui.body.find_child("EquipmentSeal",true,false)
	if not ck(pg!=null and pg.gear_ids.has(id),"source-valid actual earring listed"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT);var old=ui.profile.duplicate(true)
	var i=pg.gear_ids.find(id);pg.gears.select(i);pg.gears.item_selected.emit(i)
	if not ck(click("查封印材料"),"open read-only field guide through its real button"):finish();return
	var dlg=pg.find_child("SealMaterialsGuide",true,false)
	if not ck(dlg!=null and dlg.visible and dlg.only.button_pressed and not dlg.only.disabled,"actual popup defaults to selected gear slot"):finish();return
	for loop in 2000:
		if dlg.guide.done:break
		await process_frame
	if not ck(dlg.guide.done and dlg.guide.issue=="" and not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://local_native_discovery")),"source scan ended without file cache writes"):finish();return
	var a=dlg.guide.inspect(ui.profile,pg.smith.births,id,30)
	if not ck(a.source_count==22 and a.rows.size()==7 and a.verified==0 and a.missing==7 and a.owned==0 and a.held_count==0 and dlg.text.text.contains("大白") and dlg.text.text.contains("未在本人随身名册"),"ear filter: seven original HP species, no substitutes, no fake ownership"):finish();return
	var who={}
	for r in a.rows:who[r.id]=r.look
	if not ck(who=={"101600":"518","101800":"419","102100":"610","102200":"272","102400":"276","301400":"517","413800":"407"} and a.rows.all(func(r):return r.stat=="hp" and r.amount>0),"exact native species–look identity and actual star rows"):finish();return
	dlg.hi.value=150
	if not ck(dlg.text.text.contains("150★") and not dlg.text.text.contains("30★") and dlg.guide.inspect(ui.profile,pg.smith.births,id,151).rows.is_empty(),"30–150 star bounds from original table, no extrapolation"):finish();return
	dlg.only.button_pressed=false
	var all=dlg.guide.inspect(ui.profile,pg.smith.births,"",150)
	if not ck(all.rows.size()==22 and all.missing==22 and all.verified==0 and all.owned==0 and dlg.text.text.contains("魔法精灵鼠"),"all 22 rules remain readable with all model directories absent"):finish();return
	dlg.get_ok_button().pressed.emit();await process_frame;await process_frame
	if not ck(not is_instance_valid(dlg) and pg.token==0 and FileAccess.get_file_as_bytes(SLOT)==raw and ui.profile==old and pg.seal_button.disabled,"closing preserves exact player profile/save and cannot enable a seal"):finish();return
	measures={"source_species":22,"ear_rules":7,"sample_models":all.verified,"sample_missing":all.missing,"owned":all.owned,"save_unchanged":true,"wins":31};finish()
