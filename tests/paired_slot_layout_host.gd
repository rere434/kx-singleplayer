extends "res://tests/converted_accessory_level_host.gd"
const Layout=preload("res://game/paired_slot_layout.gd")
const Old=preload("res://game/legacy_pair_inventory.gd")
func run():
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-paired-layout-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated copy of genuine 21-win slot only"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var before=disk().profile;var prior=FileAccess.get_sha256(SLOT);var old=Old.read(before)
	if not ck(before.wins==21 and old.ok and old.slots=={"ring":"141044","ear":"151054","ring_2":"","ear_2":""} and old.items["141044"].worn_uid==5 and old.items["151054"].worn_uid==4 and old.items["141044"].plain_quantity==0,"actual two recorded worn marks integral; both secondary seats stay empty"):finish();return
	var twice=before.duplicate(true);twice.inventory["141044"]=2;var extra=Old.read(twice)
	if not ck(extra.ok and extra.items["141044"].plain_quantity==1 and extra.items["141044"].marked_uid==5 and extra.slots.ring_2=="" and twice.inventory["141044"]==2,"quantity two means one marked physical + one unmarked potential, not a second uid5 or worn item"):finish();return
	twice.inventory.erase("141044")
	if not ck(not Old.read(twice).ok,"missing original physical ring rejected; no implicit replacement"):finish();return
	if not ck(await start_host() and open_bag(),"actual cold host and equipment page"):finish();return
	var u=bag()
	if not ck(is_instance_valid(u),"actual equipment widget"):finish();return
	var boxes=u.paired_layout.slots
	if not ck(boxes.size()==8 and boxes.ear==Rect2i(242,51,41,41) and boxes.ear_2==Rect2i(335,51,41,41) and boxes.ring==Rect2i(242,143,41,41) and boxes.ring_2==Rect2i(336,143,41,41),"four original rectangles parsed from native owner 453 not from spectator pane 258"):finish();return
	if not ck(u.slots.ear.position==Vector2(boxes.ear.position) and u.slots.ring.position==Vector2(boxes.ring.position) and u.secondary_sites.ring_2.position==Vector2(boxes.ring_2.position) and u.secondary_sites.ear_2.position==Vector2(boxes.ear_2.position) and u.secondary_sites.ring_2.icon==null and u.secondary_sites.ear_2.icon==null,"actual UI uses all four boxes; no duplicate or copied worn icon on reserve"):finish();return
	if not ck(u.armor_slots.robe.position==Vector2(boxes.robe.position) and u.armor_slots.boots.position==Vector2(boxes.boots.position) and u.weapon_slot.position==Vector2(boxes.weapon.position) and u.slots.wrist.position.y>499 and u.slots.charm.position.y>499,"native armor/weapon cells and explicitly separate offline charm/wrist bar"):finish();return
	u.slots.ring.pressed.emit()
	if not ck(u.selected=="141044" and u.wear.disabled and FileAccess.get_sha256(SLOT)==prior and disk().profile==before,"click actual slot selects right ring; no mutation or migration merely for opening"):finish();return
	u.slots.ear.pressed.emit()
	if not ck(u.selected=="151054" and u.wear.disabled and FileAccess.get_sha256(SLOT)==prior and State.record(ui.profile,u.selected).uid==4,"real ear remains UID4 after opening both slots"):finish();return
	measures={"actual_wins":before.wins,"ear_uid":4,"ring_uid":5,"native_boxes":boxes.size()};finish()
