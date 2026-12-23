extends "res://tests/penglai_ranks_host.gd"
const StartRole=preload("res://game/role_creation.gd")
const Party=preload("res://game/capture_system.gd")
const Sim=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
const Book=preload("res://rules/rule_book.gd")
var scenario="adventure"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("OPENING_HOST "+JSON.stringify({"case":scenario,"passed":passed,"failed":failures,"summary":proof}));quit(0 if failures.is_empty() else 1)
func choose_form():
	if not click("创建人物 · 选择原生幻兽"):return null
	return scan_view(ui.body,"creation_page")
func name_form(f)->void:
	f.name_input.text="初旅";f.name_input.text_changed.emit("初旅");f.nickname.text="初伴";f.nickname.text_changed.emit("初伴")
func pet_ids(p:Dictionary)->Array:
	var keys=p.pets.keys().map(func(k):return str(k));keys.sort();return keys
func ordinary(expected:Array)->bool:
	if not ck(click("进入斗法") and ui.sim.units.has("pet1") and ui.sim.units.pet1.source_pet_id=="starter" and ui.sim.units.has("pet2")==("pet1" in expected),"actual ordinary team respects chosen opening"):return false
	if not ck(click("自动 / 手动"),"enable ordinary auto UI"):return false
	var n=0;var old=int(ui.profile.wins)
	while ui.sim.result=="" and n<500:
		ui.auto_t.timeout.emit();await process_frame;n+=1
	proof["turns_"+str(old+1)]=n
	if not ck(ui.sim.result=="win" and ui.profile.wins==old+1,"actual victory increments count once: "+ui.sim.result):return false
	var sound=ui.stage.sk_fx.audio;sound.watch_retirement();var refs=sound.retirement_probes();refs.append_array(sound._streams.values().map(func(s):return weakref(s)))
	if not ck(click("返回地图") and ui.screen=="world","return ordinary map"):return false
	var start=Time.get_ticks_msec()
	while refs.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-start<3000:await process_frame
	return ck(not refs.any(func(w):return w.get_ref()!=null),"actual native playback retired")
