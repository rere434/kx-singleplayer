extends SceneTree
const World=preload("res://world/kx_world.gd")
const Merchant=preload("res://world/merchant_host.gd")
const Model=preload("res://world/shop_proof.gd")
const Disk=preload("res://app/persistence.gd")
const Book=preload("res://rules/rule_book.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Q=preload("res://game/quality_smith.gd")
const FoodWindow=preload("res://app/pet_feed_window.gd")
const Batch=preload("res://game/distilled_crystal.gd")
const Feed=preload("res://game/pet_feed.gd")
const SLOT="user://slot-01.json"
var w=World.new();var h=Merchant.new();var b=Book.new();var births=Birth.new();var p:Dictionary
var rev="";var writes=0;var rejected=false;var checks=0;var fails=[];var food;var native
func ck(ok,msg):
	checks+=1;print("CRYSTAL ",checks," ",msg)
	if not ok:fails.append(msg);printerr("CRYSTAL FAIL ",msg)
	return ok
func end_():
	if is_instance_valid(w) and not w.is_inside_tree() and is_instance_valid(h):h.free()
	if is_instance_valid(w):w.free()
	if is_instance_valid(food):food.free()
	print("DISTILL_JOURNEY ",JSON.stringify({"checks":checks,"errors":fails,"writes":writes,"terrain":"isolated"}));quit(0 if fails.is_empty() else 1)
func write(c):
	if rejected:return {"ok":false}
	var r=Disk.write_json_if_sha(SLOT,Disk.pack_slot(c,w.save_state(),"5670"),rev)
	if r.ok:writes+=1;rev=r.sha256
	return r
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var orig=args[1];var seed=Disk.read_json(args[2]);var a=Disk.write_first_slot(SLOT,seed.value)
	if not ck(a.ok,"isolated copy"):end_();return
	rev=a.sha256;p=Disk.unpack_slot(seed.value).profile
	var m=Model.new();m.load_facts(orig);var target=m.records.get("1009",{})
	if not ck(target.get("cell")==[271,235] and target.get("nickname")=="花儿" and target.get("quest")=="3748" and target.get("kind")=="crystal_refinery","physical native person, original cell, map and quest"):end_();return
	if not ck(p.wins==35 and p.gold==9026 and p.inventory["110010"]==35 and b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and births.open(base).ok and births.inspect(p.pets.starter).ok,"actual initial source and owned individual"):end_();return
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth") and w.state().external,"labeled miniature test terrain"):end_();return
	w.add_child(h);h.setup(w,p,base,write,b);if not ck(w.navigate_source_quest("1000","1009",Vector2i(5,2)),"target NPC"):end_();return
	for t in 180:w._process(.1)
	if not ck(w.request_source_quest() and h.current.id=="1009" and h.shop.text=="我要提炼圣兽魔晶","true interaction, before purchase"):end_();return
	h.shop.pressed.emit();native=h.page;var sys=native.system;var score=p.pets.starter.duplicate(true)
	if not ck(native.onsite and sys.source!=null and sys.batch.current() and native.chrome.tex("bg",1)!=null,"true original row, dialogue and no player crystal was created"):end_();return
	if not ck(not sys.preview(p,"110010").ok and not sys.preview(p,"121071").ok and not sys.preview(p,"133081").ok and not sys.preview(p,"2012645").ok and not sys.preview(p,"150033").ok and writes==0,"reject white, worn, enhanced/UID and quest items"):end_();return
	# Six secure actual quality transactions produce 3 plain pieces, not generated inventory.
	var quality=Q.new();quality.setup(b.quality_source,b.socket_source)
	for grades in [1,2,3]:
		for g in range(grades):
			var id=str(110010+g);var buy=quality.quote(p,"buy")
			if not ck(buy.ok and quality.commit(p,buy.token,write).ok,"genuinely purchased white stone for "+id):end_();return
			var mend=quality.quote(p,"mend",id)
			if not ck(mend.ok and quality.commit(p,mend.token,write).ok,"genuine owned plain gear raised to "+str(g+1)):end_();return
		var id=str(110010+grades);native.refresh();var pick=native.ids.find(id)
		if not ck(pick>=0,"native candidate at verified grade "+str(grades)):end_();return
		native.pick(pick);native.check_btn.pressed.emit();var uid=str(grades);var crystal=Batch.ENERGY[uid]
		if not ck(native.token>0 and native.system.pending.energy==crystal and native.commit_btn.disabled==false,"preview explicit irreversible grade/energy"):end_();return
		if grades==1:
			var before=p.duplicate(true);rejected=true;native.commit_btn.pressed.emit();rejected=false
			if not ck(p==before and not p.inventory.has(Batch.ITEM),"rejected disk preserves real gear; no crystal"):end_();return
			native.check_btn.pressed.emit()
		var token=native.token;native.commit_btn.pressed.emit();var ledger=Batch.inspect(p)
		if not ck(ledger.get("pieces",{}).get(uid,{}).get("energy")==crystal and not p.inventory.has(id) and not sys.commit(p,token,write).ok,"destruction exactly once, UID "+uid+" energy "+str(crystal)):end_();return
	h.close()
	# Reload from disk before serving; opener, daily cap, pet identity and XP are the game's real services.
	var cold=Disk.unpack_slot(Disk.read_json(SLOT).value)
	if not ck(cold.ok and JSON.parse_string(JSON.stringify(p))==cold.profile and cold.profile.inventory.get(Batch.ITEM)==3 and p.gold==9026-6*54,"3 independently banked: gold=%s/pieces=%s/cold=%s"%[p.gold,str(Batch.inspect(p)),str(cold.ok)]):end_();return
	p=cold.profile
	food=FoodWindow.new();root.add_child(food);food.open(p,"starter",base,b.values,births,write,null);await process_frame
	if not ck(food.distill_tab.visible and food.service.subject(p,"starter").uid==score.birth6.uid,"feeding window recognizes original individual and separate crystal tab"):end_();return
	food.distill_tab.pressed.emit();if not ck(food.distill_box.visible and food.distill_ids==["1","2","3"],"select actual individual crystal, no selling"):end_();return
	var wrong=p.duplicate(true);wrong.inventory[Batch.ITEM]=0
	if not ck(Batch.inspect(wrong).is_empty() and not food.distill.preview(wrong,"starter","3").ok,"ledger/count mismatch cannot mint or feed"):end_();return
	var changed=p.duplicate(true);changed[Batch.KEY].pieces["3"].row_sha256="0".repeat(64)
	if not ck(not food.distill.preview(changed,"starter","3").ok,"original producing gear must match per-row fingerprint after reload"):end_();return
	var stale=p.duplicate(true);stale.erase(Batch.KEY)
	if not ck(Batch.inspect(stale).pieces.is_empty() and not food.distill.preview(stale,"starter","1").ok,"old unknown crystals not assigned generated energy"):end_();return
	# Purchase one normal fixed crystal to check the common daily limit against a real inventory item.
	food.choose(Feed.ITEM);food.purchase.pressed.emit();food.confirm.pressed.emit()
	if not ck(p.inventory.get(Feed.ITEM)==1 and int(p.gold)==8678,"fixed 1800 item legitimately paid 24, never merged with variable crystal"):end_();return
	food.choose(Batch.ITEM)
	var served=[]
	for uid in ["3","1"]:
		food.crystal_list.item_selected.emit(food.distill_ids.find(uid));food.distill_serve.pressed.emit();var qt=food.pending.duplicate(true)
		if not ck(qt.get("crystal_uid")==uid and qt.pet_uid==score.birth6.uid and qt.growth.earned==(120 if uid=="3" else 6),"same original pet correct XP under shared local divisor"):end_();return
		if uid=="3":
			var before=p.duplicate(true);rejected=true;food.confirm.pressed.emit();rejected=false
			if not ck(before==p and Batch.inspect(p).pieces.size()==3,"feed write rejection leaves XP, daily, items unchanged"):end_();return
			food.distill_serve.pressed.emit();qt=food.pending.duplicate(true)
		food.confirm.pressed.emit();served.append(uid)
		if not ck(not Batch.inspect(p).pieces.has(uid) and Batch.inspect(p).pieces.size()==3-served.size() and p.pets.starter[Feed.KEY].crystals==served.size() and p.pets.starter[Feed.KEY].total==served.size() and not food.distill.commit(p,qt.token,write).ok,"one-time feed receipt "+uid):end_();return
	if not ck(not food.distill.preview(p,"starter","2").ok and food.service.check(p,"starter","feed").get("message","").contains("次数上限"),"third denied across fixed and variable crystal types"):end_();return
	cold=Disk.unpack_slot(Disk.read_json(SLOT).value);var pet=cold.profile.pets.starter
	if not ck(cold.profile.inventory.get(Batch.ITEM)==1 and Batch.inspect(cold.profile).pieces.keys()==["2"] and pet[Feed.KEY].crystals==2 and pet[Feed.KEY].total==2 and pet.birth6.uid==score.birth6.uid and int(pet.xp)==(int(score.xp)+126)%int(b.values.pet_level_xp) and int(pet.level)==int(score.level)+floori(float(int(score.xp)+126)/float(b.values.pet_level_xp)) and p.gold==8678 and cold.profile.inventory.get(Feed.ITEM)==1,"cold original 300-energy crystal remains and growth was persisted"):end_();return
	end_()
