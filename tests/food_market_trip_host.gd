extends SceneTree
const World=preload("res://world/kx_world.gd")
const Win=preload("res://app/food_market_trip_window.gd")
const Guide=preload("res://app/cooking_market_guide.gd")
const Disk=preload("res://app/persistence.gd")
const S="user://slot-01.json"
var p={};var w=World.new();var dialog;var src="";var save_hash="";var saves=0;var fail_write=false;var session_ok=true;var n=0;var errors=[]
func ck(q,msg)->bool:
	n+=1;if not q:errors.append(msg);printerr("FAIL ",msg)
	return q
func done():
	print("FOOD_MARKET_TRIP ",JSON.stringify({"checks":n,"errors":errors,"writes":saves,"silver":p.get("gold"),"source":"authored city ground; actual 5670 charts + earned role"}))
	if is_instance_valid(dialog):dialog.free()
	if is_instance_valid(w):w.free()
	quit(0 if errors.is_empty() else 1)
func disk():return Disk.unpack_slot(Disk.read_json(S).value)
func session()->bool:return session_ok and FileAccess.get_sha256(S)==save_hash
func write(c):
	if fail_write:return {"ok":false}
	var r=Disk.write_json_if_sha(S,Disk.pack_slot(c,w.save_state(),"5670"),save_hash);if r.ok:saves+=1;save_hash=r.sha256
	return r
func offer(id:String):
	dialog=Win.new();dialog.visible=false;root.add_child(dialog);dialog.show_for(w,p,src,id,session,write)
