extends "res://tests/journey_ui.gd"
const Office=preload("res://game/pet_offices.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-native-general-rosha-") and FileAccess.file_exists(SLOT),"isolated real earlier ordinary earned fixture"):finish();return
	var p=disk().profile
	if not ck(p.created_role.school_id==6 and p.level>=30 and p.pets.starter.level>=25 and p.pets.starter.total_stars==0 and p.pets.starter.type_id=="312000","actual acquired NinjaCat original starter and required levels, no forged stars"):finish();return
	if not ck(await start_host() and click("幻兽官职"),"actual original map and officer entry"):finish();return
	var pg=ui.body.find_child("PetOffices",true,false);pg.role_buttons["116"].pressed.emit()
	if not ck(pg.pick_buttons.has("starter") and pg.role_buttons["112"].disabled and pg.role_buttons["114"].disabled,"actual own native school and the shared Arm slot refused other school"):finish();return
	pg.pick_buttons.starter.pressed.emit();pg.confirm.pressed.emit()
	if not ck(disk().profile[Office.KEY].roles["116"].uid==p.pets.starter.birth6.uid,"real appointment same original UID"):finish();return
	if not ck(click("返回地图") and await reload_host() and click("进入斗法"),"cold actual source battle"):finish();return
	var s=ui.sim;var q=s.units.hero1.local_pet_office
	if not ck(q.parts[0].role=="116" and q.damage_out_bp==0 and q.opposite_bp==0,"original source starts at one star: no unsupported zero-star damage"):finish();return
	var opposite=Civil.opposite(s.units,"hero1")
	if not ck(not opposite.is_empty() and s.units[opposite].side=="enemy" and s.units[opposite].hp>0,"actual arena only chooses one genuine living opposite candidate"):finish();return
	if not ck(click("返回地图") and click("幻兽官职"),"return original map"):finish();return
	pg=ui.body.find_child("PetOffices",true,false);pg.remove_buttons["116"].pressed.emit();pg.confirm.pressed.emit()
	ck(disk().profile[Office.KEY].roles.is_empty() and disk().profile.wins==p.wins and disk().profile.pets.starter.birth6.uid==p.pets.starter.birth6.uid,"real revoke no reward, no pet replacement")
	stations=[{"role":"116","true_level":p.level,"pet_level":p.pets.starter.level,"stars":0,"local_opposite":opposite,"positive_effect_scope":"actual source controlled, no claim naturally earned one star"}]
	finish()
