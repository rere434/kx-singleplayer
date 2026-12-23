extends "res://tests/vital_draughts_host.gd"
const P=preload("res://game/permanent_draughts.gd")
const PointFacts=preload("res://game/attribute_draught_facts.gd")
const Dev=preload("res://game/yuanying_growth.gd")
var trace={}
func finish():
	if failures.is_empty() and not trace.has("final"):ck(false,"complete cold route required")
	if is_instance_valid(ui):ui.free()
	print("PERMANENT_DRAUGHTS_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":trace,"crafts":crafts}));quit(0 if failures.is_empty() else 1)
func pay_permanent(w,body:String,id:String,blocked:bool=false)->bool:
	if not ck(pick(w.target_picker,body) and pick(w.item_picker,id),"actual body and held item "+body+"/"+id):return false
	var old=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT);var who=w.model.target(ui.profile,body)
	if blocked:return ck(w.request.disabled and not press(w.request) and Compare.same_data(old,ui.profile) and raw==FileAccess.get_file_as_bytes(SLOT),"once/wrong-body refusal no payment "+body+"/"+id)
	if not ck(who.ok and not w.request.disabled and press(w.request) and press(w.cancel_btn) and Compare.same_data(old,ui.profile) and raw==FileAccess.get_file_as_bytes(SLOT),"actual preview cancel unchanged "+id):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(press(w.request) and DirAccess.make_dir_absolute(lock)==OK,"real isolated write lock "+id):return false
	var pressed=press(w.approve);DirAccess.remove_absolute(lock)
	if not ck(pressed and w.status.text.contains("保存失败") and Compare.same_data(old,ui.profile) and raw==FileAccess.get_file_as_bytes(SLOT),"actual lock leaves item and free point untouched "+id):return false
	if not ck(press(w.request) and press(w.approve) and not press(w.approve),"actual one confirmed irreversible dose "+id):return false
	var after=w.model.target(ui.profile,body);var expected=old.duplicate(true);var count=int(expected.inventory[id])-1
	if count>0:expected.inventory[id]=count
	else:expected.inventory.erase(id)
	var key="hero_training" if body=="hero" else Yuan.KEY
	expected[key]=ui.profile[key].duplicate(true)
	if not ck(after.ok and int(after.free)==int(who.free)+1 and after.total==who.total+1 and id in after.used and Compare.same_data(expected,ui.profile) and Compare.same_data(expected,disk().profile),"one real free point, proper body, rest of profile identical "+id):return false
	trace[body+"/"+id]={"free_before":who.free,"free_after":after.free,"remaining":count};return true
func hero_point_panel():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "buttons_plus" in n and "modes" in n:return n
	return null
func yuan_point_panel():
	for n in ui.body.get_children():
		if "confirm" in n and "awaken" in n:return n
	return null
func base_stats()->Dictionary:
	var sim=preload("res://game/battle_sim.gd").new().setup(ui.book);sim.start(ui.profile,456);sim.enable_yuanying(ui.profile,ui.source)
	return {"hero_hp":int(sim.units.hero1.max_hp),"hero_atk":int(sim.units.hero1.atk),"yuan_hp":int(sim.yuan_reserve.max_hp),"yuan_atk":int(sim.yuan_reserve.atk)}
