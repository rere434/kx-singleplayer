extends "res://tests/family_hatch_source.gd"
## Actual production Window/widgets/signals with original paid 5670 save, no synthetic payment.
const Win=preload("res://app/family_hatch_window.gd")
const App=preload("res://game/hatch_appraisal.gd")
var host;var writes=0
func reject_write(_v):
	writes+=1;return {"ok":false}
func finish():
	if is_instance_valid(host):host.free()
	print("HATCH_GRID_COMPARISON ",JSON.stringify({"passed":checked-bad.size(),"errors":bad,"actual":audit}));quit(0 if bad.is_empty() else 1)
func run():
	var s="";var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):s=a.trim_prefix("--verified-slot=")
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=B.new()
	if not ck(b.open(src,"").ok and FileAccess.file_exists(s),"requires actual local files and previous paid save"):finish();return
	var sha=FileAccess.get_sha256(s);var p=JSON.parse_string(FileAccess.get_file_as_string(s)).profile;var source_copy=p.duplicate(true);var area="roster" if p.pets.has("hatched_21") else "home"
	var main=p.pets.get("hatched_21",{}) if area=="roster" else p.singleplayer_home.pets.get("hatched_21",{})
	var job=p[H.KEY].slots.get("海洋系:2",{});var y=job.pet.birth6.uid;var x=main.birth6.uid
	if not ck(x!=y and p[App.KEY].receipts.has(x) and p[App.KEY].receipts.has(y) and not p[App.KEY].receipts.has(p[H.KEY].slots["海洋系:3"].pet.birth6.uid),"two real paid and one distinct unpaid physicals"):finish();return
	host=Win.new();root.add_child(host);host.fusion_values=JSON.parse_string(FileAccess.get_file_as_string("res://rules/defaults.json"));host.open(p,src,b,reject_write);host.show_family("海洋系");await process_frame
	host.cells[2].mouse_entered.emit()
	ck(host.pinned.is_empty() and not host.hover_note.visible and host.hover_note.text=="","no implicit selection or disclosure")
	host.open_appraisal();await process_frame
	var a=host.appraisal_window;a.lookup.text=x;a.find_uid()
	if not ck(a.chosen==x and a.area==area and not a.pin_btn.disabled,"genuine roster/house UID selected through real appraiser"):finish();return
	a.pin_btn.pressed.emit();await process_frame
	if not ck(host.pinned.uid==x and host.pinned.where==area and host.clear_ref.visible and host.ref_line.tooltip_text==x and host.ref_icon.visible and host.ref_icon.texture!=null,"normal button pins exact paid reference and returns to main grid"):finish();return
	host.cells[2].mouse_entered.emit();var text=host.hover_note.text
	ck(host.hover_note.visible and text.contains("防御 +27") and text.contains("敏捷 +15") and text.contains("生命 +0") and text.contains("幸运 +0") and text.contains("不是原服评分"),"hover main grid gives true conditional six, not official score")
	host.cells[2].mouse_exited.emit()
	ck(not host.hover_note.visible and host.hover_note.text=="","leaving the cell removes its values")
	host.cells[3].focus_entered.emit()
	ck(host.hover_note.visible and host.hover_note.text.contains("须已鉴定") and not host.hover_note.text.contains("+") and not host.hover_note.text.contains("防御"),"keyboard focus never discloses unpaid values")
	host.cells[3].focus_exited.emit();host.show_family("人形系");host.cells[9].mouse_entered.emit()
	ck(not host.hover_note.visible and host.hover_note.text.is_empty(),"new family or empty grid never reuses prior estimate")
	host.show_family("海洋系");host.cells[2].pressed.emit()
	ck(host.active_idx==2 and host.hover_note.text==text,"touch/click equivalent; not collect or pay")
	host.clear_ref.pressed.emit();host.cells[2].mouse_entered.emit()
	ck(host.pinned.is_empty() and host.ref_line.tooltip_text=="" and not host.ref_icon.visible and not host.hover_note.visible,"explicit clear removes UID and any gains")
	ck(writes==0 and p==source_copy and FileAccess.get_sha256(s)==sha,"never requested a write, charged, fused or changed source slot")
	audit={"source":area,"silver":p.gold,"write_calls":writes,"same_species":main.type_id,"comparison":text};finish()
