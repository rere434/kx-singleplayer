extends "res://tests/expball_host.gd"
## Optional focused previous-version check; the wrapper copies one real M37 QA slot.
## On the same local day, two old magic feeds count immediately under the new ball entry.
func run():
	root.size=Vector2i(900,570)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-expball-upgrade-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private COPY of earlier genuine M37 slot"):done();return
	var original=FileAccess.get_file_as_bytes(SLOT)
	if not ck(await boot() and ui.screen=="world" and original==FileAccess.get_file_as_bytes(SLOT),"M38 boot of old real slot does not rewrite"):done();return
	var pet=ui.profile.pets.get("hatched_1",{});var old=pet.get(Feed.KEY,{})
	if not ck(old.get("day")==Time.get_date_string_from_system(false) and old.get("crystals")==2 and old.get("total")==2 and ui.profile.inventory.get(Feed.ITEM)==1,"previous M37 actual same-day 2-crystal receipt and held third crystal"):done();return
	if not ck(click("捕兽与出征"),"existing old profile opens regular pet menu"):done();return
	var pg=pet_page();var w=open_feed(pg,"hatched_1");if w==null:done();return
	if not ck(original==FileAccess.get_file_as_bytes(SLOT) and tab(w,Feed.ITEM) and w.feed.disabled and w.feed.tooltip_text.contains("次数") and tab(w,Feed.BALL) and not w.ball_purchase.disabled and w.day_view.text.contains("2/5"),"old shared daily count visible immediately, no rewrite or second magic quota"):done();return
	var before=ui.profile.duplicate(true)
	if not ck(ui_buy(w,Feed.BALL) and ui_feed(w,Feed.BALL,"hatched_1",2,3),"actual old slot COPY pays and uses one new ordinary ball"):done();return
	var after=ui.profile.pets.hatched_1
	ck(after.birth6==pet.birth6 and after.level==pet.level+1 and after[Feed.KEY].total==3 and after[Feed.KEY].crystals==2 and ui.profile.gold==before.gold-18 and ui.profile.inventory[Feed.ITEM]==1,"no migration or new UID; original magic stock retained")
	results={"before_level":pet.level,"after_level":after.level,"old_day":old,"new_day":after[Feed.KEY],"silver_before":before.gold,"silver_after":ui.profile.gold}
	done()