func _initialize():call_deferred("run")
func run():
	if not OS.get_environment("HOME").get_file().begins_with("kx-market-trip-"):quit(3);return
	src=OS.get_cmdline_user_args()[0];p=disk().profile;save_hash=FileAccess.get_sha256(S)
	var paid_recheck="--paid-readback" in OS.get_cmdline_user_args();var before=p.duplicate(true);var initial=disk().world;root.add_child(w);w.size=Vector2(1024,704);w.set_avatar_enabled(false)
	# The old real slot was saved at Qin's warehouse in the earlier component ground. Read it unchanged.
	var home=Vector2i(int(initial.cell[0]),int(initial.cell[1]))
	if not ck(int(p.gold)==(666 if paid_recheck else 916) and p.wins==13 and initial.logical_arrival=="1000" and w.setup(src,"centercity03") and w._install_map("centercity03",home,"1000") and w.save_state().map==initial.map,"genuine 13-victory/916-silver/one-noodle origin, original Qin location restored"):done();return
	initial=w.save_state().duplicate(true)
	offer("0");ck(dialog.plan.phase=="failed" and saves==0,"unknown seller cannot create a visit");dialog.free()
	var guide=Guide.new();guide.visible=false;root.add_child(guide);guide.visit_requested.connect(offer);guide.open_for(src,{"name":"原菜谱食材试选","ingredients":{"4222010":1}})
	var pick=guide.rows.find("6977")
	if not ck(pick>=0,"cooking ingredient chooser locates original Fuzhou seller"):done();return
	guide.merchants.select(pick);guide._detail(pick);guide.travel.pressed.emit()
	if not ck(is_instance_valid(dialog) and dialog.plan.phase=="checking" and saves==0,"guide click requests preview without paying, travelling or saving"):done();return
	for i in 200:
		dialog._process(.02)
		if dialog.plan.phase!="checking":break
	if not ck(dialog.plan.phase=="prepared" and not dialog.go.disabled and dialog.plan.landing!=Vector2i(537,549),"both original table routes + fixture ground audited, safe landing not at till"):done();return
	var stale=FileAccess.open(src.path_join("data/floor.png"),FileAccess.READ);var prior=stale.get_buffer(stale.get_length());stale.close()
	var copy=prior.duplicate();copy[copy.size()-1]^=1;stale=FileAccess.open(src.path_join("data/floor.png"),FileAccess.WRITE);stale.store_buffer(copy);stale.close()
	ck(not dialog.plan.ready_at(w,p),"same-size changed tile prevents departure");stale=FileAccess.open(src.path_join("data/floor.png"),FileAccess.WRITE);stale.store_buffer(prior);stale.close()
	dialog.free();offer("6977");for i in 200:dialog._process(.02)
	var guard=func(_k):return "车上有货，不作辅助移动"
	w.set_auxiliary_move_guard(guard);ck(not dialog.plan.ready_at(w,p),"active cargo movement guard denies even funded visit");w.set_auxiliary_move_guard(Callable())
	fail_write=true;dialog.go.pressed.emit();fail_write=false;await process_frame
	ck(dialog.plan.phase=="prepared" and not dialog.frozen and saves==0 and session(),"failed origin checkpoint leaves world and entire account alone")
	dialog.go.pressed.emit()
	if not ck(dialog.plan.phase=="away" and dialog.frozen and saves==1 and w.save_state()==initial and disk().world.map==initial.map and p==before,"second confirmation freezes real origin, persists only its previous exact safe cell, no charge/no reward"):done();return
	var v=dialog.visitor
	if not ck(v.state().map=="cb-fuzhou" and v.state().known_travel_domain=="" and not v.save_state().has("logical_arrival") and v.market_visitor_domain()=="100101","Fuzhou physical view has branch-local permission, never native logical arrival"):done();return
	ck(not v.use_source_gate() and not v.can_talk_source_quest() and not v.approach_encounter() and not v.jump_to_cell(Vector2i(537,549)) and not v.has_local_encounter(),"no native R gate, story, ordinary battle, jump, or encounter rights")
	ck(not dialog.open_counter() and not dialog.blocked(),"cannot purchase at landing")
	if not ck(dialog.walk_to_shop(),"click to actually walk legal connected cells to exact original till"):done();return
	for i in 120:v._process(.1)
	if not ck(v.state().cell==[537,549] and v.request_source_quest() and dialog.blocked(),"real foot at original Fuzhou 6977 then F opens original rice shop"):done();return
	var counter=dialog.counter
	for i in 200:
		counter._process(.01)
		if counter.audit.phase!="checking":break
	if not ck(counter.live(true) and counter.who.id=="6977","on-site independent source re-audit admits that one shop"):done();return
	ck(not dialog.leave(),"return while checkout open refused")
	counter.select("4222010");counter.ask();session_ok=false;counter.pay();session_ok=true
	ck(saves==1 and p==before,"slot change after quote denies checkout")
	if not paid_recheck:counter.select("4222010");counter.ask();counter.pay()
	if not ck(saves==(1 if paid_recheck else 2) and int(p.gold)==666 and int(p.inventory.get("4222010",0))==1 and int(p.inventory.get("4240040",0))==1 and p.wins==13,"paid 250 once for native wheat, same original role/no fabricated victory"):done();return
	if paid_recheck:ck(preload("res://quests/bamboo_trial/trial.gd").same_data(before,p) and counter.svc.ledger(p).get("n")==1,"existing paid cold record validates without charging twice or creating another wheat")
	var expected=before.duplicate(true);expected.gold=p.gold;expected.inventory=p.inventory;expected[dialog.plan.service.KEY]=p[dialog.plan.service.KEY]
	ck(preload("res://quests/bamboo_trial/trial.gd").same_data(expected,p) and not p.has("market_visitor_domain") and preload("res://quests/bamboo_trial/trial.gd").same_data(disk().world,initial) and disk().world.logical_arrival=="1000","no story/quest/currency/foreign map leakage into save")
	counter.queue_free();await process_frame
	if not ck(dialog.leave(),"return validates original source and actual original foot"):done();return
	await process_frame
	ck(w.process_mode!=Node.PROCESS_MODE_DISABLED and w.save_state()==initial and int(disk().profile.gold)==666 and not is_instance_valid(v),"origin walk restored with exact map, position, prior domain, no second purchase or automatic movement")
	done()
