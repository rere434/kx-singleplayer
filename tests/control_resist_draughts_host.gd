extends "res://tests/sleep_draughts_host.gd"
const School=preload("res://game/school_control.gd")
var treated={}
func finish():
	if failures.is_empty() and not audit.has("final"):ck(false,"complete actual route must reach final cold battle")
	if is_instance_valid(ui):ui.free()
	print("CONTROL_RESIST_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":audit,"production":crafts}));quit(0 if failures.is_empty() else 1)
func any_human_turn()->bool:
	var limit=Time.get_ticks_msec()+40000
	while ui.sim.result=="" and Time.get_ticks_msec()<limit:
		await process_frame
		var hud=ui.stage.get_node("BattleHUD")
		hud.execution_until=0;hud._process(.001)
		if ui.sim.actor in ["hero1","hero2"] and not hud.cast_lock:return true
		if ui.sim.actor.begins_with("enemy"):ui.auto_t.timeout.emit()
		elif not hud.cast_lock and not click("防御"):return false
	return false
func dose_group(id:String,seat:String,points:int)->bool:
	if not ck(await any_human_turn(),"actual living human available for "+id+", round "+str(ui.sim.round_no)+", result "+str(ui.sim.result)):return false
	var g=Resist.family(id);var label=Resist.title(g)
	var b=overlay(id,seat)
	if not ck(b!=null and not b.use_btn.disabled and b.detail.text.contains(label+" +%d点"%points) and b.pet_targets.item_count==2,"real target selection and exact group "+id):return false
	var p=ui.profile.duplicate(true);var v=ui.sim.snapshot();var bytes=FileAccess.get_file_as_bytes(SLOT);var token=b.key;var u=ui.sim.units[seat]
	var expected_uid=p.pets[u.source_pet_id].birth6.uid
	var other={}
	for family in Resist.GROUPS:
		if family!=g:
			var k=Resist.unit_key(family)
			if u.has(k):other[k]=u[k].duplicate(true)
	if not ck(not b.resistance.preview(p,ui.sim,id,"hero1",token,ui.source,true).ok and not b.resistance.preview(p,ui.sim,id,"enemy1",token,ui.source,true).ok,"no actor/enemy target "+id):return false
	b.window.hide()
	if not ck(Compare.same_data(p,ui.profile) and v==ui.sim.snapshot() and bytes==FileAccess.get_file_as_bytes(SLOT),"actual cancel no turn/stock "+id):return false
	b=overlay(id,seat)
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(b!=null and DirAccess.make_dir_absolute(lock)==OK,"real write lock "+id):return false
	var denied=press(b.use_btn);DirAccess.remove_absolute(lock)
	if not ck(denied and b.window.visible and b.summary.text.contains("保存失败") and v==ui.sim.snapshot() and Compare.same_data(p,ui.profile) and bytes==FileAccess.get_file_as_bytes(SLOT),"actual rejected use atomic "+id):return false
	var old_actor=ui.sim.actor;var r=ui.sim.round_no
	if not ck(press(b.use_btn) and not b.window.visible and ui.sim.actor!=old_actor and ui.profile[Med.KEY].last_turn==token,"single actual human action "+id):return false
	var rec=Resist.record(ui.sim.units[seat],ui.sim.round_no,g)
	var expected=p.duplicate(true);var cnt=int(expected.inventory[id])-1
	if cnt>0:expected.inventory[id]=cnt
	else:expected.inventory.erase(id)
	expected[Med.KEY]=ui.profile[Med.KEY].duplicate(true)
	if not ck(rec.item==id and rec.uid==expected_uid and rec.points==points and rec.pct==points and rec.started==r and rec.expires==r+11 and Compare.same_data(expected,ui.profile) and Compare.same_data(expected,disk().profile),"exact points/UID/rounds and payment "+id):return false
	for k in other:
		if not ck(ui.sim.units[seat][k]==other[k],"same individual other independent state untouched "+k):return false
	var state_after=ui.sim.snapshot();var raw_after=FileAccess.get_file_as_bytes(SLOT);b.use()
	if not ck(ui.sim.snapshot()==state_after and FileAccess.get_file_as_bytes(SLOT)==raw_after,"duplicate use no-op "+id):return false
	var display={}
	for row in ui.stage.source_state.units:
		if row.id==seat:display=row
	if not ck(Resist.bonus_pct(display,ui.stage.source_state.round,g)==points,"actual stage authoritative status marker "+id):return false
	audit[id]={"group":g,"start":r,"expires_before":rec.expires,"seat":seat,"amount":points,"remaining_inventory":cnt}
	treated[seat+"/"+g]={"seat":seat,"group":g,"points":points,"expires":rec.expires}
	return true
