extends SceneTree
const Catalog=preload("res://world/map_library.gd")
const Page=preload("res://app/map_browser.gd")
const World=preload("res://world/kx_world.gd")
var n:=0;var errors:Array=[];var original:Dictionary={}
func ck(x:bool,s:String)->void:
	n+=1
	if not x:errors.append(s);push_error(s)
func finish(a):
	while a.phase=="checking":a.step(64,25000)
	return a
func _initialize()->void:_run.call_deferred()
func _run():
	var v=OS.get_cmdline_user_args();if v.size()<3:quit(2);return
	var c=Catalog.new();c.build(v[0],v[1])
	ck(c.probes==0 and c.rows.has("extraonly") and not c.rows.has("other"),"index filenames in both roots, no ground decode and no conflict alias")
	ck(c.rows.fifth.domains.size()==2 and c.logical_count==3 and c.present_count==6,"deduplicate physical aliases / unmapped files")
	ck(c.matches("试炼山",true)==["fifth"] and c.matches("81002",false)==["fifth"] and c.matches("失落",true)==[],"Chinese / id search and existing-only filter")
	var lack=finish(c.begin_check("absent"));ck(lack.phase=="failed" and lack.why.contains("map/map/absent.dmap"),"table alone is not terrain")
	ck(finish(c.begin_check("../x")).phase=="failed","no unsafe paths")
	ck(finish(c.begin_check("invalid")).phase=="failed","bad DMAP rejected")
	ck(finish(c.begin_check("broken")).phase=="failed","present but undecodeable graphic rejected")
	ck(finish(c.begin_check("layergap")).why.contains("no-layer.pul"),"all declared puzzle layers required")
	ck(finish(c.begin_check("noexit")).phase=="failed","no accessible adjacent floor fails")
	var map=finish(c.begin_check("fifth"))
	ck(map.phase=="ready" and map.decoded==2 and map.total==3 and map.summary.walkable==72,"fully decoded unique images, real collision")
	var imfile=v[0].path_join("data/floor.png");var original_tile=FileAccess.get_file_as_bytes(imfile)
	var changed=FileAccess.open(imfile,FileAccess.WRITE);changed.store_8(9);changed.close()
	ck(not map.unchanged(),"a tile changed after audit; old verification no longer admits entry")
	var restored=FileAccess.open(imfile,FileAccess.WRITE);restored.store_buffer(original_tile);restored.close()
	ck(finish(c.begin_check("fifth")).phase=="ready","fresh verification after local repair")
	var ext=finish(c.begin_check("extraonly"));ck(ext.phase=="ready","additional root contributes real map without copy")
	var absent=Catalog.new();absent.build(v[2]);ck(absent.logical_count==3 and absent.present_count==0 and absent.rows.size()==2,"pure source tables display missing map references")
	var book=Page.new();root.add_child(book);book.size=Vector2(1000,650);book.setup(v[0],v[1])
	for k in 4:await process_frame
	var heading=book.find_child("TourHeading",true,false)
	ck(book.bar.size.y<80 and heading.size.x>165 and book.enter.get_global_rect().end.y<=book.get_global_rect().end.y,"horizontal title, reachable action row and single-line header")
	book.size=Vector2(854,450) # inside 890×570 native host, after page header and margins
	for k in 4:await process_frame
	var box=book.get_global_rect()
	for control in [book.verify,book.enter,book.prev,book.next,book.search,book.present,book.listing]:
		var b=control.get_global_rect()
		ck(box.encloses(b) and b.size.y>=18,"min-window visible action: "+control.name)
	ck(book.bar.size.y<80 and book.listing.size.y>=94 and book.enter.disabled,"minimum-window catalog height and initially guarded entry")
	book.search.text="81002";book.search.text_changed.emit("81002")
	ck(book.catalog.probes==0 and book.listing.item_count==1 and book.selected=="fifth" and book.enter.disabled,"GUI search does not decode the installation")
	book.verify.pressed.emit();book._process(0.01);book._process(0.01);book._process(0.01)
	ck(not book.enter.disabled and book.note.text.contains("2 张"),"GUI enabled only after verification")
	book.enter.pressed.emit();var w=book.viewer
	var hits=[];w.encounter_requested.connect(func():hits.append(true))
	ck(w.state().map=="fifth" and w.state().tour and w.state().reachable==56 and w.state().portal.is_empty(),"separate tour uses actual map grid and camera")
	ck(not w.approach_encounter() and not w.move_to_cell(w._cell,true) and not w.use_source_gate() and not w.request_source_quest() and hits.is_empty(),"tour no fake fights, registrations, gates or quests")
	ck(not w.move_to_cell(Vector2i(1,2)) and w.move_to_cell(Vector2i(6,2)),"separate components do not connect through walls")
	for i in 320:
		if w.state().steps_left==0:break
		w._process(.05)
	ck(w.state().cell==[6,2],"actually reaches target by physical route")
	book.return_list.pressed.emit();ck(book.viewer==null and book.work.visible,"return to browser")
	ck(not FileAccess.file_exists("user://slot-01.json"),"tour has no slot side effects")
	var normal=World.new();root.add_child(normal);normal.set_avatar_enabled(false);ck(normal.setup(v[0],"fifth"),"ordinary extra source map opens")
	ck(not normal.has_local_encounter() and not normal.approach_encounter() and not normal.state().tour,"normal foreign field does not invent battles")
	var before=normal.state();ck(not normal.switch_map("broken") and normal.state().map==before.map and normal.state().cell==before.cell,"bad secondary source preserves live world")
	normal.free();book.free()
	if v.size()>3:
		var real=Catalog.new();real.build(v[3],v[4]);ck(real.present_count==4 and real.rows.size()>100 and real.probes==0,"real install indexes tables, not hundreds of terrain checks")
		ck(real.rows.centercity03.present==false and real.matches("1000",false).has("centercity03"),"uninstalled city searchable via logical id")
		original={"physical":real.rows.size(),"domains":real.logical_count,"physical_files":real.present_count,"checked":[],"missing_city":finish(real.begin_check("centercity03")).why}
		for id in ["5topure05-01","hou-pk01","southgate","bamboo"]:
			var audit=finish(real.begin_check(id));original.checked.append({"id":id,"state":audit.phase,"why":audit.why,"refs":audit.total,"present":audit.present,"decoded":audit.decoded,"logical_aliases":real.rows[id].domains.size()})
			if id=="5topure05-01" or (id=="bamboo" and v[4]!=""):
				ck(audit.phase=="ready" and audit.decoded>0,"real terrain "+id)
			elif id in ["hou-pk01","southgate"]:
				var complete=audit.phase=="ready" and audit.decoded>0 and audit.total==audit.present
				var missing=audit.phase=="failed" and audit.present<audit.total and audit.why.contains("缺")
				ck(complete or missing,"either fully decoded, or truthfully reports missing real tiles: "+id)
	print("MAP_BROWSER_M12 ",JSON.stringify({"checks":n,"failed":errors,"source":original}));quit(0 if errors.is_empty() else 1)
