extends "res://tests/forge_district_host.gd"
const Sale=preload("res://game/city_fish_sale.gd")
func run():
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-city-fish-") or not ProjectSettings.globalize_path(S).begins_with(home+"/"):quit(3);return
	src=OS.get_cmdline_user_args()[0];p=disk().profile;save_hash=FileAccess.get_sha256(S)
	var prev=p.duplicate(true);var pos=disk().world
	if not ck(p.wins==28 and p.gold==223 and pos.logical_arrival=="1000" and p.singleplayer_city_coin_eggs.receipts.size()==2,"real prior 28-win role after two earlier paid native hatches"):done();return
	root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(w.setup(src,"centercity03") and w._install_map("centercity03",Vector2i(int(pos.cell[0]),int(pos.cell[1])),"1000"),"reload exact original logical city and saved foot on labelled authored component terrain"):done();return
	h=Merchant.new();root.add_child(h);h.setup(w,p,src,write)
	if not ck(goto(Vector2i(327,304)) and w.request_source_quest() and h.current.get("id")=="2912" and h.chat.disabled,"physical walk then F via two original quest coordinates only, no invented mission"):done();return
	ck(not h.verified_marker("1000","2912",Vector2i(327,304)) and not h.current.has("map_pin"),"not an original navigation marker")
	h.shop.pressed.emit();var pg=h.page
	if not ck(is_instance_valid(pg) and pg.shelf.choices==Sale.Fish.STOCK and pg.svc.guide.items.size()==3,"same ID original 3 stock in original shared 5×4 window"):done();return
	pg.select("2020164");pg.preview();ck(pg.ticket==0 and pg.ask.disabled and p==prev and not FileAccess.file_exists(Sale.OVERRIDE),"default 10000 silver denied, preserves genuine role and task state")
	var fo=FileAccess.open(Sale.OVERRIDE,FileAccess.WRITE);fo.store_string('{"price_divisor":1000}');fo.close()
	pg.select("2020164");pg.qty.value=10;pg.preview()
	if not ck(pg.ticket>0 and pg.result.text.contains("100 银") and int(pg.qty.max_value)==10 and pg.svc.estimate(p,"2912","2020164",10).total==100,"actual ten-stack, isolated 10000/1000=10 each; no shop discount or free tender"):done();return
	fail_write=true;pg.pay();fail_write=false
	ck(saves==0 and p==prev and disk().profile.gold==223,"failed CAS leaves old money and actual item untouched")
	pg.select("2020164");pg.qty.value=10;pg.preview();var ticket=pg.ticket;pg.pay()
	if not ck(saves==1 and p.gold==123 and int(p.inventory.get("2020164",0))==10 and disk().profile.gold==123,"one real atomic purchase, 10 items and 123 saved silver"):done();return
	var r=pg.svc.ledger(p)
	ck(r.get("n")==10 and r.get("paid")==100 and r.last.shop=="2912" and r.last.domain=="1000" and r.last.raw==10000 and r.last.divisor==1000 and r.last.qty==10 and r.last.before==223 and r.last.after==123,"original item, amount, source price, local price and role in separate audit")
	ck(not pg.svc.commit(p,ticket,pg.w,pg.writer).ok and not pg.svc.estimate(p,"2912","2020164",1).ok,"cannot reuse payment or exceed one local original stack")
	pg.select("2020165");pg.preview();ck(pg.ticket==0 and not p.inventory.has("2020165") and p.gold==123,"true price 130 after conversion > 123: no fishball, no automatic ten-for-one quest")
	pg.select("2012131");pg.preview();ck(pg.ticket>0 and pg.svc.guide.items["2012131"].category=="说明","shrimp rib original third slot only; preview does not consume or heal")
	var stale=pg.writer;h.close();ck(not stale.call(p).ok and saves==1 and p.pets==prev.pets and p.wins==28,"closed site cannot write; no claimed prize, battle or pet effects")
	var expected=prev.duplicate(true);expected.gold=123;expected.inventory["2020164"]=10;expected[Sale.ACCOUNT]=r
	ck(preload("res://quests/bamboo_trial/trial.gd").same_data(expected,disk().profile) and int(disk().world.cell[0])==327 and int(disk().world.cell[1])==304 and disk().world.logical_arrival=="1000","cold exact full profile differs only in fish, silver, isolated shop ledger; original location saved")
	h.free();done()
