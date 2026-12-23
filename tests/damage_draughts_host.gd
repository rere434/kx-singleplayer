extends "res://tests/agility_draughts_host.gd"
const Sim=preload("res://game/battle_sim.gd")
var probes=[]
func finish():
	if is_instance_valid(ui):ui.free()
	print("DAMAGE_DRAUGHTS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"observed":observed,"crafts":crafts,"direct_real_vs_counterfactual":probes}));quit(0 if failures.is_empty() else 1)
func eq_baseline(sim):
	# Read-only counterfactual: actual battle state and PRNG state copied exactly.
	# Only the two new treatment markers are removed on that detached unit copy.
	# No state variable of the actual host or its RNG is edited.
	var cf=Sim.new().setup(sim.book)
	cf._v=sim._v.duplicate(true);cf.units=sim.units.duplicate(true);cf.order=sim.order.duplicate();cf.actor=sim.actor;cf.pos=sim.pos;cf.round_no=sim.round_no;cf.result=sim.result
	cf.battle_id="private-comparison";cf.local_boss_armor_pct=sim.local_boss_armor_pct;cf._school_rows=sim._school_rows.duplicate(true);cf._pet_rows=sim._pet_rows.duplicate(true)
	cf.thunder_sorted_round=sim.thunder_sorted_round;cf.vitality_ordered_speed=sim.vitality_ordered_speed;cf.rng.state=sim.rng.state
	for u in cf.units.values():
		if u.has(Vitals.UNIT):
			for stat in Vitals.COMBAT_STATS:u[Vitals.UNIT].erase(stat)
			if u[Vitals.UNIT].is_empty():u.erase(Vitals.UNIT)
	return cf
func actual_hit(res:Dictionary,who:String,to:String)->Dictionary:
	var found=[]
	for e in res.get("events",[]):
		if e.kind=="native_cover":return {}
		if e.kind=="damage" and e.actor==who and e.target==to:found.append(e)
	return found[0] if found.size()==1 else {}
func one_probe(pct:int)->bool:
	var sim=ui.sim
	var done_out=false;var done_in=false
	for attempt in 80:
		if sim.result!="" or sim.units.hero1.hp<=0:break
		var who=sim.actor;var cf=eq_baseline(sim);var pre=sim.units.duplicate(true);var result;var base
		var target=""
		if who=="hero1" and not done_out:
			var targets=sim.targets("attack")
			target=targets[0]
			for t in targets:
				if sim.units[t].hp>sim.units[target].hp:target=t
			base=cf.act("attack",target);result=sim.act("attack",target)
		elif who.begins_with("enemy"):
			base=cf.auto_step();result=sim.auto_step();target="hero1"
		else:
			result=sim.act("defend",who);base={}
		if not ck(result.ok,"actual real combat action "+who):return false
		ui.handle_turn(result);ui.auto_t.stop()
		# True direct event, not a synthetic damage call, with no HP clipping or guardian split.
		if target!="" and ((who=="hero1" and not done_out) or (who.begins_with("enemy") and not done_in)):
			var a=actual_hit(result,who,target);var b=actual_hit(base,who,target)
			if not a.is_empty() and not b.is_empty() and a.skill==b.skill:
				var direction="outgoing" if who=="hero1" else "incoming"
				var amount=int(b.amount);var want=maxi(1,roundi(amount*(1.0+.01*pct if direction=="outgoing" else 1.0-.01*pct)))
				if amount>0 and int(pre[target].hp)>maxi(amount,want) and (pct==0 or want!=amount):
					if not ck(int(a.amount)==want,"exact real direct "+direction+" "+str(pct)+"%: "+str(amount)+"→"+str(a.amount)+", expected "+str(want)):return false
					probes.append({"tier_pct":pct,"direction":direction,"counterfactual":amount,"actual":int(a.amount),"skill":a.skill,"actor":who,"target":target,"prior_target_hp":pre[target].hp})
					if direction=="outgoing":done_out=true
					else:done_in=true
		if done_out and done_in:return true
		await process_frame
	return false
func run():
	root.size=Vector2i(1000,600)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-damage-draughts-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated actual account"):finish();return
	put(Vitals.LOCAL,{"damage_bonus_duration_seconds":90,"damage_reduce_duration_seconds":90})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and not ui.profile.has(Vitals.KEY),"normal new owner, one starting pet, no gift"):finish();return
	for i in range(1,13):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"actual ordinary win "+str(i)):finish();return
		if i in [1,6,12]:print("DAMAGE_EARNED ",i," silver=",ui.profile.gold)
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==60 and pg.model.verified_herbs.size()==155 and pg.model.current_grade(ui.profile)==8,"all 60 known recipe and155 actual herb records verified"):finish();return
	var bill=0
	for rid in ["10801","10802","10803","10804","10805","10901","10902","10903","10904","10905","10801","10901"]:
		bill+=pg.model.fee(rid)
		if not await one_recipe(pg,rid,false):finish();return
	if not ck(pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100039",0)==1 and ui.profile.inventory.get("1100044",0)==1 and ui.profile.inventory.get("1100035",0)==1 and ui.profile.inventory.get("1100040",0)==1 and bill==248 and ui.profile.gold==616,"two complete five-step chains plus low pair: actual dependencies, all true outputs and fees"):finish();return
	observed["gold"]=ui.profile.gold;observed["bill"]=bill;observed["ordinary_wins"]=ui.profile.wins
	if not ck(click("返回背包"),"actual bag entry after real brewing"):finish();return
	var ep=equip_page_widget();var idx=-1
	for i in ep.cells.size():
		if ep.cells[i].get_meta("item_id","")=="1100035":idx=i;break
	if not ck(idx>=0 and ep._name("1100035")=="断肠草","actual raw item cell exists"):finish();return
	var event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT;event.pressed=true;ep.cells[idx].gui_input.emit(event)
	var w=ep.vital_popup
	if not ck(w!=null and w.item()=="1100035" and w.model.items.size()==25,"actual bag right-click, both new families from genuine rows"):finish();return
	if not dose(w,"hero","1100035",90) or not dose(w,"hero","1100040",90):finish();return
	w.close();await process_frame
	if not ck(click("返回探索") and click("进入斗法") and ui.sim.units.hero1.has(Vitals.UNIT),"actual low pair enters battle"):finish();return
	var sim=ui.sim
	if not ck(Vitals.direct_pct(sim.units.hero1,"outgoing_damage_pct")==1 and Vitals.direct_pct(sim.units.hero1,"incoming_reduce_pct")==1 and Vitals.direct_pct(sim.units.hero2,"outgoing_damage_pct")==0 and Vitals.direct_pct(sim.units.pet1,"incoming_reduce_pct")==0,"true independent effect markers only on selected hero"):finish();return
	if not ck(await one_probe(1),"low 1% direct outgoing and incoming actual real proof"):finish();return
	if not ck(click("返回地图") and ui.profile.gold==616 and ui.profile.wins==12 and click("幻兽与装备") and click("装备与战利品") and click("临时上限丹"),"real low fight exit no extra win, actual higher dose panel"):finish();return
	ep=equip_page_widget();w=ep.vital_popup
	var low=w.model.active_records(ui.profile,"hero",w.model.now())
	if not ck(low.get("outgoing_damage_pct",{}).get("amount",0)==1 and low.get("incoming_reduce_pct",{}).get("amount",0)==1,"low effects still live before replacement"):finish();return
	if not dose(w,"hero","1100039",90) or not dose(w,"hero","1100044",90):finish();return
	var ledger=ui.profile[Vitals.KEY].duplicate(true);var exact=ui.profile.duplicate(true);var due=maxi(ledger.targets.hero.outgoing_damage_pct.until,ledger.targets.hero.incoming_reduce_pct.until)
	observed["ledger"]=ledger
	put(Vitals.LOCAL,{"damage_bonus_duration_seconds":1,"damage_reduce_duration_seconds":1})
	w.close();await process_frame
	if not ck(click("返回探索") and await reload_host() and Compare.same_data(exact,ui.profile) and click("进入斗法") and ui.stage.has_node("VitalBattleClock"),"cold original paid duration and both independent strong effects"):finish();return
	sim=ui.sim
	if not ck(Vitals.direct_pct(sim.units.hero1,"outgoing_damage_pct")==5 and Vitals.direct_pct(sim.units.hero1,"incoming_reduce_pct")==5,"real high markers source from original final pills"):finish();return
	if not ck(await one_probe(5),"strong5% actual direct outgoing and incoming proof"):finish();return
	if not ck(await actual_hero_turn() and sim.units.hero1.hp>0,"actual idle owner turn before due"):finish();return
	var hp=int(sim.units.hero1.hp);var mp=int(sim.units.hero1.mp);var maxhp=int(sim.units.hero1.max_hp);var maxmp=int(sim.units.hero1.max_mp);var stat=[sim.units.hero1.atk,sim.units.hero1.def,sim.units.hero1.spd];var actor=sim.actor;var pos=sim.pos;var round_=sim.round_no;var raw=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await wait_until(func():return Time.get_unix_time_from_system()>due and Vitals.direct_pct(sim.units.hero1,"outgoing_damage_pct")==0 and Vitals.direct_pct(sim.units.hero1,"incoming_reduce_pct")==0,120000),"actual idle battle clock naturally expires both effects"):finish();return
	var hud_unit={}
	for row in ui.stage.source_state.units:
		if row.id=="hero1":hud_unit=row
	if not ck(not hud_unit.get(Vitals.UNIT,{}).has("outgoing_damage_pct") and not hud_unit.get(Vitals.UNIT,{}).has("incoming_reduce_pct") and sim.units.hero1.hp==hp and sim.units.hero1.mp==mp and sim.units.hero1.max_hp==maxhp and sim.units.hero1.max_mp==maxmp and [sim.units.hero1.atk,sim.units.hero1.def,sim.units.hero1.spd]==stat and sim.actor==actor and sim.pos==pos and sim.round_no==round_ and FileAccess.get_file_as_bytes(SLOT)==raw,"actual expiry only removes percentage markers: no health fill, extra turn or save"):finish();return
	if not ck(await one_probe(0),"post expiry actual direct both directions identical to matched counterfactual"):finish();return
	if not ck(click("返回地图") and await reload_host() and Compare.same_data(ui.profile[Vitals.KEY],ledger) and click("进入斗法"),"cold previously expired exact ledger still saved, future1sec setting didn't restart"):finish();return
	ck(Vitals.direct_pct(ui.sim.units.hero1,"outgoing_damage_pct")==0 and Vitals.direct_pct(ui.sim.units.hero1,"incoming_reduce_pct")==0 and ui.profile.gold==616 and ui.profile.wins==12 and not ui.profile.inventory.has("1100039") and not ui.profile.inventory.has("1100044"),"next real battle has no new free buffs, no rewards or free pills")
	finish()
