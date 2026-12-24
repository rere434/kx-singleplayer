extends "res://tests/school_healing_ranks_host.gd"
const N=preload("res://game/pet_nickname.gd")
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("PET_NICKNAME_HOST ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func pgfind(node):
	if node.has_method("_rename_individual"):return node
	for c in node.get_children():
		var a=pgfind(c)
		if a!=null:return a
	return null
func rowlabel(pg,k:String)->String:
	for i in pg.pet_picker.item_count:
		if pg.pet_picker.get_item_metadata(i)==k:return pg.pet_picker.get_item_text(i)
	return ""
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME");var a="hatched_10";var b="hatched_11";var name_="云间小白"
	if not ck(h.get_file().begins_with("kx-owned-name-play-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated real save clone"):done();return
	var p0=disk().profile
	if not ck(p0.pets[a].name=="雪猿" and p0.pets[b].name=="雪猿" and p0.pets[a].birth6.uid!=p0.pets[b].birth6.uid and await start_host(),"real owned twins born separately; normal world entry"):done();return
	ui.pet_page()
	if not ck(ui.screen=="pets" and click("捕兽与出征"),"visible owned-pet roster entry"):done();return
	var pg=pgfind(ui.body)
	if not ck(is_instance_valid(pg) and pg.attached and pg.tabs.size()>=3,"native roster attached"):done();return
	pg.tabs[2].pressed.emit();pg._select_individual(a)
	if not ck(pg.tab_idx==2 and pg.picked_pet==a and rowlabel(pg,a)=="雪猿" and rowlabel(pg,b)=="雪猿" and click("幻兽改名"),"select one born pet by UID, visible rename control"):done();return
	var w=pg.rename_window;var before=FileAccess.get_file_as_bytes(SLOT);var baseline=disk().profile
	if not ck(is_instance_valid(w) and w.visible and w.who.uid==p0.pets[a].birth6.uid and w.source_state.get("size",[])==[205,138] and not w.source_state.bg and not w.source_state.edit,"verified 372 dialog, two unavailable exact skins stated"):done();return
	w.entry.text=name_;w.confirm.pressed.emit()
	if not ck(w.confirm.text=="确认更名" and w.ticket.has("token") and w.status.text.contains("0普通币") and FileAccess.get_file_as_bytes(SLOT)==before,"explicit zero-fee quote; no write yet"):done();return
	w.close();await process_frame;await process_frame
	if not ck(FileAccess.get_file_as_bytes(SLOT)==before and rowlabel(pg,a)=="雪猿" and click("幻兽改名"),"cancel leaves bytes untouched"):done();return
	w=pg.rename_window;w.entry.text=name_;w.confirm.pressed.emit();w.entry.text="../雪猿";w.confirm.pressed.emit()
	if not ck(w.ticket.is_empty() and FileAccess.get_file_as_bytes(SLOT)==before,"changed input never confirms a stale name; path denied"):done();return
	w.entry.text=name_;w.confirm.pressed.emit();w.confirm.pressed.emit();await process_frame;await process_frame
	var after=disk().profile;var md=N.known(after.pets[a]);var raw=after.duplicate(true);raw.pets[a].erase(N.FIELD)
	if not ck(raw==baseline and rowlabel(pg,a)==name_ and rowlabel(pg,b)=="雪猿" and md.uid==p0.pets[a].birth6.uid and md.seq==1 and md.paid==0,"only selected genuine birth alias changed after real save"):evidence={"a":rowlabel(pg,a),"b":rowlabel(pg,b),"md":md};done();return
	pg._select_individual(b);click("幻兽改名");w=pg.rename_window
	if not ck(w.who.uid==p0.pets[b].birth6.uid and w.entry.text=="" and w.reset.disabled,"untouched sibling with same species cannot reset"):done();return
	w.close();await process_frame;await process_frame;pg._select_individual(a);click("幻兽改名");w=pg.rename_window;w.reset.pressed.emit()
	if not ck(w.reset.text=="确认恢复" and N.display(disk().profile.pets[a])==name_,"reset preview needs confirmation"):done();return
	w.close();await process_frame
	evidence={"raw_species":after.pets[a].name,"nickname":name_,"a":a,"b":b,"uid_a":md.uid,"uid_b":after.pets[b].birth6.uid,"coins":[baseline.gold,after.gold],"unchanged_non_name_fields":raw==baseline,"actual_src_geometry":[205,138],"missing_exact_DDS":true};done()