func run():
	root.size=Vector2i(1000,600);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-permanent-draughts-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"actual clean formal account"):finish();return
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and not ui.profile.has(Yuan.KEY) and Yuan.policy().unlock_level==70,"no gifted items or existing yuan, full default level gate"):finish();return
	for i in range(1,14):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"default actual ordinary victory "+str(i)):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==69 and pg.model.verified_herbs.size()==177 and pg.model.current_grade(ui.profile)==9,"all actual source recipes, earned grade 9"):finish();return
	var bill=0
	for id in ["12101","12102","12103","12104","11801","11802","11803","11804","11805","12101","12101","11801","11801"]:
		bill+=pg.model.fee(id)
		if not await one_recipe(pg,id,false):finish();return
	if not ck(bill==280 and ui.profile.gold==656 and pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100102",0)==2 and ui.profile.inventory.get("1100087",0)==2 and ui.profile.inventory.get("1100105",0)==1 and ui.profile.inventory.get("1100091",0)==1,"all real chains and additional genuine doses, paid fees exact"):finish();return
	trace.earned=ui.profile.wins;trace.fees=bill;trace.silver=ui.profile.gold;print("PERMANENT_EARNED ",JSON.stringify(trace))
	# The formal default remains 70; only this isolated test lowers the level
	# gate. No level, XP, silver, medicine or allocation is injected.
	put(Yuan.OVERRIDE,{"unlock_level":13})
	if not ck(click("返回背包") and click("元婴") and click("凝结元婴"),"actual formation under declared local test unlock"):finish();return
	var yp=yuan_point_panel()
	if not ck(yp!=null and yp.confirm.visible,"actual separate yuan creation confirmation"):finish();return
	yp.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(Yuan.status(ui.profile).exists and click("返回人物"),"actual formed Yuan returned to backpack"):finish();return
	var ep=equip_page_widget()
	if not ck(ep!=null and ep.permanent_model.items.size()==9,"actual backpack loaded all nine legitimate items, no pet group"):finish();return
	var idx=ep.owned.find("1100102")
	if not ck(idx>=0,"real earned low item visible"):finish();return
	ep.page=floori(idx/float(ep.PER_PAGE));ep._tap(idx%ep.PER_PAGE)
	if not ck(ep.wear.text=="使用" and not ep.wear.disabled and press(ep.wear),"actual backpack selected item use affordance"):finish();return
	var w=ep.permanent_popup
	if not ck(w!=null and w.visible and w.target_picker.item_count==2,"actual two bodies in usable panel"):finish();return
	var before=base_stats();var before_pets=ui.profile.pets.duplicate(true)
	if not pay_permanent(w,"hero","1100102") or not pay_permanent(w,"hero","1100102",true) or not pay_permanent(w,"yuan","1100102",true) or not pay_permanent(w,"hero","1100091") or not pay_permanent(w,"hero","1100087") or not pay_permanent(w,"yuan","1100087"):finish();return
	if not ck(base_stats()==before and ui.profile.pets==before_pets and ui.book.hero_training.status(ui.profile).draught_points==3 and Dev.view(Yuan.status(ui.profile).data).remaining==1,"actual unallocated points, no direct stat or pet birth/Dao changes"):finish();return
	w.close();await process_frame
	if not ck(click("人物配点"),"actual existing original-backed person split pane"):finish();return
	var hp=hero_point_panel()
	if not ck(hp!=null and hp.earned.text.contains("永久丹 +3") and hp.live.reserve==3,"three genuinely available free points clearly displayed"):finish();return
	hp.modes.select(1);hp.modes.item_selected.emit(1)
	if not ck(press(hp.advance) and press(hp.advance) and hp.live.mode=="manual","actual choose manual mode, confirm"):finish();return
	for _i in 3:
		if not ck(press(hp.buttons_plus[0]),"actual life point button"):finish();return
	if not ck(press(hp.advance) and press(hp.advance) and ui.book.hero_training.status(ui.profile).reserve==0,"actual allocate three earned body points through UI"):finish();return
	if not ck(click("返回人物装备") and click("元婴"),"actual independent yuan allocation pane"):finish();return
	yp=yuan_point_panel()
	if not ck(yp!=null and yp.remain.text.contains("1 点") and press(yp.increments[2]) and press(yp.pay_points) and yp.confirm.visible,"actual yuan sees own one point, attack plus and confirm"):finish();return
	yp.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(Dev.view(Yuan.status(ui.profile).data).remaining==0 and yp.remain.text.contains("0 点") and click("返回人物"),"actual Yuan point spent in separate allocation"):finish();return
	var after=base_stats()
	if not ck(after.hero_hp>before.hero_hp and after.hero_atk==before.hero_atk and after.yuan_atk>before.yuan_atk and after.yuan_hp==before.yuan_hp and ui.profile.pets==before_pets,"independent real combat stats after actual allocation"):finish();return
	trace.stats={"before":before,"after":after};var recorded=ui.profile.duplicate(true)
	print("PERMANENT_ALLOCATED ",JSON.stringify(trace))
	if not ck(click("返回探索") and await reload_host() and Compare.same_data(recorded,ui.profile),"real cold reload, once-use receipts and allocation persist"):finish();return
	if not ck(click("进入斗法") and int(ui.sim.units.hero1.max_hp)==after.hero_hp and int(ui.sim.yuan_reserve.atk)==after.yuan_atk,"actual new ordinary battle uses each separate body permanent stats"):finish();return
	if not ck(await auto_win() and ui.profile.wins==14 and ui.profile.gold==728 and click("返回地图"),"actual normal subsequent settlement and no duplicate point rewards"):finish();return
	trace.final={"wins":ui.profile.wins,"gold":ui.profile.gold,"used_hero":ui.profile.hero_training[PointFacts.KEY].used,"used_yuan":ui.profile[Yuan.KEY][Dev.KEY][PointFacts.KEY].used};finish()
