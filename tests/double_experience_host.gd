extends "res://tests/adventure_first_pet.gd"
const Potion=preload("res://game/double_experience_potion.gd")
const XP=preload("res://game/experience_progression.gd")
const Rest=preload("res://game/local_rest.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("DOUBLE_EXPERIENCE "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func opt(path:String,d:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func assert_gain(old:Dictionary,hero_xp:int,pet_xp:int)->bool:
	var after=disk().profile
	var hero=XP.preview(old,"hero",int(old.level),int(old.xp),hero_xp,100,250)
	var a=old.pets.starter
	var pet=XP.preview(old,"pet",int(a.level),int(a.xp),pet_xp,80,250)
	return hero.ok and pet.ok and int(after.level)==hero.level and int(after.xp)==hero.xp and int(after.pets.starter.level)==pet.level and int(after.pets.starter.xp)==pet.xp
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-double-exp-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"private fresh role slot"):finish();return
	opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":20})
	if not ck(await new_adventure() and ui.profile.has(XP.KEY) and XP.threshold(ui.profile,"hero",13,100)==45,"actual explicit new source curve role"):finish();return
	await process_frame
	var model=Potion.new()
	if not ck(model.prepare(ui.source) and model.facts.status==1 and model.facts.duration==900 and model.facts.bound==87 and not ui.profile.inventory.has(Potion.ID),"actual original item+status, no free production gift: "+model.why):finish();return
	# A reversible isolated test fixture supplies exactly one original bottle; natural boss acquisition is a separate M44B test.
	var f=ui.profile.duplicate(true);f.inventory[Potion.ID]=1;ui.capture_world()
	if not ck(ui._store_slot(f,ui.world_record).ok,"explicit copied test slot fixture only: one genuine source ID"):finish();return
	ui.profile.clear();ui.profile.merge(f,true);await process_frame
	if not ck(click("幻兽与装备") and click("装备与战利品"),"actual backpack entry"):finish();return
	var p=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if node.has_method("_set_model"):p=node;break
	if not ck(p!=null and p.owned.has(Potion.ID),"fixture exact original item present in real bag"):finish();return
	p.show_purchase(Potion.ID);var i=p.owned.find(Potion.ID)%40
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;p._right_click(ev,i);await process_frame
	var h=ui.world_view.find_child("DoubleExperienceHost",true,false)
	if not ck(h!=null and h.opened,"actual bag right-click opens world consume confirmation"):finish();return
	var old=disk().duplicate(true)
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("test save lock");lock.close()
	h.confirm.pressed.emit();ck(disk()==old and not ui.profile.has(Potion.KEY),"atomic failed consume no status or debit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"));h.confirm.pressed.emit();await process_frame
	var activated=disk().profile
	if not ck(not activated.inventory.has(Potion.ID) and activated[Potion.KEY].end-activated[Potion.KEY].start==900 and h.caption.visible,"one true consumed fixture bottle, saved source status for 900s"):finish();return
	var t=int(activated[Potion.KEY].start)
	var copy=activated.duplicate(true);copy.inventory[Potion.ID]=1
	ck(not model.use(copy,t).ok and model.status(activated,t+900).remain==0 and not model.status(activated,t-1).ok,"no unproven stacking or rollback, exact expiry")
	var before=ui.profile.duplicate(true)
	if not ck(click("进入斗法") and await auto_win() and click("返回地图"),"actual native curve first ordinary fight under potion"):finish();return
	if not ck(assert_gain(before,90,80) and disk().profile.wins==1 and disk().profile.gold==72,"real ordinary hero45->90; actual deployed starter40->80 with exact source thresholds, no extra money"):finish();return
	# Actual second normal battle with independent rest; configure only the private test rest wait (production still 30 sec).
	opt(Rest.LOCAL,{"rest_seconds":1})
	var rh=ui.world_view.find_child("LocalRestHost",true,false)
	if rh==null:rh=ui.world_view.get_node("ExplorationHUD").rest_host
	rh.toggle();rh.begin_btn.pressed.emit()
	var deadline=Time.get_ticks_msec()+6000
	while rh.opened and Time.get_ticks_msec()<deadline:await process_frame
	if not ck(ui.profile.has(Rest.KEY) and ui.profile[Rest.KEY].state=="finished","actual completed test-duration rest, valid separately saved bonus"):finish();return
	before=ui.profile.duplicate(true)
	var pet_amount=80 if ui.growth.adventure_pet_xp_status(before,before.pets.starter).eligible else 0
	if not ck(click("进入斗法") and await auto_win() and click("返回地图"),"actual second battle under independent two buffs"):finish();return
	if not ck(assert_gain(before,135,pet_amount) and disk().profile.gold==144 and disk().profile.wins==2,"additive unboosted hero45+45+45=135, not multiplicative180; actual pet pool not multiplied by personal rest"):finish();return
	var after=disk().profile
	# Preserve real active status for private screenshot and restart.
	var seed=FileAccess.open("user://double-potion-active-verified.json",FileAccess.WRITE);seed.store_buffer(FileAccess.get_file_as_bytes(SLOT));seed.close()
	ui.free();ui=null;await process_frame
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	deadline=Time.get_ticks_msec()+95000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<deadline:await process_frame
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and not b.disabled and b.is_visible_in_tree():b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	h=ui.world_view.find_child("DoubleExperienceHost",true,false) if ui.screen=="world" else null
	if not ck(opened and h!=null and h.caption.visible and ui.profile[Potion.KEY]==after[Potion.KEY] and not ui.profile.inventory.has(Potion.ID) and ui.profile[XP.KEY].denominator==20,"cold source-curve restart retains exact consumed bottle and status timer"):finish();return
	ck(Potion.stage(ui.profile.duplicate(true),ui.source,false).hero_pct==0,"quest/sparring/custom nonordinary route no potion XP")
	measures={"fixture_only_item_acquisition":true,"source_duration":900,"hero_potion_xp":90,"pet_potion_xp":80,"hero_additive_xp":135,"silver":ui.profile.gold,"wins":ui.profile.wins,"curve_denominator":ui.profile[XP.KEY].denominator,"status_art":h.original_status}
	finish()
