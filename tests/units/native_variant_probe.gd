extends SceneTree
const V=preload("res://units/native_model_variants.gd")
const A=preload("res://units/unit_avatar.gd")
const Page=preload("res://app/native_roster_browser.gd")
const CASES={"101":{"a":"bind","c":"animated","d":"animated","e":"animated","f":"animated"},"400":{"a":"animated","c":"bind","d":"animated","e":"animated","f":"animated"},"429":{"a":"bind","b":"bind","c":"bind","e":"animated"},"443":{"a":"bind","c":"bind","d":"bind","e":"bind","f":"bind"},"480":{"b":"bind","c":"animated","d":"bind","e":"bind","f":"unusable"}}
var checks=0;var errors=[];var receipt={"animated":0,"bind":0,"unusable":0,"actions":0}
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("NATIVE_VARIANT_FAIL ",label)
func _initialize():run.call_deferred()
func pick(b:OptionButton,stem:String)->bool:
	for i in b.item_count:
		if b.get_item_metadata(i)==stem:b.select(i);b.item_selected.emit(i);return true
	return false
func wait_done(page)->bool:
	var until=Time.get_ticks_msec()+30000
	while page.pool.phase in ["types","monsters","verify"] and Time.get_ticks_msec()<until:
		page.pool.step(10);await process_frame
	return page.pool.phase=="ready"
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	var root_dir=str(args[0]);root.size=Vector2i(1120,665)
	var a=A.new();root.add_child(a);a.playing=false
	for id in CASES:
		var found=V.files(root_dir,id)
		ck(found.map(func(f):return str(f.stem)).size()==CASES[id].size()+1,"actual complete list "+id)
		for stem in CASES[id]:
			var kind:String=CASES[id][stem];var ok=a.configure_variant(root_dir,id,stem);a.playing=false
			var report=a.variant_report();receipt[kind]+=1
			ck(report.mode==kind and ok==(kind!="unusable"),"actual own file "+id+"/"+stem+" "+kind)
			if not ok:
				ck(a.info().parts.is_empty() and not a.play_source_action(401),"incomplete pair never borrows other model");continue
			var part=a.info().parts
			ck(part.size()==1 and str(part[0].path).ends_with("/"+id+"/"+stem+".c3") and str(report.skin).ends_with("/"+id+"/"+stem+".dds") and report.bones>1 and not report.helpers.is_empty(),"own body+own named texture (not locator shapes) "+id+"/"+stem)
			var original=Image.new()
			var decoded=original.load_dds_from_buffer(FileAccess.get_file_as_bytes(report.skin))==OK
			if decoded and original.is_compressed():decoded=original.decompress()==OK
			var rendered=a._parts[0].material.albedo_texture.get_image()
			ck(decoded and rendered.get_size()==original.get_size() and rendered.get_data()==original.get_data(),"exact own DDS actual upload "+id+"/"+stem)
			if kind=="animated":
				ck(report.actions.size()==7 and report.bind_delta<=V.EPS,"all seven actual same-bind motions "+id+"/"+stem)
				for act in V.CODES:
					var valid=a.set_action(act);a.playing=false;a.inspect_frame(0)
					var start:PackedVector3Array=a._parts[0].posed;var moved=false
					for frac in [.25,.5,.75,1.]:
						a.inspect_frame(int((a.info().frames-1)*frac))
						var curr:PackedVector3Array=a._parts[0].posed
						for i in curr.size():
							if curr[i].distance_squared_to(start[i])>.000001:moved=true;break
					ck(valid and moved,"actual action deformation "+id+"/"+stem+"/"+act);receipt.actions+=1
			else:
				var before=a._parts[0].posed
				ck(report.bind_delta>V.EPS and report.actions.is_empty() and a.action=="bind" and not a.playing,"retain true own bind pose "+id+"/"+stem)
				ck(not a.set_action("idle") and not a.play_source_action(401) and a._parts[0].posed==before,"wrong bind cannot receive same-directory motion "+id+"/"+stem)
	ck(receipt.animated==10 and receipt.bind==13 and receipt.unusable==1 and receipt.actions==70,"two dozen candidate files, 23 actual original model pairs")
	ck(not V.inspect(root_dir,"../101","a").ok and not V.inspect(root_dir,"101","../1").ok and not V.inspect(root_dir,"101","100").ok,"no path/action-as-model guessing")
	ck(a.configure(root_dir,"monster_443","idle") and a.set_action("attack") and a.info().parts[0].path.ends_with("443/1"),"ordinary body restored, named fifth slot intact")
	# Explicit artificial path layout, copies of a real pair solely to prove that a
	# directory with no 1.c3 can show its own bind, but not acquire shared actions.
	var fixture=ProjectSettings.globalize_path("user://variant_no_base")
	var d=fixture.path_join("c3/monster/101")
	DirAccess.make_dir_recursive_absolute(d)
	for ext in ["c3","dds"]:
		var f=FileAccess.open(d.path_join("c."+ext),FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(root_dir.path_join("c3/monster/101/c."+ext)));f.close()
	var nobase=V.inspect(fixture,"101","c")
	ck(nobase.ok and nobase.mode=="bind" and nobase.actions.is_empty() and nobase.reason.contains("没有本组默认"),"copied test pair lacking default model is static only; no invented identity")
	a.free()
	var page=Page.new();root.add_child(page);page.setup(root_dir)
	page.btn_open.pressed.emit();ck(await wait_done(page),"real local model discovery index")
	page._select("101");page.btn_check.pressed.emit();ck(await wait_done(page),"real default model verified")
	page._refresh(true);page._select("101")
	ck(page.preview.visible and page.body_stem=="1" and page.body_files.item_count==6 and page.action.item_count==7 and not page.btn_set1.disabled,"ordinary verified default body and original actor selection unchanged")
	var saved_slots=page.slot_ids.duplicate()
	ck(pick(page.body_files,"c") and page.preview.visible and page.preview.action=="idle" and page.action.item_count==7 and page.btn_set1.disabled,"real alternate animated option remains preview only")
	page._assign(0);ck(page.slot_ids==saved_slots,"cannot assign unproven variant from inspector")
	ck(pick(page.body_files,"a") and page.preview.visible and page.preview.action=="bind" and page.action.item_count==0 and page.body_hint.text.contains("仅原静姿"),"real incompatible variant visibly labelled as static")
	page._assign(0);ck(page.slot_ids==saved_slots,"bind-only file never assigns as battle identity")
	ck(pick(page.body_files,"1") and page.preview.visible and page.action.item_count==7 and not page.btn_set1.disabled,"return to verified default model works");page._assign(0);ck(page.slot_ids[0]!="","actual qualified default actor assignment remains")
	page.free()
	print("NATIVE_VARIANT_PROBE ",JSON.stringify({"checks":checks,"errors":errors,"receipt":receipt,"scope":"actual owner source body/texture/animation, preview only"}));quit(1 if not errors.is_empty() else 0)
