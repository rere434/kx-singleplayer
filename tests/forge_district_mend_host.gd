extends "res://tests/forge_district_host.gd"
const State=preload("res://game/addition_state.gd")
func run():
	if not OS.get_environment("HOME").get_file().begins_with("kx-forge-mend-"):quit(3);return
	src=OS.get_cmdline_user_args()[0];p=disk().profile;save_hash=FileAccess.get_sha256(S);var origin=disk().world;var old=p.duplicate(true);var id="161004";var oldpiece=State.record(p,id)
	if not ck(p.wins==28 and p.gold==725 and origin.logical_arrival=="1000" and int(origin.cell[0])==301 and int(origin.cell[1])==266 and oldpiece.uid==9 and oldpiece.wear==20 and p.inventory.get(id)==1,"genuine Qin-saved owner, actual worn belt UID9, no minted duplicate"):done();return
	root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	if not ck(w.setup(src,"centercity03") and w._install_map("centercity03",Vector2i(301,266),"1000"),"existing physical source city and original logical domain component"):done();return
	h=Merchant.new();root.add_child(h);h.setup(w,p,src,write)
	if not ck(goto(at) and w.request_source_quest() and h.current.id=="2910","walk from warehouse and talk to original Smith Lu"):done();return
	h.shop.pressed.emit();var pg=h.page
	if not ck(is_instance_valid(pg) and pg.system.loaded,"on-site shop and real local source"):done();return
	pg._enter_ordinary_repair();var rp=pg.repair_view
	if not ck(is_instance_valid(rp) and rp.ordinary_shop and rp.counter_name=="鲁师傅","ordinary-repair service stays with Lu"):done();return
	var i=rp.ids.find(id)
	if not ck(i>=0,"inventory contains real source wear item: "+str(rp.ids)):done();return
	rp.page=int(i/40);rp.refresh();rp.cells[i%40].pressed.emit()
	if not ck(rp.chosen==id and not rp.normal_button.disabled,"selected real wear candidate "+rp.normal_button.tooltip_text):done();return
	rp.request("special");ck(rp.token==0 and saves==0,"no special repair at this counter")
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review old quote test"):done();return
	rp.normal_button.pressed.emit();ck(rp.token>0 and rp.system.pending.quote.cost==2 and p==old,"existing true two-silver quote, no charge before confirmation")
	fail_write=true;rp.accept();fail_write=false;ck(saves==0 and p==old and disk().profile.gold==725,"save failure atomic: no repair, money or item lost")
	rp.discard();rp.normal_button.pressed.emit();rp.accept()
	var now=State.record(p,id);var expected=oldpiece.duplicate(true);expected.wear=0
	if not ck(saves==1 and p.gold==723 and preload("res://quests/bamboo_trial/trial.gd").same_data(now,expected) and now.uid==9 and p.inventory==old.inventory and State.record(disk().profile,id).wear==0,"charge two silver once, same independent UID with wear20→0 and all other fields retained; cold read"):done();return
	ck(rp.normal_button.disabled and p.get("local_personal_item_depot_v1")==old.get("local_personal_item_depot_v1") and p.equipment_slots==old.equipment_slots,"no second repair, warehouse custody/slots untouched")
	rp.close();ck(is_same(h.page,pg) and w.state().cell==[224,269],"returns to same original on-site shop")
	h.close();h.free();done()
