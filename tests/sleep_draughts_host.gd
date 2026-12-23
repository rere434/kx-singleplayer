extends "res://tests/vital_draughts_host.gd"
const Resist=preload("res://game/sleep_draughts.gd")
const Sim=preload("res://game/battle_sim.gd")
const Trio=preload("res://game/trio_branch_lessons.gd")
var audit={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("SLEEP_DRAUGHTS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":audit,"production":crafts}));quit(0 if failures.is_empty() else 1)
func overlay(id:String,target:String):
	var hud=ui.stage.get_node("BattleHUD")
	if not click("道具　·　随身药囊") and (not click("辅助") or not click("道具　·　随身药囊")):return null
	var b=hud.get_node("BattleMedicine")
	if not pick(b.rows,id) or not b.pet_targets.visible or not pick(b.pet_targets,target):return null
	return b
func actual_dose(id:String,seat:String,points:int)->bool:
	if not await actual_hero_turn():return false
	var b=overlay(id,seat)
	if not ck(b!=null and not b.use_btn.disabled and b.detail.text.contains("抗眠 +%d点"%points) and b.detail.text.contains("接下来10整轮") and b.pet_targets.item_count==2,"actual source-name selection and two real targets, proper preview"):return false
	var p=ui.profile.duplicate(true);var v=ui.sim.snapshot();var raw=FileAccess.get_file_as_bytes(SLOT);var tok=b.key
	var expected_roster=ui.sim.units[seat].source_pet_id;var expected_uid=p.pets[expected_roster].birth6.uid
	if not ck(not b.resistance.preview(p,ui.sim,id,"hero1",tok,ui.source,true).ok and not b.resistance.preview(p,ui.sim,id,"enemy1",tok,ui.source,true).ok and not b.resistance.preview(p,ui.sim,id,seat,tok,ui.source,false).ok,"only own live pet in permitted actual battle"):return false
	b.window.hide()
	if not ck(Compare.same_data(p,ui.profile) and v==ui.sim.snapshot() and raw==FileAccess.get_file_as_bytes(SLOT),"real cancel consumes no drug, no action"):return false
	b=overlay(id,seat)
	if not ck(b!=null and not b.use_btn.disabled,"reopen same actual turn"):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK,"real isolated write lock before combat consumption"):return false
	var used=press(b.use_btn);DirAccess.remove_absolute(lock)
	if not ck(used and b.window.visible and b.summary.text.contains("保存失败") and p==ui.profile and v==ui.sim.snapshot() and raw==FileAccess.get_file_as_bytes(SLOT),"failed actual disk unchanged: inventory/turn/status and bytes"):return false
	var actor=ui.sim.actor;var r=ui.sim.round_no
	if not ck(press(b.use_btn) and not b.window.visible and ui.sim.actor!=actor and ui.profile[Med.KEY].last_turn==tok,"one real owner action, durable shared turn token"):return false
	var rec=Resist.record(ui.sim.units[seat],ui.sim.round_no)
	var after=ui.profile.duplicate(true);var exp=p.duplicate(true);var cnt=int(exp.inventory[id])-1
	if cnt>0:exp.inventory[id]=cnt
	else:exp.inventory.erase(id)
	exp[Med.KEY]=after[Med.KEY].duplicate(true)
	if not ck(rec.item==id and rec.points==points and rec.pct==points and rec.roster==expected_roster and rec.uid==expected_uid and rec.started==r and rec.expires==r+11 and Compare.same_data(exp,after) and Compare.same_data(exp,disk().profile) and ui.slot_revision==FileAccess.get_sha256(SLOT),"exact own pet UID, source amount, full rounds, only item and turn receipt persisted"):return false
	var snap=ui.sim.snapshot();var f=FileAccess.get_file_as_bytes(SLOT);b.use()
	if not ck(snap==ui.sim.snapshot() and f==FileAccess.get_file_as_bytes(SLOT) and Compare.same_data(after,ui.profile),"repeat click does not pay or act again"):return false
	var hud_row={}
	for row in ui.stage.source_state.units:
		if row.id==seat:hud_row=row
	if not ck(Resist.bonus_pct(hud_row,ui.stage.source_state.round)==points,"battle display state carries same real marker"):return false
	audit[id]={"seat":seat,"start_round":r,"end_before_round":rec.expires,"points":points,"actual_persistent_quantity":cnt}
	return true
