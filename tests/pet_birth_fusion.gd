extends "res://tests/native_pet_traits.gd"
const K=preload("res://game/pet_birth_stats.gd")
var info={}
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("PET_BIRTH_FUSION ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"measurements":info}));quit(0 if failures.is_empty() else 1)
func launch():
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	return ui.scan_result.get("ok",false)
func run()->void:
	root.size=Vector2i(1280,760)
	var tmp=OS.get_environment("KX_TRAIT_TMP")
	if not ck(tmp.get_file().begins_with("kx-traits-") and ProjectSettings.globalize_path(SLOT).begins_with(tmp+"/") and not FileAccess.file_exists(SLOT),"disposable data only"):finish();return
	var catalog=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
		if a.begins_with("--test-index="):catalog=a.trim_prefix("--test-index=")
	var book=Book.new();book.setup();var gp=Growth.new().setup(book);var svc=Birth.new();svc.load_local(external)
	var loaded=gp.load_birth_source(external,"");var birth=gp.initials
	if not ck(loaded.ok and loaded.rows>100 and loaded.bridges==0 and birth.rows["200110"].name=="火云老道","actual 5670, real species row, no speculative codex bridge"):finish();return
	info["local_rows"]=loaded.rows
	ck(birth.rows.has("212300") and birth.rows["212300"].name=="福娃" and birth.rows["212300"].bounds.hp==[8,252],"real 5670 numeric leading spaces do not discard a valid unique species")
	var meta=birth.rows["200110"];var lower=[8,5,2,1,2,0];var upper=[280,100,83,54,112,100]
	for i in 6:ck(meta.bounds[K.Keys[i]]==[lower[i],upper[i]],"real lower/upper field "+K.Keys[i])
	birth.rolls.seed=617
	var p=svc.candidate(gp,4,0,"星云").profile
	for key in p.pets:ck(birth.inspect(p.pets[key]).ok,"formal new game: genuine independent origin "+key)
	var saved=p.duplicate(true);var sig=JSON.stringify(saved);var puid=p.pets.pet1.birth6.uid;var fuid=p.pets.feed1.birth6.uid
	ck(puid!=fuid and p.pets.pet1.birth6.current==p.pets.pet1.birth6.born and p.pets.pet1.birth6.current!=p.pets.feed1.birth6.current,"not mean nor copy donor: unique records")
	var original=gp.fusion_preview(p);ck(original.ok and original.basis=="individual6" and JSON.stringify(p)==sig,"preview uses true six without changes")
	if not original.ok:finish();return
	info["actual_born_primary"]=p.pets.pet1.birth6.born;info["actual_born_donor"]=p.pets.feed1.birth6.born
	ck(original.before==p.pets.pet1.birth6.current and original.before.get("hp")!=p.pets.pet1.attrs.hp and not original.before.has("spd"),"base vs growth vs six comparator")
	var history=p.duplicate(true)
	# Controlled historical HP example only; not a claim that our two actual RNG pets have 238 and 258.
	for i in 6:
		var k=K.Keys[i]
		history.pets.pet1.birth6.born[k]=lower[i];history.pets.pet1.birth6.current[k]=lower[i]
		history.pets.feed1.birth6.born[k]=upper[i];history.pets.feed1.birth6.current[k]=upper[i]
	history.pets.pet1.birth6.born.hp=238;history.pets.pet1.birth6.current.hp=238
	history.pets.feed1.birth6.born.hp=258;history.pets.feed1.birth6.current.hp=258
	var pre=gp.fusion_preview(history);ck(pre.after.hp==253 and pre.gains.hp==15 and pre.gains.luck==0,"238→253 historical HP; luck disabled independently")
	var bm=Sim.new().setup(book);bm.start(history,72);var prev=bm.units.pet2.duplicate(true)
	var used=gp.fuse(history);var am=Sim.new().setup(book);am.start(history,72);var after=am.units.pet2
	ck(used.ok and history.pets.pet1.birth6.born.hp==238 and history.pets.pet1.birth6.current.hp==253 and not history.pets.has("feed1"),"writes current not immutable birth; consumes only donor")
	for k in ["hp","mp","atk","def","spd"]:
		ck(after[k]-prev[k]==used.combat_gains["agi" if k=="spd" else k],"actual normal combat "+k)
	info["controlled_real_combat_deltas"]=used.combat_gains
	var before_level=history.pets.pet1.birth6.duplicate(true);history.pets.pet1.xp=book.values.pet_level_xp-1
	ck(gp.claim_reward(history,{"result":"win","battle_id":"unique-proof"}).ok and history.pets.pet1.level>p.pets.pet1.level and history.pets.pet1.birth6==before_level and history.pets.feed1.birth6.uid!=fuid and birth.inspect(history.pets.feed1).ok,"pet level growth independent; winning after consuming supplies a new actual individual")
	var disk=JSON.parse_string(JSON.stringify(history));var before_read=disk.duplicate(true)
	ck(birth.inspect(disk.pets.pet1).ok and int(disk.pets.pet1.birth6.current.hp)==253 and disk.pets.pet1.birth6.uid==puid and disk==before_read,"JSON read does not reroll")
	for mutated in ["current","type","source","uid","mix"]:
		var bad=p.duplicate(true)
		match mutated:
			"current":bad.pets.pet1.birth6.current.hp=1
			"type":bad.pets.pet1.birth6.type_id="220100"
			"source":bad.pets.pet1.birth6.client="different"
			"uid":bad.pets.feed1.birth6.uid=puid
			"mix":bad.pets.feed1.erase("birth6")
		var same=bad.duplicate(true);ck(not gp.fuse(bad).ok and bad==same,"invalid/unknown data refuses without mutation "+mutated)
	var old=gp.new_profile();ck(gp.fusion_preview(old).basis=="legacy_panel" and not old.pets.pet1.has("birth6"),"old profiles intentionally have NO invented individual")
	var modelonly={"pid":28,"name":"火云老道","model_id":"101","initial":{"hp":{"min":8,"max":279}},"sources":{}}
	var index="user://pet6-test-index.json"
	var w=FileAccess.open(index,FileAccess.WRITE);w.store_string(JSON.stringify({"schema":"kx.codex/1","pets":[modelonly],"pet_count":1}));w.close()
	ck(gp.load_birth_source(external,index).bridges==0 and gp.initials.rows["200110"].bounds.hp==[8,280],"equal name/model or numeric coincidences never make bridge")
	modelonly.sources.species_bound_bridge={"type_id":"200110","client_version":"5670","bound_semantics":"individual_initial_integer_points","source_ref":"controlled fixture – not evidence of live mapping","codex_fields":["hp"]}
	w=FileAccess.open(index,FileAccess.WRITE);w.store_string(JSON.stringify({"schema":"kx.codex/1","pets":[modelonly],"pet_count":1}));w.close()
	ck(gp.load_birth_source(external,index).bridges==1 and gp.initials.rows["200110"].bounds.hp==[8,279] and gp.initials.rows["200110"].conflicts.hp.client==[8,280] and gp.initials.rows["200110"].bounds.agi==[2,112],"explicit equivalent documented fields: codex first; conflicting client value retained; unmapped fields kept")
	ck(not gp.initials.inspect(p.pets.pet1).ok and JSON.stringify(p)==sig,"external source/bridge changed: existing records untouched; no migration")
	modelonly.pid=29;var clone=modelonly.duplicate(true);clone.pid=28
	w=FileAccess.open(index,FileAccess.WRITE);w.store_string(JSON.stringify({"schema":"kx.codex/1","pets":[modelonly,clone],"pet_count":2}));w.close()
	ck(gp.load_birth_source(external,index).bridges==0,"ambiguous two official PIDs for one client species rejected")
	if catalog!="":ck(gp.load_birth_source(external,catalog).bridges==0,"actual imported user codex: no implied name-only links")
	# Explicit upper-only source: retain client minimum and any unrelated bounds.
	modelonly.sources.species_bound_bridge.codex_fields=[]
	modelonly.sources.species_bound_bridge.codex_bounds={"hp":["max"]}
	modelonly.initial.hp={"min":99,"max":271}
	w=FileAccess.open(index,FileAccess.WRITE);w.store_string(JSON.stringify({"schema":"kx.codex/1","pets":[modelonly],"pet_count":1}));w.close()
	ck(gp.load_birth_source(external,index).bridges==1 and gp.initials.rows["200110"].bounds.hp==[8,271],"individual bound precedence, other side stays actual local 8 not synthetic 99")
	var base=JSON.parse_string(FileAccess.get_file_as_string(K.BASE))
	for invalid in [{"rate_weight_percent":{"luck":false}},{"combat_per_point":{"agi":11}},{"no":0},{"rate_weight_percent":{"luck":2.5}}]:
		ck(not K.policy_for(base,invalid).ok,"invalid local override refuses "+str(invalid))
	w=FileAccess.open(K.OVER,FileAccess.WRITE);w.store_string('{"rate_weight_percent":{"luck":100},"combat_per_point":{"agi":0,"mp":2}}');w.close()
	gp.load_birth_source(external,"");var tune=gp.fusion_preview(history)
	var paired=p.duplicate(true);paired.pets.pet1.birth6.current.luck=paired.pets.pet1.birth6.born.luck;paired.pets.feed1.birth6.current.luck=100;var tuned=gp.fusion_preview(paired)
	ck(tuned.ok and tuned.rates.luck==.75 and tuned.combat_gains.mp==2*tuned.gains.mp and tuned.combat_gains.agi==0 and not tuned.combat_gains.has("luck"),"actual disk local override changes rate + projections, luck does not affect crit")
	w=FileAccess.open(K.OVER,FileAccess.WRITE);w.store_string('{}');w.close()
	if not ck(await launch() and click("创建人物 · 选择原生幻兽"),"real new game UI"):finish();return
	var form=get_form(ui.body,"_select_school");form.name_input.text="山岚";form.name_input.text_changed.emit("山岚")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存"),"formal initial saved, no old save touched"):finish();return
	await process_frame;ui.pet_page();await process_frame
	var altar=get_form(ui.body,"perform")
	if not ck(altar!=null and click("选择 火云老道·副宠") and click("查看初值来源与折算") and click("幻化"),"actual six-stat altar UI; source panel shown; confirmation pending"):finish();return
	var ub=ui.profile.duplicate(true);var ud=ui.growth.fusion_preview(ui.profile);ui.block_save=true;var on_disk=FileAccess.get_file_as_string(SLOT)
	ck(click("确认消耗副宠并幻化") and ui.profile==ub and FileAccess.get_file_as_string(SLOT)==on_disk and ui.profile.pets.has("feed1"),"actual failed save leaves donor, grass, six birth stats, disk unchanged")
	ui.block_save=false;ck(click("幻化") and click("确认消耗副宠并幻化") and not ui.profile.pets.has("feed1"),"retry commits and consumes at most once")
	var committed=ui.profile.pets.pet1.birth6.duplicate(true)
	ck(committed.born==ub.pets.pet1.birth6.born and committed.current==ud.after and not click("确认消耗副宠并幻化"),"real button updates precisely displayed gains")
	ui.free();ui=null;await process_frame
	if not ck(await launch(),"cold application reads save"):finish();return
	ui.growth.load_birth_source(external,"");ck(ui.growth.initials.inspect(ui.profile.pets.pet1).ok and int(ui.profile.pets.pet1.birth6.current.hp)==int(committed.current.hp) and ui.profile.pets.pet1.birth6.uid==committed.uid and not ui.profile.pets.has("feed1"),"genuine recovered individual/UID, no respawned donor")
	finish()
