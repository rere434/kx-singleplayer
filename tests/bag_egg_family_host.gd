extends "res://tests/family_hatch_host.gd"
const Entry=preload("res://game/bag_egg_entry.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("BAG_EGG_FAMILY_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func put_one(bag,e):
	bag.show_purchase(e)
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.pressed=true
	bag._right_click(ev,bag.owned.find(e)%40);await process_frame
	return bag.family_egg_popup
func run():
	root.size=Vector2i(1280,800);var seed="";var home=OS.get_environment("HOME")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-bag-family-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"private disposable copy of true M59 three-paid-eggs save"):done();return
	var src=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var original=FileAccess.get_sha256(seed)
	if not ck(src.gold==720 and src.wins==10 and src.inventory.get(KNIFE)==3 and src.pets.size()==18 and DirectWallet.ledger(src).balance==34 and not src.has(Family.KEY),"three old paid held eggs, 34 authentic spirit, 18 previously obtained pets"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150});write_opt(Immortal.LOCAL,{"seconds_per_point":1,"crystals_required":3,"crystal_chance_pct":100})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	if not ck(await start_seed() and Entry.mode()=="place_one" and Entry.native(ui.source),"real original client help §3 and production one-click default"):done();return
	var bag=bag_page()
	if not ck(bag!=null and KNIFE in bag.owned,"real game → bag, current original held red-knife stack present"):done();return
	bag.show_purchase(KNIFE);if not ck(bag.selected==KNIFE and not bag.wear.disabled and bag.wear.text=="放入孵化所" and bag.detail.text.contains("不收费"),"clear preview before using a real paid item"):done();return
	var prior=FileAccess.get_sha256(SLOT)
	write_opt(Entry.OVER,{"mode":"oops"});var w=await put_one(bag,KNIFE)
	if not ck(w==null and FileAccess.get_sha256(SLOT)==prior and bag.state_note.text.contains("实物还在"),"malformed setting blocks shortcut without consuming to fallback"):done();return
	write_opt(Entry.OVER,{"mode":"confirm_first"});w=await put_one(bag,KNIFE)
	if not ck(w!=null and w.family==WATER and w.quote.get("egg")==KNIFE and w.quote.total==0 and w.quote.count==1 and FileAccess.get_sha256(SLOT)==prior,"optional confirmation retains original stack and locks the exact quantity/type"):done();return
	w.cancel_btn.pressed.emit();w.queue_free();await process_frame
	if not ck(disk().profile.inventory[KNIFE]==3 and not disk().profile.has(Family.KEY),"cancelled confirm-first writes nothing"):done();return
	write_opt(Entry.OVER,{"mode":"place_one"});lock_now();w=await put_one(bag,KNIFE);unlock()
	if not ck(w!=null and w.msg.text.contains("保存失败") and FileAccess.get_sha256(SLOT)==prior and disk().profile.inventory.get(KNIFE)==3,"actual disk failure while automatic slotting does not consume any original stack"):done();return
	w.queue_free();await process_frame
	w=await put_one(bag,KNIFE);var got=disk().profile;var j=got[Family.KEY].slots["海洋系:0"]
	if not ck(got.inventory.get(KNIFE)==2 and got[Family.KEY].slots.size()==1 and j.pet.name=="红刀" and got.egg_hatch==src.egg_hatch and j.due-j.started==10800,"a single actual right-click consumes just one of three into exactly one original-family slot; no touch to old slot"):done();return
	if not ck(got.gold==720 and got[Packs.DIRECT_KEY]==src[Packs.DIRECT_KEY] and DirectWallet.ledger(got).balance==34 and got.pets==src.pets,"held transfer causes no new purchase receipt, charge, or early party member"):done();return
	var rev=got[Family.KEY].rev;var uid=j.pet.birth6.uid
	bag.apply_wear()
	if not ck(disk().profile[Family.KEY].rev==rev and bag.family_egg_popup==w,"while popup open ordinary button cannot silently duplicate use"):done();return
	w.queue_free();await process_frame
	if not ck(await reload_world(),"close and cold reload real 5670 world"):done();return
	if not ck(ui.profile[Family.KEY].slots["海洋系:0"].pet.birth6.uid==uid and ui.profile.inventory.get(KNIFE)==2 and ui.profile.pets.size()==18 and ui.profile.gold==720 and DirectWallet.ledger(ui.profile).balance==34 and FileAccess.get_sha256(seed)==original,"final cold check original identity, 2 held, 18 roster, no charge; untouched source"):done();return
	evidence={"held_before":3,"held_after":2,"bay":j.id,"source":"5670 Helptxt §3","original_seconds":10800,"spirit":34,"gold":720,"slot":ProjectSettings.globalize_path(SLOT)};done()
