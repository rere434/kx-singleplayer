extends "res://tests/socket_artisan_host.gd"
const Smith=preload("res://game/socket_smith.gd")
func buy_outside(sys,id:String,paid:int,qty:int)->bool:
	var q=sys.quote(p,"buy_fusion_input","",id)
	if not q.ok or int(q.cost)!=paid or int(q.produce)!=qty:return false
	return sys.commit(p,q.token,write).ok
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var orig=args[1]
	var f=Facts.new();f.load_facts(orig);var r=f.records.get("8298",{})
	if not ck(r.get("nickname")=="鲁广智" and r.get("cell")==[211,270] and r.get("approach")==[211,271] and r.get("quest","wrong")=="" and r.get("kind")=="gem_worker" and not r.has("shop") and f.current(true,"gem_worker"),"5670 source name / physical pin / independent adjacent navigation; no invented quest"):done();return
	var seed=Disk.read_json(args[2]);var first=Disk.write_first_slot(SLOT,seed.value);revision=first.sha256;p=Disk.unpack_slot(seed.value).profile
	if not ck(first.ok and p.wins==35 and p.gold==9026 and b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and b.load_additions(base) and b.load_sockets(base),"35-win unmodified QA seed, authentic original equipment catalog"):done();return
	var before=State.record(p,"140030").duplicate(true);var reserve=p.local_paired_jewelry_v1.duplicate(true)
	if not ck(int(before.uid)==7 and before.socket.gem=="8001016" and before.socket.gem2=="8001010","exact two-hole primary ring, existing first/second stones and independent secondary ledger"):done();return
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth"),"small test city, not authentic city terrain"):done();return
	w.add_child(h);h.setup(w,p,base,write,b)
	var normal=Smith.new();normal.setup(base,b.socket_source)
	if not ck(buy_outside(normal,"8001016",240,10) and p.gold==8786 and p.inventory.get("8001016")==10 and writes==1,"ten genuine low agility gems from existing outside procurement; paid 240 actual silver"):done();return
	if not ck(await mark_and_visit("8298",Vector2i(6,4)) and h.chat.disabled and h.current.get("quest","none")=="","O actual verified no-quest marker → walk → F to separate native craft option"):done();return
	h.shop.pressed.emit();var counter=h.page
	if not ck(is_instance_valid(counter) and counter.service=="gem_worker" and counter.option_grid.get_child_count()==3 and counter.art.tex("bg",1)!=null,"native menu contains two job choices plus exit, authentic dialog art"):done();return
	counter.open("quality");counter.open("level")
	if not ck(not is_instance_valid(counter.child),"deny wrong speciality even from a direct request"):done();return
	counter.open("fusion");var pg=counter.child
	if not ck(is_instance_valid(pg) and pg.onsite and not pg.buy_button.is_visible_in_tree() and pg.family_buttons.size()==7 and pg.chrome.tex("choice")!=null,"seven actual native choices, no supplies sold at this station"):done();return
	pg.pick_family("8001016");pg.request("buy_fusion_input")
	if not ck(pg.token==0 and writes==1 and pg.input_id()=="8001016" and pg.fuse_button.text.contains("10"),"cannot ask the stoneworker to sell/auto-provision missing gems"):done();return
	pg.fuse_button.pressed.emit();pg.cancel.pressed.emit()
	if not ck(pg.token==0 and p.inventory.get("8001016")==10 and writes==1,"cancel ten-gem quote, no change"):done();return
	pg.fuse_button.pressed.emit();pg.confirm.pressed.emit()
	if not ck(writes==2 and not p.inventory.has("8001016") and p.inventory.get("8001017")==1 and p.gold==8786,"one genuine 10 low → one native middle, no duplicate / default forge fee zero"):done();return
	var old=pg.persist_profile;pg.back_requested.emit()
	if not ck(not old.call(p).ok and not is_instance_valid(counter.child) and counter.menu.visible,"closing child retires confirmation, native menu remains"):done();return
	h.close()
	if not ck(buy_outside(normal,"8001017",1624,29) and p.gold==7162 and p.inventory.get("8001017")==30,"29 genuinely procured outside + one fused; no thirty fabricated, fee 29×56"):done();return
	if not ck(await mark_and_visit("8298",Vector2i(6,4)),"second verified visit"):done();return
	h.shop.pressed.emit();counter=h.page;counter.open("fusion");pg=counter.child;pg.pick_family("8001016");pg.pick_tier(2);pg.fuse_button.pressed.emit()
	if not ck(pg.token>0 and int(pg.system.pending.quote.consume)==30 and pg.system.pending.quote.material=="8001017" and pg.system.pending.quote.result_item=="8001018","exact original 30→1 identifiers before commitment"):done();return
	pg.confirm.pressed.emit()
	if not ck(writes==4 and p.inventory.get("8001018")==1 and not p.inventory.has("8001017"),"one high agility from own 30 medium; no mixing ranks or IDs"):done();return
	pg.back_requested.emit();counter.open("jewel");pg=counter.child
	if not ck(is_instance_valid(pg) and pg.onsite and not pg.gem_button.is_visible_in_tree() and not pg.open_button.is_visible_in_tree() and not pg.blood_frame.is_visible_in_tree(),"distinct inlay/replacement page; entire drill/weapon/shop UI absent"):done();return
	for op in ["buy_gem","open","open_weapon","fuse"]:pg.request(op)
	if not ck(pg.token==0 and writes==4 and choose_gear(pg,"140030"),"no hidden procurement/drill bypass, real marked ring is selectable"):done();return
	var want=-1
	for i in pg.gem_picker.item_count:
		if pg.gem_picker.get_item_metadata(i)=="8001018":want=i;break
	if not ck(want>=0,"high agility exists in actual item dropdown"):done();return
	pg.gem_picker.select(want);pg.gem_picker.item_selected.emit(want);pg.select_hole(1);pg.request("inlay")
	if not ck(pg.token==0 and writes==4,"normal inlay refuses overwriting existing first gem silently"):done();return
	pg.request("replace")
	if not ck(pg.token>0 and pg.system.pending.quote.get("message","").contains(State.gem_name("8001016")) and pg.system.pending.quote.get("gem","")=="8001018" and int(pg.system.pending.quote.cost)==12 and pg.confirm.text.contains("销毁"),"explicit irreversible old→new; charge and current slot shown"):done();return
	rejected=true;pg.confirm.pressed.emit();rejected=false
	if not ck(writes==4 and p.inventory.get("8001018")==1 and State.record(p,"140030")==before,"failed save does not consume high gem or old setting"):done();return
	pg.request("replace");pg.confirm.pressed.emit();h.close()
	var cold=Disk.unpack_slot(Disk.read_json(SLOT).value);var mark=State.record(cold.profile,"140030")
	if not ck(writes==5 and cold.ok and cold.profile.gold==7150 and not cold.profile.inventory.has("8001018") and not cold.profile.inventory.has("8001016") and int(mark.uid)==7 and mark.socket.gem=="8001018" and mark.socket.gem2==before.socket.gem2 and cold.profile.local_paired_jewelry_v1==reserve,"five real saves: true high stone on same #7; other socket and separate twin untouched; cold gold 7150"):done();return
	print("NATIVE_GEM_RECEIPT ",JSON.stringify({"gold":cold.profile.gold,"writes":writes,"uid":7,"before":before.socket,"after":mark.socket,"remaining_low":0,"remaining_mid":0,"remaining_high":0,"terrain":"fixture"}));done()
