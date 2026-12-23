extends "res://tests/taming_host.gd"
const Create=preload("res://game/role_creation.gd")
const Cages=preload("res://game/capture_system.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Acquire=preload("res://game/pet_acquisition.gd")
var measures={}
func same_six(lhs:Dictionary,rhs:Dictionary)->bool:
	if lhs.size()!=6 or rhs.size()!=6:return false
	for k in ["hp","mp","atk","def","agi","luck"]:
		if not Create._exact_int(lhs.get(k),0,100000) or not Create._exact_int(rhs.get(k),0,100000) or int(lhs[k])!=int(rhs[k]):return false
	return true
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("CAPTURED_INDIVIDUALS ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"result":measures}));quit(0 if failures.is_empty() else 1)
func launch_new()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ui.scan_result.get("ok",false) or not click("创建人物 · 选择原生幻兽"):return false
	var form=view(ui.body,"created");if form==null:return false
	form.name_input.text="雾山";form.name_input.text_changed.emit("雾山")
	return click("体验养宠") and click("核对创建信息") and click("确认新建并保存")
func run()->void:
	root.size=Vector2i(1280,760)
	var tmp=OS.get_environment("KX_TAMING_TMP")
	if not ck(tmp.get_file().begins_with("kx-taming-") and ProjectSettings.globalize_path(SLOT).begins_with(tmp+"/") and not FileAccess.file_exists(SLOT),"isolated fresh official slot"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var book=Book.new();book.setup();var gp=Growth.new().setup(book);gp.load_birth_source(external,"")
	var model=Create.new();model.load_local(external);var p=model.candidate(gp,4,0,"云狐").profile
	var a=Acquire.new()
	if not ck(a.setup(external,gp.initials) and a.verified.size()==3,"three independently checked monster/type/appearance links from 5670"):finish();return
	measures["routes"]=a.verified
	for id in ["100110","401800","200110"]:
		var m=a.verified[id];var pet={"type_id":id,"name":m.name,"avatar":m.avatar};var dup=pet.duplicate(true)
		ck(a.issue(p,pet,"captured_1",m.kind,"same-proof-ticket"),"issue allowed route "+id)
		ck(a.issue(p,dup,"captured_1",m.kind,"same-proof-ticket") and dup==pet,"same qualified receipt: same values and UID across failed-writing retries "+id)
		var old=pet.duplicate(true);ck(a.issue(p,pet,"captured_99",m.kind,"other-ticket") and pet==old,"already issued cannot be re-rolled "+id)
		ck(gp.initials.inspect(pet).ok and pet.birth6.acquired.type_id==id and pet.birth6.acquired.monster_id==m.monster_id,"strict recorded source "+id)
	var wrong={"name":"火云老道","type_id":"220100","avatar":"monster_101"}
	ck(not a.issue(p,wrong,"c","training","r") and not wrong.has("birth6"),"identical name + same real appearance but other species cannot receive 200110's record")
	wrong.type_id="200110";ck(not a.issue(p,wrong,"c","contract","r") and not a.issue(p,wrong,"c","wild","r"),"explicitly no wild or cross-mode rights")
	ck(not a.issue(gp.new_profile(),wrong,"c","training","r") and not wrong.has("birth6"),"legacy profile is not migrated on a catch")
	var empty=Acquire.new();empty.setup("",gp.initials);ck(not empty.issue(p,wrong,"c","training","r") and not wrong.has("birth6"),"source root mismatch returns no artificial roll")
	var cap=Cages.new();cap.birth_issuer=a;cap.attach_profile(p);cap.begin_training(p)
	var wildsnap=cap.training_state();wildsnap.mode="battle"
	ck(not cap.capture_preview(p,wildsnap,"wild").ok,"ordinary enemy/BOSS not unlocked through source data")
	var old_cage=cap.cfg.local.pet.duplicate(true);p.capture.cages["old"]={"pet":old_cage,"battle_id":"old-ticket"}
	var release=cap.release_cage(p,"old");ck(release.ok and not p.pets.old.has("birth6"),"opening preexisting old cage never invents data: "+str(release))
	if not ck(await launch_new(),"normal UI fresh character named 雾山"):finish();return
	await process_frame
	if not ck(click("捕兽与出征") and ui.screen=="capture","actual capture page via map"):finish();return
	var page=view(ui.body,"taming_requested")
	if not ck(page!=null and page.issuer.verified.size()==3 and page.system.birth_issuer==page.issuer,"real host uses current ledger"):finish();return
	page.tabs[0].pressed.emit()
	if not ck(click("开始演练") and click("安抚目标") and click("安抚目标"),"explicit training, humane weaken twice then try"):finish();return
	# Test read-only persistence failure with an RNG seed known to cause a success; UI still draws/compares the roll normally.
	var sampler=RandomNumberGenerator.new();var seed_value=0
	for i in 20:
		sampler.seed=i
		if sampler.randi_range(0,9999)<8500:seed_value=i;break
	page.system._rng.seed=seed_value;var before=ui.profile.duplicate(true);var disk0=FileAccess.get_file_as_string(SLOT);var rstate=page.system.training_state()
	ui.block_save=true;ck(click("尝试捕捉") and page.response.code=="disk" and ui.profile==before and page.system.training_state()==rstate and FileAccess.get_file_as_string(SLOT)==disk0,"failed catch save restores round/RNG/inventory/serial/saved file")
	ui.block_save=false
	if not ck(click("尝试捕捉") and page.response.code=="caught","successful real turn now commits cage with same roll"):finish();return
	var kid=page.response.cage_id;var cb=disk().profile.capture.cages[kid].pet.birth6
	ck(cb.acquired.monster_id=="10022" and cb.type_id=="200110" and cb.born.size()==6 and cb.born==cb.current,"first persisted appearance already has six values, not on opening")
	if not ck(click("查看刚捕获的牢笼  →") and page.cage_stats.text.contains("入笼时独立登记") and page.cage_stats.text.contains("幸运"),"actual cage shows all six and source"):finish();return
	if not ck(await reload_host() and click("捕兽与出征"),"cold open while still caged"):finish();return
	page=view(ui.body,"taming_requested");page.select_tab(1)
	if not ck(page.cage_stats.text.contains("入笼时独立登记") and ui.profile.capture.cages[kid].pet.birth6.uid==cb.uid and click_access("放出"),"exact same viewed cage then release in real UI"):finish();return
	ck(ui.profile.pets[kid].birth6==disk().profile.pets[kid].birth6 and ui.profile.pets[kid].birth6.uid==cb.uid and ui.profile.pets[kid].birth6.born==cb.born,"same UID and vectors in reserve, no roll")
	if not ck(click("查看储备 / 出征  →") and pick_pet(page,kid) and page.pet_stats.text.contains("幸运"),"roster shows actual pet values"):finish();return
	ui.pet_page();await process_frame
	var altar=ui.body.get_child(0);var snap=ui.profile.duplicate(true)
	if not ck(click("选择 火云老道") and altar.chosen==[kid],"choose newly captured Lv20 contributor by actual GUI"):finish();return
	var pv=ui.growth.fusion_preview(ui.profile,"pet1",kid)
	var bornuid=ui.profile.pets.pet1.birth6.uid
	ck(pv.ok and same_six(pv.best,ui.profile.pets[kid].birth6.current) and ui.profile==snap,"real same-kind Lv30+Lv20 individuals can fuse without synthetic flags")
	if not ck(click("幻化") and click("确认消耗副宠并幻化") and not ui.profile.pets.has(kid) and ui.profile.pets.has("feed1"),"actual confirm uses this capture only, original sample donor untouched"):finish();return
	ck(disk().profile.pets.pet1.birth6.uid==bornuid and same_six(disk().profile.pets.pet1.birth6.current,pv.after),"specific selected recipient persisted")
	if not ck(click("返回探索") and open_request() and click("酋长委托"),"go via exploration to separate voluntary commission"):finish();return
	var f=view(ui.body,"open_cages")
	if not ck(click("开始委托战") and click("自动作战"),"normal contract combat inputs"):finish();return
	var ticks=0
	while f.logic.sim.result=="" and ticks<320:f.auto.timeout.emit();ticks+=1;await process_frame
	if not ck(f.logic.sim.result=="win" and click("保存胜场") and click("收服入笼") and not click("收服入笼"),"one earned victory proof, manual one-time claim"):finish();return
	var cid=disk().profile.local_taming_contracts.records["401800"].pet_id;var cr=disk().profile.capture.cages[cid].pet.birth6
	if not ck(cr.type_id=="401800" and cr.acquired.monster_id=="10007" and cr.uid!=cb.uid and click("打开牢笼") and click_access("放出"),"different species has its own six stats at capture and same opening"):finish();return
	var before_cross=ui.profile.duplicate(true);var rejected=ui.growth.fuse(ui.profile,"pet1",cid)
	ck(not rejected.ok and rejected.code=="species" and before_cross==ui.profile,"real held chieftain never feeds fire pet; no preset count or money changes")
	if not ck(await reload_host(),"cold reload after catch, fusion and claim"):finish();return
	ck(ui.profile.pets[cid].birth6.uid==cr.uid and ui.profile.pets[cid].birth6.born==cr.born and not ui.profile.pets.has(kid) and same_six(ui.profile.pets.pet1.birth6.current,pv.after),"off/on: chieftain record, fire consumption and exact gains all persisted")
	measures["training_new_cage"]=kid;measures["contract_new_cage"]=cid;measures["contract_combat_actions"]=ticks;measures["captured_type"]=cb.type_id;finish()
