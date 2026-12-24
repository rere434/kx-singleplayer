extends "res://tests/school_native_sword_host.gd"
const Keys=preload("res://game/role_emote_shortcuts.gd")
const Bound=preload("res://game/learned_skill_shortcut.gd")
func keycode(alt=false):
	var e=InputEventKey.new();e.keycode=KEY_F2;e.pressed=true;e.alt_pressed=alt;return e
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("EARNED_SKILL_KEYS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-earned-skill-keys-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated copy of genuinely learned original sword profile"):done();return
	var original=disk().profile;var ref={"kind":"skill","school":1,"id":"100003"}
	if not ck(original.created_role.name=="御剑精修" and original.martial_lessons.known.get("100003")==1 and original.wins==4,"real named Shushan four wins and purchased source grade I receipt"):done();return
	if not ck(await start_host() and ui.screen=="world","formal local game loads actual user asset tables and named profile"):done();return
	var known=Bound.list(ui)
	if not ck(known.any(func(i):return i.ref==ref and i.rank==1) and known.any(func(i):return i.ref.id=="100701") and Bound.row(ui,{"kind":"skill","school":1,"id":"100004"}).is_empty(),"two distinct paid active swords appear; unseen skill cannot bind"):done();return
	if not ck(not Keys.propose(ui.profile,8,ref).ok and not Keys.propose(ui.profile,2,{"kind":"skill","school":2,"id":"100003"}).ok,"Shushan F8 and unrelated school's same ID rejected"):done();return
	var f=ui.world_view.get_node("ExplorationHUD").field_keys
	if "--bound-cold" not in OS.get_cmdline_user_args():
		f.launch.pressed.emit();f.select(2);var ix=-1
		for j in f.choice.item_count:
			if f.choice.get_item_metadata(j)==ref:ix=j;break
		if not ck(ix>=0 and f.win.visible,"real field preferences offer learned source title"):done();return
		var sha=FileAccess.get_sha256(SLOT);f.choice.select(ix)
		if not ck(f.pending.is_empty() and FileAccess.get_sha256(SLOT)==sha,"choosing the learned row writes nothing"):done();return
		f.apply.pressed.emit()
		if not ck(f.pending.is_empty() and FileAccess.get_sha256(SLOT)!=sha,"one explicit binding saves actual learned reference"):done();return
		f.shut()
	else:
		if not ck(f.label_for(Keys.state(ui.profile).slots,2)=="战斗·御剑术","separate cold process restored exact original title and owner"):done();return
	var st=Keys.state(disk().profile)
	if not ck(st.ok and st.slots.get("2")==ref,"exact owner and source ability survived numerical JSON round-trip"):done();return
	if not ck(disk().profile.martial_lessons==original.martial_lessons and int(disk().profile.gold)==int(original.gold),"binding did not change any paid grade or wallet"):done();return
	if not ck(f.consume(keycode()) and ui.screen=="world","F2 does not cast learned sword in the field"):done();return
	ui.home();var frozen=FileAccess.get_sha256(SLOT)
	if not ck(await fresh_arena(),"actual three originally modelled opponents, real hero turn"):done();return
	var hud=ui.stage.get_node("BattleHUD");var s=ui.sim;var u=s.units.hero1;var enemy=s.units.enemy2;var free_mp=int(u.mp)
	var hp=int(enemy.hp);var original_turn=str(s.actor)
	hud.open_mode("magic");var tagged=false
	for item in hud.menu.get_children():
		if item.get_meta("skill_id","")=="100003" and item.get_meta("bound_skill_keys",[])==["F2"]:tagged=true;break
	if not ck(tagged,"same actual source skill menu tooltip identifies its real binding"):done();return
	hud.cancel_command()
	hud._unhandled_key_input(keycode())
	if not ck(hud.chosen!="100003" and u.mp==free_mp and enemy.hp==hp and s.actor==original_turn,"hotkey cannot bypass actual unraised sword formation or spend leaked MP"):done();return
	if not ck(action("飞仙剑阵　·　1 法力","100001","hero1") and u.formation>0 and await drive_to("hero1"),"legitimate formation cast and later returned hero turn"):done();return
	var m=int(u.mp);var g=int(enemy.hp);var other=int(s.units.enemy1.hp);var cost=int(s._skill("100003").cost);var acting=str(s.actor)
	hud._unhandled_key_input(keycode(true))
	if not ck(hud.chosen!="100003","Alt-modified key is not the assigned F2"):done();return
	hud._unhandled_key_input(keycode())
	if not ck(hud.chosen=="100003" and hud.modes=="aim" and s.actor==acting and u.mp==m and enemy.hp==g,"real F2 only arms original picker; no target, turn, damage or MP automatically"):done();return
	hud.cancel_command();if not ck(hud.chosen=="" and u.mp==m and enemy.hp==g,"cancel target selection changes nothing"):done();return
	hud._unhandled_key_input(keycode())
	if not ck(s.targets("100003").has("enemy2") and not s.targets("100003").has("hero1"),"original engine still supplies only living legal enemies"):done();return
	var ev=InputEventMouseButton.new();ev.pressed=true;ev.button_index=MOUSE_BUTTON_LEFT;ev.position=ui.stage._chest("enemy2");ui.stage._gui_input(ev);ui.auto_t.stop()
	if not ck(enemy.hp<g and u.mp==m-cost and s.units.enemy1.hp==other and FileAccess.get_sha256(SLOT)==frozen,"one chosen actual original enemy takes one settlement and actual MP; no other target or persisted spoils"):done();return
	evidence={"name":original.created_role.name,"id":"100003","grade":1,"target":"enemy2","damage":g-int(enemy.hp),"mp_cost":cost,"saved_key":"F2","cold":"--bound-cold" in OS.get_cmdline_user_args()};done()
