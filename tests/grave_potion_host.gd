extends "res://tests/school_healing_ranks_host.gd"
const Gr=preload("res://game/grave_potions.gd")
const MED="1000000"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("GRAVE_POTION_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func hot(hud,modified=false):
	var e=InputEventKey.new();e.pressed=true;e.alt_pressed=true;e.ctrl_pressed=modified;e.keycode=KEY_E;hud._unhandled_key_input(e)
func find_item(opt,id):
	for i in opt.item_count:
		if opt.get_item_metadata(i)==id:return i
	return -1
func _ready_for_input()->bool:
	var until=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<until:
		ui.auto_t.stop()
		if not ui.battle_presentation_blocked() and not ui.stage.get_node("BattleHUD").cast_lock:return true
		await process_frame
	return false
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-grave-potion-play-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private genuine seed copy"):done();return
	var base=disk().profile;var cost=18
	var already_paid=base.gold==12 and base.inventory.get(MED,0)==1
	if not ck(base.created_role.name=="双轮" and base.wins==3 and (already_paid or (base.gold==30 and base.inventory.get(MED,0)==0)),"same genuine three-win role, original before/after the paid item"):done();return
	if not ck(await start_host() and ui.screen=="world","real existing hero resumes"):done();return
	if not already_paid:
		ui.equipment_page();ui.grocery_page();await process_frame
		var pg=ui.body.find_child("GroceryShop",true,false)
		if not ck(pg!=null and pg.system.loaded and pg.system.price(MED)==cost,"actual source grocery, authentic price"):done();return
		pg.shelf_buttons[0].pressed.emit();pg.buy.pressed.emit();pg.confirm.pressed.emit()
	if not ck(disk().profile.inventory.get(MED)==1 and disk().profile.gold==30-cost,"actual single paid bottle, no duplicate shop purchase on resume"):done();return
	ui.enter_world();await process_frame;ui.enter_battle()
	if not ck(ui.screen=="battle" and not ui.training and not ui.field_previous.is_empty(),"real rewarded field"):done();return
	var s=ui.sim;var hud=ui.stage.get_node("BattleHUD");var med=hud.get_node("BattleMedicine");var target="hero2";var u=s.units[target];var original_body=u.source_appearance;var rid=s.battle_id;var until=Time.get_ticks_msec()+210000;var n_blows=0;var observed=false
	while s.result=="" and u.hp>0 and Time.get_ticks_msec()<until:
		if not await wait_act():break
		var is_enemy=s.actor.begins_with("enemy");var ev=s.act("attack",target) if is_enemy else s.act("defend",s.actor)
		if not ev.ok:break
		if is_enemy:
			if ev.events.any(func(e):return e.kind=="damage" and e.target==target and int(e.amount)>0):n_blows+=1
			if ev.events.any(func(e):return e.kind=="defeat" and e.target==target):observed=true
		ui.handle_turn(ev);ui.auto_t.stop()
	if not ck(observed and n_blows>0 and u.hp==0 and is_same(u,Gr.subject(s,"grave:"+target)) and disk().profile.inventory.get(MED)==1,"real legal enemy strikes actually downed companion, no direct HP edits"):evidence={"HP":u.hp,"hits":n_blows,"result":s.result,"source":u.source_type};done();return
	if not ck(await drive_to("hero1") and await _ready_for_input() and s.actor=="hero1","living person gets own ordinary turn"):done();return
	hud.open_mode("assist");var btn=hud.find_child("MedicineCommand",true,false)
	if not ck(btn!=null and btn.get_meta("source_stem","")=="prop" and btn.get_meta("source_dimensions",Vector2.ZERO).x>0 and hud.source_item_key,"source original potion control and actual ALT+E"):done();return
	hot(hud,true);if not ck(not med.window.visible,"wrong modifier cannot open"):done();return
	hot(hud);if not ck(med.window.visible and find_item(med.rows,MED)>=0 and find_item(med.grave_candidates,"grave:"+target)>0,"actual shortcut and paid flask/tomb selectable"):done();return
	var i=find_item(med.rows,MED);med.rows.select(i);med.rows.item_selected.emit(i)
	i=find_item(med.grave_candidates,"grave:"+target);med.grave_candidates.select(i);med.grave_candidates.item_selected.emit(i)
	var token=med.key;var where="grave:"+target;var item=med.grocery.preview(ui.profile,s,MED,where,token,ui.source,true);var before=disk().profile
	if not ck(item.ok and item.from==0 and item.to==mini(600,int(u.max_hp)) and item.source_body==original_body and not med.use_btn.disabled,"before payment correct actual target and displayed local restoration"):done();return
	if not ck(not med.grocery.preview(ui.profile,s,"1001000",where,token,ui.source,true).ok and not med.grocery.preview(ui.profile,s,MED,"grave:pet1",token,ui.source,true).ok and not med.grocery.preview(ui.profile,s,MED,"grave:hero1",token,ui.source,true).ok,"wrong bottle, pet or living hero rejected"):done();return
	var trace={"failed_called":false,"writes":0,"real":{},"summary":"","detail":"","active":false,"initial":med._target(),"deep":med.grocery.catalog.current(ui.source,true)}
	med.write_override=func(_c):trace.failed_called=true;return {"ok":false}
	med.use_btn.pressed.emit();trace.summary=med.summary.text;trace.detail=med.detail.text;trace.active=med._active()
	med.write_override=Callable()
	if not ck(trace.failed_called and disk().profile==before and u.hp==0 and ui.profile.inventory[MED]==1 and s.actor=="hero1","failed transaction has no effect on inventory, action or dead body"):evidence=trace;done();return
	med.write_override=func(candidate):
		trace.writes+=1
		trace.real=ui._commit_mode_candidate(candidate,"battle",ui.source)
		return trace.real
	med.use_btn.pressed.emit();ui.auto_t.stop()
	trace.after=med.summary.text;trace.after_detail=med.detail.text;trace.tgt=med._target()
	med.write_override=Callable()
	var used=disk().profile;var receipt=used.get("singleplayer_medicine",{}).get("last_grave",{})
	if not ck(not med.window.visible and receipt.get("turn")==token and receipt.get("body")==original_body and receipt.get("target")==target and receipt.get("proof")==item.proof and used.inventory.get(MED,0)==0 and u.hp==item.to and s.actor!="hero1" and is_same(u,s.units[target]),"same body revived once from a genuinely consumed bottle in one ordinary action"):evidence={"receipt":receipt,"actualHP":u.hp,"message":s.last_message,"diagnostic":trace};done();return
	if not ck(not med.grocery.preview(ui.profile,s,MED,where,token,ui.source,true).ok and Gr.subject(s,where).is_empty(),"cannot reuse turn or resurrect a living body"):done();return
	var stop=Time.get_ticks_msec()+160000;var steps=0
	while s.result=="" and Time.get_ticks_msec()<stop and steps<300:
		if not await wait_act():break
		var ev=s.auto_step();if not ev.ok:break
		ui.handle_turn(ev);ui.auto_t.stop();steps+=1
	var fresh=disk().profile
	if not ck(s.result=="win" and fresh.claimed.count(rid)==1 and fresh.wins==base.wins+1 and fresh.gold>used.gold and fresh.inventory.get(MED,0)==0 and fresh.singleplayer_medicine.last_grave==receipt,"real victory once, no extra death or resurrection award; paid bottle remains spent"):done();return
	evidence={"ticket":rid,"item":MED,"wounds":n_blows,"body":original_body,"target":target,"from":0,"restored":item.to,"max":u.max_hp,"token":token,"purchase":cost,"money":[30,used.gold,fresh.gold],"wins":[base.wins,fresh.wins]}
	done()
