extends "res://tests/grave_potion_host.gd"
const RED="1000000"
const BLUE="1001000"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("LIVING_MEDICINE_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func actual_medicine(id:String,target:String)->Dictionary:
	var s=ui.sim;var hud=ui.stage.get_node("BattleHUD");var med=hud.medicine
	if not await _ready_for_input():return {}
	hud.open_mode("assist");hot(hud)
	if not med.window.visible or not is_instance_valid(med.living_candidates):return {}
	var i=find_item(med.rows,id);if i<0:return {}
	med.rows.select(i);med.rows.item_selected.emit(i)
	if not med.living_candidates.visible or med.living_candidates.selected!=0 or med._target()!=s.actor:return {}
	var choice="ally:"+target;var j=find_item(med.living_candidates,choice);if j<1:return {}
	med.living_candidates.select(j);med.living_candidates.item_selected.emit(j);var token=med.key
	var a=med.grocery.preview(ui.profile,s,id,choice,token,ui.source,true)
	if not a.ok or a.target!=target or med.use_btn.disabled:return {"error":a}
	var src=s.units[s.actor];var item_target=s.units[target];var before_actor=[src.hp,src.mp];var structure=s.units.keys();var before_disk=disk().profile
	var rejected={"called":false}
	med.write_override=func(_q):rejected.called=true;return {"ok":false}
	med.use_btn.pressed.emit()
	med.write_override=Callable()
	if not rejected.called or before_disk!=disk().profile or item_target[a.stat]!=a.from or s.actor!=a.actor:return {"error":"failed transaction mutated state"}
	med.use_btn.pressed.emit();ui.auto_t.stop()
	var after=disk().profile;var rec=after.get("singleplayer_medicine",{}).get("last_ally",{})
	if med.window.visible or after.inventory.get(id,0)!=before_disk.inventory.get(id,0)-1 or rec.get("turn")!=token or rec.get("target")!=target or rec.get("stat")!=a.stat or rec.get("from")!=a.from or rec.get("to")!=a.to or s.actor==a.actor or not is_same(s.units[target],item_target) or s.units.keys()!=structure or item_target[a.stat]!=a.to or [src.hp,src.mp]!=before_actor:return {"error":"paid mutation mismatch","row":rec,"plan":a,"target_HP_or_MP":item_target[a.stat]}
	return rec
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-living-medicine-play-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private genuine funded save"):done();return
	var base=disk().profile
	var already_paid=base.gold==3 and base.inventory.get(RED,0)==1 and base.inventory.get(BLUE,0)==1
	if not ck(base.created_role.name=="双轮" and base.wins==3 and (already_paid or (base.gold==30 and base.inventory.get(RED,0)==0 and base.inventory.get(BLUE,0)==0)),"genuine three-win role or its actual already-purchased save; no grants"):done();return
	if not ck(await start_host(),"real entry"):done();return
	if not already_paid:
		ui.equipment_page();ui.grocery_page();await process_frame
		var pg=ui.body.find_child("GroceryShop",true,false)
		if not ck(pg!=null and pg.system.loaded,"genuine shop"):done();return
		for i in [0,3]:
			pg.shelf_buttons[i].pressed.emit();pg.buy.pressed.emit();pg.confirm.pressed.emit()
	var owned=disk().profile
	if not ck(owned.inventory.get(RED)==1 and owned.inventory.get(BLUE)==1 and owned.gold==3,"two genuine purchases for 18+9 silver"):done();return
	ui.enter_world();await process_frame;ui.enter_battle()
	if not ck(ui.screen=="battle" and not ui.training and not ui.field_previous.is_empty(),"ordinary awarded field"):done();return
	var s=ui.sim;var pet=s.units.get("pet1",{});var uid=base.pets.starter.birth6.uid;var red={};var blue={};var deadline=Time.get_ticks_msec()+160000
	if not ck(pet.get("source_pet_id")=="starter" and pet.get("source_type")==base.pets.starter.type_id and uid!="","same actually born pet in combat"):done();return
	while s.result=="" and Time.get_ticks_msec()<deadline:
		if not await wait_act():break
		if pet.hp>0 and pet.hp<pet.max_hp and s.actor in ["hero1","hero2"]:
			red=await actual_medicine(RED,"pet1");break
		var ev=s.act("attack","pet1") if s.actor.begins_with("enemy") and pet.hp==pet.max_hp else s.act("defend",s.actor)
		if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop()
	if not ck(red.get("identity",{}).get("uid")==uid and red.get("identity",{}).get("roster")=="starter" and red.get("stat")=="hp" and red.to==mini(int(pet.max_hp),int(red.from)+600),"real funded red heals actual selected owned UID after genuine enemy hit, not caster"):evidence={"red":red,"pet":pet.get("name"),"actor":s.actor};done();return
	var spent="";var skill="";deadline=Time.get_ticks_msec()+160000
	while s.result=="" and Time.get_ticks_msec()<deadline:
		if not await wait_act():break
		if spent!="" and spent!=s.actor and s.actor in ["hero1","hero2"] and s.units[spent].mp<s.units[spent].max_mp:
			blue=await actual_medicine(BLUE,spent);break
		var ev={}
		if spent=="" and s.actor in ["hero1","hero2","pet1"]:
			for row in s.actions():
				if not row.enabled or row.cost<=0:continue
				var ts=s.targets(row.id);if ts.is_empty():continue
				var who=str(s.actor);var mp=int(s.units[who].mp);ev=s.act(row.id,ts[0]);if ev.ok and int(s.units[who].mp)<mp:spent=who;skill=row.id;break
				if ev.ok:break
		if ev.is_empty():ev=s.act("defend",s.actor)
		if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop()
	if not ck(blue.get("stat")=="mp" and blue.get("actor")!=spent and blue.get("target")==spent and skill!="" and blue.to==mini(int(s.units[spent].max_mp),int(blue.from)+300),"real cast reduces MP; different living actor restores actual MP with one purchased blue"):evidence={"red":red,"blue":blue,"spent":spent,"skill":skill};done();return
	var rid=s.battle_id;deadline=Time.get_ticks_msec()+160000
	while s.result=="" and Time.get_ticks_msec()<deadline:
		if not await wait_act():break
		var ev=s.auto_step();if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop()
	var fresh=disk().profile
	if not ck(s.result=="win" and fresh.wins==base.wins+1 and fresh.claimed.count(rid)==1 and fresh.inventory.get(RED,0)==0 and fresh.inventory.get(BLUE,0)==0 and fresh.pets.starter.birth6.uid==uid and fresh.singleplayer_medicine.last_ally==blue,"only normal settlement; both consumables exhausted, same owned UID and last receipt"):done();return
	evidence={"ticket":rid,"uid":uid,"red":red,"blue":blue,"skill":skill,"wins":[base.wins,fresh.wins],"money":[30,owned.gold,fresh.gold]}
	done()
