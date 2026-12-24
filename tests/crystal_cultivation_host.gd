extends "res://tests/golden_purse_host.gd"
const X=preload("res://game/crystal_cultivation.gd")
const Feed=preload("res://game/pet_feed.gd")
func put_(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func touch(b)->bool:
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:return false
	b.pressed.emit();return true
func done():
	if is_instance_valid(ui):ui.free()
	print("CRYSTAL_DAO_HOST ",JSON.stringify({"ok":failures.is_empty(),"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var path=OS.get_environment("HOME")
	if not ck(path.get_file().begins_with("kx-crystal-dao-") and ProjectSettings.globalize_path(SLOT).begins_with(path+"/"),"private existing actual role only"):done();return
	var old=disk().profile
	if not ck(old.wins==3 and old.level==193 and Mall.ledger(old).balance==6 and old.gold>=50180 and old.gold<=50216 and not old.has(X.KEY),"true preexisting paid water Crystal and earned money"):done();return
	put_(Feed.LOCAL,'{"ball_xp":2160}');put_(X.LOCAL,'{"enabled":true,"points_per_donor":1000}')
	if not ck(await start_host() and click("捕兽与出征"),"actual owner entered party UI"):done();return
	var cg
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if "feed_popup" in n:cg=n;break
	if not ck(is_instance_valid(cg),"actual party roster"):done();return
	for who in ["starter","hatched_1"]:
		var target=30 if who=="starter" else 28
		if int(disk().profile.pets[who].level)==target:continue
		for i in cg.pet_picker.item_count:
			if cg.pet_picker.get_item_metadata(i)==who:cg.pet_picker.select(i);cg.pet_picker.item_selected.emit(i);break
		if not ck(cg.picked_pet==who and touch(cg.feed_button),"open own individual feeding panel "+who):done();return
		var w=cg.feed_popup
		if not ck(is_instance_valid(w) and w.key==who and touch(w.ball_tab) and w.service.price(Feed.BALL)==18,"original experience sphere and actual supply price"):done();return
		if int(disk().profile.inventory.get(Feed.BALL,0))==0:
			var silver=int(disk().profile.gold)
			if not ck(touch(w.ball_purchase) and touch(w.confirm) and disk().profile.gold==silver-18 and disk().profile.inventory.get(Feed.BALL)==1,"single actual 18 silver paid for one ball"):done();return
		var growth=w.service.check(ui.profile,who,"feed",Feed.BALL)
		if not ck(growth.ok and growth.growth.level==target and growth.growth.earned==2160 and touch(w.ball_feed) and touch(w.confirm),"one real confirmed accelerated feeding with exact forecast"):done();return
		var saved=disk().profile.pets[who];if not ck(saved.level==target and saved.pet_feed_daily.total==1 and not disk().profile.inventory.has(Feed.BALL),"same UID actually leveled with real daily count"):done();return
		w.close();await process_frame;await process_frame
	if not ck(disk().profile.gold==50180 and click("返回探索") and click("幻兽与装备"),"real total36 silver; owner returns to actual altar"):done();return
	var entry=ui.body.find_child("CrystalCultivationEntry",true,false)
	if not ck(touch(entry),"native-layout altar opens dedicated reviewed donor route"):done();return
	var win=ui.body.find_child("CrystalCultivationWindow",true,false)
	if not ck(is_instance_valid(win) and win.selection.item_count==1 and win.selection.get_item_metadata(0)=="hatched_1" and touch(win.inspect_btn),"only individually paid ordinary donor appears"):done();return
	var q=win.pending
	if not ck(q.get("after")==1000 and q.get("before")==0 and q.receipt.ticket==disk().profile[X.Parcel.KEY].receipts[0].uid and q.grass_cost==0,"original main/donor levels validated; only configured Dao award"):done();return
	var raw=FileAccess.get_sha256(SLOT);win.confirm.canceled.emit();win.confirm.hide()
	if not ck(win.pending.is_empty() and FileAccess.get_sha256(SLOT)==raw and touch(win.inspect_btn),"cancel retains exact paid individual"):done();return
	var prev=disk().profile;var born=prev.pets.starter.birth6.duplicate(true)
	win.confirm.confirmed.emit();await process_frame
	var p=disk().profile;var dao=ui.book.pet_core.view(p,"starter")
	if not ck(dao.get("points")==1000 and dao.get("ordinary_crystal_points")==1000 and dao.available==3 and dao.rank==0 and p.has(X.KEY) and p[X.KEY].size()==1 and not p.pets.has("hatched_1"),"actual receipt, reserve UID consumed once and existing wins still available"):printerr(win.note.text);done();return
	ck(p.pets.starter.birth6==born and p.pets.starter.attrs==prev.pets.starter.attrs and p.pets.starter.total_stars==0 and p.pets.starter.fusion_daily.used==1 and p.pets.starter.fusion_practice==10 and p.gold==50180 and Mall.ledger(p).balance==6,"no six-stat transfer, ordinary star or item/currency duplication")
	measures={"main":"starter","donor":q.receipt.donor.left(16),"dao":dao.points,"silver":p.gold,"spirit":6,"wins":p.wins};done()
