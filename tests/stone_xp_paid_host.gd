extends "res://tests/forge_district_host.gd"
const Model=preload("res://game/stone_xp_exchange.gd")
const Socket=preload("res://game/socket_smith.gd")
const Book=preload("res://rules/rule_book.gd")
func set_mode(guide:bool):
	var f=FileAccess.open(Model.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"guide_mode":guide,"blood_step_bp":2500}));f.close()
func run():
	var home=OS.get_environment("HOME");var args=OS.get_cmdline_user_args()
	if not home.get_file().begins_with("kx-stone-xp-paid-") or not ProjectSettings.globalize_path(S).begins_with(home+"/") or args.size()!=1:quit(3);return
	src=args[0];p=disk().profile;save_hash=FileAccess.get_sha256(S);var pos=disk().world
	if not ck(int(p.wins)==28 and int(p.level)==144 and pos.logical_arrival=="1000" and p.has("singleplayer_city_fish_sales_v1"),"genuine M112 role and city; optional continuation"):done();return
	root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(w.setup(src,"centercity03") and w._install_map("centercity03",Vector2i(int(pos.cell[0]),int(pos.cell[1])),"1000"),"authored city ground, native tables and original foot"):done();return
	var b=Book.new();b.setup();b.experience_source.open(src)
	h=Merchant.new();root.add_child(h);h.setup(w,p,src,write,b)
	if not ck(goto(Vector2i(277,218)) and w.request_source_quest() and h.current.get("id")=="4187","walk to actual original foot and F"):done();return
	h.shop.pressed.emit();var pg=h.page
	if not ck(is_instance_valid(pg) and pg.svc.rows.size()==2,"native NPC counter and both verified bare stones"):done();return
	if not p.has(Model.KEY):
		var smith=Socket.new()
		if not ck(smith.setup(src),"actual source-bound acquisition service: "+smith.facts.error):done();return
		if p.gold==123:
			pg.ask(Model.BLOOD,"person")
			if not ck(pg.ticket==0 and pg.output.text.contains("需要2枚") and int(p.inventory[Model.BLOOD])==1,"one existing blood stone insufficient at 144; no debit"):done();return
			var q=smith.quote(p,"buy_blood3")
			if not ck(q.ok and smith.commit(p,q.token,write).ok and p.gold==75 and int(disk().profile.inventory["2006270"])==1,"one paid authentic triple pack at existing offline cost48; 123→75"):done();return
		if p.inventory.get("2006270",0)==1:
			var q=smith.quote(p,"open_blood3")
			if not ck(q.ok and smith.commit(p,q.token,write).ok and int(p.inventory[Model.BLOOD])==4 and not p.inventory.has("2006270"),"verify and open actual pack, genuine one + three = four"):done();return
		if not ck(p.gold==75 and int(p.inventory[Model.BLOOD])==4 and not p.has(Model.KEY),"resume only a recognised actual state, no repeat purchase"):done();return
		var base=p.duplicate(true);set_mode(false)
		pg.ask(Model.BLOOD,"person");var offer=pg.svc.preview(p,Model.BLOOD,"person")
		if not ck(offer.ok and offer.cost==2 and offer.accepted>0 and pg.ticket>0,"XP preview + source grade two and visible real debit"):done();return
		fail_write=true;pg.pay();fail_write=false
		if not ck(not p.has(Model.KEY) and int(disk().profile.inventory[Model.BLOOD])==4 and p==base,"failed disk write did not consume either stone or allowance"):done();return
		pg.ask(Model.BLOOD,"person");var token=pg.ticket;pg.pay()
		if not ck(int(p.inventory[Model.BLOOD])==2 and p.gold==75 and int(p[Model.KEY].blood)==1 and p.xp==offer.xp and p.level==offer.level,"real payment once with true new XP then reloadable saved ledger"):done();return
		ck(not pg.svc.commit(p,token,pg.here,pg.writer).ok,"old token cannot spend again")
	set_mode(true);var next=pg.svc.preview(p,Model.BLOOD,"person");ck(next.ok and next.remaining==0 and pg.svc.allowance(p).blood==1,"website mode permits only its second allowance, not two fresh ones; do not spend")
	set_mode(false);pg.ask(Model.BLOOD,"person");ck(pg.ticket==0 and pg.output.text.contains("已用完"),"restoring conservative mode does not reset shared real allowance")
	var before=p.duplicate(true);var capped=p.duplicate(true);capped.level=250;set_mode(true)
	ck(pg.svc.preview(capped,Model.BLOOD,"person").get("message","").contains("上限") and before==p,"non-writing capped-role guard; untouched live profile")
	ck(int(disk().profile.inventory[Model.BLOOD])==2 and int(disk().profile[Model.KEY].blood)==1 and int(disk().world.cell[0])==277 and int(disk().world.cell[1])==218,"cold actual inventory, role identity, date and source foot")
	set_mode(false);print("STONE_XP_ACTUAL ",JSON.stringify({"level":p.level,"xp":p.xp,"silver":p.gold,"blood":p.inventory[Model.BLOOD],"count":p[Model.KEY].blood,"day":p[Model.KEY].date,"wins":p.wins}));h.free();done()
