extends "res://tests/ordinary_addition_twelve_host.gd"
# The sample has no real battle model for these 22 seal species. This test
# installs exactly ONE source-valid, inactive pet in an isolated COPIED
# profile as a clearly labeled control fixture, NOT a normal acquisition.
const Seal=preload("res://game/equipment_seal_smith.gd")
const Source=preload("res://game/equipment_seal_source.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Journal=preload("res://game/pet_journal.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_SEAL_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func same_native(a,b)->bool:return JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
func pick_seal(pg,id:String,key:String)->bool:
	var g=pg.gear_ids.find(id);var p=pg.pet_keys.find(key)
	if g<1 or p<0:return false
	pg.gears.select(g);pg.gears.item_selected.emit(g)
	pg.pets.select(p);pg.pets.item_selected.emit(p)
	return pg.picked_gear==id and pg.picked_pet==key
func seal_page_open():
	if not click("装备封印 · 幻兽"):return null
	return ui.body.find_child("EquipmentSeal",true,false)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-equip-seal-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"exact isolated copied M44 host only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var id="133081";var dest="133082"
	if not ck(int(old.wins)==14 and int(old.gold)==3781 and State.record(old,id).uid==1 and State.record(old,id).rank==1 and State.record(old,"431122").rank==12,"verified prior M44 host checkpoint; no fictitious silver/items/credit"):finish();return
	if not ck(await start_host() and Credit.balance(Credit.ledger(ui.profile))==0 and ui.book.seal_source.species.size()==22 and ui.growth.initials.rows.has("413200"),"cold source-loaded host, no retroactive contribution or fabricated seal pet acquisition"):finish();return
	var src=ui.book.seal_source;var count=0;var roles={}
	for sid in src.rows:
		count+=src.rows[sid].size();var spec=src.species[sid];roles[spec.stat]=int(roles.get(spec.stat,0))+1
	ck(count==2662 and roles=={"atk":7,"hp":7,"spd":5,"def":3} and src.ranges.size()==17 and src.fees.MoveSealOutMoney==100000 and src.effect("415000",30,"180000").value==65 and src.effect("413200",30,id).value==55,"real complete Seal.ini, distinct four stat groups and exact current values")
	# Fixture pet intentionally has no source acquisition receipt; cannot be
	# battlefield-deployed under the sample. The only injected object is this pet.
	var key="fixture_seal_413200";var pet={"name":"魔法精灵鼠","type_id":"413200","avatar":"monster_178","origin":"local_seal_control_fixture","level":30,"total_stars":30,"xp":7,"loyalty":80,"deployed":false,"attrs":{"hp":500,"atk":60,"def":55,"spd":25}}
	var rng=RandomNumberGenerator.new();rng.seed=45
	if not ck(ui.growth.initials.assign_new(pet,key,rng,"isolated-m45-seal-control-fixture-413200") and ui.growth.initials.inspect(pet).ok,"explicit source-valid independent controlled birth, not actual obtained pet"):finish();return
	var uid=pet.birth6.uid
	ui.profile.pets[key]=pet.duplicate(true);ui.save()
	if not ck(open_bag(),"actual inventory"):finish();return
	var pg=seal_page_open()
	if not ck(pg!=null and pick_seal(pg,id,key) and pg.seal_button.disabled and pg.info.text.contains("贡献") and pg.diagnostics.seal_skin in ["Seal_SealBG","2011_official_layout_reconstruction"] and pg.art.diagnostics.Equip_EquipZf2BG.loaded,"true reference-backed UI refuses insufficient contribution, original release skin loaded"):finish();return
	if not ck(pg.pet_pic.texture!=null and (pg.equip_pic.texture!=null or pg.icon_note.text.contains("原装备图标缺件")),"actual original portrait and actual equipment icon or explicit source-missing label; no fake body"):finish();return
	if not ck(click("返回背包") and click("返回探索"),"return to actual world"):finish();return
	# Earn, do not give, original contribution inputs for this local extension.
	if not ck(await duel() and Credit.balance(Credit.ledger(ui.profile))==1,"one real ordinary victory at default one contribution"):finish();return
	# A test-only tuning override earns ten on the second actual victory; no
	# receipt/points are injected and no production default is changed.
	var tuning=FileAccess.open(Credit.OVER,FileAccess.WRITE);tuning.store_string(JSON.stringify({"local_contribution_per_ordinary_win":10}));tuning.close()
	if not ck(await duel() and Credit.balance(Credit.ledger(ui.profile))==11,"one real ordinary victory at explicit isolated contribution rate ten"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Credit.OVER))
	ck(Credit.config().local_contribution_per_ordinary_win==1,"default restored, prior earned credit not recalculated")
	var credit=Credit.ledger(ui.profile);var money=int(ui.profile.gold)
	var res={"result":"win","battle_id":ui.profile.claimed.back()}
	ck(Credit.settle(ui.profile,true,res)=="" and Credit.ledger(ui.profile)==credit and Credit.settle(ui.profile,false,res)=="","repeat ticket or special encounter grants no extra contribution")
	if not ck(open_bag(),"return actual equipment after earned contribution"):finish();return
	pg=seal_page_open()
	if not ck(pg!=null and pick_seal(pg,id,key) and not pg.seal_button.disabled,"real seal operation enabled with earned resources and inactive control pet"):finish();return
	var marker=State.record(ui.profile,id).duplicate(true);var base=model(ui.profile).units.hero1.duplicate(true)
	var bad=ui.profile.duplicate(true);bad.pets[key].deployed=true
	ck(not pg.smith.preview(bad,"seal",id,key).ok,"deployed source pet rejected")
	bad=ui.profile.duplicate(true);bad.pets[key].relief_deputy=1
	ck(not pg.smith.preview(bad,"seal",id,key).ok,"reserve assignment prevents transfer")
	bad=ui.profile.duplicate(true);bad.pets[key].total_stars=29
	ck(not pg.smith.preview(bad,"seal",id,key).ok and not pg.smith.preview(ui.profile,"seal","431122",key).ok,"wrong star and wrong slot rejected")
	bad=ui.profile.duplicate(true);bad.pets.duplicate_test=pet.duplicate(true)
	ck(not pg.smith.preview(bad,"seal",id,key).ok,"duplicate birth UID rejected")
	var bytes=FileAccess.get_file_as_bytes(SLOT);pg.seal_button.pressed.emit()
	ck(pg.confirm.visible and pg.smith.pending.q.silver==100 and pg.smith.pending.q.credit==1 and bytes==FileAccess.get_file_as_bytes(SLOT),"confirmation exact source fees converted, no mutation before decision")
	pg.reject.pressed.emit();ck(bytes==FileAccess.get_file_as_bytes(SLOT),"cancellation atomic")
	pg.seal_button.pressed.emit();var writer=pg.persist_profile;var token=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(bytes==FileAccess.get_file_as_bytes(SLOT) and not pg.smith.commit(ui.profile,token,writer).ok,"failed writer and replay atomic")
	pg.seal_button.pressed.emit();pg.confirm.pressed.emit()
	var mark=State.record(disk().profile,id)
	if not ck(not disk().profile.pets.has(key) and same_native(mark.seal.pet,pet) and mark.uid==marker.uid and mark.rank==marker.rank and mark.socket==marker.socket and mark.wear==marker.wear and int(ui.profile.gold)==money-100 and Credit.balance(Credit.ledger(ui.profile))==10,"actual seal moves EXACT pet into one existing physical UID; costs paid, previous upgrades preserved"):finish();return
	await continuation(pg,id,dest,pet,key,base)
