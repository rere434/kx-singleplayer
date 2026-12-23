extends "res://tests/spirit_shop_host.gd"
## Reuse verified previously earned M47 test slot (not a manufactured balance);
## after integrating the independent refinement consumer, test actual same stock bridge.
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("SPIRIT_REFINE_RECEIPT "+JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME");var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	if not ck(h.get_file().begins_with("kx-spirit-refine-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated copied verified earned slot"):done();return
	var old=JSON.parse_string(FileAccess.get_file_as_string(seed))
	if not ck(old is Dictionary and old.profile.wins>=2 and Mall.ledger(old.profile).get("balance",0)>=54,"actual previously earned currency input"):done();return
	write_opt("user://rules.local.json",{"level_xp":1})
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var t=Time.get_ticks_msec()+150000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<t:await process_frame
	var opened=false
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:b.pressed.emit();opened=true;break
	await process_frame;await process_frame
	if not ck(opened and click("灵石商店"),"actual cold verified profile opens original mall"):done();return
	var pg=shop()
	var before=disk().profile;var id="8003070"
	if not ck(pg.model.goods.get(id,{}).get("route","")=="refine" and pg.model.goods[id].price==54 and pg.model.goods[id].stack==99,"actual admitted original refinery consumer, price and cap"):done();return
	if not ck(buy(pg,id),"actual original refine stone purchased"):done();return
	var after=disk().profile;var s=load("res://game/addition_state.gd");var state=State.inspect(after)
	ck(s.valid_refine_material(after,state) and int(state.refine_stones)==int(after.inventory[id]) and int(after.inventory[id])==int(before.inventory.get(id,0))+1 and Mall.ledger(after).balance==Mall.ledger(before).balance-54 and after.gold==before.gold,"actual material supply equals inventory, exact spirit debit no silver")
	evidence={"live":pg.count_live(),"price":54,"inventory":after.inventory.get(id),"balance":Mall.ledger(after).balance};done()
