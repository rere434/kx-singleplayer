extends "res://tests/journey_ui.gd"
const Iron=preload("res://game/iron_weapon.gd")
var w;var hud;var f;var receipt={};var phase=""
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("SOURCE_SWORD_FLIGHT ",JSON.stringify({"passed":passed,"failures":failures,"phase":phase,"observed":receipt,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() and phase=="complete" else 1)
func context():
	w=ui.world_view;hud=w.get_node("ExplorationHUD");f=hud.flight
func key():
	var e=InputEventKey.new();e.keycode=KEY_F8;e.pressed=true;hud._input(e)
func advance(c:Vector2i):
	if not f.set_target(c):return false
	for n in 500:
		if f.target.x<0:break
		w._process(.125)
	return w._inverse(w._feet)==c and w._feet.is_equal_approx(w._xy(c))
func candidates()->Array:
	var start:Vector2i=w._cell;var a=[]
	for j in range(-6,7):
		for i in range(-6,7):
			var at=start+Vector2i(i,j)
			if not w._valid(at) and f.path_known(at):a.append(at)
	a.sort_custom(func(c,d):return c.distance_squared_to(start)<d.distance_squared_to(start));return a
func core()->bool:
	if not ck(is_instance_valid(f) and f.data.evidence and f.button.get_meta("original_control","")=="Main_GrikFlyBtn","original client flight labels, 202.dmap, main icon and all four real button frames"):return false
	if not ck(w._actor.unit_id==ui.profile.created_role.avatar and w.actor_hand(w._actor.unit_id)!="" and Iron.hand(ui.profile)==Iron.ID,"actual identified owner, physically equipped inventory sword and native actor"):return false
	var money=ui.profile.gold;var wins=ui.profile.wins;var inv=ui.profile.inventory.duplicate(true);var sh=FileAccess.get_sha256(SLOT);var start:Vector2i=w._cell;var original=w._m.grid.duplicate()
	key()
	if not ck(f.active and w.state().engaged and w.state().sword_flying and w._actor.action=="source:760" and f.proof.pose.sword.to_lower().begins_with("c3/weapon/420"),"real F8 plays original sword/foot/body tracks: "+f.last_reason):return false
	receipt=f.proof.duplicate(true);var first=w._actor._parts[0].posed.duplicate();w._process(.15)
	var changed=false
	for j in first.size():
		if first[j].distance_squared_to(w._actor._parts[0].posed[j])>.00001:changed=true;break
	if not ck(changed and f.proof.pose.offsets.size()==3,"original geometry actually moves, sword lies under native feet at three samples"):return false
	if not ck(not f.set_target(Vector2i(-1,-1)) and f.active,"not allowed to cross unfilled original art or map boundary"):return false
	var pair=false;var bad=Vector2i(-1,-1);var good=start
	for c in candidates():
		if not advance(c):continue
		bad=c
		for n in w.DIRS:
			var v=c+n
			if v!=start and w._valid(v) and f.path_known(v):good=v;pair=true;break
		if pair:break
		advance(start)
	if not ck(pair and bad!=start and not w._valid(bad) and f.blocked_crossed>0,"true flight reaches originally collision-blocked terrain, adjacent valid landing found"):return false
	key();if not ck(f.active and f.last_reason.contains("不能落地"),"original illegal landing rejected without teleport"):return false
	var snap=w.save_state()
	if not ck(w._valid(Vector2i(snap.cell[0],snap.cell[1])) and not snap.has("sword_flying") and snap.cell!=[bad.x,bad.y],"persistence captures only actually traversed reachable ground, never airborne state"):return false
	ui.enter_battle()
	if not ck(ui.screen=="world" and f.active and not w.switch_map("southgate") and not w.can_talk_source_quest() and not w.request_source_quest(),"no battle/transfer/direct dialogue from an illegal airborne state"):return false
	if not ck(advance(good) and w._m.grid==original,"ordinary navigation mask remains byte-for-byte unchanged"):return false
	key();if not ck(not f.active and w._cell==good and w._actor.action=="idle" and not w._occupied,"manual F8 lands on chosen green original cell and restores standing body"):return false
	key();if not ck(not f.active and f.last_reason.contains("稍后"),"historic 3 second recovery stops immediate retakeoff"):return false
	if not ck(ui.profile.gold==money and ui.profile.wins==wins and ui.profile.inventory==inv and Iron.hand(ui.profile)==Iron.ID and FileAccess.get_sha256(SLOT)==sh,"no consumable, currency, battle result, sword identity or save changes from flight"):return false
	receipt["crossed_blocked_at"]=[bad.x,bad.y];receipt["landed"]=[good.x,good.y];receipt["before"]=[start.x,start.y]
	return true
func photograph(id:String):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	return pic!=null and not pic.is_empty() and pic.save_png("user://"+id+".png")==OK
func visual_check():
	if DisplayServer.get_name()=="headless":return ck(false,"graphical proof requires a real viewport, not headless")
	w._zoom=1.7;w._update_view()
	key()
	if not ck(f.active,"private viewport: equipped original sword loaded"):return false
	if not ck(await photograph("01-airborne") and f.active,"actual rendered viewport captures airborne model"):return false
	key()
	if not ck(not f.active and w._actor.action=="idle","same cell intentionally landed"):return false
	return ck(await photograph("02-grounded"),"actual rendered viewport captures same ground/camera and ordinary held sword")
func run():
	root.size=Vector2i(1280,760);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var hh=OS.get_environment("HOME");phase="boot"
	if not ck(hh.get_file().begins_with("kx-sword-flight-") and FileAccess.file_exists(SLOT) and ProjectSettings.globalize_path(SLOT).begins_with(hh+"/"),"isolated copy of genuinely earned named Shushan save"):finish();return
	if not ck(await start_host(),"formal game cold boots using user's original local resources"):finish();return
	context()
	if not ck(ui.profile.created_role.school_id==1 and ui.profile.created_role.avatar=="player_0001" and ui.profile.level==15 and ui.profile.wins==5 and ui.profile.created_role.name=="松桥","actual originally earned female Shushan, five wins"):finish();return
	if "--equipped-cold" not in OS.get_cmdline_user_args():
		phase="buy";var gold=ui.profile.gold
		key();if not ck(not f.active and ui.screen=="world" and not ui.profile.inventory.has(Iron.ID),"no F8 takeoff without owned and worn sword"):finish();return
		if not ck(click("幻兽与装备") and click("装备与战利品"),"open normal gameplay equipment desk"):finish();return
		var ctl=ui.body.find_child("IronWeaponCounter",true,false)
		if not ck(ctl!=null and not ctl.order.disabled,"original sword available from identified source-backed shop"):finish();return
		ctl.order.pressed.emit();ctl.confirm.pressed.emit()
		if not ck(ui.profile.gold==gold-31 and int(ui.profile.inventory.get(Iron.ID,0))==1 and Iron.hand(ui.profile)=="","actual ordinary shop earned 31 silver buys exactly one iron sword; not auto equipped"):finish();return
		ctl.change.pressed.emit()
		if not ck(Iron.hand(ui.profile)==Iron.ID and click("返回探索"),"original item really worn on named owner"):finish();return
		context()
		var out=FileAccess.open("user://equipped-reference.json",FileAccess.WRITE);out.store_buffer(FileAccess.get_file_as_bytes(SLOT));out.close();print("SWORD_FLIGHT_COLD_REF ",ProjectSettings.globalize_path("user://equipped-reference.json"))
	if w._current_id!="bamboo" and not ck(pick_map("bamboo"),"reachable bamboo visited explicitly"):finish();return
	phase="flight"
	if "--viewport-proof" in OS.get_cmdline_user_args():
		if not await visual_check():finish();return
		phase="complete";finish();return
	if not core():finish();return
	if "--equipped-cold" in OS.get_cmdline_user_args():
		phase="expired-return"
		var wait_end=Time.get_ticks_msec()+f.data.cfg.cooldown_seconds*1000+100
		while Time.get_ticks_msec()<wait_end:await process_frame
		var override=FileAccess.open("user://sword_flight.local.json",FileAccess.WRITE);override.store_string('{"ordinary_seconds":3}');override.close()
		f.data.load_from(w);var fixed_hash=FileAccess.get_sha256(SLOT);var inventory=ui.profile.inventory.duplicate(true)
		key()
		if not ck(f.active and f.proof.duration==3,"fresh local three-second setting actually applied to equipped normal sword"):finish();return
		var b=Vector2i(receipt.crossed_blocked_at[0],receipt.crossed_blocked_at[1])
		if not ck(advance(b) and not w._valid(b),"revisits genuine closed cell before the real deadline"):finish();return
		var recovery=f.safe;var until=Time.get_ticks_msec()+8000
		while f.active and Time.get_ticks_msec()<until:await process_frame
		if not ck(not f.active and not w.state().engaged and w._valid(w._cell) and w._cell==recovery and w._actor.action=="idle","three real wall-clock seconds elapsed; automatically returned to genuine reachable anchor"):finish();return
		if not ck(ui.profile.inventory==inventory and FileAccess.get_sha256(SLOT)==fixed_hash,"expiry made no extra charge, fabricated inventory, or illegal midair save"):finish();return
		receipt["timeout_return"]=[w._cell.x,w._cell.y]
	phase="complete";finish()
