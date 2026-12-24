extends SceneTree
const Feed=preload("res://game/pet_feed.gd")
const FeedUI=preload("res://app/pet_feed_window.gd")
const Family=preload("res://game/family_incubator.gd")
const FamUI=preload("res://app/family_hatch_window.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Book=preload("res://rules/rule_book.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
var n=0;var fails=[];var writes=0;var allowed=false
func ck(ok:bool,msg:String)->bool:
	n+=1
	if not ok:fails.append(msg);printerr("PET_FAST_UI_FAIL ",msg)
	return ok
func persist(_p:Dictionary)->Dictionary:
	writes+=1;return {"ok":allowed}
func _initialize():call_deferred("run")
func finish():
	print("PET_FAST_UI_RULES ",n-fails.size(),"/",n," ",fails);quit(0 if fails.is_empty() else 1)
func run():
	var src="";var feed_path="";var hatch_path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		elif a.begins_with("--feed-seed="):feed_path=a.trim_prefix("--feed-seed=")
		elif a.begins_with("--hatch-seed="):hatch_path=a.trim_prefix("--hatch-seed=")
	var raw=FileAccess.get_file_as_bytes(feed_path);var raw_h=FileAccess.get_file_as_bytes(hatch_path)
	if not ck(src.is_absolute_path() and not raw.is_empty() and not raw_h.is_empty(),"actual already-earned source snapshots and private comparison"):finish();return
	ck(preload("res://world/exploration_hud.gd").original_pet_key(src),"actual 5670 HotKeySetting unique Alt+P, real mixed-encoding bytes")
	var birth=Birth.new();birth.open(src);var book=Book.new();book.setup()
	var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var start=p.duplicate(true);var key="starter";var fw=FeedUI.new();root.add_child(fw);fw.open(p,key,src,book.values,birth,persist,null);await process_frame
	if not ck(p.inventory.get(Feed.ITEM)==1 and p.inventory.get(Feed.BALL)==1 and not fw.feed.disabled and fw.bound_uid==p.pets[key].birth6.uid and not fw.confirm.visible,"real held crystal and ball; original valid own target displayed without third button"):fw.free();finish();return
	fw.choose(Feed.BALL);fw.choose(Feed.ITEM);ck(writes==0 and p==start,"tabs select and preview only")
	fw.feed.pressed.emit();ck(writes==1 and p==start and not fw.confirm.visible,"one direct click reaches safe writer failure, no actual item, day use or fee")
	p.pets[key].birth6.uid="changed";fw.feed.pressed.emit();ck(writes==1,"changed birth within open page refused before quote");p.clear();p.merge(start.duplicate(true),true);fw.refresh()
	allowed=true;var a=fw.service.check(p,key,"feed",Feed.ITEM);fw.feed.pressed.emit()
	if not ck(a.ok and writes==2 and not p.inventory.has(Feed.ITEM) and p.pets[key].level==a.growth.level and p.pets[key].xp==a.growth.xp and p.pets[key][Feed.KEY].total==int(a.daily.total)+1 and p.pets[key][Feed.KEY].crystals==int(a.daily.crystals)+1 and p.gold==start.gold and not fw.confirm.visible,"ordinary actual held crystal feeds once with same XP/day formulas, no currency"):fw.free();finish();return
	var b=p.duplicate(true);fw.confirm.pressed.emit();ck(p==b and writes==2,"obsolete confirm button cannot feed again")
	fw.choose(Feed.BALL);a=fw.service.check(p,key,"feed",Feed.BALL);fw.ball_feed.pressed.emit()
	ck(a.ok and writes==3 and not p.inventory.has(Feed.BALL) and p.pets[key][Feed.KEY].total==int(a.daily.total)+1 and p.pets[key][Feed.KEY].crystals==a.daily.crystals and p.pets[key].xp==a.growth.xp and p.gold==start.gold,"one ordinary held ball and shared day count, same growth")
	ck(p.wins==start.wins and p.pets[key].birth6==start.pets[key].birth6,"same original birth and no battle")
	var pre=p.duplicate(true);fw.ball_feed.pressed.emit();ck(p==pre and writes==3,"empty inventory direct use denied")
	fw.close();await process_frame
	var h=JSON.parse_string(raw_h.get_string_from_utf8()).profile;var h0=h.duplicate(true);var win=FamUI.new();root.add_child(win);win.open(h,src,birth,persist);await process_frame
	win.show_family("海洋系");var j=win.hub.state(h).slots.get("海洋系:0",{});var key_=str(j.get("id",""))
	if not ck(not j.is_empty() and j.due<=win.hub.now() and h.inventory.get("10100800")==2 and win.cells[0].binding_snapshot().uid==j.pet.birth6.uid,"actual original mature same slot and two separate genuine held eggs"):win.free();finish();return
	win.pick_cell(0);win.hover_cell(0);ck(h==h0 and writes==3,"selection/hover read-only")
	var wrong=win.cells[0].binding_snapshot();wrong.uid="not-this";win.take_bound(wrong);ck(h==h0 and writes==3,"wrong UID not collected")
	var bind_=win.cells[0].binding_snapshot();allowed=false;win.take_bound(bind_);ck(h==h0 and writes==4 and win.hub.state(h).slots.has("海洋系:0"),"actual write denial retains mature paid egg")
	allowed=true;win.take_bound(bind_)
	if not ck(writes==5 and h.pets.has(key_) and h.pets[key_].birth6==j.pet.birth6 and not win.hub.state(h).slots.has("海洋系:0") and Wallet.ledger(h)==Wallet.ledger(h0),"one exact mature binding collect, original paid item/receipt retained"):win.free();finish();return
	var after=h.duplicate(true);win.take_bound(bind_);ck(h==after and writes==5,"same old pointer/slot cannot collect again")
	for i in win.entry.item_count:
		if win.entry.get_item_metadata(i)=="10100800":win.entry.select(i);win.entry.item_selected.emit(i)
	# Explicit legacy bag "confirm_first" must override new ordinary default.
	var before_opt=h.duplicate(true);win.use_one_held("10100800","confirm_first")
	ck(h==before_opt and writes==5 and win.confirm.visible and win.quote.get("count")==1,"explicit legacy bag confirmation preserved; no stock consumed")
	win.cancel_offer();ck(h==before_opt and writes==5 and not win.confirm.visible,"cancel old opt-in never consumes")
	win.quantity.value=2;win.preview_held.pressed.emit()
	var st=win.hub.state(h);ck(writes==6 and st.slots.size()==2 and not h.inventory.has("10100800") and Wallet.ledger(h)==Wallet.ledger(h0) and win.quote.is_empty() and not win.confirm.visible,"one ordinary held batch, exact two original eggs, no new payment")
	after=h.duplicate(true);win.confirm.pressed.emit();win.take_bound(bind_);ck(h==after and writes==6,"no old confirm and stale matured binding cannot collect replacement")
	win.free();ck(FileAccess.get_file_as_bytes(feed_path)==raw and FileAccess.get_file_as_bytes(hatch_path)==raw_h,"actual prior real inputs are read-only; no new transaction in them");finish()