func continuation(pg,id:String,dest:String,pet:Dictionary,key:String,base:Dictionary):
	var uid=pet.birth6.uid
	ck(not State.pure_wear(ui.profile,id) and State.protected_id(ui.profile,id) and not pg.smith.preview(ui.profile,"seal",id,key).ok,"seal protected against ordinary sale and duplicate insertion")
	var history=Journal.project(ui.profile,ui.growth.initials).individuals.filter(func(r):return r.uid==uid)
	ck(history.size()==1 and history[0].location=="sealed" and not history[0].deployed,"journal identifies real sealed location, no false acquisition/release")
	var enhanced=model(ui.profile)
	ck(enhanced.units.hero1.def==base.def+55,"actual complete battle stat gains raw +55 defense")
	var naked=ui.profile.duplicate(true);naked.armor_worn_v1.erase("robe")
	var erased=naked.duplicate(true);erased[State.KEY].pieces[id].erase("seal")
	ck(model(naked).units.hero1.def==model(erased).units.hero1.def,"unequipped seal contributes zero")
	var duplicate=ui.profile.duplicate(true);duplicate.pets[key]=pet.duplicate(true)
	ck(State.inspect(duplicate).is_empty(),"duplicate active roster+sealed record invalid")
	var bad_source=ui.profile.duplicate(true);bad_source[State.KEY].pieces[id].seal.value=99999
	ck(not Seal.battle_issue(bad_source,ui.book,ui.growth.initials).is_empty(),"changed raw seal value rejected before battle")
	if not ck(click("返回背包"),"leave seal UI"):finish();return
	var q=open_smith()
	if not ck(mend(q,id,dest) and same_native(State.record(disk().profile,dest).seal.pet,pet) and State.record(ui.profile,dest).uid==1 and click("返回人物背包"),"real quality upgrade keeps same physical sealed pet, socket and enhancement"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法") and not ui.profile.pets.has(key) and State.record(ui.profile,dest).seal.pet.birth6.uid==uid,"cold real battle retains exact stored individual"):finish();return
	var def_sealed=int(ui.sim.units.hero1.def)
	if not ck(await auto_win() and click("返回地图") and Credit.balance(Credit.ledger(ui.profile))==11 and open_bag(),"actual next battle victory using sealed gear, credit from new real ticket"):finish();return
	pg=seal_page_open()
	if not ck(pg!=null and pick_seal(pg,dest,"") and not pg.release_button.disabled,"actual release visible after restart"):finish();return
	var full=ui.profile.duplicate(true)
	for i in range(30):full.pets["full-"+str(i)]=ui.profile.pets.values()[0].duplicate(true)
	ck(not pg.smith.preview(full,"release",dest).ok,"overflow roster cannot lose sealed pet")
	var col=ui.profile.duplicate(true);col.pets[key]=ui.profile.pets.values()[0].duplicate(true)
	var alt=pg.smith.preview(col,"release",dest)
	ck(alt.ok and alt.return_key!=key,"occupied original roster key returns to unique safe key")
	var pay=int(ui.profile.gold);var gear=State.record(ui.profile,dest).duplicate(true);def_sealed=int(model(ui.profile).units.hero1.def)
	pg.release_button.pressed.emit();pg.confirm.pressed.emit()
	var after=State.record(ui.profile,dest)
	if not ck(same_native(ui.profile.pets[key],pet) and disk().profile.pets[key].birth6.uid==uid and not after.has("seal") and after.uid==gear.uid and after.rank==gear.rank and after.socket==gear.socket and int(ui.profile.gold)==pay-1000 and Credit.balance(Credit.ledger(ui.profile))==1,"real release exact unchanged source pet and physical gear, charged 1000/10 only"):finish();return
	if not ck(click("返回背包") and click("返回探索") and await reload_host() and click("进入斗法") and not State.record(ui.profile,dest).has("seal") and ui.sim.units.hero1.def==def_sealed-55,"cold next battle removes only seal defense; exact source pet still in roster"):finish();return
	measures={"sample_control_pet_not_normally_obtained":true,"species":22,"rows":2662,"earned_real_wins":3,"isolated_second_win_contribution_rate":10,"uid":uid,"physical_gear_uid":1,"from":id,"to":dest,"raw_defense":55,"sealed_defense":def_sealed,"released_defense":ui.sim.units.hero1.def,"actual_release_credit":1}
	finish()
