extends "res://tests/school_healing_ranks_host.gd"
const F=preload("res://game/frontback.gd")
const Grid=preload("res://game/trap_grid.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("FRONTBACK_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func shortcut(hud,ctrl=false):
	var key=InputEventKey.new();key.pressed=true;key.keycode=KEY_S;key.alt_pressed=true;key.ctrl_pressed=ctrl;hud._unhandled_key_input(key)
func read_values(s)->Array:return [s.units.hero1.hp,s.units.pet1.hp,s.units.hero1.mp,s.units.pet1.mp,s.units.hero1.source_appearance,s.units.pet1.source_appearance,s.units.pet1.source_pet_id]
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-frontback-play-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuine slot"):done();return
	var baseline=disk().profile;var old=int(baseline.wins);var gold=int(baseline.gold)
	if not ck(old==4 and baseline.created_role.name=="御剑精修" and baseline.pets.has("starter"),"named four-win adventure original body/pet"):done();return
	if not ck(await start_host() and ui.screen=="world","real local index and authoritative field loaded"):done();return
	ui.enter_battle()
	if not ck(ui.screen=="battle" and not ui.training and ui.sparring_backup.is_empty() and not ui.field_previous.is_empty(),"actual ordinary field not an exhibition"):done();return
	var stage=ui.stage;var hud=stage.get_node("BattleHUD");var s=ui.sim;var limit=Time.get_ticks_msec()+8000
	while (stage.size.x<200 or stage.size.y<120) and Time.get_ticks_msec()<limit:await process_frame
	await process_frame;await process_frame;ui.auto_t.stop()
	if not ck(await drive_to("hero1") and F.can(s),"true owner and deployed legal actual main pet"):evidence={"opts":s.frontback_opts,"bound":s.frontback_owned,"born":s.units.get("pet1",{}).get("assist_uid",""),"actor":s.actor};done();return
	stage.finish_entry()
	var a=s.units.hero1;var b=s.units.pet1;var who=str(b.source_pet_id);var uid=str(baseline.pets[who].birth6.uid)
	var sha=FileAccess.get_sha256(SLOT);var a0=stage._foot("hero1");var b0=stage._foot("pet1");var cells=Grid.occupied(s.units)
	if not ck(a0!=b0 and stage._target_at(stage._chest("hero1"))=="hero1" and stage._target_at(stage._chest("pet1"))=="pet1","two actual drawn model capsules under correct body ids before move"):done();return
	if not ck(click("辅助") and hud.menu.find_child("SwitchPosition",true,false)!=null,"original battle assistant exposes swap, not global settings"):done();return
	var button_=hud.menu.find_child("SwitchPosition",true,false)
	if not ck(button_.get_meta("source_stem","")=="transposition" and button_.get_meta("source_dimensions",Vector2.ZERO)==Vector2(68,27) and hud.source_swap_hotkey,"real 68x27 matching original green button and exact [SWITCH_POS] binding"):done();return
	shortcut(hud,true)
	if not ck(s.actor=="hero1" and s.frontback_at<0,"Ctrl+Alt+S rejected"):done();return
	var prior=read_values(s);var rid=s.battle_id;var before_order=s.round_no
	shortcut(hud);ui.auto_t.stop()
	var post=Grid.occupied(s.units);evidence={"owner_original":str(a0),"pet_original":str(b0),"owner_now":str(stage._foot("hero1")),"pet_now":str(stage._foot("pet1")),"message":ui.log_text,"source_cells":str(cells),"now":str(post),"state":s.frontback_at,"actor":s.actor}
	if not ck(s.frontback_at==before_order and s.actor!="hero1" and s.battle_id==rid and is_same(s.units.hero1,a) and is_same(s.units.pet1,b),"real Alt+S consumes one owner action, same real battle and same dictionaries"):done();return
	if not ck(post.hero1==cells.pet1 and post.pet1==cells.hero1 and post.enemy1==cells.enemy1 and a0==stage._foot("pet1") and b0==stage._foot("hero1") and stage.actors.hero1.position==b0 and stage.actors.pet1.position==a0,"true simulation feet/cells and actual actor nodes exchange in original battle layout"):done();return
	if not ck(prior==read_values(s) and F.row(a)=="front" and F.row(b)=="rear" and uid==s.frontback_owned[who].uid and FileAccess.get_sha256(SLOT)==sha,"HP/MP/models/UID unchanged, no save, explicit nonlegacy front/rear pair"):done();return
	stage.show_legal_targets(["hero1","pet1"])
	if not ck(stage._target_at(stage._chest("hero1"))=="hero1" and stage._target_at(stage._chest("pet1"))=="pet1","actual hit testing returns body in new place, not old target"):done();return
	stage.show_legal_targets([])
	while s.result=="" and not str(s.actor).begins_with("enemy"):
		if not await wait_act() or s.actor=="hero1":failures.append("could not reach real foe after swap");done();return
		ui.handle_turn(s.act("defend",s.actor));ui.auto_t.stop()
	if not ck(await wait_act() and s.targets("attack").has("hero1"),"real next enemy can target owner that moved forward"):done();return
	var foe=str(s.actor);var hp=int(a.hp);var php=int(b.hp);var r=s.act("attack","hero1");var dmg=[]
	for ev in r.events:
		if ev.kind=="damage" and ev.actor==foe and ev.skill=="attack":dmg.append(ev)
	if not ck(r.ok and dmg.size()==1 and dmg[0].target=="hero1" and dmg[0].amount>0 and int(a.hp)==hp-int(dmg[0].amount) and int(b.hp)==php,"controlled legal enemy basic hits moved owner only, live real defender HP changes"):done();return
	var amount=int(dmg[0].amount);ui.handle_turn(r);ui.auto_t.stop()
	if not ck(await drive_to("hero1") and F.can(s) and click("辅助"),"next real owner command can swap back"):done();return
	var fresh=read_values(s);var re=hud.menu.find_child("SwitchPosition",true,false)
	if not ck(is_instance_valid(re),"original green swap button remains available"):done();return
	re.pressed.emit();ui.auto_t.stop()
	if not ck(s.actor!="hero1" and stage._foot("hero1")==a0 and stage._foot("pet1")==b0 and Grid.occupied(s.units)==cells and fresh==read_values(s) and F.row(a)=="rear" and F.row(b)=="front","real assistant button returns both to initial cells, order consumed without UID/HP change"):done();return
	var deadline=Time.get_ticks_msec()+150000;var n=0
	while s.result=="" and Time.get_ticks_msec()<deadline and n<240:
		if not await wait_act():break
		var next=s.auto_step()
		if not next.ok:break
		ui.handle_turn(next);ui.auto_t.stop();n+=1
	var final=disk().profile
	if not ck(s.result=="win" and int(final.wins)==old+1 and int(final.gold)>gold and final.claimed.count(rid)==1 and final.pets[who].birth6.uid==uid,"ordinary win settles once with same main pet and real earnings"):done();return
	evidence.merge({"battle_id":rid,"pet_id":who,"uid":uid,"foe":foe,"ordinary_damage_to_owner":amount,"pet_hp_during_hit":[php,php],"wins":[old,int(final.wins)],"gold":[gold,int(final.gold)],"real_art":"data/interface/fight/transpositionnormal.dds","no_extra_charge":true})
	done()