func detached(sim,seed_:int,with_dose:bool,core_pct:int=0):
	# Explicit private mechanism fixture: original 6101173 and 300526 effects,
	# not a claim that the ordinary monster naturally knows either spell.
	var c=Sim.new().setup(sim.book)
	c._v=sim._v.duplicate(true);c.units=sim.units.duplicate(true)
	c.round_no=sim.round_no;c.order=["enemy2","hero1","hero2","pet1","pet2","enemy1"];c.actor="enemy2";c.pos=0;c.result="";c.battle_id="independent-original-sleep-comparison";c.rng.seed=seed_
	c.units.enemy2.skills=["6101173"];c.units.enemy2.mp=800
	if not with_dose:c.units.pet2.erase(Resist.UNIT)
	if core_pct>0:c.units.pet2.core_sleep_resist=core_pct
	return c
func effect_present(a:Array,kind:String,target:String)->bool:return a.any(func(e):return e.kind==kind and e.target==target)
func source_probes(sim)->bool:
	var native_hit=null;var native_miss=null
	for seed_ in range(1800):
		var a=detached(sim,seed_,false);var b=detached(sim,seed_,true)
		var ra=a.act("6101173","pet2");var rb=b.act("6101173","pet2")
		if not ra.ok or not rb.ok:return false
		var base=effect_present(ra.events,"sleep","pet2")
		var resisted=rb.events.any(func(e):return e.kind=="resist" and e.target=="pet2" and e.get("sleep_draught_pct",0)==9)
		if base and resisted:
			var damage_a=ra.events.filter(func(e):return e.kind=="damage" and e.target=="pet2")
			var damage_b=rb.events.filter(func(e):return e.kind=="damage" and e.target=="pet2")
			if not ck(damage_a==damage_b and not effect_present(rb.events,"sleep","pet2"),"actual original magic damage unchanged; matching seed applied sleep without pill and resisted with pill"):return false
			native_hit={"seed":seed_,"base_sleep":true,"pill_sleep":false,"damage":damage_a};break
	if not ck(native_hit!=null,"original 6101173 true hit comparison found, actual spell cost and damage exist"):return false
	var school_hit=null
	# The actual already-supported school module uses the raw 20/70% two-target
	# contract. We exercise its genuine cast operation on a detached combat copy.
	var row={"targets":2,"monster_pct":70,"person_pct":20,"turns":2,"sleep_refresh":true,"sleep_escape_pct":15,"sleep_wake_on_damage":false}
	for seed_ in range(1800):
		var a=detached(sim,seed_,false);var b=detached(sim,seed_,true);var ea=[];var eb=[]
		Trio.apply_sleep(a,ea,a.units.enemy2,row,"pet2",["pet2","hero1"])
		Trio.apply_sleep(b,eb,b.units.enemy2,row,"pet2",["pet2","hero1"])
		if effect_present(ea,"sleep","pet2") and eb.any(func(e):return e.kind=="resist" and e.target=="pet2" and e.get("sleep_draught_pct",0)==9):
			school_hit={"seed":seed_,"base":ea,"pill":eb};break
	if not ck(school_hit!=null,"actual 300526 school sleep processing is separately resisted"):return false
	audit.original_spell_comparison={"pet_spell":native_hit,"school_spell":school_hit,"note":"Independent controlled copies, not ordinary enemy skill assignments"}
	return true
func play_one()->bool:
	var sim=ui.sim;var r=sim.auto_step() if sim.actor.begins_with("enemy") else sim.act("defend",sim.actor)
	if not r.ok:return false
	ui.handle_turn(r);ui.auto_t.stop();await process_frame;return true
