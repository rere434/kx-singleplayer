extends "res://tests/forge_district_host.gd"
const T=preload("res://game/production_tools.gd")
const OPT="user://grocery_shop.local.json"
func run():
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-shop0-tools-") or not ProjectSettings.globalize_path(S).begins_with(home+"/"):quit(3);return
	src=OS.get_cmdline_user_args()[0];p=disk().profile;save_hash=FileAccess.get_sha256(S)
	var prev=p.duplicate(true);var pos=disk().world;var foot=Vector2i(350,165)
	if not ck(p.wins==13 and p.gold==666 and pos.logical_arrival=="1000" and pos.cell[0]==301 and pos.cell[1]==266 and not p.has(T.KEY) and not FileAccess.file_exists(OPT),"real prior 13 wins and earned 666 silver; no tool/QA price override"):done();return
	root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(w.setup(src,"centercity03") and w._install_map("centercity03",Vector2i(pos.cell[0],pos.cell[1]),"1000"),"stand-in terrain with exact 5670 logical source/registered original NPC"):done();return
	h=Merchant.new();root.add_child(h);h.setup(w,p,src,write)
	if not ck(goto(foot) and w.request_source_quest() and str(h.current.get("id"))=="1" and h.current.nickname=="老贾","walk→F at original 350,165; not old 413,104"):done();return
	h.shop.pressed.emit();var pg=h.page
	if not ck(is_instance_valid(pg) and pg.system.ids.size()==16 and pg.shelf_buttons.size()==20 and pg.system.tool_site.is_valid() and pg.system.tool_site.call(),"original 5×4 shelf, all 16 stock IDs, native visit guard"):done();return
	pg.select_shelf(13);pg.preview()
	if not ck(pg.chosen=="811020" and pg.token==0 and pg.system.quote(p,"811020").code=="funds" and pg.system.price("811020")==1000 and p==prev,"original 1000 refused; no stat/money/tool awarded"):done();return
	pg.select_shelf(12);pg.preview();var first=pg.token
	if not ck(pg.chosen=="811010" and first>0 and pg.system.price(pg.chosen)==500,"native iron pick real 500 quote"):done();return
	fail_write=true;pg.pay();fail_write=false
	if not ck(p==prev and disk().profile==prev and saves==0,"failed write keeps unique tool and money unchanged"):done();return
	pg.preview();pg.pay()
	if not ck(saves==1 and disk().profile.gold==166 and p.inventory.get("811010")==1 and not pg.system.quote(p,"811020").ok,"full actual price paid once, held family blocks replacement"):done();return
	var first_d=pg.system.production.state(p).families["811"]
	ck(first_d.origin=="shop0" and first_d.uid.length()==64 and first_d.steps[0].fee==500 and first_d.steps[0].div==1,"paid first-purchase UID joins existing production ledger")
	var old_writer=pg.persist_profile;h.close();ck(not old_writer.call(p).ok and saves==1,"leaving original stall retires old writer")
	var f=FileAccess.open(OPT,FileAccess.WRITE);f.store_string('{"production_price_divisor":100}');f.close()
	if not ck(w.request_source_quest() and h.current.id=="1","second actual visit, same merchant—not remote inventory"):done();return
	h.shop.pressed.emit();pg=h.page;pg.select_shelf(15);pg.preview()
	if not ck(pg.chosen=="812020" and pg.token>0 and pg.system.price("812020")==10 and pg.system.items["812020"].profession_req==2,"original higher axe at explicit test divisor, no job required to possess"):done();return
	var prior=p.duplicate(true);var t=pg.token;pg.pay()
	if not ck(saves==2 and disk().profile.gold==156 and p.inventory.get("812020")==1 and not p.inventory.has("812010") and not pg.system.commit(p,t,pg.persist_profile).ok,"10→one higher axe no base model or repeat checkout"):done();return
	var final=pg.system.production.state(disk().profile);var second=final.families["812"]
	ck(final.families["811"].uid==first_d.uid and second.uid!=first_d.uid and second.steps[0].div==100 and second.steps[0].fee==10,"stable distinct UIDs across two purchases")
	ck(not pg.system.quote(p,"812010").ok and pg.system.items["812020"].effect==115 and disk().profile.get("local_harvest_profession_v1",{})==prev.get("local_harvest_profession_v1",{}),"ownership adds no fake training, equipment effect remains original 115")
	h.close();h.free();done()
