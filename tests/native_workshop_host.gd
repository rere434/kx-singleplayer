extends SceneTree
const Facts=preload("res://world/shop_proof.gd")
const World=preload("res://world/kx_world.gd")
const Merchant=preload("res://world/merchant_host.gd")
const Book=preload("res://rules/rule_book.gd")
const Disk=preload("res://app/persistence.gd")
const State=preload("res://game/addition_state.gd")
const A=preload("res://game/addition_smith.gd")
const Q=preload("res://game/quality_smith.gd")
const SLOT="user://slot-01.json"
var w=World.new();var h=Merchant.new();var b=Book.new();var p={}
var revision="";var writes=0;var history=[];var failures=[];var checks=0;var visit_notes=[];var rejected=false
func ck(a,msg):
	checks+=1
	print("WORKSHOP ",checks," ",msg)
	if not a:failures.append(msg);printerr("FORGE_FAIL ",msg)
	return a
func done():
	if is_instance_valid(w) and not w.is_inside_tree() and is_instance_valid(h):h.free()
	if is_instance_valid(w):w.free()
	print("NATIVE_FORGE ",JSON.stringify({"checks":checks,"failures":failures,"writes":writes,"receipts":history,"fixture_terrain":true}));quit(0 if failures.is_empty() else 1)
func write(c):
	if rejected:return {"ok":false,"message":"隔离测试拒写"}
	var r=Disk.write_json_if_sha(SLOT,Disk.pack_slot(c,w.save_state(),"5670"),revision)
	if r.ok:
		revision=r.sha256;writes+=1;history.append([int(c.gold),int(c.inventory.get("110020",0)),int(c.inventory.get("110021",0))])
	return r
func here(id:String,pt:Vector2i)->bool:
	if not w.navigate_source_quest("1000",id,pt):return false
	for i in 180:w._process(.10)
	return w.request_source_quest() and h.blocked() and h.current.id==id
