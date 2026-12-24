extends SceneTree
const UI=preload("res://app/equipment_page.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Pair=preload("res://game/paired_reserve.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var checks=0
var errs=[]
func ck(v:bool,n:String):
	checks+=1
	if not v:errs.append(n)
	print("TWIN_CARD ",v," ",n)
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME");var dir=OS.get_environment("KX_M68_USERDIR");var src=OS.get_environment("KX_SOURCE")
	if not home.get_file().begins_with("kx-twin-cards-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not FileAccess.file_exists(dir.path_join("slot-01.json")):quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("slot-01.json"))).profile
	if p.wins!=24 or p.get(Pair.KEY,{}).get("slots",{}).get("ring","")!="6":quit(3);return
	var id="140030";var price=FileAccess.get_sha256(dir.path_join("slot-01.json"));var x=Pair.inspect(p);var first=Pair.Add.record(p,id);var second=x.pieces["6"]
	ck(first.uid==7 and first.rank==9 and not first.has("socket") and second.uid==6 and second.mark.rank==9 and second.mark.socket.gem==Pair.Add.MANA_GEM and second.mark.has("soul"),"actual two +9 pieces; exactly one owner for actual mana gem and paid soul")
	var b=Book.new();b.setup();b.catalog={"items":Gear.read_external(src).items}
	var u=UI.new();root.add_child(u);u.iron_save=func(_s):return {"ok":false}
	u.setup(p,Growth.new().setup(b),src,int(preload("res://game/role_creation.gd").get_role(p).get("leader",0)));await process_frame
	var one=JSON.stringify(u.slots.ring.detail_snapshot().rows);var two=JSON.stringify(u.secondary_sites.ring_2.detail_snapshot().rows)
	ck(one.contains("#7") and one.contains("+9") and not one.contains("孔位") and not one.contains("附灵"),"primary same-ID hover has #7 +9, no inherited hole or soul")
	ck(two.contains("#6") and two.contains("+9") and two.contains("1孔") and two.contains("法力") and two.contains("附灵"),"secondary same-ID hover has #6 +9, true gem and the paid attr for that single UID")
	ck(u.appearance_note.tooltip_text.contains("指环2：") and u.appearance_note.tooltip_text.contains("#6"),"actual character equipment summary identifies the second object")
	u.secondary_sites.ring_2.pressed.emit()
	ck(is_instance_valid(u.paired_popup) and u.paired_popup.actions.has("rest:6") and u.paired_popup.actions["rest:6"].tooltip_text.contains("已附灵"),"secondary comparison action independently references the physical marked object")
	var bad=p.duplicate(true);bad[Pair.KEY].pieces["6"].mark.uid=7
	ck(Pair.inspect(bad).is_empty(),"reject marking a secondary as the primary UID")
	bad=p.duplicate(true);bad[Pair.KEY].pieces["6"].mark.unreviewed_field=99
	ck(Pair.inspect(bad).is_empty(),"unknown enhanced payload cannot be silently stripped")
	bad=p.duplicate(true);bad[Pair.KEY].pieces["6"].mark.socket.gem="8001999"
	ck(Pair.inspect(bad).is_empty(),"unknown secondary gem outside the 21 reviewed original IDs rejected")
	bad=p.duplicate(true);bad[Pair.KEY].pieces["6"].mark.rank=13
	ck(Pair.inspect(bad).is_empty(),"a bare +13 with no actual promotion receipt cannot be mistaken for an endorsed high promotion")
	bad=p.duplicate(true);bad[Pair.KEY].pieces["6"].mark.wear=21
	ck(Pair.inspect(bad).is_empty(),"ledger wear and transferred actual wear cannot diverge")
	ck(FileAccess.get_sha256(dir.path_join("slot-01.json"))==price,"comparing cards is read-only; it does not rewrite archived save")
	u.free();print("TWIN_CARD_CHECKS ",JSON.stringify({"checks":checks,"errors":errs}));quit(0 if errs.is_empty() else 1)
