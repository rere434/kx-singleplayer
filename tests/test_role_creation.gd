extends "res://tests/journey_ui.gd"
const Birth=preload("res://game/role_creation.gd")
const Cap=preload("res://game/capture_system.gd")
const D=preload("res://app/persistence.gd")
const Sim=preload("res://game/battle_sim.gd")
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("CREATE_ROLE_HOST ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"stations":stations}));quit(0 if failures.is_empty() else 1)
func getform(n):
	if n.has_signal("created"):return n
	for ch in n.get_children():
		var r=getform(ch)
		if r!=null:return r
	return null
func run()->void:
	root.size=Vector2i(1280,760)
	var safe=OS.get_environment("KX_CREATE_TMP")
	if not ck(safe.is_absolute_path() and safe.get_file().begins_with("kx-role-create-") and ProjectSettings.globalize_path(SLOT).begins_with(safe+"/") and not D.slot_artifacts(SLOT),"fresh disposable account"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path(),"real local sources"):finish();return
	var policy=JSON.parse_string(FileAccess.get_file_as_string("res://rules/role_creation_policy.json"))
	for bad in [{"junk":2},{"starter":{"hp":-1}},{"starter":{"hp":"9"}},{"starter":{"hp":1.4}},{"starter":{"hp":true}},{"starter":{"extra":0}},{"starter":{"level":0}},[]]:
		ck(not Birth.policy_from_json(policy,bad).ok,"reject bad override "+JSON.stringify(bad))
	ck(Birth.policy_from_json(policy,{"starter":{"hp":1083}}).values.hp==1083,"valid numeric override takes effect")
	for bad in ["","   ","a/b","<i>","x\n猫"," 仙","1234567890123"]:ck(not Birth.text_ok(bad),"invalid name refused")
	ck(Birth.text_ok("青禾-07") and Birth.text_ok("安·宁"),"Unicode and supported middle dot")
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var deadline=Time.get_ticks_msec()+50000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽") and ui.screen=="creation","actual creation entry on unused slot"):finish();return
	var f=getform(ui.body);var svc=f.service;var initial=ui.growth.new_profile();var pair=initial.duplicate(true)
	var sims=Sim.new().setup(ui.book);sims.start(initial,2);ck(pair==initial and sims.units.hero1.name=="女修" and sims.units.pet1.source_type=="200110","untouched legacy lineup unchanged")
	var duplicate_shapes=Birth.read_shapes("[0]\n1=3\n1=2\n[1]\n1=1\n[UrlLink]\n2=3");ck(duplicate_shapes[1][0]==-1 and duplicate_shapes[1][1]==1 and not duplicate_shapes.has(2),"ambiguous and non-body sections excluded")
	var saved_defaults=svc.policy.duplicate(true);svc.policy.loyalty=59;ck(not svc.candidate(ui.growth,1,0,"松子").ok,"custom birth policy cannot bypass field loyalty gate");svc.policy.loyalty=75;svc.policy.level=99;ck(not svc.candidate(ui.growth,1,0,"松子").ok,"custom birth policy cannot bypass field level gate");svc.policy=saved_defaults
	var expected=[["蜀山","402700","537"],["蓬莱","402600","536"],["修罗","301800","534"],["禅宗","402500","535"],["望月","201600","533"],["罗刹","312000","251"]]
	for i in 6:
		var exp=expected[i];var k=i+1
		if not ck(svc.schools.has(k),"source school "+str(k)):finish();return
		var r=svc.schools[k]
		ck([r.name,r.type_id,r.look]==exp and svc.faces[r.type_id].get_width()>0 and svc.faces[r.type_id].get_height()>0,"original school, identity and decoded DDS "+exp[0])
		var cc=svc.candidate(ui.growth,k,0,"松子")
		var temp=Sim.new().setup(ui.book);temp.start(cc.profile,7)
		ck(cc.ok and cc.profile.pets.size()==4 and temp.units.pet1.source_type==r.type_id and temp.units.pet1.source_appearance=="monster_"+r.look and temp.units.pet1.skills.is_empty() and temp.units.pet2.source_type=="200110" and not cc.profile.pets.pet2.deployed,"individual primary pet / other two retained "+r.name)
		ck(not cc.profile.pets.has("captured_1") and not cc.profile.has("local_taming_contracts"),"not obtained via forged taming or battle "+r.name)
	var mismatch=svc.candidate(ui.growth,1,0,"松子").profile;mismatch.created_role.school_id=2;ck(Birth.get_role(mismatch).is_empty(),"conflicting faction to species mapping is not accepted as saved identity")
	var real=svc.candidate(ui.growth,2,1,"松子").profile;var reload_real=JSON.parse_string(JSON.stringify(real))
	ck(not Birth.get_role(reload_real).is_empty(),"identity with losslessly integral JSON numbers recognizes exact selected school, body and species")
	for invalid in [["leader",0.5],["leader","1"],["leader",true],["school_id",2.4],["school_id","2"],["version",1.1]]:
		var bad=reload_real.duplicate(true);bad.created_role[invalid[0]]=invalid[1];ck(Birth.get_role(bad).is_empty(),"bad saved identity refused: "+JSON.stringify(invalid))
	if not ck(f.model_ok and f.actor.unit_id=="player_0001" and click("男修 · 0003") and f.actor.unit_id=="player_0003" and click("普攻") and f.actor.action=="attack","actual male and female models; playable attack preview"):finish();return
	if not ck(click("蓬莱") and f.face.texture!=null and f.face.visible and not f.native_ok and f.pet_label.text.contains("原头像") and f.chosen==2 and not click("核对创建信息"),"correct native portrait, absent body explicit, needs name"):finish();return
	f.name_input.text="竹溪";f.name_input.text_changed.emit(f.name_input.text);f.nickname.text="小仙球";f.nickname.text_changed.emit(f.nickname.text)
	if not ck(click("体验养宠") and click("核对创建信息") and f.confirm.visible and f.why.text.contains("竹溪") and f.why.text.contains("小仙球") and not D.slot_artifacts(SLOT),"review has no disk side effect"):finish();return
	if not ck(click("返回修改") and f.next.visible and not f.confirm.visible and click("核对创建信息") and click("确认新建并保存"),"explicit edit and confirm; actual first-save commit"):finish();return
	await process_frame;await process_frame
	if not ck(ui.screen=="world" and ui.world_view.state().avatar=="player_0003" and ui.world_view.state().cell==ui.world_view.state().spawn and ui.world_view.get_node("ExplorationHUD").status_names.hero=="竹溪" and ui.world_view.get_node("ExplorationHUD").status_names.pet=="小仙球","real map spawn, name and primary pet in exploration HUD"):finish();return
	var data=disk();ck(data.profile.created_role.name=="竹溪" and int(data.profile.created_role.school_id)==2 and data.profile.pets.starter.name=="小仙球" and Cap.formation(data.profile).pet1.id=="starter","saved snapshot real fields")
	var prior=FileAccess.get_file_as_bytes(SLOT);var fake=svc.candidate(ui.growth,4,0,"路人")
	ck(not ui._create_first_profile(fake.profile,fake.world,external).ok and prior==FileAccess.get_file_as_bytes(SLOT),"duplicate or stale callback cannot replace initial slot")
	if not ck(click("进入斗法") and ui.screen=="battle" and ui.sim.units.hero1.name=="竹溪" and ui.sim.units.hero1.source_appearance=="player_0003" and ui.stage.loaded.hero1 and ui.sim.units.hero2.source_appearance=="player_0001" and ui.stage.loaded.hero2,"same chosen real body on ordinary battlefield; opposite companion"):finish();return
	ck(ui.sim.units.pet1.source_type=="402600" and ui.sim.units.pet1.name=="小仙球" and ui.stage.starter_faces.has("pet1") and not ui.stage.loaded.pet1 and ui.stage.starter_faces.pet1.get_size()==svc.faces["402600"].get_size() and ui.stage.loaded.pet2,"correct original starter portrait, genuine full-motion teammate, no near-name substitution")
	if not ck(click("自动 / 手动"),"normal UI auto battle"):finish();return
	var ticks=0;var did=false
	while ui.sim.result=="" and ticks<360:
		var actor=ui.sim.actor;var hp=[ui.sim.units.enemy1.hp,ui.sim.units.enemy2.hp];ui.auto_t.timeout.emit();ticks+=1
		if actor=="pet1" and ui.sim.last_message.contains("普攻") and (ui.sim.units.enemy1.hp<hp[0] or ui.sim.units.enemy2.hp<hp[1]):did=true
		await process_frame
	if not ck(ui.sim.result=="win" and did and disk().profile.pets.starter.xp>0,"selected starter itself attacks, normal victory grants its individual XP"):finish();return
	if not ck(await reload_host() and ui.profile.created_role.name=="竹溪" and ui.world_view.state().avatar=="player_0003" and ui.profile.pets.starter.name=="小仙球" and ui.profile.pets.starter.xp>0,"quit/restart retains body, name, individual pet and XP"):finish();return
	ck(ui.world_view.get_node("ExplorationHUD").status_names.hero=="竹溪","cold-restarted actual HUD recognizes named person")
	if not ck(click("进入斗法") and ui.sim.units.hero1.name=="竹溪" and ui.sim.units.hero1.source_appearance=="player_0003" and ui.sim.units.pet1.auto_template=="local_starter" and ui.sim.units.pet1.name=="小仙球" and ui.stage.starter_faces.has("pet1"),"ordinary battle on restarted host uses true selected identity and correct native portrait"):finish();return
	ui.home();ck(not click("创建人物 · 选择原生幻兽") and ui.screen=="home","used slot cannot silently reset or create again")
	stations.append({"lookup":"6 species and 6 original DDS","hero":"player_0003","role":"竹溪","source_type":"402600","native_look":"536","render":"authorized original portrait, no model in subset","ordinary_actions":ticks,"xp":ui.profile.pets.starter.xp})
	finish()
