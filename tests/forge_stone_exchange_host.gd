extends "res://tests/native_workshop_host.gd"
const Supply=preload("res://game/equipment_attach_smith.gd")
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var original=args[1]
	var facts=Facts.new();facts.load_facts(original);var npc=facts.records.get("10706",{})
	if not ck(npc.get("cell")==[234,263] and npc.get("quest")=="3828" and npc.get("kind")=="level_smith","5670 original Tong marker and quest route"):done();return
	var saved=Disk.read_json(args[2]);var initial=Disk.write_first_slot(SLOT,saved.value)
	if not ck(initial.ok,"isolated copy of earned slot"):done();return
	revision=initial.sha256;p=Disk.unpack_slot(saved.value).profile
	if not ck(p.wins==35 and p.gold==9026 and not p.inventory.has("8003000") and not p.inventory.has("8003003") and State.record(p,"150030").uid==14,"actual old wallet, no input or output gifts"):done();return
	if not ck(b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and b.load_additions(base),"actual catalog and marker rules"):done();return
	b.load_sockets(base);b.load_durability(base)
	var supplier=Supply.new()
	if not ck(supplier.setup(base,b),"actual procurement and shared wallet ready: "+str(b.attach_source.error)):done();return
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth") and w.state().external,"test terrain only; native city not claimed"):done();return
	w.add_child(h);h.setup(w,p,base,write,b)
	if not ck(here("10706",Vector2i(5,2)),"actual movement and physical venue dialog"):done();return
	h.shop.pressed.emit();var shop=h.page
	if not ck(is_instance_valid(shop) and shop.option_grid.columns==2 and not shop.option_grid.get_node("exchange").disabled,"exchange is present at correct specialist"):done();return
	shop.open("exchange");var x=shop.child;var plain=Supply.BASIC;var strong=Supply.ADVANCED
	if not ck(is_instance_valid(x) and x.ask.disabled and x.art.tex("bg",1)!=null and x.art.tex("choice")!=null and writes==0,"native background and option glyph; insufficiency locks before charge"):done();return
	# Procurement is a separate local inventory service; the specialist does NOT sell the inputs.
	for i in 5:
		var q=supplier.quote(p,"buy")
		if not ck(q.ok and q.cost==12 and supplier.commit(p,q.token,write).ok,"legitimate ordinary stone "+str(i+1)+" costs 12 local silver"):done();return
		if i==3:
			x.refresh();x.offer()
			if not ck(x.ask.disabled and x.token==0 and writes==4 and p.gold==8978,"four actual stones cannot be used"):done();return
	x.refresh();x.ask.pressed.emit()
	if not ck(x.token>0 and x.confirm.visible and x.system.pending.q.cost==5 and x.system.pending.q.output==1 and writes==5 and p.gold==8966,"5 input / 1 output from Help11; preview no debit"):done();return
	x.cancel.pressed.emit()
	if not ck(x.token==0 and p.inventory[plain]==5 and writes==5,"cancel retained every material"):done();return
	x.ask.pressed.emit();var failed_token=x.token;rejected=true;x.confirm.pressed.emit();rejected=false
	if not ck(not x.system.commit(p,failed_token,write).ok and p.inventory[plain]==5 and not p.inventory.has(strong) and writes==5,"failed save is atomic and cannot be replayed"):done();return
	x.ask.pressed.emit();var paid_token=x.token;x.confirm.pressed.emit()
	var cold=Disk.unpack_slot(Disk.read_json(SLOT).value).profile
	if not ck(writes==6 and cold.gold==8966 and not cold.inventory.has(plain) and Supply.material_qty(cold,State.inspect(cold),plain)==0 and cold.inventory.get(strong)==1 and Supply.material_qty(cold,State.inspect(cold),strong)==1 and cold.wins==35,"5 gone, exactly 1 receipted shared strengthened stone; old wallet unchanged"):done();return
	if not ck(not x.system.commit(p,paid_token,write).ok and x.ask.disabled and writes==6 and State.record(p,"150030").uid==14,"no replay, no duplicate, unrelated UID intact"):done();return
	var old_writer=x.persist_profile;x.back_requested.emit()
	if not ck(not old_writer.call(p).ok and shop.child==null,"old exchange page no longer has authority"):done();return
	shop.open("level");var pg=shop.child;var id="121030";var mark=State.record(p,id).duplicate(true)
	var i=pg.ids.find(id);if not ck(i>=0 and mark.is_empty() and pg.system.needs_stone(id) and State.record(p,"121071").uid==2,"separate full unmarked wrist 55→75, not the owned terminal 125 wrist"):done();return
	pg.page=int(i/40.0);pg.refresh();pg.select_slot(i%40);pg.begin()
	var t=pg.system.target(id);if not ck(t!="" and pg.token>0 and pg.confirm.visible and not pg.regular,"the actual reinforced material qualifies as a guaranteed payment: "+pg.status.text):done();return
	pg.confirm.pressed.emit();cold=Disk.unpack_slot(Disk.read_json(SLOT).value).profile
	if not ck(writes==7 and cold.gold==8966 and not cold.inventory.has(strong) and Supply.material_qty(cold,State.inspect(cold),strong)==0 and not cold.inventory.has(id) and cold.inventory.get(t)==1 and State.record(cold,t)==mark and State.record(cold,"150030").uid==14 and State.record(cold,"121071").uid==2,"real single consumption into native grade route and unrelated terminal wrist UID2 preserved: "+pg.status.text):done();return
	print("FIVE_STONE_RECEIPT ",JSON.stringify({"recipe":[plain,5,strong,1],"from":id,"to":t,"other_wrist_uid":2,"writes":writes,"starting_silver":9026,"ending_silver":cold.gold,"wins":cold.wins}))
	done()
