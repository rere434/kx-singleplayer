extends SceneTree
const Model=preload("res://world/shop_proof.gd")
const World=preload("res://world/kx_world.gd")
const Host=preload("res://world/merchant_host.gd")
var errs:=0
var checks:=0
var w=World.new()
var h=Host.new()
var pl={"gold":200,"inventory":{},"level":2}
var talks=[]
var writes=0
var path:String
var actual_cost:=0
func ck(ok,label:String)->bool:
	checks+=1
	if not ok:errs+=1;printerr("MERCHANT_FAIL ",label)
	return bool(ok)
func _initialize():call_deferred("go")
func go():
	var args=OS.get_cmdline_user_args();path=args[0];var owns=args.size()>1 and args[1]!=""
	if owns:
		var src=Model.new();src.load_facts(args[1])
		ck(src.physical=="centercity03" and src.installed==(src.reader.locate("map/map/centercity03.dmap")!="") and "1000" in src.domains and "9000" in src.domains,"real source has cross-domain city registrations; reported presence agrees with an actual file")
		for v in [["1","老贾",[350,165],16],["2","甘宝宝",[342,228],56],["4","苏小玉",[349,194],17],["3","林天衣",[334,279],24],["5","美帆",[342,265],16]]:
			var s=src.records.get(v[0],{});ck(s.get("nickname","")==v[1] and s.get("cell",[])==v[2] and s.get("stock_count",0)==v[3],"actual source table join "+v[0]+"/"+str(src.issues))
	var facts=Model.new();facts.load_facts(path)
	if not ck(facts.records.size()==5 and facts.current(true) and facts.installed,"fixture provenance for 5 shops: "+str(facts.issues)):done();return
	w.set_avatar_enabled(false);root.add_child(w);w.size=Vector2(1100,720);await process_frame
	if not ck(w.setup(path,"fifth") and w.state().external and w.state().map=="fifth","honest synthetic terrain with blocked cells"):done();return
	w.add_child(h);h.setup(w,pl,path,store)
	w.source_quest_requested.connect(func(d,id,c):talks.append([d,id,c]))
	ck(w.move_to_cell(Vector2i(4,4)),"walk to 1");walk()
	ck(w.request_source_quest() and not h.blocked(),"ambiguous 1000/9000 physical terrain not inferred")
	ck(w.navigate_source_quest("1000","1",Vector2i(4,4)),"explicit domain plus matching source NPC point");walk()
	ck(not h.blocked() and talks.is_empty(),"arriving not equivalent to opening or accepting")
	if not ck(w.request_source_quest() and h.blocked() and h.current.id=="1","F original dialogue or grocery"):done();return
	ck(not w.move_to_cell(Vector2i(8,4)) and w.state().steps_left==0,"walking locked while conversing")
	h.chat.pressed.emit()
	ck(talks==[["1000","1",Vector2i(4,4)]] and not h.blocked(),"original dialogue path remains functional without buying")
	w.move_to_cell(Vector2i(8,7));walk();ck(not h.offer(),"far flag rejected")
	w.move_to_cell(Vector2i(5,4));walk();ck(h.offer() and h.at==Vector2i(5,4),"adjacent walkable F not merely the exact tile")
	w._arrival_domain="9000";var saved_domain=w.save_state();ck(saved_domain.logical_arrival=="9000" and w.restore_state(JSON.parse_string(JSON.stringify(saved_domain))) and w.state().known_travel_domain=="9000","known logical origin survives JSON save/restore");h.open_counter(h.serial);ck(not h.blocked() and writes==0,"known other domain trumps previously selected marker");w._arrival_domain=""
	if owns:
		ck(h.offer(),"grocery second visit");h.shop.pressed.emit()
		if not ck(is_instance_valid(h.page) and h.page.system.ids.size()==16 and h.page.back.text=="返回原地","real grocery UI on synthetic terrain"):done();return
		var pg=h.page;var before=w.save_state();var stale:Callable=pg.persist_profile
		var repair_btn=null
		for found in pg.find_children("*","Button",true,false):
			if found.text=="修理" and found.is_visible_in_tree():repair_btn=found;break
		if not ck(repair_btn!=null,"the actual on-site grocery exposes the source-backed repair button"):done();return
		repair_btn.pressed.emit()
		var rp=pg.repair_view
		if not ck(is_instance_valid(rp) and rp.ordinary_shop and not rp.special_button.visible and w.save_state()==before,"synthetic venue only: an on-site visit stays in place during ordinary repair"):done();return
		var expired=rp.persist_profile;rp.close()
		ck(pg.repair_view==null and is_same(pg,h.page) and pg.back.text=="返回原地" and writes==0 and not expired.call(pl).ok,"same on-site stock page returns; closed child writer invalid")
		pg.shelf_buttons[0].pressed.emit();pg.buy.pressed.emit();ck(pg.token!=0 and pl.gold==200,"quote preview is not a purchase")
		pg.confirm.pressed.emit();ck(pl.gold==182 and pl.inventory.get("1000000",0)==1 and writes==1,"one real write and correct item/price")
		pg.pay();ck(writes==1,"repeat confirmation doesn't debit again")
		pg.back.pressed.emit();ck(w.save_state()==before and not h.blocked() and not stale.call(pl).ok,"back at exact same state, old callback closed")
		ck(h.offer(),"reopen same merchant");h.shop.pressed.emit();ck(not stale.call(pl).ok and writes==1,"old confirmation cannot affect new visit")
		var changed_page:Callable=h.page.persist_profile;w.switch_map("fifth")
		ck(not h.blocked() and not changed_page.call(pl).ok and writes==1,"re-entering even the same scene invalidates the old counter")
		for a in [["4",Vector2i(4,7),"jewelry"],["2",Vector2i(8,4),"weapon"],["3",Vector2i(7,1),"robe"],["5",Vector2i(8,7),"armor"]]:
			if not ck(w.navigate_source_quest("1000",a[0],a[1]),"walk to "+a[0]):continue
			walk();w.request_source_quest()
			if not ck(h.blocked() and str(h.current.kind)==a[2],"same physical names do not choose wrong shop "+a[0]):continue
			h.shop.pressed.emit()
			if a[0]=="4":
				if ck(is_instance_valid(h.page) and h.page.system.ids.size()==17,"jewelry only verified shelf"):
					var storepage=h.page;var here=w.state().cell;var rv=null
					for child in storepage.find_children("*","Button",true,false):
						if child.text=="修理" and child.is_visible_in_tree():rv=child;break
					if not ck(rv!=null,"actual on-site jewelry clerk offers only ordinary repairs"):done();return
					rv.pressed.emit();var rp2=storepage.repair_view
					if not ck(is_instance_valid(rp2) and rp2.counter_name=="饰品铺" and not rp2.special_button.visible and not rp2.ore_button.visible and w.state().cell==here,"source jewelry clerk keeps the player and excludes specialist actions"):done();return
					var old_writer=rp2.persist_profile;rp2.close()
					ck(is_same(storepage,h.page) and not old_writer.call(pl).ok and writes==1,"return to the same jewelry clerk, retired repair writer cannot charge")
					storepage.select_shelf(0);var id=str(storepage.chosen);var cost=storepage.system.price(id);var before_gold=pl.gold;storepage.preview();storepage.pay()
					ck(cost>0 and pl.gold==before_gold-cost and pl.inventory.get(id,0)==1 and w.state().cell==here,"local jewelry counter writes from same cell");actual_cost+=cost
			elif a[2]=="weapon":
				if ck(is_instance_valid(h.page) and h.page.name=="IronWeaponCounter" and h.page.order.disabled,"iron shelf does not grant uncreated role an entitlement"):
					var role=preload("res://game/role_creation.gd");pl["created_role"]={"version":role.VERSION,"leader":0,"name":"试剑","starter_type":role.TYPE_BY_SCHOOL[1],"school_id":1,"avatar":"player_0001"}
					var iron=h.page;var before_gold=pl.gold;iron.update_view();iron.order.pressed.emit();iron.confirm.pressed.emit()
					ck(pl.gold==before_gold-31 and pl.inventory.get("420000",0)==1 and not iron.change.visible,"eligible Shushan purchase at on-site weapon-only counter");actual_cost+=31
					var wb=null
					for c in h.counter.find_children("*","Button",true,false):
						if c.text=="修理" and c.is_visible_in_tree():wb=c;break
					if not ck(wb!=null,"weapon trader separates equipment wear from invalid-record clearance"):done();return
					var foot=w.state().cell;wb.pressed.emit();var wp=h.weapon_repair
					if not ck(is_instance_valid(wp) and wp.ordinary_shop and wp.counter_name=="武器商" and not wp.special_button.visible and w.state().cell==foot,"ordinary-only on-site weapon repair"):done();return
					var retired=wp.persist_profile;wp.request("special");wp.close()
					ck(is_same(iron,h.page) and h.weapon_repair==null and not retired.call(pl).ok and writes==3,"exact original weapon clerk returns; closed writer cannot replay")
			else:
				var new_shop=h.page;var expected=24 if a[2]=="robe" else 16
				if not ck(is_instance_valid(new_shop) and new_shop.system.ids.size()==expected and new_shop.site_note.contains("当面") and new_shop.back.text=="返回原地","matched original stock and its own counter "+a[2]):done();return
				var initial=pl.gold;var snap=w.save_state();var selected=""
				if a[2]=="robe":new_shop.select_school(1)
				for sku in new_shop.shelf_ids():
					if new_shop.system._can_buy(pl,sku).ok:selected=sku;break
				if not ck(selected!="" and new_shop.system.price(selected)>0,"a real qualified sale, not a material grant "+a[2]):done();return
				new_shop.select_shelf(new_shop.shelf_ids().find(selected));var cost=new_shop.system.price(selected);new_shop.preview();new_shop.pay()
				if not ck(pl.gold==initial-cost and pl.inventory.get(selected,0)==1,"one item paid at this actual shelf "+a[2]):done();return
				actual_cost+=cost
				new_shop._enter_ordinary_repair();var rp_=new_shop.repair_view
				if not ck(is_instance_valid(rp_) and rp_.ordinary_shop and not rp_.ore_button.visible and rp_.counter_name==("服装商" if a[2]=="robe" else "防具商") and w.save_state()==snap,"worker stays at original venue through repair "+a[2]):done();return
				var expired_r=rp_.persist_profile;rp_.close()
				ck(is_same(h.page,new_shop) and not expired_r.call(pl).ok and w.save_state()==snap,"repair closed, same exact original visit "+a[2])
			h.close()
		ck(w.navigate_source_quest("1000","1",Vector2i(4,4)),"return to grocery for invalidation test");walk();h.offer();h.shop.pressed.emit()
		if is_instance_valid(h.page):
			pg=h.page;pg.shelf_buttons[0].pressed.emit()
			if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference for stale source test"):done();return
			pg.buy.pressed.emit()
			var sfile=path.path_join("ini/MapFlagNPC.ini");var body=FileAccess.get_file_as_string(sfile);var f=FileAccess.open(sfile,FileAccess.WRITE);f.store_string(body.replace("Pos=4,4","Pos=9,6"));f.close()
			pg.confirm.pressed.emit();ck(writes==5 and pl.gold==182-actual_cost and pl.inventory["1000000"]==1,"changed evidence between quote and charge prevents any write");h.close()
			var p=Model.new();p.load_facts(path);ck(not p.records.has("1") and p.records.size()==4,"conflicting quest vs flag refuses only affected merchant")
		else:ck(false,"expected open page for last test")
	w._tour=true;ck(not w.request_source_quest() and not h.offer(),"visitor mode cannot trigger merchant");done()
func walk():
	for _step in 200:w._process(.15)
func store(p:Dictionary)->Dictionary:
	var f=FileAccess.open("user://npc_test.json",FileAccess.WRITE)
	if f==null:return {"ok":false}
	f.store_string(JSON.stringify({"p":p,"world":w.save_state()}));f.close()
	if int(JSON.parse_string(FileAccess.get_file_as_string("user://npc_test.json")).p.gold)!=int(p.gold):return {"ok":false}
	writes+=1;return {"ok":true}
func done():
	if is_instance_valid(w):w.free()
	if is_instance_valid(h):h.free()
	print("MERCHANT_RECEIPT checks=",checks," failures=",errs," persisted_writes=",writes)
	quit(1 if errs else 0)