func copy_cast(s,seed_:int,id:String,row:Dictionary,group:String,with_:bool,core:int):
	# Real source-verified skill row, actual engine cast on the independent
	# copy only. The ordinary monsters do NOT inherit this fixture caster skill.
	var c=Sim.new().setup(s.book);c._v=s._v.duplicate(true);c.units=s.units.duplicate(true);c.order=["enemy2","hero1","hero2","pet1","pet2","enemy1"];c.actor="enemy2";c.pos=0;c.round_no=s.round_no;c.battle_id="private-control-comparison";c.result="";c.rng.seed=seed_
	c.units.enemy2.skills=[id];c._school_rows[id]=row.duplicate(true)
	c.units.pet2["core_"+group+"_resist"]=core
	if not with_:c.units.pet2.erase(Resist.unit_key(group))
	return c
func probes(s)->bool:
	var school=s.book.combat_school_advanced[3];var diffs={}
	for g in [Resist.STONE,Resist.CONFUSION]:
		var id=School.STONE if g==Resist.STONE else School.CONFUSE
		var row=school.rows.get(id,{})
		if not ck(not row.is_empty() and row.targets==2 and row.person_pct==20 and row.monster_pct==70 and row.turns==2 and row.has("route_proof"),"actual loaded native source row and provenance "+id):return false
		var out={}
		for seed_ in 2000:
			var a=copy_cast(s,seed_,id,row,g,false,30);var b=copy_cast(s,seed_,id,row,g,true,30);var mp=int(a.units.enemy2.mp)
			var pa=a.act(id,"pet2");var pb=b.act(id,"pet2")
			if not pa.ok or not pb.ok:ck(false,"actual native cloned skill accepted "+id+" "+str(pa.get("message","")));return false
			if effect_present(pa.events,g,"pet2") and pb.events.any(func(e):return e.kind=="resist" and e.target=="pet2" and e.get(g+"_draught_pct",0)==9 and e.get(g+"_resist_pct",0)==39 and e.get("chance_pct",0)==20):
				var ea=pa.events.filter(func(e):return e.target=="hero1");var eb=pb.events.filter(func(e):return e.target=="hero1")
				if not ck(a.units.enemy2.mp==mp-row.cost and b.units.enemy2.mp==mp-row.cost and not effect_present(pb.events,g,"pet2") and a.rng.state==b.rng.state and ea==eb,"real native cast same mana and second target/RNG, only selected pet control blocked "+id):return false
				out={"skill":id,"seed":seed_,"cost":row.cost,"without":pa.events,"with":pb.events};break
		if not ck(not out.is_empty(),"real original school cast comparison "+g):return false
		diffs[g]=out
	audit.mechanism=diffs
	print("CONTROL_RESIST_SOURCE_PROOFS ",JSON.stringify(diffs))
	return true
