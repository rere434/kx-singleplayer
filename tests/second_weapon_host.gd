extends "res://tests/school_healing_ranks_host.gd"
const W=preload("res://game/second_weapon_slot.gd")
const X=preload("res://game/weapon_exchange.gd")
const MAIN="431010"
const RES="440000"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SECOND_WEAPON_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func hit_key(hud,ctrl:=false):
	var e=InputEventKey.new();e.pressed=true;e.keycode=KEY_X;e.alt_pressed=true;e.ctrl_pressed=ctrl;hud._unhandled_key_input(e)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-second-weapon-play-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private clone of a real slot"):done();return
	var base=disk().profile;var wh=W.owner(base);var old=int(base.wins);var money=int(base.gold)
	if not ck(base.created_role.name=="双轮" and base.created_role.school_id==3 and base.level==14 and old==3 and money==30 and base.get(W.HAND,"")=="" and [MAIN,RES].all(func(id):return not W.piece(base,id).is_empty()),"genuine prior two purchases, level 14 Shura, rank 2, no grant"):done();return
	if not ck(await start_host() and ui.screen=="world","actual Godot session and genuine slot"):done();return
	ui.equipment_page();await process_frame
	var c=ui.body.find_child("IronWeaponCounter",true,false)
	if not ck(c!=null and c.school_mode and c.data.entries.has(MAIN) and c.data.entries.has(RES),"actual 5670 equipment window and distinct classes"):done();return
	c.choose(MAIN);c.change.pressed.emit()
	if not ck(disk().profile.get(W.HAND)==MAIN and not disk().profile.has(W.KEY),"real primary equipped without gifting"):done();return
	c.choose(RES);if not ck(not c.reserve.disabled and not W.bind_option(ui.profile,MAIN,c.data,false).ok,"another physical item required"):done();return
	c.reserve.pressed.emit()
	var prepared=disk().profile;var ref=prepared.get(W.KEY,{})
	if not ck(W.valid(prepared) and W.same(ref,W.piece(prepared,RES)) and not c.data.check(ui.profile,"wear").ok and prepared.inventory[RES]==1 and prepared.gold==money,"real reserve survives file read and cannot double-equip or charge"):evidence={"ui":c.status.text,"ref":ref,"primary":prepared.get(W.HAND)};done();return
	var snap=ui.profile.duplicate(true);var reject=W.store(ui.profile,RES,c.data,true,func(_candidate):return {"ok":false})
	if not ck(not reject.ok and ui.profile==snap and W.valid(disk().profile),"failed game writer doesn't alter reference"):done();return
	if not ck(preload("res://game/personal_item_depot.gd").is_worn(prepared,RES) and preload("res://game/ordinary_resale.gd").wearing_slots_issue(prepared,RES)!="" and W.A.move_issue(prepared,RES,"440010")!="" and preload("res://game/addition_donor.gd").worn(prepared,RES),"depot, sale and donor/transformation deny the same reserved item"):done();return
	ui.enter_world();await process_frame;ui.enter_battle()
	if not ck(ui.screen=="battle" and not ui.training and not ui.field_previous.is_empty(),"real ordinary encounter"):done();return
	var s=ui.sim;var hud=ui.stage.get_node("BattleHUD");await process_frame;await process_frame;ui.auto_t.stop()
	if not ck(s.weapon_pair.get("initial")==MAIN and s.weapon_pair.get("secondary")==RES and s.weapon_pair.cost=="consume_turn" and await drive_to("hero1"),"two source-verified ready hands; physical ordinary turn"):evidence={"note":s.weapon_note,"wp":s.weapon_pair.keys(),"result":s.result};done();return
	var hero=s.units.hero1;var hp=int(hero.hp);var mp=int(hero.mp);var actor_3d=ui.stage.actors.hero1;var real_shape=hero.source_appearance;var rid=s.battle_id;var stat=int(hero.atk);var foot=ui.stage._foot("hero1");var encounter_order=s.order.duplicate()
	var stronger=s.weapon_pair.data[MAIN];var weaker=s.weapon_pair.data[RES]
	if not ck(stronger.attack>weaker.attack and not stronger.melee and weaker.melee and hud.source_weapon_hotkey and hud.can_weapon(),"tables distinguish Lv11 ranged ring and Lv1 melee umbrella; exact Alt+X"):done();return
	hud.open_mode("assist");var btn=hud.find_child("SwapWeapon",true,false)
	if not ck(btn!=null and btn.get_meta("source_stem","")=="barterweapon" and btn.get_meta("source_dimensions",Vector2.ZERO).x>0,"original green four-state battle operation is present"):done();return
	hit_key(hud,true)
	if not ck(s.actor=="hero1" and hero.battle_weapon_item==MAIN,"other shortcut modifiers do not consume"):done();return
	hit_key(hud);ui.auto_t.stop()
	if not ck(s.actor!="hero1" and hero.battle_weapon_item==RES and hero.atk==stat+int(weaker.attack)-int(stronger.attack) and hero.get(X.Counter.MELEE,false) and not X.can(s),"actual hotkey swaps real damage/range and spends action once"):evidence={"status":ui.log_text,"got":s.weapon_pair.active,"atk":hero.atk};done();return
	if not ck(s.order==encounter_order and hero.hp==hp and hero.mp==mp and hero.source_appearance==real_shape and ui.stage.actors.hero1==actor_3d and ui.stage._foot("hero1")==foot and disk().profile.get(W.HAND)==MAIN and W.valid(disk().profile),"same node, slot, HP, MP, initiative and no phantom out-of-battle equip"):done();return
	if not ck(await drive_to("hero1"),"actual next ordinary round"):done();return
	var victim=s.targets("attack")[0];var prior=int(s.units[victim].hp);var play=s.act("attack",victim)
	if not ck(play.ok and play.events.any(func(e):return e.kind=="damage" and e.actor=="hero1" and e.target==victim and int(e.amount)>0) and s.units[victim].hp<prior,"real basic attack from second hand deals damage to selected target"):done();return
	var dealt=prior-int(s.units[victim].hp);ui.handle_turn(play);ui.auto_t.stop()
	if not ck(await drive_to("hero1"),"another real manual turn available"):done();return
	hud.open_mode("assist");btn=hud.find_child("SwapWeapon",true,false);btn.pressed.emit();ui.auto_t.stop()
	if not ck(s.weapon_pair.serial==2 and s.weapon_pair.active==MAIN and hero.atk==stat and not hero.get(X.Counter.MELEE,false),"original green UI button returns initial unstacked attack and range"):done();return
	if not ck(await drive_to("hero1"),"third legal owner turn before finish"):done();return
	hit_key(hud);ui.auto_t.stop()
	if not ck(s.weapon_pair.serial==3 and s.weapon_pair.active==RES,"finish with real reserve active, not original main"):done();return
	var until=Time.get_ticks_msec()+160000;var steps=0
	while s.result=="" and Time.get_ticks_msec()<until and steps<250:
		if not await wait_act():break
		var ev=s.auto_step();if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop();steps+=1
	var fresh=disk().profile;var a=W.A.record(fresh,RES);var first_wear=W.A.wear_lost(prepared,MAIN)
	if not ck(s.result=="win" and int(fresh.wins)==old+1 and fresh.claimed.count(rid)==1 and fresh.gold>money,"one actual ordinary award"):done();return
	if not ck(W.valid(fresh) and fresh[W.KEY].item==RES and fresh[W.HAND]==MAIN and fresh.inventory[MAIN]==1 and fresh.inventory[RES]==1 and W.A.wear_lost(fresh,MAIN)==first_wear and int(a.get("wear",0))>0 and int(a.uid)==int(fresh[W.KEY].uid),"victory wear really goes to the held umbrella; cold profile pins that UID; no duplicate equipment"):evidence={"marks":a,"reserve":fresh.get(W.KEY,{}),"main_wear":W.A.wear_lost(fresh,MAIN),"actual":s.snapshot().get("weapon_exchange",{})};done();return
	evidence={"battle_id":rid,"primary":MAIN,"secondary":RES,"stat":[stat,int(stat+weaker.attack-stronger.attack),stat],"melee":[false,true,false],"paid_ids_only":true,"ordinary_dealt":dealt,"victim":victim,"body":real_shape,"foot":str(foot),"wear_uid":int(a.uid),"wear":int(a.wear),"count":int(s.weapon_pair.serial),"wins":[old,int(fresh.wins)],"money":[money,int(fresh.gold)],"thumbnail":"original barterweapon DDS; source character weapon models unavailable on this formal five-school sample"}
	done()
