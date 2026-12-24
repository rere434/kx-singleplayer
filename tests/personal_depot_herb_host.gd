extends "res://tests/personal_item_depot_host.gd"
const Mat=preload("res://game/personal_depot_tabs.gd")
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-personal-item-depot-"):quit(3);return
	base=a[0];var id="4135103";p=Disk.unpack_slot(Disk.read_json(S).value).profile;rev=FileAccess.get_sha256(S);var before=p.duplicate(true)
	if not ck(p.wins==13 and p.gold==932 and p.inventory.get(id)==1 and p.singleplayer_herb_forage.sites.has("practice/5topure05-01/"+id) and not p.has(Mat.H),"actual 13-win paid gathering three-sang material and original field receipt"):done();return
	root.add_child(w);w.size=Vector2(1000,700);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"centercity03") and w._install_map("centercity03",Vector2i(298,265),"1000") and w.navigate_source_quest("1000","914",Vector2i(301,266)),"explicit authored city ground, source NPC"):done();return
	w.source_quest_requested.connect(entered);for i in 60:w._process(.1)
	if not ck(w.request_source_quest() and is_instance_valid(pop),"F opens source bank"):done();return
	for i in 1000:
		if pop.terrain.phase!="checking":break
		pop._process(.01)
	pop.tab_buttons.herb.pressed.emit();var h=pop.herbs
	if not ck(pop.live() and pop.tab=="herb" and h.names.size()==1050 and h.names[id]=="三桑" and h.names["4135102"]=="三桑" and h.options(p)==[id],"source GUI herbal tab accepts earned exact ID, not another same-name grade"):print("WHY ",h.info);done();return
	if not ck(not h.names.has("8004004") and not h.names.has("1100000") and not h.names.has("4251020") and not h.names.has("110010") and not h.names.has("2013562"),"no ambiguous seasoning, pill, dish, equipment or permit routed here"):done();return
	pop.choose(id);pop.cell_clicked(3);pop.tab_buttons.regular.pressed.emit()
	if not ck(not h.commit(p,1,pop.live,persist).ok and p==before and saves==0,"switch tabs cancels a real pending transaction"):done();return
	pop.tab_buttons.herb.pressed.emit();pop.choose(id);pop.cell_clicked(3);rejected=true;pop.approve.pressed.emit();rejected=false
	if not ck(p==before and saves==0 and FileAccess.get_sha256(S)==rev,"disk rejection creates neither item nor warehouse change"):done();return
	pop.choose(id);pop.cell_clicked(3);pop.approve.pressed.emit()
	var mid=Disk.unpack_slot(Disk.read_json(S).value).profile
	if not ck(saves==1 and not mid.inventory.has(id) and h.state(mid).get("slots",{}).get("4",{}).get("id")==id and int(h.state(mid).get("slots",{}).get("4",{}).get("n",-1))==1 and mid.singleplayer_herb_forage==before.singleplayer_herb_forage and not mid.has(Dep.KEY) and mid.gold==932,"real herb in separate slot4, unavailable to backpack recipes, no free herb or new personal equipment ledger"):done();return
	if not ck(not h.prepare(mid,"withdraw","4135102",4).ok and not h.prepare(mid,"deposit",id,2).ok,"wrong grade or second deposit refused"):done();return
	var limit=mid.duplicate(true);limit.inventory[id]=99
	ck(not h.prepare(limit,"withdraw",id,4).ok,"backpack cap no overflow")
	var filled=mid.duplicate(true);filled.inventory[id]=3;filled[Mat.H].slots["4"].n=98
	ck(h.prepare(filled,"deposit",id,4).candidate[Mat.H].slots["4"].n==99,"isolated same grade same slot reaches exact original stack 99")
	filled[Mat.H].slots["4"].n=99;ck(not h.prepare(filled,"deposit",id,4).ok,"original single stack 99 hard cap")
	filled[Mat.H].slots["4"].n=100;ck(h.state(filled).is_empty(),"invalid overfull ledger quarantined")
	var wrong=mid.duplicate(true);wrong.created_role.name="别人";ck(h.state(wrong).is_empty(),"cannot take another role's inventory")
	pop.tab_buttons.regular.pressed.emit();ck(pop.system.state(p).slots.is_empty() and not pop.system.options(p).has(id),"regular view never exposes herb")
	pop.tab_buttons.herb.pressed.emit();pop.cell_clicked(3);pop.approve.pressed.emit()
	var end=Disk.unpack_slot(Disk.read_json(S).value).profile
	if not ck(saves==2 and h.state(end).slots.is_empty() and end.inventory==before.inventory and end.singleplayer_herb_forage==before.singleplayer_herb_forage and end.wins==13 and end.gold==932,"same real original-ID stock cold returned with no fee, expiry, or fresh harvest receipt"):done();return
	var recipe=preload("res://game/alchemy.gd").new()
	if not ck(recipe.load_local(a[1],"","").ok and recipe.recipes["10003"].ingredients.has(id),"actual game's alchemy verified exact-ID ingredient from original recipe 10003"):done();return
	var missing_in_bank=recipe.check(mid,"10003","craft",true);var missing_after=recipe.check(end,"10003","craft",true)
	if not ck(not missing_in_bank.ok and not missing_after.ok and str(missing_in_bank.message).contains("三桑") and not str(missing_after.message).contains("三桑") and str(missing_after.message).contains("空青"),"real recipe reports 三桑 missing while stored; after withdrawal it counts that exact herb, other missing inputs remain unpaid"):done();return
	print("ACTUAL_HERB_CUSTODY ",JSON.stringify({"original_id":id,"original_stack":99,"source_rows":1050,"field_receipt_unchanged":true,"gold":end.gold,"wins":end.wins,"writes":saves}));done()
