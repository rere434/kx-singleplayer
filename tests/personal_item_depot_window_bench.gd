extends SceneTree
## Real original UI entry from F at the original city coordinates. Terrain is an authored fixture.
const W=preload("res://world/kx_world.gd")
const DepotUI=preload("res://app/personal_item_depot.gd")
const D=preload("res://app/persistence.gd")
var w=W.new();var win;var p={};var base="";var misses=0;var writes=0;var errors=[]
func opened(domain,id,cell):
	if domain!="1000" or id!="914" or cell!=Vector2i(301,266):return
	win=DepotUI.new();win.visible=false;w.add_child(win)
	if not win.setup(p,base,w,_no_write):misses+=1
func _no_write(_candidate):writes+=1;return {"ok":false}
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<1 or not OS.get_environment("HOME").get_file().begins_with("kx-personal-item-depot-"):quit(3);return
	base=args[0];p=D.unpack_slot(D.read_json("user://slot-01.json").value).profile
	root.add_child(w);w.size=Vector2(1000,700);w.set_avatar_enabled(false);await process_frame
	if p.wins!=28 or p.gold!=725 or not w.setup(base,"centercity03") or not w._install_map("centercity03",Vector2i(298,265),"1000") or not w.navigate_source_quest("1000","914",Vector2i(301,266)):quit(4);return
	w.source_quest_requested.connect(opened)
	for i in 60:w._process(.1)
	var rounds=[]
	for i in 3:
		var t=Time.get_ticks_usec()
		if not w.request_source_quest() or not is_instance_valid(win) or not win.visible or misses>0:errors.append("window unavailable");break
		var shown=Time.get_ticks_usec()
		for f in 10000:
			if win.terrain.phase!="checking":break
			await process_frame
		if not win.live() or win.system.cache_hit!=(i>0) or win.system.names.size()!=57 or win.item_list.get_child_count()<2:errors.append("not ready or stale source");break
		var ready=Time.get_ticks_usec();rounds.append({"run":i+1,"open_ms":(shown-t)/1000.0,"usable_ms":(ready-t)/1000.0,"warm":win.system.cache_hit,"visible_inventory_rows":win.item_list.get_child_count()})
		win.close_panel();await process_frame;await process_frame;win=null
	if writes!=0 or rounds.size()!=3:errors.append("unexpected write or missing sample")
	w.free()
	print("PERSONAL_DEPOT_WINDOW_BENCH ",JSON.stringify({"clock":"monotonic F dispatch to visible then usable original UI, including terrain proof; Linux headless, private original source plus authored city ground, no game start/FPS/Windows claim","samples":rounds,"writes":writes,"failures":errors}))
	quit(0 if errors.is_empty() else 1)
