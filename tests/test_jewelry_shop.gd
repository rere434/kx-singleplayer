extends SceneTree
## Real external store, actual singleplayer battle gold, then paid/consumed and persisted through normal save format.
const Shop=preload("res://game/jewelry_shop.gd")
const Page=preload("res://app/jewelry_shop_page.gd")
const Disk=preload("res://app/persistence.gd")
const Sim=preload("res://game/battle_sim.gd")
const Journey=preload("res://game/journey.gd")
const SLOT="user://slot-01.json"
var checks={}
var changed:=0
var saves:=0
var info={}
var source:=""
var page
var p={}
func ck(k:String,v:bool)->bool:
	checks[k]=v;if not v:printerr("JEWELRY CHECK FAILED ",k)
	return v
func finish():
	if is_instance_valid(page):page.free();page=null
	print("JEWELRY ",JSON.stringify({"checks":checks,"evidence":info}));quit(1 if false in checks.values() else 0)
func _initialize():call_deferred("_run")
func persist(after:Dictionary)->Dictionary:
	saves+=1;return Disk.write_json(SLOT,Disk.pack_slot(after,{"map":"bamboo","cell":[22,22]}))
func actual_file()->Dictionary:
	var r=Disk.read_json(SLOT)
	if not r.ok:return {}
	return Disk.unpack_slot(r.value).profile