func run():
	root.size=Vector2i(1000,600);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-sleep-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated normal account"):finish();return
	put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"no free money, no extra pets or antiserum"):finish();return
	for i in range(1,8):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"actual ordinary win "+str(i)):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==60 and pg.model.verified_herbs.size()==155 and pg.model.resist.items.size()==21,"real complete 5 source recipes + all previous branches"):finish();return
	var bill=0
	for rid in ["11301","11302","11303","11304","11305","11301","11301"]:
		bill+=pg.model.fee(rid)
		if not await one_recipe(pg,rid,false):finish();return
	if not ck(pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100060",0)==2 and ui.profile.inventory.get("1100064",0)==1 and bill==124 and ui.profile.gold==380,"full native chain, predecessor drugs consumed, two extra low pills, real commissions"):finish();return
	if not ck(close_alchemy() and click("捕兽与出征") and click("孵化所"),"use actual earned gold to buy native pet"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"actual original catalog"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and press(hp.buy_btn) and press(hp.confirm_btn) and await wait_until(func():return hp.service.remaining()==0,6000),"actually paid native sea lion egg; local expedited timer only"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.gold==340,"real own two pets with verified birth UID"):finish();return
	audit.gold_after_craft_and_egg=ui.profile.gold;audit.commission_bill=bill;audit.earned_wins=ui.profile.wins
	if not ck(click("返回探索"),"leave actual hatchery"):finish();return
	# Only this interval experiment uses a documented local guard multiplier.
	# Actual earnings/crafting above used stock combat settings.
	put("user://rules.local.json",{"guard_factor":0.05})
	if not ck(await reload_host() and click("进入斗法") and ui.stage.loaded.pet2 and ui.sim._v.guard_factor==0.05,"cold host, actual ordinary fight with both native identities; isolated guard setting for long round test"):finish();return
	if not await actual_dose("1100060","pet1",3):finish();return
	if not await actual_dose("1100064","pet2",9):finish();return
	var sim=ui.sim
	if not ck(Resist.bonus_pct(sim.units.pet1,sim.round_no)==3 and Resist.bonus_pct(sim.units.pet2,sim.round_no)==9 and Resist.bonus_pct(sim.units.hero1,sim.round_no)==0,"independent pets not party-wide; no stat buff on actor"):finish();return
	if not source_probes(sim):finish();return
	if not ck(await actual_hero_turn(),"next owner action"):finish();return
	var b=overlay("1100060","pet2");var frozen=sim.snapshot();var before=ui.profile.duplicate(true)
	if not ck(b!=null and b.use_btn.disabled and b.detail.text.contains("更强") and int(before.inventory["1100060"])==1 and sim.snapshot()==frozen,"weaker actual pill cannot overwrite stronger; retained one dose"):finish();return
	b.window.hide()
	var end1=int(sim.units.pet1[Resist.UNIT].expires);var end2=int(sim.units.pet2[Resist.UNIT].expires)
	var rounds=[]
	for i in 100:
		if sim.round_no>=maxi(end1,end2):break
		if sim.result!="" or sim.units.pet1.hp<=0 or sim.units.pet2.hp<=0:break
		if not await play_one():finish();return
		if rounds.is_empty() or rounds[-1]!=sim.round_no:rounds.append(sim.round_no)
		if sim.round_no<end1 and Resist.bonus_pct(sim.units.pet1,sim.round_no)!=3:break
		if sim.round_no<end2 and Resist.bonus_pct(sim.units.pet2,sim.round_no)!=9:break
	if not ck(sim.round_no>=maxi(end1,end2) and sim.units.pet1.hp>0 and sim.units.pet2.hp>0 and not sim.units.pet1.has(Resist.UNIT) and not sim.units.pet2.has(Resist.UNIT),"actual complete round advance naturally expires both without entering next active turn under modifier"):finish();return
	audit.actual_rounds=rounds;audit.expired_round=sim.round_no
	if not ck(ui.profile.gold==340 and ui.profile.wins==7 and Compare.same_data(before,ui.profile) and Compare.same_data(before,disk().profile),"expiry no new pay, no reward or permanent stat/save field"):finish();return
	if not ck(await auto_win() and ui.profile.wins==8 and ui.profile.gold==412 and click("返回地图") and await reload_host() and Compare.same_data(ui.profile,disk().profile),"actual original encounter settlement after waiting, no duplicate award on cold start"):finish();return
	if not ck(click("进入斗法") and ui.sim.units.pet1.source_pet_id=="starter" and ui.sim.units.pet2.source_pet_id=="hatched_1" and not ui.sim.units.pet1.has(Resist.UNIT) and not ui.sim.units.pet2.has(Resist.UNIT) and ui.profile.inventory.get("1100060",0)==1 and not ui.profile.inventory.has("1100064"),"new battle no status replay; actual item stock persists, same individuals"):finish();return
	audit.final_gold=ui.profile.gold;audit.final_wins=ui.profile.wins
	finish()
