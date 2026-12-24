extends SceneTree
## Genuine 5670 tables and real ancient-cave ground only. Newdesert is
## expressly AUTHOR checker terrain. Genuine historic player file read-only.
## Controlled candidate writers, no actual player rewards or route write.
const C=preload("res://quests/bulk_native/catalog.gd")
const K=preload("res://quests/bulk_native/contract.gd")
const D=preload("res://quests/bulk_native/reviewed_dragon_gate.gd")
const Route=preload("res://quests/local_routes/dragon_gate_story_link.gd")
const W=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
const UI=preload("res://quests/bulk_native/panel.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
class App extends Node:
	var world_view
	var source=""
	var supplement=""
	var profile={}
	var SLOT=""
	var screen="world"
	var training=false
	var block_save=false
	var journey
	var notice=""
	func _init():journey=self
	func can_enter(id):return world_view._available.has(id)
	func select_world_map(id):return world_view.switch_map(id)
	func tell(t):notice=t
	func _wild_slot_current():return true # controlled candidate host only
class Journal extends Node:
	var world
	var skin=preload("res://app/quest_journal_skin.gd").new()
	var story_level_step=100
	var depot_writer:Callable
var a
var w
var j
var ui
var calls=0
var route_calls=0
var allow_route=false
var allow_task=true
var landing={}
var n=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,s:String)->bool:
	n+=1;print("DRAGON_GATE_",("OK " if ok else "FAIL "),s)
	if not ok:errors.append(s)
	return ok
func done():
	if is_instance_valid(a):a.free()
	print("DRAGON_GATE_CHAIN_GUARD ",JSON.stringify({"checks":n,"errors":errors,"route_candidate_calls":route_calls,"task_candidate_calls":calls,"genuine_player_writes":0,"terrain":"real original ancient cave; AUTHOR checker for missing Dragon Gate"}))
	quit(0 if errors.is_empty() else 1)
func writer(_p:Dictionary)->Dictionary:calls+=1;return {"ok":allow_task}
func route_writer(dest:Dictionary)->Dictionary:
	route_calls+=1
	if allow_route:landing=dest.duplicate(true)
	return {"ok":allow_route}
func wait_read()->bool:
	var end=Time.get_ticks_msec()+90000
	while ui.busy!="" and Time.get_ticks_msec()<end:await process_frame
	return ui.busy=="" and ui.catalog!=null and ui.catalog.ready
func wait_route(h)->bool:
	var end=Time.get_ticks_msec()+120000
	while h.worker!=null and Time.get_ticks_msec()<end:await process_frame
	return h.worker==null and h.plan!=null and h.plan.ready
func walk()->bool:
	for i in 18000:
		if w.state().steps_left==0:return true
		w._process(.085)
	return false
func verify(id:String)->bool:
	ui.search.text=id;ui.populate()
	for i in ui.list.item_count:
		if str(ui.list.get_item_metadata(i))!=id:continue
		ui.list.select(i);ui.choose(i);ui.prepare_btn.pressed.emit()
		return await wait_read() and ui.rules.verified_rows.has(id)
	return false
func npc()->bool:
	ui.refresh();if ui.go.disabled:return false
	ui.go.pressed.emit()
	return ui.routed!="" and walk() and w.request_source_quest() and ui.win.visible and not ui.act.disabled
func field()->bool:
	ui.refresh();if ui.go.disabled:return false
	ui.go.pressed.emit();if not walk():return false
	ui.open();ui.refresh()
	return ui.win.visible and not ui.act.disabled and ui.rules.status(a.profile,ui.selected).action=="field"
