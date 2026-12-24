extends SceneTree
## Same previously earned three secret parcels. No external mirrors or user
## tree changes. Explicit synthetic directory test is not a Win11 benchmark.
const Hub=preload("res://game/pet_paradise.gd")
const Egg=preload("res://game/egg_package.gd")
const Secret=preload("res://game/pet_expedition.gd")
const DB=preload("res://runtime/content_db.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var sha="";var slot=Disk.slot_path(1)
var failed=[];var passes=0;var writes=0
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:passes+=1
	else:failed.append(s)
	print("CACHE_CHECK ",s," ",v);return v
func elapsed(t:int)->float:return (Time.get_ticks_usec()-t)/1000.0
func writer(c:Dictionary)->Dictionary:
	var r=Disk.write_json_if_sha(slot,Disk.pack_slot(c,world,"5670"),sha)
	if r.ok:sha=r.sha256;writes+=1
	return r
func done():
	print("CACHE_DONE ",JSON.stringify({"passed":passes,"failed":failed,"writes":writes,"slot":ProjectSettings.globalize_path(slot)}));quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed="";var fixture="";var legacy=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
		if a.begins_with("--fixture="):fixture=a.trim_prefix("--fixture=")
		if a=="--legacy-txn":legacy=true
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-paradise-perf-") and not FileAccess.file_exists(slot),"isolated genuine old reward profile"):done();return
	var file=FileAccess.open(slot,FileAccess.WRITE);file.store_buffer(FileAccess.get_file_as_bytes(seed));file.close();sha=FileAccess.get_sha256(slot)
	var saved=Disk.unpack_slot(Disk.read_json(slot).value);p=saved.profile;world=saved.world
	root.size=Vector2i(1120,650)
	var t=Time.get_ticks_usec()
	var hub=Hub.new()
	if legacy:
		if not hub.prepare(source) or not hub.can_open(p,"7").ok:done();return
	else:
		hub=Hub.shared(source)
		if not hub.can_open(p,"7").ok:done();return
	print("CACHE_HUB ",JSON.stringify({"legacy":legacy,"open_ms":elapsed(t)}))
	var s=hub.secret_source
	if not ck(s.ledger(p).parcels.size()==3 and s.ledger(p).coins==2 and s.ledger(p).spent==10,"same actual three unopened original rewards and prior forged receipt"):done();return
	if not legacy:
		t=Time.get_ticks_usec();var hot=Hub.shared(source);var hot_ms=elapsed(t)
		ck(is_same(hot,hub) and hot.can_open(p,"7").ok,"hot hub reuses source-only model, fresh original facility still enforced")
		print("CACHE_HUB_HOT ",JSON.stringify({"reuse_ms":hot_ms}))
		t=Time.get_ticks_usec();var model=Egg.source(source,s.camp.births,true);var cold=elapsed(t)
		ck(model.secret_bindings.size()==10 and model.facts.keys().filter(func(e):return Egg.GoldEgg.box_for_egg(e)=="").size()==37 and model.city_rows.size()==2,"same 10 reviewed mappings, 37 previous eggs, plus 2 exact locally sourced city offerings")
		print("CACHE_MODEL ",JSON.stringify({"prepare_ms":cold,"files":model.files.size(),"dir_scans":model.last_prepare_scans}))
		for r in range(2):
			t=Time.get_ticks_usec();var exact=model.fresh(true);var strict_ms=elapsed(t)
			t=Time.get_ticks_usec();var eligible=s.egg_availability(p);var review_ms=elapsed(t)
			ck(exact and eligible.size()==3,"actual deep verification and one batch matching all real reward buttons "+str(r))
			print("CACHE_REVIEW ",JSON.stringify({"run":r,"strict_ms":strict_ms,"batch_ms":review_ms,"dir_scans":model.last_strict_scans,"entries":model.last_strict_entries}))
		if fixture!="":bench_paths(fixture)
	var previous=null;var page
	for r in range(1 if legacy else 2):
		page=preload("res://app/pet_expedition_page.gd").new();root.add_child(page);page.size=Vector2(1100,640);page.persist_profile=writer
		t=Time.get_ticks_usec();page.setup(p,source,s.camp.births,true);await process_frame
		var open_ms=elapsed(t)
		if not legacy and r==1:ck(is_same(page.logic,previous),"actual warm visible page reuses source-only expedition model")
		previous=page.logic
		t=Time.get_ticks_usec();page._tab("rewards");await process_frame
		var controls=page.wrap.find_children("SecretOpen*","Button",true,false)
		var visible_ms=elapsed(t)
		ck(page.is_visible_in_tree() and controls.size()==3 and controls.all(func(x):return not x.disabled),"actual reward page visible with same 3 usable controls "+str(r))
		print("CACHE_VISIBLE ",JSON.stringify({"legacy":legacy,"run":r,"open_ms":open_ms,"rewards_ms":visible_ms,"buttons":controls.size()}))
		if not legacy and r==0:page.free()
	var click=page.wrap.find_child("SecretOpenCroc",true,false)
	t=Time.get_ticks_usec();click.pressed.emit();await process_frame
	var quote_ms=elapsed(t)
	ck(page.confirm.visible and page.pending.get("q",{}).get("parcel")=="2014870" and writes==0,"actual open-pack UI quote still full source check, no write")
	# Actual user confirmation then writer; measure separately from display.
	t=Time.get_ticks_usec();page.confirm.get_ok_button().pressed.emit();page.confirm.hide();await process_frame
	var txn_ui_ms=elapsed(t);var after=Disk.unpack_slot(Disk.read_json(slot).value).profile
	var rec=after.get(Egg.SECRET_KEY,{}).get("receipts",{})
	ck(writes==1 and rec.size()==1 and int(after.inventory.get("10100200",0))==1 and not after[Secret.KEY].parcels.has("2014870") and int(after[Secret.KEY].coins)==2 and int(after.gold)==15963,"actual isolated single redeemed original reward, no currency or repeated write")
	var old=s.egg_quote(after,"2014870")
	ck(not old.ok and FileAccess.get_sha256(slot)==sha,"repeat redemption refused, exact same disk revision")
	print("CACHE_TRANSACTION ",JSON.stringify({"legacy":legacy,"click_quote_visible_ms":quote_ms,"click_confirm_visible_ms":txn_ui_ms,"writes":writes}))
	page.free();done()
func bench_paths(path:String):
	var ctor=load("res://runtime/source_path_batch.gd");var b=ctor.new(path)
	var db=DB.new();db.root_path=path
	var cases=["ini/Foo.dat","ini/Clash.dat","ini/Blocked.dat","ini/PlainLink.dat","ini/OriginalOnly.dat","data/eudemonface/ABSENT.dds"]
	var expected=["ini_明文/foo.dat","","","","ini/OriginalOnly.dat",""]
	for i in cases.size():
		var actual=b.safe_file(Array(cases[i].split("/")))
		var want=path.path_join(expected[i]) if expected[i]!="" else ""
		ck(actual==want and actual==db._safe_file(Array(cases[i].split("/"))),"exact legacy-equivalent overlay/type/link/case result "+cases[i])
	# A new case conflict after a previous clean snapshot must block on the
	# following transaction. The production resolver never retains the batch.
	var check=["ini","Txn.dat"];ck(b.safe_file(check)==path.path_join("ini/Txn.dat"),"original unambiguous source before new directory conflict")
	var file=FileAccess.open(path.path_join("ini/txn.dat"),FileAccess.WRITE);file.store_string("different");file.close()
	var next=ctor.new(path);ck(next.safe_file(check)=="","new transaction snapshot detects newly added case ambiguity")
	DirAccess.remove_absolute(path.path_join("ini/txn.dat"))
	var queries=[]
	for i in 40:queries.append(["data","eudemonface","face%04d.dds"%i])
	for run in range(2):
		var t=Time.get_ticks_usec();var legacy_paths=[]
		for q in queries:legacy_paths.append(db._safe_file(q))
		var old_ms=elapsed(t);t=Time.get_ticks_usec();var batch=ctor.new(path);var valid=[]
		for q in queries:valid.append(batch.safe_file(q))
		var new_ms=elapsed(t)
		ck(legacy_paths==valid and valid.all(func(v):return v!=""),"20k authored directory, exact same 40 real named file paths "+str(run))
		print("CACHE_SYNTHETIC_PATHS ",JSON.stringify({"run":run,"authored_decoys":20000,"queries":40,"old_ms":old_ms,"batch_ms":new_ms,"dir_scans":batch.scans,"entries":batch.entries}))
