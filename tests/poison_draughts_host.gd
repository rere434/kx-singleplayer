extends "res://tests/control_resist_draughts_host.gd"
const Poison=preload("res://game/school_poison.gd")
const Support=preload("res://game/school_support.gd")
func finish():
	if failures.is_empty() and not audit.has("final"):ck(false,"complete actual route must reach final cold battle")
	if is_instance_valid(ui):ui.free()
	print("POISON_DRAUGHTS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":audit,"production":crafts}));quit(0 if failures.is_empty() else 1)
func probes(s)->bool:
	var id=Poison.BLOOD;var school=s.book.combat_school_advanced[3];var row=school.rows.get(id,{})
	if not ck(not row.is_empty() and row.turns==3 and row.cap==7000 and row.has("route_proof"),"original admitted blood poison row and real status proof"):return false
	var out={}
	for seed_ in 500:
		var a=copy_cast(s,seed_,id,row,Resist.POISON,false,0);var b=copy_cast(s,seed_,id,row,Resist.POISON,true,0);var mp=int(a.units.enemy2.mp);var hp=int(a.units.pet2.hp)
		var ra=a.act(id,"pet2");var rb=b.act(id,"pet2")
		if not ra.ok or not rb.ok:ck(false,"original blood poison cloned actual act "+str(ra.get("message","")));return false
		var poisoned=Support.state(a.units.pet2,id)
		var resisted=rb.events.any(func(e):return e.kind=="resist" and e.target=="pet2" and e.get("poison_draught_pct",0)==20)
		if poisoned.is_empty() or not resisted:continue
		var damage_a=ra.events.filter(func(e):return e.kind=="damage" and e.target=="pet2")
		var damage_b=rb.events.filter(func(e):return e.kind=="damage" and e.target=="pet2")
		if not ck(a.units.pet2.hp==b.units.pet2.hp and hp>a.units.pet2.hp and damage_a==damage_b and a.units.enemy2.mp==mp-row.cost and b.units.enemy2.mp==mp-row.cost and Support.state(b.units.pet2,id).is_empty(),"actual equal direct HP loss and MP, attached original poison resisted only"):return false
		# Refresh on the actual original residual state; this independent copy
		# reduces its remaining rounds to 1, then recasts via the real engine.
		var older=poisoned.duplicate(true);older.turns=1
		var c=copy_cast(s,seed_,id,row,Resist.POISON,true,0)
		c.units.pet2[Support.SKEY]={id:older.duplicate(true)}
		var rc=c.act(id,"pet2")
		if not ck(rc.ok and rc.events.any(func(e):return e.kind=="resist" and e.get("poison_draught_pct",0)==20) and Support.state(c.units.pet2,id)==older,"resisting native refresh never clears, rewrites or lengthens existing poison"):return false
		var d=copy_cast(s,seed_,id,row,Resist.POISON,false,0);d.units.pet2[Support.SKEY]={id:older.duplicate(true)};d.units.pet2.hp=c.units.pet2.hp
		var ea=[];var eb=[];var hp_tick=int(c.units.pet2.hp);var ta=Poison.tick(c,ea,c.units.pet2);var tb=Poison.tick(d,eb,d.units.pet2)
		if not ck(ea==eb and ta==tb and c.units.pet2.hp==d.units.pet2.hp and c.units.pet2.hp<hp_tick and Support.state(c.units.pet2,id).is_empty(),"actual ongoing poisoned tick unchanged by antitoxin, expires naturally"):return false
		out={"id":id,"seed":seed_,"cost":row.cost,"direct_loss":hp-int(a.units.pet2.hp),"old_poison_turns":poisoned.turns,"ongoing_tick":hp_tick-int(c.units.pet2.hp),"without":ra.events,"with":rb.events,"prior_refresh":rc.events};break
	if not ck(not out.is_empty(),"actual original toxin source comparison"):return false
	audit.mechanism=out;print("POISON_DRAUGHTS_SOURCE_PROOF ",JSON.stringify(out));return true
