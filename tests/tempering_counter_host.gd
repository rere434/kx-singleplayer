extends "res://tests/forge_district_host.gd"
const B=preload("res://rules/rule_book.gd")
const State=preload("res://game/addition_state.gd")
const RPage=preload("res://app/equipment_refine_page.gd")
const K="110024"
const FOOT=Vector2i(231,274)
func same(a,b):return preload("res://quests/bamboo_trial/trial.gd").same_data(a,b)
func choose(pg:Control,how:String)->bool:
	var i=pg.ids.find(K)
	if i<0:return false
	if how=="refine":pg.item_pick.select(i);pg.item_pick.item_selected.emit(i)
	else:
		pg.gear_pick.select(i);pg.gear_pick.item_selected.emit(i)
		var j=pg.material_ids.find(State.BLOOD);if j<0:return false
		pg.material_pick.select(j);pg.material_pick.item_selected.emit(j)
	return pg.chosen==K
func original(what:String):
	if not w.request_source_quest() or h.current.get("id")!="11964" or not h.blocked():return null
	if what=="refine":h.shop.pressed.emit()
	else:h.chat.pressed.emit()
	return h.page
func run():
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-tempering-counter-") or not ProjectSettings.globalize_path(S).begins_with(home+"/"):quit(3);return
	src=OS.get_cmdline_user_args()[0];p=disk().profile;save_hash=FileAccess.get_sha256(S)
	var before=Disk.unpack_slot(Disk.read_json(OS.get_cmdline_user_args()[1]).value).profile
	var kept=State.record(before,K);var origin=disk().world
	if not ck(before.wins==28 and before.level==144 and before.gold==723 and before.inventory.get(State.BLOOD)==1 and not before.inventory.has(State.REFINE_STONE) and kept.get("uid")==4 and kept.rank==9 and kept.refine.rank==3 and kept.soul.material=="8003000" and kept.socket.holes==2 and kept.dragon.rank==2 and origin.logical_arrival=="1000","real 28-win UID4 +9 two-hole rank2 dragon/one paid blood stone; no original economy rewritten"):done();return
	root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(w.setup(src,"centercity03") and w._install_map("centercity03",Vector2i(origin.cell[0],origin.cell[1]),"1000"),"restore genuine current logical domain/foot on explicit authored component terrain"):done();return
	var b=B.new()
	if not ck(b.setup().ok and b.load_durability(src) and b.wear_source.item_current(K,true),"exact owner accessory and durability source ready for two pages"):done();return
	if p.gold==723:
		var provision=RPage.new();root.add_child(provision);provision.persist_profile=write;provision.setup(p,src,b)
		if not ck(not provision.onsite and provision.buy.is_visible_in_tree() and not provision.buy.disabled,"separate existing backpack currency path"):done();return
		if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review old quote test"):done();return
		provision.buy.pressed.emit()
		if not ck(provision.token>0 and provision.system.pending.q.fee==54 and p.gold==723,"actual original stone supplemental price 54 local silver; no original spirit wallet fabricated"):done();return
		provision.confirm.pressed.emit();provision.free()
	if not ck(p.gold==669 and same(p.get("local_spirit_shop"),before.get("local_spirit_shop")),"only local ordinary silver changed by separate provision; never debit second balance"):done();return
	h=Merchant.new();root.add_child(h);h.setup(w,p,src,write,b)
	if not ck(goto(FOOT) and w.state().cell==[231,274] and w.state().known_travel_domain=="1000","walk from actual saved Lu workshop to exact 11964 source location"):done();return
	if p.inventory.get(State.REFINE_STONE,0)==1:
		var pg=original("refine")
		if not ck(is_instance_valid(pg) and pg.onsite and pg.system.source.current(true) and not pg.buy.is_visible_in_tree() and choose(pg,"refine") and not pg.refine.disabled,"actual F→refine page, UID4 and paid stone matched; no on-site purchase"):done();return
		pg.request("buy");ck(pg.token==0 and not pg.system.preview(p,"buy").ok and p.gold==669,"service rejects direct concealed purchase call")
		pg.refine.pressed.emit();var q=pg.system.pending.q
		if not ck(pg.token>0 and q.uid==4 and q.rank==3 and q.chance_bp==6500,"real 3→4-star quote using original 65 percent"):done();return
		pg.cancel.pressed.emit();ck(p.inventory.get(State.REFINE_STONE)==1 and State.record(p,K).refine.rank==3,"cancel never rolls")
		pg.refine.pressed.emit();pg.confirm.pressed.emit();var out=pg.status.text;print("NATURAL_REFINE_RESULT ",out)
		if not ck(out.begins_with("已保存：精炼") and not p.inventory.has(State.REFINE_STONE) and int(State.record(p,K).refine.rank) in [3,4],"exactly one natural roll, successful or failed as actually rolled"):done();return
		var writer=pg.persist_profile;h.close();ck(not writer.call(p).ok,"closed visit rejects stale writer")
	else:ck(int(State.record(p,K).refine.rank) in [3,4] and not p.inventory.has(State.REFINE_STONE),"resumed already consumed stone; never reroll")
	var ap=original("attach")
	if not ck(is_instance_valid(ap) and ap.onsite and ap.system.source.current(true) and not ap.buy_btn.is_visible_in_tree() and choose(ap,"attach"),"actual second visit→attach page on same UID"):done();return
	ap.request("buy");ck(not ap.system.quote(p,"buy").ok and ap.token==0 and p.gold==669,"original counter refuses to sell any attach item")
	if p.inventory.get(State.BLOOD,0)==1:
		ap.roll_btn.pressed.emit()
		if not ck(ap.token>0 and ap.system.pending.q.uid==4 and ap.system.pending.q.material=="8003010" and not ap.system.pending.q.first,"genuine held paid material quote on existing soul"):done();return
		ap.confirm.pressed.emit()
		if not ck(State.record(p,K).has("soul_offer") and not p.inventory.has(State.BLOOD) and same(State.record(p,K).soul,kept.soul) and p.gold==669,"actually paid one blood stone; persisted candidate, old effect still active"):done();return
		h.close();ap=original("attach");if not ck(is_instance_valid(ap) and choose(ap,"attach"),"leave/reopen preserved paid outcome"):done();return
	if State.record(p,K).has("soul_offer"):
		var offer=State.record(p,K).soul_offer.duplicate(true)
		ap.new_btn.pressed.emit();ap.cancel.pressed.emit();ck(same(offer,State.record(disk().profile,K).soul_offer),"cancel selection does not reroll paid offer")
		ap.new_btn.pressed.emit();ap.confirm.pressed.emit()
		if not ck(not State.record(p,K).has("soul_offer") and same(State.record(p,K).soul,offer) and p.gold==669,"choose actual paid candidate at original site, no second material or price"):done();return
	var end=State.record(disk().profile,K).duplicate(true);var orig=kept.duplicate(true)
	ck(end.soul.material==State.BLOOD and not end.has("soul_offer") and end.uid==4 and int(end.refine.rank) in [3,4],"same UID paid outcome cold")
	for k in ["soul","refine"]:end.erase(k);orig.erase(k)
	ck(same(end,orig) and disk().profile.wins==28 and disk().world.cell[0]==231 and disk().world.cell[1]==274 and disk().world.logical_arrival=="1000","unchanged original holes/nimbus/addition/dragon/wear and real city on disk")
	h.close();h.free();done()
