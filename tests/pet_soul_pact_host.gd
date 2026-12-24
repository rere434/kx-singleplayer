extends "res://tests/fusion_grass_host.gd"
const Pact=preload("res://game/pet_soul_pact.gd")
const WOPT="user://grocery_shop.local.json"
var target_key="hatched_7";var primary="hatched_10"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_PACT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func store():
	if ui.screen!="equipment" or not click("杂货商 · 战斗补给"):return null
	return ui.body.find_child("GroceryShop",true,false)
func buy_pact_good(id:String)->bool:
	var pg=store()
	if pg==null:return false
	var i=pg.system.ids.find(id);if i<0:return false
	var before=int(ui.profile.gold);var cost=pg.system.price(id)
	if not btn(pg.shelf_buttons[i]) or not btn(pg.buy) or not btn(pg.confirm):return false
	var ok=int(disk().profile.gold)==before-cost and int(disk().profile.inventory.get(id,0))==1
	return btn(pg.back) and ok
func bag():
	for n in ui.body.find_children("*","VBoxContainer",true,false):
		if n.has_method("_set_model"):return n
	return null
func pick_item(id:String):
	var b=bag()
	if b==null or not id in b.owned:return null
	b.show_purchase(id)
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true;b._right_click(ev,int(b.owned.find(id))%40)
	var w=b.pact_window
	if w==null or not w.visible or not target_key in w.keys:return null
	var i=w.keys.find(target_key)
	if i>=9:w.turn(floori(i/9.))
	w.buttons[i%9].pressed.emit()
	return w
func paid_use(id:String,op:String,first:bool)->bool:
	var w=pick_item(id)
	if not ck(w!=null and w.selected==target_key and w.buttons.size()==9 and w.size==Vector2i(390,510),"real 3×3 roster & exact birth ID for "+op):return false
	if first:
		var old=FileAccess.get_sha256(SLOT);w.preview();w.review.canceled.emit();w.review.hide()
		if not ck(FileAccess.get_sha256(SLOT)==old and Pact.ledger(disk().profile).held[id]==1,"real cancellation no payment"):return false
		w.preview();var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("isolated CAS conflict");lock.close()
		w.review.confirmed.emit();w.review.hide();DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
		if not ck(FileAccess.get_sha256(SLOT)==old and Pact.ledger(disk().profile).held[id]==1,"actual CAS blocked; same original and no pact"):return false
	if not btn(w.request) or w.model.pending.get("op")!=op:return false
	w.review.confirmed.emit();w.review.hide()
	var h=Pact.ledger(disk().profile);var ok=not h.is_empty() and h.data.events[-1].op==op and h.data.events[-1].uid==disk().profile.pets[target_key].birth6.uid and h.held[id]==0
	w.close();await process_frame;return ok
func run():
	root.size=Vector2i(1280,800)
	var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var home=OS.get_environment("HOME");var resume=OS.get_cmdline_user_args().has("--continue-signed")
	if not ck(home.get_file().begins_with("kx-pact-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and (resume==FileAccess.file_exists(SLOT)) and FileAccess.file_exists(seed),"only isolated real sixth-fusion copy, never overwrite paid progress"):done();return
	var sha=FileAccess.get_sha256(seed);var b=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not resume:
		var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
		write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	if not ck(await start_seed() and bag_page()!=null,"real world/real bag"):done();return
	if not resume:
		var pg=store()
		if not ck(pg!=null and pg.system.price(Pact.SIGN)==300000 and pg.system.price(Pact.BOOK)==300000 and pg.system.quote(ui.profile,Pact.SIGN).code=="funds" and b.wins==10 and b.gold==576,"original 300000 refused before any QA override"):done();return
		if not btn(pg.back):done();return
		write_opt(WOPT,{"local_prices":{Pact.SIGN:10,Pact.BOOK:20}})
		if not ck(buy_pact_good(Pact.SIGN) and await paid_use(Pact.SIGN,"sign",true) and disk().profile.gold==566,"one paid original contract consumed and bound"):done();return
	else:
		var cold=disk().profile;var h=Pact.ledger(cold)
		if not ck(int(b.wins)==10 and int(b.gold)==576 and int(cold.gold)==566 and cold.wins==b.wins and cold.pets==b.pets and h.get("states",{}).get(b.pets[target_key].birth6.uid,{}).get("state")=="bound" and h.data.events.size()==2 and h.data.events[0].op=="buy" and h.data.events[0].cost==10 and h.data.events[1].op=="sign" and cold.inventory==b.inventory,"resume actual exact paid birth-UID; do not rebuy"):done();return
	if not ck(click("返回幻化炉") and ui.growth.fusion_preview(ui.profile,primary,target_key).get("code")=="blood_pact" and ui.growth.fusion_preview(ui.profile,primary,target_key,"",true,true).get("code")=="blood_pact","both real normal and spirit-charge altar paths reject this donor"):done();return
	var a=altar_main(target_key)
	if not ck(a!=null and a.find_child("VerifiedPetPactStatus",true,false)!=null and click("装备与战利品"),"bound pet remains selectable as main; original status on real altar"):done();return
	if not ck(buy_pact_good(Pact.BOOK) and await paid_use(Pact.BOOK,"release",false) and disk().profile.gold==546,"one separately purchased original release book enters wait"):done();return
	var wait_state=Pact.ledger(disk().profile)
	if not ck(wait_state.states[b.pets[target_key].birth6.uid].due==wait_state.last+432000 and ui.growth.fusion_preview(ui.profile,primary,target_key).get("code")=="blood_pact","actual persisted five-day unlock; still protected"):done();return
	if not ck(buy_pact_good(Pact.SIGN) and await paid_use(Pact.SIGN,"renew",false) and disk().profile.gold==536,"one NEW second contract paid and consumed, deadline cancelled"):done();return
	var final=disk().profile;var hist=Pact.ledger(final)
	if not ck(hist.data.events.size()==6 and hist.states[b.pets[target_key].birth6.uid].state=="bound" and final.pets==b.pets and final.inventory==b.inventory and final.wins==b.wins and final.xp==b.xp and sha==FileAccess.get_sha256(seed),"six durable audit steps, same ten pets/stats/wins/no minted items"):done();return
	evidence={"earned_before":b.gold,"earned_after":final.gold,"wins":final.wins,"events":6,"target":target_key,"uid":b.pets[target_key].birth6.uid,"wait_seconds":432000,"slot":ProjectSettings.globalize_path(SLOT)}
	done()