func run():
	root.size=Vector2i(1280,800)
	for arg in OS.get_cmdline_user_args():
		if arg=="--experience":scenario="experience"
		if arg=="--legacy-opening":scenario="legacy"
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-opening-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not D.slot_artifacts(SLOT),"isolated new slot only"):done();return
	# Positive teaching-grass override in the isolated HOME tests the hard mode boundary.
	var file=FileAccess.open("user://fusion_policy.local.json",FileAccess.WRITE);file.store_string('{"local":{"reward_grass_per_win":3}}');file.close()
	var policy=JSON.parse_string(FileAccess.get_file_as_string("res://rules/role_creation_policy.json"))
	ck(StartRole.policy_from_json(policy,{}).opening=="adventure","project default is adventure")
	ck(StartRole.policy_from_json(policy,{"opening":{"default":"experience"},"starter":{"hp":925}}).opening=="experience","local default can be experience without changing a saved mode")
	for bad in [{"opening":"experience"},{"opening":{"default":"other"}},{"opening":{"default":true}},{"opening":{"grant_feed":true}}]:
		ck(not StartRole.policy_from_json(policy,bad).ok,"reject malformed mode settings")
	if not ck(await fresh_home(),"actual boot verified input"):done();return
	var frm=choose_form()
	if not ck(frm!=null and frm.opening=="adventure" and frm.mode_summary.text.contains("1只") and frm.mode_buttons.adventure.button_pressed,"default visible adventure, not hidden teaching gifts"):done();return
	var before=ui.profile.duplicate(true);name_form(frm)
	if not ck(click("体验养宠") and frm.opening=="experience" and frm.mode_summary.text.contains("4只") and click("核对创建信息") and frm.why.text.contains("体验养宠") and not D.slot_artifacts(SLOT),"review four-pet mode only; no write"):done();return
	ck(click("冒险开局") and not frm.confirm.visible and not frm.confirming and not D.slot_artifacts(SLOT),"changing mode invalidates the old reviewed confirmation")
	if not ck(click("核对创建信息") and frm.why.text.contains("冒险开局") and click("返回资源台") and ui.screen=="home" and not D.slot_artifacts(SLOT) and ui.profile==before,"abandon before confirm leaves old temporary and disk state untouched"):done();return
	frm=choose_form()
	if not ck(frm!=null and frm.opening=="adventure","reopening new creation still uses default"):done();return
	name_form(frm)
	if scenario!="adventure":ck(click("体验养宠"),"explicitly opt into previous teaching gifts")
	var ex=frm.service.candidate(ui.growth,1,0,"样本","experience")
	var ad=frm.service.candidate(ui.growth,1,0,"样本","adventure")
	ck(ex.ok and ad.ok and pet_ids(ex.profile)==["feed1","pet1","pet2","starter"] and pet_ids(ad.profile)==["starter"] and ex.profile.fusion_grass==2 and ad.profile.fusion_grass==0,"real asset mode candidates produce separate inventories")
	var corrupt=ad.profile.duplicate(true);corrupt.created_role.opening_mode="invalid"
	ck(StartRole.get_role(corrupt).is_empty() and not D.unpack_slot(D.pack_slot(corrupt,{})).ok,"unknown saved mode cannot become a teaching save")
	var disposable=ex.profile.duplicate(true);disposable.created_role.erase("opening_mode");var old_shape=disposable.duplicate(true)
	ck(StartRole.opening_mode(disposable)=="experience" and disposable==old_shape and StartRole.demo_pet_rewards(disposable),"legacy named saves retain behavior without migration")
	disposable.pets.erase("feed1");var r=ui.growth.claim_reward(disposable,{"result":"win","battle_id":"isolated-teaching-transaction"})
	ck(r.ok and disposable.pets.has("feed1") and disposable.fusion_grass==5,"legacy teaching bonus is kept, even with user grass override")
	var requested=ad.profile.duplicate(true);r=ui.growth.claim_reward(requested,{"result":"win","battle_id":"isolated-adventure-transaction"})
	ck(r.ok and pet_ids(requested)==["starter"] and requested.fusion_grass==0 and requested.gold==72,"adventure blocks both demo gifts even when grass/win configured positive")
	if scenario=="adventure":
		# Check all source-backed six schools with eight deterministic seeds, no disk/reward writes.
		var results={}
		for k in range(1,7):
			var p=frm.service.candidate(ui.growth,k,0,"测试","adventure").profile;var wins=0
			for seed_ in range(1,9):
				var sim=Sim.new().setup(ui.book);sim.start(p,seed_)
				if sim.units.has("pet2"):break
				for tick in 160:
					if sim.result!="":break
					var turn=sim.auto_step()
					if not turn.ok:break
				if sim.result=="win":wins+=1
			results[str(k)]=wins
		proof["deterministic_first_battle_wins_of_8"]=results
		ck(results.values().all(func(v):return v>0),"each exact default school can win without teaching pet")
	if not ck(click("核对创建信息") and not D.slot_artifacts(SLOT) and click("确认新建并保存") and ui.screen=="world","final user acknowledgment creates actual source map slot"):done();return
	var wanted="adventure" if scenario=="adventure" else "experience"
	var expected=["starter"] if wanted=="adventure" else ["feed1","pet1","pet2","starter"]
	if not ck(StartRole.opening_mode(disk().profile)==wanted and pet_ids(disk().profile)==expected and int(disk().profile.fusion_grass)==(0 if wanted=="adventure" else 2) and int(ui.profile.gold)==0 and ui.profile.pets.starter.level==1 and Party.formation(ui.profile).size()==(1 if wanted=="adventure" else 2),"persisted actual slot has only explicitly chosen gifts and level-one starter"):done();return
	var uid=ui.profile.pets.starter.birth6.uid
	if scenario=="legacy":
		# This is an isolated fixture of a pre-feature save, not a mutation of a real user's previous file.
		var old=D.read_json(SLOT).value;old.profile.created_role.erase("opening_mode")
		ck(D.write_json(SLOT,old).ok,"write isolated pre-feature save fixture")
		var raw=FileAccess.get_file_as_bytes(SLOT)
		if not ck(await fresh_home() and FileAccess.get_file_as_bytes(SLOT)==raw and not ui.profile.created_role.has("opening_mode") and pet_ids(ui.profile)==expected and not click("创建人物 · 选择原生幻兽") and await world_from_home(),"open old named file without migration, new button remains unavailable"):done();return
	if not await ordinary(expected):done();return
	var amount=0 if wanted=="adventure" else 5
	if not ck(pet_ids(ui.profile)==expected and ui.profile.fusion_grass==amount and ui.profile.gold==72 and ui.profile.pets.starter.xp==40,"ordinary win rewards silver/XP only for adventure, configured teaching grass for experience"):done();return
	if not await ordinary(expected):done();return
	amount=0 if wanted=="adventure" else 8
	if not ck(pet_ids(ui.profile)==expected and ui.profile.fusion_grass==amount and ui.profile.gold==144 and ui.profile.pets.starter.level==2 and ui.profile.pets.starter.birth6.uid==uid,"second win advances same individual from level1 to2, never inserts a gift in adventure"):done();return
	var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await fresh_home() and raw==FileAccess.get_file_as_bytes(SLOT) and StartRole.opening_mode(ui.profile)==wanted and pet_ids(ui.profile)==expected and ui.profile.fusion_grass==amount and ui.profile.pets.starter.birth6.uid==uid and not click("创建人物 · 选择原生幻兽") and await world_from_home(),"cold reopen preserves exact mode, gifts, grass and pet receipt; no create-overwrite"):done();return
	if wanted=="adventure":
		if not ck(click("幻兽与装备"),"adventure reaches actual fusion altar"):done();return
		var altar=scan_view(ui.body,"fusion_altar")
		ck(altar!=null and altar.focus=="starter" and altar.auxiliaries.is_empty() and altar.portrait.find_child("VerifiedNativePortrait",true,false)!=null and not click("幻化"),"actual native portrait and no invented donor or early fusion")
	proof["final"]={"pets":pet_ids(ui.profile),"grass":int(ui.profile.fusion_grass),"gold":int(ui.profile.gold),"starter_level":int(ui.profile.pets.starter.level),"opening":StartRole.opening_mode(ui.profile)}
	done()