func run():
	root.size=Vector2i(1000,600);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-control-resist-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"genuine fresh formal adventure profile"):finish();return
	put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"no gifts or test injected assets"):finish();return
	for i in range(1,15):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"actual normal victory "+str(i)):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==79 and pg.model.verified_herbs.size()==199 and pg.model.resist.items.size()==27,"real source catalog all verified"):finish();return
	var bill=0
	for rid in ["11101","11102","11103","11104","11105","11201","11202","11203","11204","11205","11101","11201","11301","11101"]:
		bill+=pg.model.fee(rid)
		if not await one_recipe(pg,rid,false):finish();return
	if not ck(bill==248 and ui.profile.gold==760 and pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100054",0)==1 and ui.profile.inventory.get("1100059",0)==1 and ui.profile.inventory.get("1100050",0)==2 and ui.profile.inventory.get("1100055",0)==1 and ui.profile.inventory.get("1100060",0)==1,"actual whole both recipe chains, low doses and ordinary sleep, all real fees"):finish();return
	if not ck(close_alchemy() and click("捕兽与出征") and click("孵化所"),"purchase real additional native pet from earned silver"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"actual source egg catalog"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and press(hp.buy_btn) and press(hp.confirm_btn) and await wait_until(func():return hp.service.remaining()==0,6000),"actual40 paid"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.gold==720,"actual two true owned pet UIDs, deployed"):finish();return
	audit.bill=bill;audit.earned=ui.profile.wins;audit.gold_after_craft_egg=ui.profile.gold
	print("CONTROL_RESIST_EARNED ",ui.profile.wins," silver=",ui.profile.gold)
	if not ck(click("返回探索"),"leave actual hatchery"):finish();return
	# This separate settings file only protects survivors in the extended
	# expiration experiment. All prior real wins/crafting used default balance.
	put("user://rules.local.json",{"guard_factor":0.05})
	if not ck(await reload_host() and click("进入斗法") and ui.sim._v.guard_factor==0.05 and ui.stage.loaded.pet2,"actual regular new battle in isolated long-duration QA config"):finish();return
	for q in [["1100050","pet1",3],["1100055","pet1",3],["1100054","pet2",9],["1100059","pet2",9],["1100060","pet2",3]]:
		if not await dose_group(q[0],q[1],q[2]):finish();return
	var sim=ui.sim
	print("CONTROL_RESIST_DOSED ",JSON.stringify(audit))
	if not ck(Resist.bonus_pct(sim.units.pet1,sim.round_no,Resist.STONE)==3 and Resist.bonus_pct(sim.units.pet1,sim.round_no,Resist.CONFUSION)==3 and Resist.bonus_pct(sim.units.pet2,sim.round_no,Resist.STONE)==9 and Resist.bonus_pct(sim.units.pet2,sim.round_no,Resist.CONFUSION)==9 and Resist.bonus_pct(sim.units.pet2,sim.round_no)==3,"three actual independent groups on same verified pet, other individual not affected"):finish();return
	if not probes(sim):finish();return
	if not ck(await any_human_turn(),"next actual human action"):finish();return
	var b=overlay("1100050","pet2");var before=ui.profile.duplicate(true);var frozen=sim.snapshot()
	if not ck(b!=null and b.use_btn.disabled and b.detail.text.contains("更强") and sim.snapshot()==frozen and int(before.inventory["1100050"])==1,"weak actual confusion item cannot overwrite high same group; retained dose"):finish();return
	b.window.hide()
	var due=0
	for row in treated.values():due=maxi(due,int(row.expires))
	var visited=[]
	for _i in 150:
		if sim.round_no>=due:break
		if sim.result!="" or sim.units.pet1.hp<=0 or sim.units.pet2.hp<=0:break
		if not ck(await play_one(),"actual normal defend/enemy action during long round"):finish();return
		if visited.is_empty() or visited[-1]!=sim.round_no:visited.append(sim.round_no)
		for row in treated.values():
			var want=int(row.points) if sim.round_no<int(row.expires) else 0
			if Resist.bonus_pct(sim.units[row.seat],sim.round_no,row.group)!=want:
				ck(false,"independent full round exact expiry "+row.seat+"/"+row.group);finish();return
	if not ck(sim.round_no>=due and sim.units.pet1.hp>0 and sim.units.pet2.hp>0 and Compare.same_data(before,ui.profile) and Compare.same_data(before,disk().profile),"all five actual statuses expire in real full combat rounds with no new payment or stats persistence"):finish();return
	for who in ["pet1","pet2"]:
		for g in Resist.GROUPS:
			if not ck(not sim.units[who].has(Resist.unit_key(g)),"actual status erased "+who+"/"+g):finish();return
	audit.rounds=visited;audit.last_expiry=sim.round_no
	if not ck(await auto_win() and ui.profile.wins==15 and ui.profile.gold==792 and click("返回地图") and await reload_host(),"actual normal battle settlement/cold reboot remains intact"):finish();return
	if not ck(click("进入斗法") and ui.sim.units.pet2.source_pet_id=="hatched_1" and ui.profile.inventory.get("1100050",0)==1 and not ui.profile.inventory.has("1100054") and not ui.profile.inventory.has("1100059"),"persistent stock and original actual identities"):finish();return
	for u in ui.sim.units.values():
		for g in Resist.GROUPS:
			if not ck(not u.has(Resist.unit_key(g)),"no stale paid effects in next real battle "+u.id+"/"+g):finish();return
	audit.final={"gold":ui.profile.gold,"wins":ui.profile.wins};finish()
