extends "res://tests/breeder_host.gd"
const A=preload("res://game/appearance_design.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("APPEARANCE_COLD ",JSON.stringify({"passed":passed,"failed":failures}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,760);var home=OS.get_environment("HOME");var seed=""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--verified-slot="):seed=s.trim_prefix("--verified-slot=")
	if not ck(home.get_file().begins_with("kx-appearance-cold-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated actual paid slot copy"):done();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if not ck(A.state(old.profile).get("face")==206 and Wallet.ledger(old.profile).balance==34 and Wallet.ledger(old.profile).purchase.get("kind")=="appearance_portrait","actual production page payment receipt"):done();return
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	f=FileAccess.open("user://rules.local.json",FileAccess.WRITE);f.store_string(JSON.stringify({"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000}));f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	if not ck(await wait_until(func():return ui.scanning==null and ui.scan_result.get("ok",false),300000),"main source scanner done"):print("APPEARANCE_BOOT ",JSON.stringify({"screen":ui.screen,"scan":ui.scan_result.get("ok",false),"worker":ui.scanning!=null}));done();return
	if ui.screen!="world":
		for b in ui.body.find_children("*","Button",true,false):
			if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();break
	if not ck(await wait_until(func():return ui.screen=="world",25000),"actual character reenters native world"):print("APPEARANCE_BOOT ",JSON.stringify({"screen":ui.screen,"block":ui.block_save}));done();return
	var h=ui.world_view.find_child("ExplorationHUD",true,false)
	if not ck(await wait_until(func():return h.hero_face.texture!=null and h.hero_face.visible,10000) and h.hero_face.texture.get_meta("source_face_id",-1)==206 and h.hero_face.texture.get_meta("source_sha256","")==FileAccess.get_sha256(ui.source.path_join("data/playerface/206.dds")) and not h.avatar.visible,"actual native map HUD displays exact paid DDS not original C3 portrait"):done();return
	if not ck(equipment() and press(ui.body.find_child("AppearanceDesign",true,false)) and ui.screen=="appearance","actual original equipment entry opens production view"):done();return
	var p=ui.body.find_child("AppearanceDesignPage",true,false)
	ck(p!=null and p.ids[p.selected]==206 and p.save_btn.disabled and p.portrait.texture!=null and Wallet.ledger(disk().profile).balance==34,"actual cold page remembers portrait, refuses duplicate, earned remaining unchanged")
	done()
