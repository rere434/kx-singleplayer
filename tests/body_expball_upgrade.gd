extends "res://tests/body_expball_host.gd"
## Focused copy of previous M38 actual gameplay save; not a new fake reward.
func run():
	root.size=Vector2i(900,570)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-body-ball-upgrade-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated COPY of genuine M38 slot"):done();return
	var old_bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and FileAccess.get_file_as_bytes(SLOT)==old_bytes,"M39 real old slot cold opens with no rewrite"):done();return
	var before=ui.profile.duplicate(true)
	if not ck(not before.has(Body.KEY) and int(before.inventory.get(Body.ITEM,0))==1 and int(before.inventory.get(Feed.ITEM,0))==1 and before.pets.hatched_1[Feed.KEY].total==5 and before.pets.starter[Feed.KEY].total==1,"actual old pet quotas and existing ball remain"):done();return
	if not ck(equipment(),"real existing player ordinary bag"):done();return
	var w=open_ball(true);if w==null:done();return
	var q=w.model.check(before,"person","use")
	if not ck(q.ok and q.daily.human==0 and q.daily.yuan==0 and q.target.body=="hero" and q.added==80,"no silent initial body-usage reset or fabricated stock"):done();return
	if not ck(press(w.use) and not w.approve.visible and w.pending.is_empty(),"actual right-click body use from previously earned stock"):done();return
	var expected=before.duplicate(true);var step=int(ui.book.values.level_xp)
	expected.level=int(before.level)+floori(float(int(before.xp)+80)/step);expected.xp=(int(before.xp)+80)%step
	expected.inventory.erase(Body.ITEM);var new_day=q.daily.duplicate(true);new_day.human=1;expected[Body.KEY]=new_day
	if not ck(Compare.same_data(ui.profile,expected) and Compare.same_data(disk().profile,expected) and equip_widget().selected!=Body.ITEM and equip_widget().receipt_item=="","only one existing ordinary ball consumed, actual hero arithmetic, original two pet quotas unchanged"):done();return
	outcomes={"old_hero":before.level,"new_hero":ui.profile.level,"old_pet_total":before.pets.hatched_1[Feed.KEY].total,"still_pet_total":ui.profile.pets.hatched_1[Feed.KEY].total,"old_starter_total":before.pets.starter[Feed.KEY].total,"body_counts":ui.profile[Body.KEY],"gold":ui.profile.gold,"magic_left":ui.profile.inventory[Feed.ITEM]}
	done()