func run():
	root.size=Vector2i(1000,600);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-poison-draughts-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"genuine fresh formal adventure profile"):finish();return
	put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.pets.size()==1,"no gifts or injected assets"):finish();return
	for i in range(1,10):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"actual ordinary victory "+str(i)):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==81 and pg.model.verified_herbs.size()==202 and pg.model.resist.items.size()==27,"real source catalog all verified"):finish();return
	var bill=0
	for rid in ["11401","11402","11403","11404","11405","11406","11401","11401","11301"]:
		bill+=pg.model.fee(rid)
		if not await one_recipe(pg,rid,false):finish();return
	if not ck(bill==168 and ui.profile.gold==480 and pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100070",0)==1 and ui.profile.inventory.get("1100065",0)==2 and ui.profile.inventory.get("1100060",0)==1,"all six real recipes consume their predecessor, extra low and old sleep actual fees"):finish();return
	if not ck(close_alchemy() and click("捕兽与出征") and click("孵化所"),"purchase real additional native pet from earned silver"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"actual source egg catalog"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and press(hp.buy_btn) and press(hp.confirm_btn) and await wait_until(func():return hp.service.remaining()==0,6000),"actual40 silver paid"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.gold==440,"actual two true owned pet UIDs, deployed"):finish();return
	audit.bill=bill;audit.earned=ui.profile.wins;audit.gold_after_craft_egg=ui.profile.gold
	print("POISON_DRAUGHTS_EARNED ",ui.profile.wins," silver=",ui.profile.gold)
	if not ck(click("返回探索"),"leave actual hatchery"):finish();return
	# Isolation only for the ensuing long-round expiry test; prior victories
	# and the entire medicine acquisition used expected default balance.
	put("user://rules.local.json",{"guard_factor":0.05})
	if not ck(await reload_host() and click("进入斗法") and ui.sim._v.guard_factor==0.05 and ui.stage.loaded.pet2,"actual new battle in isolated long-duration QA config"):finish();return
	for q in [["1100065","pet1",3],["1100070","pet2",20],["1100060","pet2",3]]:
		if not await dose_group(q[0],q[1],q[2]):finish();return
	var sim=ui.sim
	print("POISON_DRAUGHTS_DOSED ",JSON.stringify(audit))
	if not ck(Resist.bonus_pct(sim.units.pet1,sim.round_no,Resist.POISON)==3 and Resist.bonus_pct(sim.units.pet2,sim.round_no,Resist.POISON)==20 and Resist.bonus_pct(sim.units.pet2,sim.round_no)==3 and Resist.bonus_pct(sim.units.pet1,sim.round_no)==0,"two independent antitoxins and sleep marker on actual target, not shared"):finish();return
	if not probes(sim):finish();return
	if not ck(await any_human_turn(),"next actual human action"):finish();return
	var b=overlay("1100065","pet2");var before=ui.profile.duplicate(true);var frozen=sim.snapshot()
	if not ck(b!=null and b.use_btn.disabled and b.detail.text.contains("更强") and sim.snapshot()==frozen and int(before.inventory["1100065"])==1,"weak poison dose retained"):finish();return
	b.window.hide()
	var due=0
	for r in treated.values():due=maxi(due,int(r.expires))
	var visited=[]
	for _i in 150:
		if sim.round_no>=due:break
		if sim.result!="" or sim.units.pet1.hp<=0 or sim.units.pet2.hp<=0:break
		if not ck(await play_one(),"actual normal defend/enemy action during long round"):finish();return
		if visited.is_empty() or visited[-1]!=sim.round_no:visited.append(sim.round_no)
		for rec in treated.values():
			var want=int(rec.points) if sim.round_no<int(rec.expires) else 0
			if Resist.bonus_pct(sim.units[rec.seat],sim.round_no,rec.group)!=want:
				ck(false,"independent exact expiry "+rec.seat+"/"+rec.group);finish();return
	if not ck(sim.round_no>=due and sim.units.pet1.hp>0 and sim.units.pet2.hp>0 and Compare.same_data(before,ui.profile) and Compare.same_data(before,disk().profile),"real complete combat rounds, all statuses expire without new payment/stat persistence"):finish();return
	for who in ["pet1","pet2"]:
		for g in Resist.GROUPS:
			if not ck(not sim.units[who].has(Resist.unit_key(g)),"actual status erased "+who+"/"+g):finish();return
	audit.rounds=visited;audit.last_expiry=sim.round_no
	if not ck(await auto_win() and ui.profile.wins==10 and ui.profile.gold==512 and click("返回地图") and await reload_host(),"actual normal settlement and cold reopen"):finish();return
	if not ck(click("进入斗法") and ui.sim.units.pet2.source_pet_id=="hatched_1" and ui.profile.inventory.get("1100065",0)==1 and not ui.profile.inventory.has("1100070"),"persistent actual identity/stock"):finish();return
	for u in ui.sim.units.values():
		for g in Resist.GROUPS:
			if not ck(not u.has(Resist.unit_key(g)),"paid effect not carried into new battle "+u.id+"/"+g):finish();return
	audit.final={"gold":ui.profile.gold,"wins":ui.profile.wins};finish()
