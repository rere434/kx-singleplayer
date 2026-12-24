extends "res://tests/school_healing_ranks_host.gd"
const F=preload("res://game/frontback.gd")
func finish_cost():
	if is_instance_valid(ui):ui.free();ui=null
	print("RELIEF_TURN_COST_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func pick_id(id:String,spent:bool)->bool:
	var hud=ui.stage.get_node("BattleHUD");var pick=hud.get_node_or_null("PetReliefPicker");var s=ui.sim
	if not hud.visible or pick==null or not pick.available():return false
	if not click("辅助") or not click("召唤") or not pick.visible or id not in pick.keys:return false
	var i=pick.keys.find(id);pick.choice.select(i);pick.choice.item_selected.emit(i)
	if not ck(("占用主人行动" in pick.policy_help.text and not "不占主人行动" in pick.policy_help.text) if spent else ("不占主人行动" in pick.policy_help.text),"matching cost is visible before confirmation for "+id):return false
	pick.get_ok_button().pressed.emit();await process_frame;ui.auto_t.stop()
	return s.units.pet1.source_pet_id==id
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-relief-turns-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated seed copy"):finish_cost();return
	var p=disk().profile;var paid="hatched_3";var first="hatched_4";var born_a="";var born_b="";var money=int(p.gold);var wins=int(p.wins)
	if not ck(p.created_role.name=="寻宠者" and p.created_role.opening_mode=="adventure" and wins==4 and money==92 and p.pets.has(paid) and p.pets.has(first),"four original ordinary wins and four paid hatches; no grants"):finish_cost();return
	born_a=str(p.pets[paid].birth6.uid);born_b=str(p.pets[first].birth6.uid)
	if not ck(p.pets[paid].type_id=="200110" and p.pets[first].type_id=="200110" and int(p.pets[paid].relief_deputy)==2 and int(p.pets[first].relief_first_echelon)==1 and born_a!=born_b,"two same-species individuals with different real birth/true team registrations"):finish_cost();return
	if not ck(await start_host() and ui.screen=="world","actual native source host"):finish_cost();return
	ui.enter_battle()
	if not ck(ui.screen=="battle" and not ui.training and not ui.field_previous.is_empty(),"actual ordinary battle"):finish_cost();return
	var s=ui.sim;var hud=ui.stage.get_node("BattleHUD");var r=s.relief;var time=Time.get_ticks_msec()+8000
	while (ui.stage.size.x<200 or ui.stage.size.y<120) and Time.get_ticks_msec()<time:await process_frame
	await process_frame;await process_frame;ui.auto_t.stop()
	if not ck(r!=null and r.origin=="starter" and r.auto_keys==["hatched_2",paid] and first in r.keys and r.policy.cost_mode=="historical_2009" and await drive_to("hero1"),"independent legal options in real party"):finish_cost();return
	if not ck(F.can(s) and hud.can_switch(),"actual default switch from source menu available"):finish_cost();return
	ui.pick_battle_command(F.ID);ui.auto_t.stop()
	if not ck(s.frontback_at>=1 and F.slot(s.units.pet1)=="hero1" and await drive_to("hero1"),"inherited real previous front/back swap, before actual summon"):finish_cost();return
	var sha=FileAccess.get_sha256(SLOT);var h1=s.units.hero1;var ownerhp=h1.hp;var ownermp=h1.mp;var at=s.round_no;var before_order=s.order.duplicate();var rid=s.battle_id
	var target=s.units.pet1;var original_hp=target.hp;var original_mp=target.mp;var original_uid=str(p.pets.starter.birth6.uid);var stale=r.ticket(s)
	var deputy=r.bank[paid];var a_hp=int(deputy.hp);var a_mp=int(deputy.mp);var slot_foot=ui.stage._foot("pet1")
	if not ck(await pick_id(paid,false),"confirmed free same-species deputy via real visible picker"):evidence={"summary":ui.log_text,"actor":s.actor,"option":r.turn_quote(paid)};finish_cost();return
	var ra=r.last_manual_receipt.duplicate()
	if not ck(ra.group=="deputy" and not ra.owner_turn_spent and ra.evidence=="historical_2009" and ra.previous_uid==original_uid and ra.new_uid==born_a and ra.physical_slot=="hero1","receipt identifies real deputy birth and active moved seat"):finish_cost();return
	if not ck(s.actor=="hero1" and s.round_no==at and s.order==before_order and h1.hp==ownerhp and h1.mp==ownermp and s.units.pet1.hp==a_hp and s.units.pet1.mp==a_mp and ui.stage._foot("pet1")==slot_foot,"no lost or fabricated action; HP/MP, original initiative order, physical seat preserved"):finish_cost();return
	if not ck(r.bank.starter.hp==original_hp and r.bank.starter.mp==original_mp and not r.bank.starter.has(F.ROLE) and r.entered==["starter",paid] and FileAccess.get_sha256(SLOT)==sha,"old pet goes off-field with its own HP/MP and no carry-away seat; no immediate reward"):finish_cost();return
	if not ck(not r.manual(s,first,stale).ok and not r.manual(s,first,r.ticket(s)).ok and not r.ready(s),"same turn twice refused, including fresh quote; no free XP farming"):finish_cost();return
	if not ck(await wait_act(),"free owner may now use a normal action"):finish_cost();return
	ui.handle_turn(s.act("defend","hero1"));ui.auto_t.stop()
	if not ck(s.actor!="hero1" and await drive_to("hero1") and s.round_no>at and r.ready(s),"only owner's subsequent actual defence consumed its turn"):finish_cost();return
	var round_b=s.round_no;var before_first=r.bank[first];var b_hp=before_first.hp;var b_mp=before_first.mp
	if not ck(await pick_id(first,true),"same species under first echelon, correct visible fee and real confirm"):finish_cost();return
	var rb=r.last_manual_receipt.duplicate()
	if not ck(rb.group=="first" and rb.owner_turn_spent and rb.round==round_b and rb.previous_uid==born_a and rb.new_uid==born_b and rb.physical_slot=="hero1" and s.actor!="hero1" and s.actor!="pet1","new first member consumes real owner action; doesn't give new pet early action"):finish_cost();return
	if not ck(is_same(s.units.pet1,before_first) and s.units.pet1.hp==b_hp and s.units.pet1.mp==b_mp and not r.bank[paid].has(F.ROLE) and ui.stage._foot("pet1")==slot_foot and FileAccess.get_sha256(SLOT)==sha,"actual new pet inherits seat, no fake stat refill or early disk reward"):finish_cost();return
	var deadline=Time.get_ticks_msec()+150000;var count_=0
	while s.result=="" and Time.get_ticks_msec()<deadline and count_<250:
		if not await wait_act():break
		var play=s.auto_step();if not play.ok:break
		ui.handle_turn(play);ui.auto_t.stop();count_+=1
	var end=disk().profile
	if not ck(s.result=="win" and int(end.wins)==wins+1 and end.claimed.count(rid)==1 and int(end.gold)>money and r.entered.count(paid)==1 and r.entered.count(first)==1,"one ordinary victory, unique actual participants and money"):finish_cost();return
	evidence={"battle_id":rid,"deputy_receipt":ra,"first_receipt":rb,"owner_name":p.created_role.name,"gold":[money,int(end.gold)],"wins":[wins,int(end.wins)],"participant_keys":r.entered,"physical_pet_foot":str(slot_foot)}
	finish_cost()