func _run():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck("empty isolated profile",h.get_file().begins_with("kx-shop-") and ProjectSettings.globalize_path("user://").simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT)):finish();return
	if not ck("explicit ordinary-review compatibility preference",preload("res://tests/vendor_review_fixture.gd").enable()):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
	if not ck("asset root",source.is_absolute_path()):finish();return
	var s=Shop.new();var out=s.load_local(source)
	if not ck("read ordinary vendor and real price source",out.ok):print(out);finish();return
	ck("all 17 real ordered rows",s.ids.size()==17 and s.ids[0]=="111010" and s.ids[16]=="150030" and s.items["121000"].name=="雪绒护腕")
	ck("two live: hp and mp",s.items["111010"].unAttrPercentAdd_0==4 and s.items["111010"].unAttrValueAdd_0==28 and s.items["110010"].unAttrValueAdd_1==8 and s.items["110010"].unAttrPercentAdd_1==4)
	var active=s.ids.filter(func(id):return s.items[id].reason=="")
	ck("17 checked accessories use real HP/MP/ATK lanes",active.size()==17 and s.display_stats("121000")=="攻击 +2% / +5")
	ck("no undocumented sale",not s.sell({},"110010").ok)
	ck("base146; local59",s.items["111010"].uPrice==146 and s.price("111010")==59)
	ck("policy rejects arbitrary currency and negative",not s.configure({"currency":"uEmoneyPrice"}).ok and not s.configure({"local_prices":{"111010":-1}}).ok)
	s.load_local(source,{"local_prices":{"111010":8}});ck("explicit price overlay",s.price("111010")==8)
	var bad=Shop.new();ck("no silent missing-data fallback",not bad.load_local("").ok and not bad.quote({},"111010").ok)
	p=s.growth.new_profile()
	page=Page.new();root.add_child(page);var r=page.setup(p,source);if not ck("user page built",r.ok):print(r);finish();return
	ck("original NPC shelf and original pack (not premium)",page.diagnostics.Shop_BG.path=="data/interface/shop/dialognpcbuy.dds" and page.diagnostics.Shop_BG.loaded and page.diagnostics.Pack_BG.loaded)
	info.art=page.diagnostics;info.icons=page.thumbs.values().filter(func(v):return v!=null).size()
	var art_ids: Array=page.diagnostics.stock_icons.loaded_ids;var missing: Array=page.diagnostics.stock_icons.missing_ids
	var honest:=true
	for i in s.ids.size():
		var id=s.ids[i]
		var path=page._frame0(page.item_text,"Item"+str(id),"data/itemminicon/")
		var exists=not path.is_empty() and not page.resolver._safe_file(Array(path.split("/"))).is_empty()
		if path.is_empty() or (exists!=(art_ids.has(id))) or (not exists and (not missing.has(id) or page.shelf_buttons[i].text!=s.items[id].name.left(1))):honest=false
	ck("17 frame references reconciled with external DDS; absent use named labels",honest and art_ids.size()+missing.size()==17 and art_ids.has("111010") and art_ids.has("110010") and page.summary.text.contains("%d/17"%art_ids.size()))
	ck("5x4 source vendor and 8x5 companion bag",page.shelf_buttons.size()==20 and page.bag_buttons.size()==40)
	var readonly=p.duplicate(true);ck("no funds, no inventory mutation",not page.system.quote(p,"111010").ok and p==readonly and page.buy.disabled)
	var before=Sim.new().setup(s.book);before.start(p,14);var old_hp=before.units.hero1.max_hp;var old_mp=before.units.hero1.max_mp
	for i in 400:
		if before.result!="":break
		before.auto_step()
	ck("real battle win and +72",before.result=="win" and s.growth.claim_reward(p,before.snapshot()).ok and p.gold==72)
	var before_j=int(p.gold);var j=Journey.new();j.attach_profile(p);j.set_available(["bamboo","southgate","hou-pk01","5topure05-01"]);j.start()
	var v=j.summary();j.on_arrive(v.current_map,v.target_cell)
	ck("real journey claim shares local balance",j.claim().ok and p.gold==before_j+v.reward.gold)
	var funds=int(p.gold)
	var ds=page.system;var original=p.duplicate(true);var q=ds.quote(p,"111010")
	ck("no disk writer no spend",q.ok and not ds.commit(p,q.quote.token,Callable()).ok and p==original)
	q=ds.quote(p,"111010")
	ck("disk failure atomic",not ds.commit(p,q.quote.token,func(_x):return {"ok":false}).ok and p==original)
	q=ds.quote(p,"111010");var replay=int(q.quote.token);ds.cancel()
	ck("cancel replay cannot commit",not ds.commit(p,replay,persist).ok and p==original and saves==0)
	q=ds.quote(p,"111010");p.gold+=1;var delta=p.duplicate(true)
	ck("stale balance invalidates confirmation",not ds.commit(p,q.quote.token,persist).ok and p==delta and saves==0);p.gold-=1
	page.persist_profile=persist;page.changed.connect(func():changed+=1);page.refresh()
	page.shelf_buttons[1].pressed.emit();ck("underlevel shows requirement and correct unaffordable price",page.chosen=="111020" and page.buy.disabled and not ds.quote(p,"111020").ok and page.panel_info.text.contains("Lv.33"))
	page.shelf_buttons[0].pressed.emit();page.buy.pressed.emit()
	ck("real preview no debit",page.confirm.visible and page.token>0 and p.gold==funds and saves==0)
	page.cancel.pressed.emit();ck("real cancel no mutation",not page.confirm.visible and p.gold==funds and saves==0)
	page.buy.pressed.emit();page.confirm.pressed.emit()
	ck("real purchase saved once",p.gold==funds-59 and p.inventory["111010"]==1 and not page.confirm.visible and actual_file().inventory["111010"]==1 and actual_file().gold==p.gold and saves==1 and changed==1)
	page.confirm.pressed.emit();ck("double signal no double debit",p.gold==funds-59 and saves==1 and changed==1)
	page.equip.pressed.emit();ck("real wear and saved",p.equipped=="111010" and actual_file().equipped=="111010" and saves==2 and changed==2)
	page.back.pressed.emit();ck("closing no debit",saves==2 and p.gold==funds-59)
	page.free();page=null;var resumed=actual_file()
	var next_sim=Sim.new().setup(s.book);next_sim.start(resumed,15)
	ck("reloaded item recalculates only HP",next_sim.units.hero1.max_hp==old_hp+28+roundi(old_hp*.04) and next_sim.units.hero1.max_mp==old_mp)
	var corrupt=resumed.duplicate(true);corrupt.gold=-1;ck("negative balance rejected",not ds.quote(corrupt,"111010").ok)
	var wrong=resumed.duplicate(true);wrong.inventory["111010"]=-1;ck("negative stock rejected",not ds.quote(wrong,"111010").ok)
	info.receipt={"stock":s.ids.size(),"supported":active,"balance_before":funds,"balance_after":resumed.gold,"purchased":resumed.inventory["111010"],"equipped":resumed.equipped,"hp_before":old_hp,"hp_after":next_sim.units.hero1.max_hp,"two_persist_writes":saves,"changed_signals":changed}
	finish()
