extends "res://tests/golden_purse_guard.gd"
const Jew=preload("res://app/jewelry_shop_page.gd")
const Gro=preload("res://app/grocery_shop_page.gd")
const Spirits=preload("res://app/spirit_shop_page.gd")
const Bk=preload("res://rules/rule_book.gd")
const Inter=preload("res://app/interaction_policy.gd")
var writes=0;var deny=false;var saved={}
func memory_writer(v):
	writes+=1
	if deny:return {"ok":false}
	saved=v.duplicate(true);return {"ok":true}
func done():print("FAST_VENDOR_GUARD ",JSON.stringify({"checks":count,"errors":errors,"isolated_memory_writes":writes,"live_role_writes":0}));quit(0 if errors.is_empty() else 1)
func right(b,repeated:=false):
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true;b.gui_input.emit(e)
	if repeated:b.gui_input.emit(e)
	e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=false
	# If the card was rebuilt, dispatch the release through the real viewport gate.
	var vp=root;var gate=vp.get_meta(&"kx_bound_slot_right_press") if vp.has_meta(&"kx_bound_slot_right_press") else null
	if is_instance_valid(gate):gate._input(e)
func aim(pg,id):
	var ids=pg.item_ids();var i=ids.find(id)
	if i<0:return null
	pg.page=int(i/15);pg.refresh();return pg.cards.get_node_or_null("SpiritItem"+id)
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-fast-vendor-guard-"):quit(3);return
	var seed=FileAccess.get_sha256(a[1]);var base=Disk.unpack_slot(Disk.read_json(a[1]).value).profile
	root.size=Vector2i(1280,800);var p=base.duplicate(true);var pg=Jew.new();root.add_child(pg);pg.persist_profile=memory_writer
	if not ck(pg.setup(p,a[0]).ok and pg.source_unchanged(),"real ordinary shop and actual source fingerprints"):done();return
	var idA=pg.system.ids[0];var idB="120000";var iB=pg.system.ids.find(idB)
	if not ck(iB>=0 and idA!=idB,"two real different original shelf entries"):done();return
	pg.select_shelf(0);var b=pg.shelf_buttons[iB];var bind=b.binding_snapshot();var detail=b.detail_snapshot();var freeze=p.duplicate(true);var serial=pg.system.serial
	var tip=b._make_custom_tooltip(b.tooltip_text)
	ck(detail.title==pg.system.items[idB].name and detail.rows.size()>=4 and tip!=null and pg.system.serial==serial and pg.system.pending.is_empty() and p==freeze and writes==0,"hover reads actual selected cell facts only, no quote/cancel or wallet changes");tip.free()
	var fee=pg.system.price(idB);right(b,true)
	if not ck(writes==1 and pg.last_bought==idB and pg.chosen==idA and p.gold==freeze.gold-fee and p.inventory.get(idB)==freeze.inventory.get(idB,0)+1 and not pg.confirm.visible and pg.token==0,"A selected, RMB on B buys B exactly once through current slot and real writer"):done();return
	pg.quick_shelf(bind);ck(writes==1,"old binding is stale after refresh")
	var before=p.duplicate(true);var failed=pg.shelf_buttons[iB];deny=true;right(failed);deny=false
	ck(writes==2 and before==p and pg.token==0 and not pg.confirm.visible,"one writer rejection changes no money/inventory, no ghost token")
	pg.buy.pressed.emit();ck(writes==3 and pg.last_bought==idA and p.gold==before.gold-pg.system.price(idA) and not pg.confirm.visible,"explicit left/keyboard purchase button performs ordinary one-action payment")
	before=p.duplicate(true);p.gold=0;var hold=p.duplicate(true);right(pg.shelf_buttons[iB]);ck(writes==3 and p==hold and pg.token==0,"ordinary insufficient funds fails before writer");p.assign(before)
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit opt-in to original one-review path for stale-order tests"):done();return
	pg.begin_buy(idB);var quote_before=pg.system.pending.duplicate(true)
	var hover=pg.shelf_buttons[iB]._make_custom_tooltip(pg.shelf_buttons[iB].tooltip_text);hover.free()
	ck(pg.token!=0 and pg.system.pending==quote_before and p==before,"hover on pending item does not quote or cancel")
	# Valid owned item can move to a different equipped slot while the quote
	# is open. No writer may accept the previous whole-profile context.
	p["equipment_slots"]={"wrist":idB};var changed_slot=p.duplicate(true);pg.pay()
	ck(writes==3 and p==changed_slot and pg.token==0,"changed equipment slot rejects prior ordinary purchase")
	p.assign(before);pg.begin_buy(idB)
	var cfg=FileAccess.open("user://jewelry_shop.local.json",FileAccess.WRITE);cfg.store_string('{"local_price_percent":50}');cfg.close()
	pg.pay();ck(writes==3 and p==before and pg.token==0,"new on-disk price settings invalidate pending old ordinary order")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://jewelry_shop.local.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Inter.LOCAL_FILE))
	pg.refresh();pg.hide();right(pg.shelf_buttons[iB]);ck(writes==3 and p==before,"stale hidden page cannot spend");pg.free();await process_frame
	# Grocery source-lock and capacity cases use independent in-memory copies,
	# never the stored character and never a fabricated persisted receipt.
	p=base.duplicate(true);var gr=Gro.new();root.add_child(gr);gr.persist_profile=memory_writer
	if not ck(gr.setup(p,a[0]).ok and gr.source_unchanged(),"actual original grocery catalog/setup"):done();return
	var locked=gr.system.ids.find("811010");var b0=gr.shelf_buttons[0]
	var snap=p.duplicate(true);right(gr.shelf_buttons[locked]);ck(p==snap and writes==3,"tool forbidden away from original counter: one right action cannot buy")
	p.gold=1000000;p.inventory["1000000"]=gr.system.items["1000000"].stack;snap=p.duplicate(true);right(b0);ck(p==snap and writes==3,"original stack cap cannot be bypassed by quick buy")
	p.inventory.erase("1000000");gr.refresh()
	var gift=gr.system.ids.find("8000022");if gift>=0:ck(gr.shelf_buttons[gift].detail_snapshot().get("title","")!="","rare original stock has truthful detail")
	gr.free();await process_frame
	# Use actual old receipt and source, no profile/coin writes. For +8 and
	# change-between-confirm guards only, clearly isolated memory-only wallet
	# with coherent funds permits inspecting the high-price confirmation.
	p=base.duplicate(true);var book=Bk.new();book.setup();book.load_accessories(a[0]);book.load_quality(a[0]);book.armor.load_local(a[0],book.quality_source.armor_grade);book.load_sockets(a[0]);book.load_durability(a[0]);book.load_additions(a[0])
	var sp=Spirits.new();root.add_child(sp);sp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);sp.setup(p,a[0],book,memory_writer)
	sp.choose_group("500");sp.choose_sub("501")
	b=aim(sp,"2010030")
	if not ck(b!=null and sp.model.goods["2010030"].route=="addition","real spirit category for low-price +1 pack"):done();return
	var oldw=Mall.ledger(p);serial=sp.model.serial;var native_card=b.detail_snapshot();tip=b._make_custom_tooltip(b.tooltip_text)
	ck(native_card.rows.size()>=4 and sp.model.serial==serial and sp.model.pending.is_empty() and Mall.ledger(p)==oldw and writes==3,"premium hover pure and original cost available");tip.free()
	var high=aim(sp,"2010037");if not ck(high!=null,"+8 available in exact original category"):done();return
	right(high);ck(sp.token==0 and Mall.ledger(p)==oldw and writes==3,"insufficient original 5400 cannot be paid by RMB")
	b=aim(sp,"2010030");var oldbind=b.binding_snapshot();right(b,true)
	if not ck(writes==4 and sp.last_bought=="2010030" and Mall.ledger(p).balance==oldw.balance-12 and p.inventory.get("2010030")==1 and sp.token==0 and sp.modal==null,"low-price original +1 real consumer and one actual wallet debit candidate"):done();return
	sp.quick_buy(oldbind);ck(writes==4,"rebuild invalidates stale spirit binding")
	# Isolated memory only: raise funds to allow high-price quote/cancel without
	# earning new currency or touching any slot; never count as paid.
	var ledger=Mall.ledger(p);ledger.earned+=6000;ledger.balance+=6000;p[Mall.KEY]=ledger
	var first=p.duplicate(true);high=aim(sp,"2010037");right(high,true)
	if not ck(sp.token>0 and sp.modal.find_child("ConfirmSpiritBuy",true,false)!=null and writes==4 and p==first and sp.model.pending.id=="2010037","high +8 right gets exactly one explicit confirmation, no spending"):done();return
	var tok=sp.token;var prevbind=sp.cards.get_node_or_null("SpiritItem2010037")
	# Click another visible shelf cell while true +8 is pending; no switch/pay.
	for other in sp.cards.get_children():
		if other!=prevbind and other.has_method("binding_snapshot"):
			right(other);break
	ck(sp.token==tok and sp.model.pending.id=="2010037" and p==first and writes==4,"another right click cannot silently replace or pay a pending expensive quote")
	sp.dismiss();ck(writes==4 and p==first and sp.token==0,"cancel high price has no cost")
	high=aim(sp,"2010037");right(high);tok=sp.token;p.gold+=1;var changed=p.duplicate(true)
	sp.do_buy("2010037",tok);ck(writes==4 and p==changed,"whole-profile CAS prevents stale confirmation")
	p.assign(first);high=aim(sp,"2010037");right(high);sp.turn(1);ck(sp.token==0 and sp.modal==null and p==first and writes==4,"page change invalidates pending old item")
	high=aim(sp,"2010037");right(high);tok=sp.token;deny=true;sp.do_buy("2010037",tok);deny=false
	ck(writes==5 and p==first and sp.token==0,"true expensive quote but denied save preserves all ledger and inventory")
	sp.free();await process_frame
	p=base.duplicate(true);var ar=preload("res://app/armor_shop_page.gd").new();root.add_child(ar);ar.persist_profile=memory_writer
	if not ck(ar.setup(p,a[0]).ok and ar.source_unchanged(),"actual original armor shelf using inherited interaction"):done();return
	var id=str(ar.shelf_ids()[0]);var f=ar.system.price(id);var t=ar.shelf_buttons[0];var ar_detail=t.detail_snapshot();var b4=p.duplicate(true);right(t,true)
	ck(ar_detail.title==ar.system.items[id].name and writes==6 and ar.last_bought==id and p.inventory.get(id)==1 and p.gold==b4.gold-f,"inherited armor tooltip and one-step paid candidate")
	ar.free();await process_frame
	p=base.duplicate(true);var robe=preload("res://app/robe_shop_page.gd").new();root.add_child(robe);robe.persist_profile=memory_writer
	if not ck(robe.setup(p,a[0]).ok and robe.source_unchanged(),"actual original robe catalog using inherited interaction"):done();return
	var school=int(robe.school);robe.select_school(school%6+1);var s0=p.duplicate(true);right(robe.shelf_buttons[0],true)
	ck(robe.school!=school and p==s0 and writes==6 and robe.token==0,"wrong-role clothing cannot be bought via quick interaction")
	robe.free();await process_frame
	# Normal grade-three 98 is not a permanent rare/one-time item. Existing
	# real per-UID inventory gate is sufficient; preserve optional left review.
	p=base.duplicate(true);var pm=Spirits.new();root.add_child(pm);pm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);pm.setup(p,a[0],book,memory_writer);pm.choose_group("500");pm.choose_sub("503")
	var pc=aim(pm,"110013");if not ck(pc!=null and pm.model.goods["110013"].price==98 and pm.model.goods["110013"].route=="premium_gear","real original grade-three 98 shelf"):done();return
	var native_stats=book.quality_source.statline("110013")
	ck(native_stats!="" and pc.detail_snapshot().rows.any(func(x):return x.get("label")=="原属性" and x.get("value")==native_stats) and pm.model.pending.is_empty(),"ordinary spirit equipment real % and fixed native stat line, hover does not query")
	right(pc,true)
	ck(writes==7 and Mall.ledger(p).balance==5 and p.inventory.get("110013")==1 and p.get(Mall.Premium.KEY,{}).get("orders",[]).size()==1 and pm.modal==null and pm.token==0,"ordinary 98 direct right buys one correctly marked physical candidate; no invented lifetime-rare confirmation")
	pm.free();ck(FileAccess.get_sha256(a[1])==seed,"actual earned seed bytes unchanged");done()