func record(id:String)->Dictionary:return K.ledger(a.profile).get("records",{}).get(id,{})
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=4 or not OS.get_environment("HOME").get_file().begins_with("kx-bulk-proof-"):quit(3);return
	var before=FileAccess.get_sha256(args[2]);var high_hash=FileAccess.get_sha256(args[3])
	var old=Disk.unpack_slot(Disk.read_json(args[2]).value).profile
	var high=Disk.unpack_slot(Disk.read_json(args[3]).value).profile
	var actual=C.new()
	if not ck(actual.prepare(args[0]) and actual.summary.metadata_ready==26 and actual.summary.reviewed_rows==12 and actual.summary.reviewed_ready==0,"true source strict old26, reviewed12 default locked"):print(actual.summary,actual.why);done();return
	var cloud=Route.new()
	if not ck(not cloud.prepare(args[0],"",true) and cloud.missing==["map/map/newdesert.dmap"],"true source ancient cave present, only Dragon Gate original map absent"):print(cloud.why);done();return
	var cfg={"allow_auto16_manual":true,"allow_closed_root_manual":true,"local_task_satchel":true,"reviewed_cemetery":true}
	ck(Disk.write_json(C.LOCAL,cfg).ok,"isolated previous four opt-ins")
	var prior=C.new();ck(prior.prepare(args[0]) and prior.summary.metadata_ready==118 and prior.summary.reviewed_ready==8,"previous M107 explicit 118 unchanged; Dragon Gate separately default locked")
	a=App.new();root.add_child(a);a.source=args[1];a.profile=old.duplicate(true);a.SLOT=args[2]
	w=W.new();w.size=Vector2(900,570);w.set_avatar_enabled(false);a.add_child(w);a.world_view=w
	if not ck(w.setup(args[1],"5topure05-01") and w.state().tile_present==240 and w.state().tile_references==240 and Route.domain(w.state())=="10089","actual original ancient cave floor240/240 unique logical domain"):done();return
	var rd=preload("res://world/source_reader.gd").new();rd.open(args[0]);ck(FileAccess.get_sha256(rd.locate("map/map/5topure05-01.dmap"))==w._loaded_dmap,"real cave source digest equals original cloud sample")
	w.set_travel_persist(route_writer);w.set_travel_gate(func(_id):return true)
	j=Journal.new();j.world=w;j.depot_writer=writer;w.add_child(j)
	ui=UI.new();j.add_child(ui);ui.setup(j,a)
	w.source_quest_requested.connect(func(dom,id,c):ui.from_here(dom,id,c));ui.open()
	if not await wait_read():done();return
	ui.enable_btn.pressed.emit()
	if not ck(await wait_read() and ui.catalog.summary.metadata_ready==122 and ui.catalog.summary.reviewed_ready==12 and D.IDS.all(func(id):return ui.catalog.rows[id].blocked.is_empty()),"actual one-click five explicit options; new four ready metadata"):print(ui.catalog.summary,ui.catalog.rows.get("6556"));done();return
	var host=ui.dragon_link;host.open();await process_frame
	if not ck(host.pane.visible and not host.opt.button_pressed and host.go.disabled,"actual shared modal Dragon Gate separate option default off"):done();return
	host.opt.button_pressed=true
	if not ck(Route.config().enabled and not host.go.disabled,"actual explicit enable route only"):done();return
	host.go.pressed.emit()
	if not ck(await wait_route(host),"actual shared host asynchronous real cave + AUTHOR Dragon Gate dual preflight"):print(host.msg);done();return
	ck(host.plan.actor_ok(high,w) and high.level>86,"route itself has no invented global upper-level quest gate")
	# Deliberately wrong instance control before legitimate actual outbound
	# travel. Return to true unique cave via ordinary physical selection.
	var d=host.plan.plan.maps["2080"];var pos=d.terrain.start
	ck(w._install_map("newdesert",pos,"11321",d.terrain.raw,Callable(),d.terrain.reader) and Route.domain(w.state())=="" and not host.plan.walk(w,a.profile).ok,"wrong physical-same 11321 can't use 2080 route")
	if not w.switch_map("5topure05-01"):ck(false,"return unique actual cave");done();return
	ui.open();host.open();host.go.pressed.emit()
	if not ck(walk() and host.plan.world_ok(w,"10089",true),"actual walked real ancient cave to exact local station"):done();return
	ui.open();host.open();host.go.pressed.emit()
	if not ck(not host.confirm.disabled and host.ticket.to=="2080","actual explicit outbound quote exact original logical target"):print(host.msg);done();return
	host.confirm.pressed.emit()
	ck(route_calls==1 and Route.domain(w.state())=="10089","controlled rejected same slot route CAS retains old original cave")
	allow_route=true;host.go.pressed.emit();host.confirm.pressed.emit()
	if not ck(route_calls==2 and Route.domain(w.state())=="2080" and landing.logical_arrival=="2080","explicit controlled same-slot dialogue authenticates 2080 only, not original R"):print(host.msg);done();return
	ck(Compare.same_data(a.profile,old),"route no player asset changes")
	ui.open()
	# Both actual chains qualify by their own original level ranges. No task
	# prerequisite is synthesized; actual earlier F/confirm creates rows.
	var expected_gold=0
	for chain in D.CHAINS:
		var prev=""
		for id in chain:
			if not await verify(id):ck(false,"source verified "+id);done();return
			var prior_rec=K.ledger(a.profile).records.get(prev,{})
			if not npc():ck(false,"actual original start F "+id);done();return
			var start_calls=calls;ui.act.pressed.emit();var r=record(id)
			if not ck(calls==start_calls+1 and r.get("phase")==1 and (prev=="" or r.prior_proof==prior_rec.receipt),"actual candidate accept and exact prior "+id):print(ui.message);done();return
			if id=="6556":
				ck(r.bag.is_empty() and not ui.rules.contact_field(a.profile,w,id),"no barrel before actual point")
				if not field():ck(false,"actual original wine barrel walking");done();return
				var untouched=a.profile.duplicate(true);allow_task=false;start_calls=calls;ui.act.pressed.emit()
				ck(calls==start_calls+1 and Compare.same_data(a.profile,untouched),"controlled rejected actual point keeps original old profile")
				allow_task=true;start_calls=calls;ui.act.pressed.emit();r=record(id)
				if not ck(calls==start_calls+1 and r.bag=={"2011305":1} and r.extra.done.has("2011305"),"actual explicit original point grants one unique bucket token #2011305"):done();return
				start_calls=calls;ui.act.pressed.emit();ck(calls==start_calls,"repeat point no award")
			elif id in ["6557","6579","6580"]:
				var item=D.ITEMS[id][0];ck(r.kind=="handoff" and r.extra.variant=="source_handoff" and r.bag=={item:1} and Compare.same_data(a.profile.inventory,old.inventory),"actual NPC source item "+item+" isolated; no ordinary inventory")
			if not npc():ck(false,"actual finish F "+id);done();return
			start_calls=calls;ui.act.pressed.emit();r=record(id)
			if not ck(calls==start_calls+1 and r.phase==2 and r.bag.is_empty(),"actual once signed "+id):print(ui.message);done();return
			expected_gold+=int(r.silver);start_calls=calls;ui.act.pressed.emit();ck(calls==start_calls,"old signed source no repeat "+id);prev=id
	var cold=JSON.parse_string(JSON.stringify(a.profile))
	ck(K.ledger(cold).records.size()==7 and Compare.same_data(cold.inventory,old.inventory) and cold.gold==old.gold+expected_gold,"seven signed candidate original chain IDs cold valid, no ordinary material/duplicate award")
	ck(not ui.catalog.rows.has("6581") or not ui.catalog.rows["6581"].blocked.is_empty(),"unmatched NPC boss 6581 still not released")
	ck(ui.rules.status(high,"6556",false).blocked.contains("等级"),"original task range still checked independently of route")
	# Genuine return uses same two verified source maps and exact physical
	# steps, not an arbitrary map selector.
	ui.open();host.open();host.go.pressed.emit()
	if not ck(walk() and host.plan.world_ok(w,"2080",true),"actual Dragon Gate AUTHOR floor return station walk"):done();return
	ui.open();host.open();host.go.pressed.emit()
	if not ck(not host.confirm.disabled and host.ticket.to=="10089","actual reverse source quote"):done();return
	host.confirm.pressed.emit()
	ck(route_calls==3 and Route.domain(w.state())=="10089" and w.state().tile_present==240,"actual controlled return to true original ancient cave")
	ck(FileAccess.get_sha256(args[2])==before and FileAccess.get_sha256(args[3])==high_hash and Compare.same_data(a.profile,cold),"both genuine historical player files unchanged, return no asset mutation")
	done()
