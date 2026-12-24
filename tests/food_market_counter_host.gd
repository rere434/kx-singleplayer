extends SceneTree
const W=preload("res://world/kx_world.gd")
const M=preload("res://world/merchant_host.gd")
const Sell=preload("res://game/cooking_market_sale.gd")
const D=preload("res://app/persistence.gd")
const S="user://slot-01.json"
var p={};var w=W.new();var m=M.new()
var rev="";var saves=0;var fail=false;var n=0;var errors=[]
func ck(x,msg)->bool:
	n+=1;if not x:errors.append(msg);printerr("FAIL ",msg)
	return x
func finish():
	print("FOOD_MARKET_COUNTER ",JSON.stringify({"checks":n,"errors":errors,"writes":saves,"balance":p.get("gold"),"terrain":"authored isolated QA; original 5670 coordinate + shelf + item price"}))
	if is_instance_valid(w):w.free()
	if is_instance_valid(m):m.free()
	quit(0 if errors.is_empty() else 1)
func save(c):
	if fail:return {"ok":false}
	var a=D.write_json_if_sha(S,D.pack_slot(c,w.save_state(),"5670"),rev);if a.ok:rev=a.sha256;saves+=1
	return a
func cold():return D.unpack_slot(D.read_json(S).value).profile
func _initialize():call_deferred("run")
func run():
	if not OS.get_environment("HOME").get_file().begins_with("kx-market-fuzhou-"):quit(3);return
	var base=OS.get_cmdline_user_args()[0];p=cold();rev=FileAccess.get_sha256(S);var before=p.duplicate(true)
	root.add_child(w);w.size=Vector2(1050,700);w.set_avatar_enabled(false);await process_frame
	if not ck(p.gold==916 and p.wins==13 and p.inventory.get("4240040")==1 and not p.inventory.has("4222010") and w.setup(base,"cb-fuzhou"),"genuine earned noodle checkpoint; test-only ground installed"):finish();return
	w.add_child(m);m.setup(w,p,base,save)
	if not ck(w._install_map("cb-fuzhou",Vector2i(537,549),"100102") and not m.offer() and not is_instance_valid(m.counter),"same physical location with wrong logical domain cannot open a market"):finish();return
	if not ck(w._install_map("cb-fuzhou",Vector2i(534,547),"100101") and not m.offer() and w.move_to_cell(Vector2i(537,549)) and not m.offer(),"correct town but walking/far from counter refuses payment"):finish();return
	for i in 120:w._process(.1)
	if not ck(w.state().cell==[537,549] and w.request_source_quest() and is_instance_valid(m.counter),"real movement to original Fuzhou marker → F → original food merchant popup"):finish();return
	var win=m.counter
	for i in 90:
		if win.audit.phase!="checking":break
		win._process(.1)
	if not ck(win.live(true) and win.who.id=="6977" and win.who.domain=="100101" and win.grid.get_child_count()==2 and win.grid.get_child(0).text=="小麦" and win.grid.get_child(1).text=="稻米","two real shelf goods and strictly verified test terrain, no wheat shortcut from cooking"):finish();return
	var service=m.native_food;var old_gold=p.gold;var oldhash=rev
	ck(not service.estimate(p,"6977","4240020").ok and not service.quote(p,"6977","4222010",func():return false).ok,"rice counter does not sell flour or allow a remote purchase")
	win.grid.get_child(0).pressed.emit();win.action.pressed.emit();var oldticket=win.ticket;win.abort.pressed.emit()
	ck(oldticket>0 and not service.commit(p,oldticket,win.live,save).ok and p==before and saves==0,"cancelled paid quote cannot be replayed")
	win.ask();fail=true;win.approve.pressed.emit();fail=false
	ck(p==before and rev==oldhash and saves==0,"failed writer leaves currency, ingredients and receipt unchanged")
	win.ask();var opt=FileAccess.open(Sell.LOCAL,FileAccess.WRITE);opt.store_string('{"price_divisor":100}');opt.close();win.pay()
	ck(p==before and saves==0 and service.estimate(p,"6977","4222010").get("price")==3,"stale quote rejects changed prices; isolated divisor 100 gives 3, not free")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sell.LOCAL))
	win.select("4222010");win.ask();var finaltoken=win.ticket;win.approve.pressed.emit()
	var j=cold()
	if not ck(saves==1 and int(j.gold)==666 and j.wins==13 and int(j.inventory.get("4222010",0))==1 and j.inventory.get("4240040")==before.inventory.get("4240040") and j.inventory.get("4135103")==before.inventory.get("4135103"),"paid original wheat 250, exactly one received; genuine noodle and herb untouched"):finish();return
	var state=service.ledger(j)
	if not ck(int(state.get("n",0))==1 and int(state.paid)==250 and int(state.last.before)==916 and int(state.last.after)==666 and state.last.shop=="6977" and state.last.item=="4222010","cold per-character receipt bound to exact shelf, native item & location"):finish();return
	ck(not service.commit(p,finaltoken,win.live,save).ok and saves==1,"once-only receipt")
	var q=j.duplicate(true);q[Sell.KEY].last.shop="6989";ck(service.ledger(q).is_empty(),"cannot substitute a different original fruit/dessert seller in a paid record")
	m.close();await process_frame;ck(not m.blocked() and w.state().cell==[537,549] and p.gold==old_gold-250,"close back to same world foot and unchanged map");finish()
