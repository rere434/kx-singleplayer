extends "res://tests/ordinary_level_forge_host.gd"
func finish():
	if is_instance_valid(ui):ui.free()
	print("ORDINARY_LEVEL_FORGE_WEAPON ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-normal-weapon-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated post-M43 genuine weapon slot copy"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var old="431121";var src="431060";var dst="431070"
	if not ck(int(p.wins)==13 and int(p.gold)==18927 and SchoolWeapon.hand(p)==old and not p.inventory.has(src),"actual existing wheel warrior 13 wins, old UID weapon held, no seed equipment"):finish();return
	if not ck(await start_host() and open_bag(),"cold start real character and vendor"):finish();return
	var c=counter();c.choose(src)
	if not ck(not c.order.disabled,"genuine school Lv61 wheel on native shelf"):finish();return
	c.ask();c.purchase()
	if not ck(not c.change.disabled,"new wheel paid and may be equipped"):finish();return
	c.switch()
	if not ck(SchoolWeapon.hand(disk().profile)==src and ui.profile.inventory.has(old),"actual bought wheel equipped, high-tier UID remains in pack"):finish();return
	var supply=attach_open()
	if not ck(supply!=null and action(supply,supply.buy_btn) and action(supply,supply.buy_btn) and click("返回人物背包"),"two separately purchased original 8003000"):finish();return
	var f=open_forge()
	if not ck(f!=null and select_id(f,src) and f.regular_button.visible,"actual high weapon route available from equipped wheel"):finish();return
	f.regular_button.pressed.emit()
	var q=f.system.preview(ui.profile,src,true);var before=disk().profile
	if not ck(q.ok and q.dest==dst and q.chance_bp==4000 and f.system.ordinary.stock(ui.profile)==2,"actual main hand (not merely category metadata) gets 40%, not 45%"):finish();return
	var o=f.system.ordinary
	if not ck(seed_for(o,4000,false)>=0 and try_forge(f) and f.status.text.contains("锻造失败") and same_native(expected_failure(before,src,q),disk().profile) and SchoolWeapon.hand(disk().profile)==src and o.stock(ui.profile)==1,"failed genuine main hand retains ownership, proficiency, physical item (new UID for formerly plain piece); confirmed half durability"):finish();return
	if not ck(not f.system.preview(ui.profile,src,true).ok and f.upgrade.disabled,"half-durable main hand needs ordinary repair"):finish();return
	f=restore_at_counter(src)
	if not ck(f!=null,"true paid repair of this damaged weapon"):finish();return
	o=f.system.ordinary
	if not ck(seed_for(o,4000,true)>=0 and try_forge(f) and f.latest==dst and SchoolWeapon.hand(disk().profile)==dst and ui.profile.inventory.has(old) and not ui.profile.inventory.has(src) and o.stock(ui.profile)==0,"success regular main hand switches one receipt and consumes second stone"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and SchoolWeapon.hand(ui.profile)==dst and click("进入斗法"),"cold real school ownership/proficiency valid, ordinary battle opens with Lv71 master weapon"):finish();return
	measures={"source":src,"dest":dst,"retained_other_weapon":old,"source_chance_bp":q.chance_bp,"fail_xp":q.fail_xp.accepted,"stones":2,"hero_attack":ui.sim.units.hero1.atk,"wins_unchanged":ui.profile.wins}
	finish()
