extends SceneTree
## Actual original cave and native NPC markers. Controlled async controls
## exercise the shared overview dispatcher; no real quest receipt is issued.
const W=preload("res://world/kx_world.gd")
const Overview=preload("res://app/task_overview.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Disk=preload("res://app/persistence.gd")
var w
var v
var o
var app
var panel
var failures=[]
var checks=0
var f_events=[]
var source=""
var logical=""
var row={}
var index=-1
var start=Vector2i(-1,-1)
var old_slot=""
var old_hash=""
class App extends Node:
	var world_view
	var profile={}
	var screen="world"
	var source=""
	var supplement=""
	var SLOT="user://controlled-route-only.json"
	var training=false
	var block_save=false
class AsyncPanel extends Node:
	var win:Window
	var listing:ItemList
	var nav:Button
	var scanning=true
	var selected="only-exact-row"
	var calls=0
	var target={}
	var world
	func init(w_,r):
		world=w_;target=r.duplicate(true)
		win=Window.new();win.hide();add_child(win)
		listing=ItemList.new();win.add_child(listing);listing.add_item(selected);listing.add_item("other")
		nav=Button.new();nav.disabled=true;win.add_child(nav)
	func open():win.show()
	func go():
		calls+=1
		var c=target.cell
		if world.navigate_source_quest(target.map_id,target.npc_id,Vector2i(c[0],c[1])):win.hide()
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	checks+=1
	print("ROUTE_UI_",("OK " if ok else "FAIL "),msg)
	if not ok:failures.append(msg)
	return ok
func done():
	if is_instance_valid(panel):panel.free()
	if is_instance_valid(o):o.free()
	if is_instance_valid(app):app.free()
	if is_instance_valid(w):w.free()
	print("ROUTE_UI_ONE_STEP ",JSON.stringify({"checks":checks,"failures":failures,"actual_original_terrain":"5topure05-01","original_F_events":f_events.size(),"original_slot_writes":0,"async_dispatch_case":"controlled window+actual native path; no simulated reward"}))
	quit(0 if failures.is_empty() else 1)
func select_row()->bool:
	w.open_poi_view()
	v=w._poi_dialog
	var until=Time.get_ticks_msec()+20000
	while not v._loaded and Time.get_ticks_msec()<until:await process_frame
	if not v._loaded:return false
	for i in range(1,v._domain.item_count):
		if v._domain.get_item_metadata(i)==logical:
			v._domain.select(i);v._select_domain(i);break
	for i in v._detail.size():
		if v._detail[i].record==row.record and v._detail[i].kind==row.kind:
			index=i;v._list.select(i);v._show_card(i);return true
	return false
func walk()->bool:
	for i in 8000:
		if w.state().steps_left==0:break
		w._process(.07)
	return w.state().steps_left==0
func restore(dom:String)->bool:
	return w._install_map("5topure05-01",start,dom)
func ready_after():
	panel.scanning=false;panel.nav.disabled=false
	await create_timer(.40).timeout
func pending():
	panel.win.hide();panel.scanning=true;panel.nav.disabled=true
	o.route_epoch+=1
	o._open_special(panel,true,"go","nav",true)
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:ck(false,"source and genuine read-only character required");done();return
	source=args[0];old_slot=args[1];old_hash=FileAccess.get_sha256(old_slot)
	w=W.new();w.size=Vector2(900,570);w.set_avatar_enabled(false);root.add_child(w)
	if not ck(w.setup(source,"5topure05-01") and w.state().external,"actual original cave decoded"):done();return
	var c=w.state().cell;start=Vector2i(c[0],c[1])
	# Resolve the actual reachable original NPC and its task FK, not a
	# generated marker or a guessed numeric ID. Choose distant path.
	w.open_poi_view();v=w._poi_dialog
	var t=Time.get_ticks_msec()+20000
	while not v._loaded and Time.get_ticks_msec()<t:await process_frame
	if not ck(v._loaded,"original tables lazily loaded"):done();return
	for d in v.db.domains(w.state().map):
		for r in v.db.cards(w,d):
			if r.kind=="原NPC图标" and r.reachable and not r.get("quests",[]).is_empty() and start.distance_to(Vector2i(r.cell[0],r.cell[1]))>2.5:
				logical=d;row=r;break
		if not row.is_empty():break
	if not ck(not row.is_empty(),"exact actual original reachable NPC quest FK"):done();return
	v.hide()
	if not ck(restore(logical) and await select_row(),"actual source-domain proof and chosen original NPC"):done();return
	w.source_quest_requested.connect(func(d,n,cell):f_events.append([d,n,cell]))
	var old=w.state().cell.duplicate()
	ck(v.mark_selection() and w.state().cell==old and w.state().steps_left==0 and not w.request_source_quest(),"old mark-only unchanged; cannot remotely talk")
	ck(await select_row() and not v._walk.disabled,"one explicit walk button")
	v._walk.pressed.emit()
	ck(not v.visible and w.state().steps_left>0 and f_events.is_empty() and not w.request_source_quest(),"walk starts; no hidden F")
	ck(walk() and w.state().cell==row.cell and f_events.is_empty(),"native actual walking arrives without talking")
	ck(w.request_source_quest() and f_events.size()==1 and f_events[0][0]==logical and f_events[0][1]==row.npc_id,"actual F once after arrival only")
	ck(restore(logical) and await select_row(),"same actual destination for activation")
	v._list.item_activated.emit(index)
	ck(w.state().steps_left>0 and walk() and w.state().cell==row.cell and f_events.size()==1,"double-click/Enter signal walks only")
	var alternate=""
	for d in v.db.domains(w.state().map):
		if d!=logical:alternate=d;break
	if not alternate.is_empty():
		ck(restore(alternate) and await select_row() and v._walk.disabled,"same physical but different logical domain does not authenticate walking")
		ck(not v.walk_selection() and w.state().steps_left==0 and v.mark_selection(),"wrong logical domain remains read-only mark")
	else:
		ck(not v.walk_allowed({"reachable":true,"map_id":"999999999"}),"unrelated logical domain cannot authenticate walking")
	ck(restore(logical),"return actual original start for controlled async")
	app=App.new();root.add_child(app);app.world_view=w;app.source=source;app.profile=Disk.unpack_slot(Disk.read_json(old_slot).value).profile
	var p0=app.profile.duplicate(true)
	o=Overview.new();o.hide();root.add_child(o);o.app=app;o.world=w
	panel=AsyncPanel.new();root.add_child(panel);panel.init(w,row)
	pending()
	await create_timer(.18).timeout
	ck(panel.calls==0 and w.state().steps_left==0,"while source worker pending, no walk")
	await ready_after()
	ck(panel.calls==1 and w.state().steps_left>0 and walk() and w.state().cell==row.cell and f_events.size()==1,"source ready runs one existing route only")
	restore(logical);pending();app.profile.gold=int(app.profile.gold)+1
	await ready_after()
	ck(panel.calls==1 and w.state().steps_left==0,"changed live profile invalidates deferred route")
	app.profile.assign(p0);pending();app.SLOT="user://other.json"
	await ready_after()
	ck(panel.calls==1 and w.state().steps_left==0,"changed real slot invalidates deferred route")
	app.SLOT="user://controlled-route-only.json";pending();panel.listing.item_selected.emit(1)
	await ready_after()
	ck(panel.calls==1 and w.state().steps_left==0,"explicit user selection invalidates deferred route")
	pending();panel.selected="other"
	await ready_after()
	ck(panel.calls==1 and w.state().steps_left==0,"selected exact contract change rejects")
	panel.selected="only-exact-row";pending();panel.win.hide();panel.win.show()
	await ready_after()
	ck(panel.calls==1 and w.state().steps_left==0,"closed/reopened panel invalidates old request")
	pending();o.route_epoch+=1
	await ready_after()
	ck(panel.calls==1 and w.state().steps_left==0,"new request invalidates old pending route")
	ck(Compare.same_data(app.profile,p0) and FileAccess.get_sha256(old_slot)==old_hash and not FileAccess.file_exists(app.SLOT),"real old profile unchanged; no slot writes or awards")
	done()
