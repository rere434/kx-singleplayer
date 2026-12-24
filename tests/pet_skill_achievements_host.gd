extends "res://tests/pet_book_learn_host.gd"
const Awards=preload("res://game/pet_skill_achievements.gd")
const Feed=preload("res://game/pet_feed.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_SKILL_ACHIEVEMENTS_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var k="starter"
	if not ck(home.get_file().begins_with("kx-pet-skill-awards-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated copy of the genuine Lv93 pet save"):done();return
	var old=disk().profile;var first=old.pets[k];var uid=first.birth6.uid
	if not ck(old.level==161 and old.gold==720 and first.level==93 and first.xp==16 and first.name=="忍者猫" and Mall.ledger(old).balance==48 and not first.has(Awards.FIELD) and await start_host(),"genuine native cat with earned purse, owner, and saved native XP curve"):done();return
	ui.pet_page();if not ck(click("捕兽与出征"),"real initial roster before any payment"):done();return
	var pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual(k)
	if not ck(pg.picked_pet==k and pg.user_profile.pets[k].birth6.uid==uid and not pg.user_profile.pets[k].has(Feed.KEY),"genuine same pet has unused daily food limit"):done();return
	var silver=int(old.gold);var steps=[]
	if not ck(not pg.feed_button.disabled,"original existing pet food service available"):done();return
	pg.feed_button.pressed.emit();var f=pg.feed_popup
	for item in [Feed.ITEM,Feed.ITEM,Feed.BALL]:
		var isball=item==Feed.BALL;f.choose(item)
		var buy=f.ball_purchase if isball else f.purchase;var serve=f.ball_feed if isball else f.feed
		var price=18 if isball else 24;var xp=80 if isball else 120
		if not ck(not buy.disabled,"genuine shop supply currently available "+item):done();return
		buy.pressed.emit();if not ck(not f.confirm.disabled,"actual supply preview"):done();return
		f.confirm.pressed.emit();silver-=price;var acquired=disk().profile
		if not ck(int(acquired.gold)==silver and int(acquired.inventory.get(item,0))>=1 and not serve.disabled,"paid actual silver and got correct food"):evidence={"silver":silver,"hint":f.hint.text,"food":item};done();return
		serve.pressed.emit();if not ck(not f.confirm.disabled and f.pending.get("growth",{}).get("earned")==xp,"actual nutrition and source curve quote"):evidence={"food":item,"pending":f.pending};done();return
		f.confirm.pressed.emit();var progressed=disk().profile.pets[k]
		steps.append({"item":item,"silver":silver,"xp":xp,"level":int(progressed.level),"stored_xp":int(progressed.xp)})
		if not ck(progressed.birth6==first.birth6 and not progressed.has(Awards.FIELD),"real feeding preserved UID and never auto-issued award"):done();return
	f.close();await process_frame;await process_frame
	var fed=disk().profile;if not ck(fed.pets[k].level>=100 and fed.gold==654 and Mall.ledger(fed).balance==48 and fed.pets[k][Feed.KEY].crystals==2 and fed.pets[k][Feed.KEY].total==3,"actual two crystals and one ordinary XP sphere, only 66 silver, daily preserved"):evidence={"steps":steps};done();return
	pg.back_requested.emit();await process_frame;await process_frame
	if not ck(ui.screen=="world","close feeding and roster to actual field before buying a skill"):done();return
	if not ck(click("灵石商店"),"open actual spirit mall"):done();return
	var mall=ui.body.find_child("SpiritShop",true,false);mall.choose_group("300");mall.choose_sub("305")
	var bid="2000017";var btn=mall.cards.find_child("SpiritItem"+bid,true,false)
	while btn==null and not mall.next.disabled:
		mall.next.pressed.emit();btn=mall.cards.find_child("SpiritItem"+bid,true,false)
	if not ck(is_instance_valid(btn) and not btn.disabled and mall.model.goods[bid].price==25,"original shop card for HP book, cat has no prior skill book"):done();return
	btn.pressed.emit();var yes=mall.modal.find_child("ConfirmSpiritBuy",true,false)
	if not ck(is_instance_valid(yes) and not yes.disabled and Mall.ledger(disk().profile).balance==48,"buy quote only"):done();return
	yes.pressed.emit()
	if not ck(disk().profile.inventory.get(bid,0)==1 and Mall.ledger(disk().profile).balance==23,"one actual 25-spirit book acquired"):done();return
	mall.back_requested.emit();await process_frame;await process_frame
	ui.pet_page();if not ck(click("捕兽与出征"),"actual roster"):done();return
	pg=pgfind(ui.body);pg.tabs[2].pressed.emit();pg._select_individual(k)
	if not ck(pg.picked_pet==k and click("兽诀技能"),"exact native cat UID selected"):done();return
	var w=pg.book_window;w.opts[bid].pressed.emit();if not ck(not w.study.disabled and w.opts[bid].icon!=null,"native HP book after actual level 100"):done();return
	w.study.pressed.emit();w.study.pressed.emit();w.close();await process_frame;await process_frame
	if not ck(not disk().profile.inventory.has(bid) and disk().profile.pets[k][B.MARK].size()==1 and disk().profile.pets[k].birth6.uid==uid,"only that cat learned the bought HP skill"):done();return
	if not ck(click("幻兽成就"),"original achievement window after real food, growth and study"):done();return
	var aw=pg.achieve_win;aw.select("67")
	if not ck(aw.go.disabled and not disk().profile.pets[k].has(Awards.FIELD),"other not-learned skill still ineligible at 100+"):done();return
	aw.select("66");var before_claim=disk().profile;var untouched=FileAccess.get_file_as_bytes(SLOT)
	if not ck(not aw.go.disabled,"true same individual meets level and skill"):done();return
	aw.go.pressed.emit();if not ck(aw.go.text=="确认领取" and FileAccess.get_file_as_bytes(SLOT)==untouched,"explicit award preview is read-only"):done();return
	aw.go.pressed.emit();var saved=disk().profile;var copy_=saved.duplicate(true);var receipt=copy_.pets[k][Awards.FIELD];copy_.pets[k].erase(Awards.FIELD)
	if not ck(aw.go.disabled and receipt.points==1 and receipt.uid==uid and receipt.claims.keys()==["66"] and receipt.claims["66"].book_ticket==saved.pets[k][B.MARK][bid] and copy_==before_claim,"awarded the selected pet exactly one reserve, no other field or wallet changed"):evidence={"claims":receipt,"off":aw.go.disabled};done();return
	aw.select("67");if not ck(aw.go.disabled,"not-learned other book still locked after first claim"):done();return
	evidence={"uid":uid,"old_level":93,"new_level":int(saved.pets[k].level),"saved_curve":true,"steps":steps,"stock":saved.pets[k][B.MARK],"silver":[720,654],"spirit":[48,23],"wins":int(saved.wins),"reward":receipt,"other_locked":true,"sample_original_bg":aw.native_bg,"sample_original_icon":aw.native_icon};done()
