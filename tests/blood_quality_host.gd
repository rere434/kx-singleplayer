extends "res://tests/equipment_convert_host.gd"
const QualitySmith=preload("res://game/quality_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("BLOOD_QUALITY_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func blood_seed(s,bp:int,win:bool)->int:
	for i in 100:
		s.rng.seed=i
		if s.blood_success(bp)==win:
			s.rng.seed=i;return i
	return -1
func equal_no_blood(a:Dictionary,b:Dictionary)->bool:
	var x=a.duplicate(true);var y=b.duplicate(true)
	for p in [x,y]:
		p.inventory.erase(State.BLOOD)
		State.supply_set(p[State.KEY][State.SUPPLY],State.BLOOD,0)
	return same_native(x,y)
func quality_pick(pg,id:String)->bool:
	var i=pg.ids.find(id)
	if i<0:return false
	pg.page=i/40;pg.refresh()
	if pg.cells[i%40].disabled:return false
	pg.cells[i%40].pressed.emit();return pg.chosen==id
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-blood-quality-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated real M56 fixture"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var p=disk().profile;var src="431123";var dst="431124";var mark=State.record(p,src).duplicate(true)
	if not ck(p.wins==27 and p.gold==716 and SchoolWeapon.hand(p)==src and mark.socket.holes==2 and not p.inventory.has(State.BLOOD),"real post-M56 27-win grade3 wheel equipped with its two gems"):finish();return
	if not ck(await start_host() and open_bag(),"real host resumes equipment"):finish();return
	var sock=open_socket()
	if not ck(sock!=null and choose(sock,src) and perform(sock,sock.buy3) and perform(sock,sock.unpack3) and int(ui.profile.gold)==668 and ui.profile.inventory[State.BLOOD]==3 and click("返回人物背包"),"actual three-pack for48, actual right amount from unpack; no minted inventory"):finish();return
	var pg=open_smith()
	if not ck(pg!=null and pg.art.diagnostics.Equip_MendBG.loaded and pg.art.diagnostics.Pack_BG.loaded and quality_pick(pg,src) and pg.blood_btn.visible and pg.mend_btn.disabled,"original improvement DDS + bag, no white stone bought, real slot grade4 target"):finish();return
	pg.blood_btn.pressed.emit();var q=pg.system.preview(ui.profile,"blood_mend",src);var before=disk().profile
	if not ck(q.ok and q.chance_bp==4500 and q.dest==dst and not pg.mend_btn.disabled and q.worn==src and q.weapon==true,"authenticated original blood material and actual main-hand grade3→4 45% quote"):finish();return
	pg.mend_btn.pressed.emit();pg.cancel.pressed.emit()
	if not ck(same_native(disk().profile,before),"cancel no changes"):finish();return
	pg.mend_btn.pressed.emit();var old=pg.persist_profile;pg.persist_profile=func(_c):return {"ok":false}
	var f=blood_seed(pg.system,4500,false);pg.confirm.pressed.emit();pg.persist_profile=old
	if not ck(f>=0 and same_native(disk().profile,before) and pg.system.blood_stock(ui.profile)==3,"failed writer leaves all three stones and exact grade3"):finish();return
	pg.system.rng.seed=f;pg.mend_btn.pressed.emit();pg.confirm.pressed.emit()
	var failed=disk().profile
	if not ck(pg.status.text.contains("改良失败") and pg.system.blood_stock(ui.profile)==2 and equal_no_blood(before,failed) and same_native(State.record(failed,src),mark),"failure consumes one shared real stone only; no XP or equipment delta"):finish();return
	if not ck(blood_seed(pg.system,4500,true)>=0,"find one modelled success without tuning probability"):finish();return
	pg.mend_btn.pressed.emit();pg.confirm.pressed.emit()
	if not ck(pg.chosen==dst and SchoolWeapon.hand(disk().profile)==dst and int(disk().profile.xp)==int(before.xp) and pg.system.blood_stock(ui.profile)==1 and same_native(State.record(disk().profile,dst),mark),"next real stone raises one quality step, retains UID, gems and wear; final spare stone available"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and SchoolWeapon.hand(ui.profile)==dst and click("进入斗法"),"cold main hand with original Lv121 grade4 still equipped"):finish();return
	var atk=int(ui.sim.units.hero1.atk)
	if not ck(ui.sim.units.hero1.socket_weapon_damage==250 and await auto_win() and click("返回地图") and int(disk().profile.wins)==28,"cold actual original +250 socket in battle, actual next win; no duplicate rewards"):finish();return
	measures={"from":src,"to":dst,"fixed_equipment_level":121,"same_uid":mark.uid,"held_blood":disk().profile.inventory[State.BLOOD],"blood_used":2,"quality_bp":4500,"fail_xp":0,"attack":atk,"wins":28}
	finish()