func choose_gear(pg,id:String):
	var i=pg.ids.find(id)
	if i<0:return false
	pg.page=int(i/40);pg.refresh();pg.pick(i%40);return pg.chosen==id
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args();var base=args[0];var original=args[1]
	var facts=Facts.new();facts.load_facts(original)
	for v in [["10706",[234,263],"3828"],["10705",[226,280],"6740"],["1006",[217,262],"6494"]]:
		var r=facts.records.get(v[0],{});if not ck(r.get("cell")==v[1] and r.get("quest")==v[2] and not r.has("shop"),"original nonshop ID/cell/quest "+v[0]):done();return
	if not ck(facts.records.get("1668",{}).get("kind")=="nimbus_smith" and not facts.records.has("2910"),"socket service distinct; no unrelated repair specialist borrowed"):done();return
	var saved=Disk.read_json(args[2]);var initial=Disk.write_first_slot(SLOT,saved.value);if not ck(initial.ok,"copied earned slot"):done();return
	revision=initial.sha256;p=Disk.unpack_slot(saved.value).profile
	if not ck(p.wins==35 and p.gold==9026 and p.inventory.get("110010",0)==35 and State.record(p,"150030").uid==14,"true unmodified 35-win inventory and old UID"):done();return
	if not ck(b.setup().ok and b.load_accessories(base).ok and b.load_quality(base).ok and b.load_additions(base),"actual original catalog and marker rules loaded"):done();return
	b.load_sockets(base)
	root.add_child(w);w.set_avatar_enabled(false);await process_frame
	if not ck(w.setup(base,"fifth") and w.state().external,"QA terrain walkable; not native city"):done();return
	w.add_child(h);h.setup(w,p,base,write,b);w.source_quest_requested.connect(func(d,i,c):visit_notes.append([d,i,c]))
	# Provision materials through implemented normal procurement/out-of-venue charges; no grants.
	var qprov=Q.new();qprov.setup(b.quality_source,b.socket_source)
	var stone=qprov.quote(p,"buy");if not ck(stone.ok and qprov.commit(p,stone.token,write).ok and p.gold==8972,"outside blacksmith: 54 genuinely paid, white stone available"):done();return
	var aprov=A.new();aprov.setup(base,b.addition_source);var bp=aprov.quote(p,"buy")
	if not ck(bp.ok and aprov.commit(p,bp.token,write).ok and p.gold==8928,"outside blacksmith: grade1 package paid 44"):done();return
	var unpack=aprov.quote(p,"open");if not ck(unpack.ok and aprov.commit(p,unpack.token,write).ok,"outside blacksmith: one legit rock unpacked"):done();return
	if not ck(here("10706",Vector2i(5,2)),"reached level smith"):done();return
	h.chat.pressed.emit()
	if not ck(visit_notes==[["1000","10706",Vector2i(5,2)]] and writes==3 and h.offer(),"quest still independent"):done();return
	h.shop.pressed.emit();var shop=h.page
	if not ck(shop.art.tex("bg",1)!=null and shop.art.tex("choice")!=null and shop.option_grid.columns==2 and not shop.option_grid.get_node("exchange").disabled,"native dialog skin and choice art, proven exchange offered"):done();return
	shop.open("quality");if not ck(shop.child==null and h.blocked(),"wrong specialist does not route"):done();return
	shop.open("level");var pg=shop.child
	if not ck(is_instance_valid(pg) and pg.onsite and not pg.buy_stone.visible and pg.system.target("110010")=="110020","level preview only with exact route"):done();return
	pg.begin_stone();if not ck(pg.token==0 and writes==3,"not a stone vendor from direct call"):done();return
	var index=pg.ids.find("110010");pg.select_slot(index);pg.begin();var fee=pg.system.pending.get("fee",0)
	if not ck(pg.confirm.visible and fee>0 and p.gold==8928,"true low-tier quote before wage"):done();return
	rejected=true;pg.confirm.pressed.emit();rejected=false
	if not ck(writes==3 and p.gold==8928 and p.inventory.get("110010")==35,"write rejection leaves earned item and money"):done();return
	pg.begin();pg.confirm.pressed.emit()
	if not ck(writes==4 and p.gold==8928-fee and p.inventory.get("110010")==34 and p.inventory.get("110020")==1,"one actual native upgrade "+pg.status.text):done();return
	var old=pg.persist_profile;pg.close();if not ck(not old.call(p).ok and shop.menu.visible and shop.child==null,"invalidated former service at same smith"):done();return
	shop.open("lower");pg=shop.child
	if not ck(is_instance_valid(pg) and pg.onsite and not pg.buy.is_visible_in_tree() and pg.system.routes.has("110020"),"correct downgrade routes, no onsite VIP vendor"):done();return
	pg.start("buy");pg.choose("110020");pg.start("lower")
	if not ck(pg.token==0 and writes==4 and not p.inventory.has("8003060"),"no five-color stone, no upgrade reversal or debit"):done();return
	h.close()
	if not ck(here("10705",Vector2i(6,5)),"reached quality specialist"):done();return
	h.shop.pressed.emit();shop=h.page;shop.open("quality");pg=shop.child
	if not ck(is_instance_valid(pg) and pg.onsite and not pg.buy_btn.visible,"original quality page without purchase"):done();return
	pg.request("buy");if not ck(pg.token==0,"explicitly disallow material procurement"):done();return
	pg.select_item("110020");pg.mend_btn.pressed.emit();var m=pg.system.pending
	if not ck(pg.confirm.visible and m.get("dest")=="110021","exact same-level next quality before paying: "+pg.status.text):done();return
	pg.confirm.pressed.emit()
	if not ck(writes==5 and not p.inventory.has("110020") and p.inventory.get("110021")==1 and not p.inventory.has("8003013"),"one white stone only, original 110020→110021 "+pg.status.text):done();return
	h.close()
	if not ck(here("1006",Vector2i(7,5)),"reached addition specialist"):done();return
	h.shop.pressed.emit();shop=h.page;shop.open("addition");pg=shop.child
	if not ck(is_instance_valid(pg) and pg.onsite and not pg.buy_button.visible and not pg.open_button.visible,"addition desk is not a package seller/unpacker"):done();return
	pg.request("open");pg.request("buy");if not ck(pg.token==0 and choose_gear(pg,"110021"),"no procurement, exact earned item selectable"):done();return
	pg.add_button.pressed.emit();if not ck(pg.confirm.visible,"original addition quoted "+pg.status.text):done();return
	pg.confirm.pressed.emit();var piece=State.record(p,"110021")
	if not ck(writes==6 and int(piece.get("uid",0))>0 and int(piece.get("rank",-1))==1 and State.record(p,"150030").uid==14,"stone consumed, actual item gets its own +1 UID: "+pg.status.text):done();return
	pg.back_requested.emit();shop.open("high_add");pg=shop.child
	if not ck(is_instance_valid(pg) and pg.onsite and pg.system.source.current() and writes==6,"real high addition opens without consuming donor"):done();return
	h.close();var cold=Disk.unpack_slot(Disk.read_json(SLOT).value)
	if not ck(cold.ok and int(cold.profile.gold)==8928-fee and State.record(cold.profile,"110021").uid==piece.uid and State.record(cold.profile,"150030").uid==14 and w.state().cell==[7,5],"cold slot carries new UID and original ID; character stays in place"):done();return
	done()
