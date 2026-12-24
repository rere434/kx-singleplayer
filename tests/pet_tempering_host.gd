extends "res://tests/fusion_grass_host.gd"
## Existing true expedition rewards/stone operations/forge, copied read-only.
## Explicit inexpensive TEST score threshold only; production remains gated 60k.
const R=preload("res://game/pet_tempering_receipts.gd")
const Rating=preload("res://game/local_cultivation_rating.gd")
const Model=preload("res://game/pet_tempering.gd")
const TemperBattle=preload("res://game/pet_tempering_battle.gd")
const Hub=preload("res://game/pet_paradise.gd")
const Forge=preload("res://game/pet_forging.gd")
const Stone=preload("res://game/pet_stone_ledger.gd")
const Secret=preload("res://game/pet_expedition.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_TEMPERING_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func rating_page():
	var a=altar_main("starter")
	if a==null or not btn(a.find_child("CultivationEntry",true,false)):return null
	await process_frame
	return a.get_node_or_null("PetCultivationWindow")
func temp_page(w):
	if w==null or not btn(w.find_child("TemperingEntry",true,false)):return null
	await process_frame
	return w.get_node_or_null("PetTemperingWindow")
func close_pages(w,t):
	t.queue_free();await process_frame
	w.queue_free();await process_frame
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME");var seed="";var source="";var extra=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		elif a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--supplement="):extra=a.trim_prefix("--supplement=")
	if not ck(home.get_file().begins_with("kx-temper-proof-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated original actually earned material slot"):done();return
	var sha=FileAccess.get_sha256(seed);var former=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(former[Secret.KEY].stones.get("0")==2 and former[Secret.KEY].stones.get("1")==1 and former[Forge.KEY].receipts.size()==1 and former[Forge.KEY].receipts[0].item=="620031" and former[Forge.KEY].receipts[0].picked and not former.has(R.KEY),"true former original reward/refine/merge and actual picked forge item"):done();return
	var facts=R.context(source)
	if not ck(not facts.is_empty() and facts.rows.size()==124 and facts.rows["301800"].eligible and facts.rows["301800"].raw_initial==[748,200,300,196,100],"original exact 124 eligibility rows (no inferred battle formula)"):done();return
	write_opt("user://connection.json",{"root":source,"supplement":extra})
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed(),"actual formal existing role+map startup"):done();return
	var before=disk().profile;var uid=before.pets.starter.birth6.uid
	var w=await rating_page()
	var t=await temp_page(w)
	if not ck(t!=null and t.visible and t.pay.disabled and t.model.view(ui.profile,"starter").ok and not t.model.view(ui.profile,"starter").enabled and not ui.book.tempering_enabled,"real page disabled by default, no source stat upgrade"):done();return
	await close_pages(w,t)
	write_opt(Rating.LOCAL,{"enabled":true})
	write_opt(R.LOCAL,{"enabled":true,"score1":1})
	w=await rating_page()
	if not ck(w!=null and btn(w.enroll_btn) and w.confirm.visible,"actual explicit independent UID registration"):done();return
	w.confirm.confirmed.emit();w.confirm.hide();await process_frame
	var registered=disk().profile
	if not ck(Rating.ledger(registered).get("data",{}).get("records",{}).has(uid) and registered.pets==before.pets and registered[Forge.KEY]==before[Forge.KEY] and registered[Secret.KEY]==before[Secret.KEY],"registration freezes only UID rules, no new material or ordinary star"):done();return
	t=await temp_page(w);var v=t.model.view(ui.profile,"starter")
	if not ck(v.ok and v.can and v.cost.score==1 and v.stone_balance==2 and v.goods.size()==1 and v.goods[0].item=="620031" and v.goods[0].grade==3 and v.score>1 and ui.book.tempering_enabled,"exact real quote and disclosed test-only low threshold"):print(v);done();return
	var gear=registered[Forge.KEY].receipts[0].uid
	if not ck(btn(t.pay) and t.confirm.visible and t.confirm.dialog_text.contains(gear) and t.confirm.dialog_text.contains("不可退"),"confirmation explicitly actual gear UID and nonrefundable materials"):done();return
	t.confirm.get_cancel_button().pressed.emit();await process_frame
	ck(disk().profile==registered and not ui.profile.has(R.KEY),"cancel changes no material or state")
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(btn(t.pay) and DirAccess.make_dir_absolute(lock)==OK,"real one-CAS lock protection"):done();return
	t.confirm.confirmed.emit();t.confirm.hide();await process_frame;DirAccess.remove_absolute(lock)
	ck(disk().profile==registered and not ui.profile.has(R.KEY),"failed CAS retains exact both materials and UID")
	if not ck(btn(t.pay),"retry actual same material quote"):print(t.feedback);done();return
	var quote=t.pending.duplicate(true)
	t.confirm.confirmed.emit();t.confirm.hide();await process_frame
	var after=disk().profile;var a=R.state(after,Model.new().owner(after))
	if not ck(not a.is_empty() and a.pets.has(uid) and int(a.pets[uid].tier)==1,"one actual confirmed paid local tier"):print(t.feedback);done();return
	var receipt=a.pets[uid];var hub=Hub.shared(source)
	var st=hub.stone_source.ledger(after);var fg=hub.forge_source.ledger(after)
	ck(not st.is_empty() and not fg.is_empty() and st.money==fg.money and int(st.money.stones.get("0",0))==0 and int(st.money.stones.get("1",0))==1 and int(st.money.stone_history.used["0"])==6 and int(st.money.stone_history.received["0"])==6,"actual two base stones consumed, same grade1, old/new receipt exact")
	ck(after.pets==registered.pets and after[Forge.KEY]==registered[Forge.KEY] and after[Stone.KEY]==registered[Stone.KEY] and after.gold==registered.gold and after.inventory==registered.inventory and after.xp==registered.xp,"ordinary pet, native data, grade1, XP, gold, original forge and stone history receipts retained")
	ck(fg.held.is_empty() and fg.consumed.size()==1 and fg.consumed[0].uid==gear and receipt.gear_uid==gear,"unique already-picked original gear removed from held but historical receipt not deleted")
	ck(not t.model.apply(ui.profile,quote,ui._commit_mode_candidate.bind("pets",source),int(Time.get_unix_time_from_system())).ok and disk().profile==after,"stale quote cannot consume again")
	var tamper=after.duplicate(true);tamper[R.KEY].receipts[0].qty=1
	ck(R.state(tamper,Model.new().owner(tamper)).is_empty() and hub.stone_source.ledger(tamper).is_empty() and hub.forge_source.ledger(tamper).is_empty() and TemperBattle.plan(tamper,ui.book.tempering_context,true,source).is_empty(),"tamper refuses stone, gear and battle consumers")
	var same=after.duplicate(true);var fake=receipt.duplicate(true);fake.seal=R.seal(fake);same[R.KEY].receipts.append(fake)
	ck(R.state(same,Model.new().owner(same)).is_empty(),"duplicate material or receipt refused")
	await close_pages(w,t)
	if not ck(click("返回探索"),"actual return to original field"):done();return
	var b0=Book.new();ui.book.snapshot_for_battle(b0);b0.tempering_enabled=false
	var b1=Book.new();ui.book.snapshot_for_battle(b1)
	var s0=Sim.new().setup(b0);var s1=Sim.new().setup(b1);s0.start(after,9415);s1.start(after,9415)
	var u0=s0.units.get("pet1",{});var u1=s1.units.get("pet1",{});var tag=u1.get("local_tempering",{})
	if not ck(not u0.is_empty() and not tag.is_empty() and tag.uid==uid and u1.source_pet_id=="starter" and u1.source_appearance==u0.source_appearance and u1.skills==u0.skills and u1.source_type==u0.source_type,"same-seed actual original pet roster receives only independent local tier"):print(tag);done();return
	ck(u1.max_hp==u0.max_hp+tag.gains.hp and u1.atk==u0.atk+tag.gains.atk and u1.def==u0.def+tag.gains.def and u1.spd==u0.spd+tag.gains.spd and tag.gains.hp==TemperBattle.bonus(int(u0.max_hp),300,1),"actual four finished entry stats match frozen percentages")
	var all_other=true
	for id in s1.units:
		if id!="pet1" and s1.units[id]!=s0.units.get(id):all_other=false
	ck(all_other and not TemperBattle.apply_entry(u1,after,"starter",after.pets.starter,ui.growth.initials,{uid:receipt}),"other fighters unchanged; marked same UID cannot stack twice")
	# The actual new source-backed wild scene, not a simulated receipt.
	ui.enter_battle();await process_frame;await process_frame
	if not ck(ui.screen=="battle" and ui.sim.units.get("pet1",{}).get("local_tempering",{}).get("uid")==uid,"actual normal wild battle enters with same paid UID"):done();return
	var hud=ui.stage.get_node_or_null("BattleHUD")
	ck(hud!=null and hud.temper_summary.visible and hud.temper_summary.text.contains("本机灵纹1阶"),"actual battle HUD labels four independent gains")
	if not ck(click("返回地图") and await reload_world(),"actual leave battle and cold original role reload"):done();return
	w=await rating_page();t=await temp_page(w);v=t.model.view(ui.profile,"starter")
	ck(v.ok and v.rank==1 and v.records[0]==receipt and not v.can and Hub.shared(source).forge_source.ledger(disk().profile).held.is_empty(),"actual cold tier/gear/stone contract and next expensive threshold")
	await close_pages(w,t)
	write_opt(R.LOCAL,{"enabled":false})
	w=await rating_page();t=await temp_page(w);v=t.model.view(ui.profile,"starter")
	ck(v.ok and v.rank==1 and not v.enabled and t.pay.disabled and TemperBattle.plan(disk().profile,ui.book.tempering_context,ui.book.tempering_enabled,source).is_empty(),"explicit disable pauses independent battle gains but preserves paid receipts")
	ck(FileAccess.get_sha256(seed)==sha,"prior genuine seed remains byte identical")
	evidence={"slot":ProjectSettings.globalize_path(SLOT),"base_hp":u0.max_hp,"boosted_hp":u1.max_hp,"gains":tag.gains,"ordinary_stars":after.pets.starter.total_stars,"stone_spent":2,"gear_consumed":1,"rank":1,"original_item":"620031","score":receipt.score,"only_test_gate":1}
	done()
