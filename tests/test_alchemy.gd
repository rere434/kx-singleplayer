extends SceneTree
const Service=preload("res://game/alchemy.gd")
const Page=preload("res://app/alchemy_page.gd")
const Disk=preload("res://app/persistence.gd")
const Book=preload("res://rules/rule_book.gd")
const Progress=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
var failures=[];var checks=0
var s=Service.new()
var rootdata=""
var good:Callable
var p:Dictionary
var growth
var sim
func ck(ok:bool,t:String)->bool:
	checks+=1
	if not ok:failures.append(t);printerr("ALCHEMY_FAIL ",t)
	return ok
func read_save():
	var val=Disk.read_json("user://alchemy-test-slot.json")
	return Disk.unpack_slot(val.value).profile if val.ok else {}
func actual_win(seed_:int):
	sim.start(p,seed_);while sim.result=="":sim.auto_step()
	ck(sim.result=="win" and growth.claim_reward(p,sim.snapshot()).ok,"real ordinary win "+str(seed_))
func pay(id:String,action:String)->Dictionary:
	var plan=s.quote(p,id,action,true)
	if not plan.ok:return plan
	return s.commit(p,plan.token,true,good)
func no_change(o:Dictionary,before:Dictionary,msg:String):ck(not o.ok and before==p,msg)
func _initialize():call_deferred("go")
func go():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):rootdata=a.trim_prefix("--asset-root=")
	if rootdata.is_empty():printerr("Pass -- --asset-root=... with the readable source tables.");quit(2);return
	if not ck(s.load_local(rootdata,"","").ok,"source: "+s.reason):quit(1);return
	ck(s.recipes.size()==39 and s.HERBS.size()==109 and s.ready(),"39 recipes and 109 herbs")
	var b=Book.new();b.setup();growth=Progress.new().setup(b);sim=Sim.new().setup(b)
	p=growth.new_profile()
	good=func(x:Dictionary):return Disk.write_json("user://alchemy-test-slot.json",Disk.pack_slot(x,{"map":"test"}))
	ck(not s.check(p,"10001","collect",true).ok and not s.check(p,"10001","craft",true).ok,"no initial free supplies")
	for seed_ in [31,42,96,115]:actual_win(seed_)
	ck(s.remaining(p)==4,"four verified wins")
	var invalid=p.duplicate(true);invalid.claimed=[invalid.claimed[0],invalid.claimed[0],42];ck(s.remaining(invalid)==1,"receipt dedup and invalid count")
	for id in ["10001","10002","10101","10102"]:
		var before=p.duplicate(true)
		no_change(s.quote(p,id,"collect",false),before,"training cannot supply")
		var q=s.quote(p,id,"collect",true);if not ck(q.ok,"quote "+id):continue
		no_change(s.commit(p,q.token,true,func(_x):return {"ok":false}),before,"failed save supplies "+id)
		no_change(s.commit(p,q.token,true,good),before,"replay failed quote "+id)
		q=s.quote(p,id,"collect",true)
		ck(s.commit(p,q.token,true,good).ok and not s.commit(p,q.token,true,good).ok,"one acquisition receipt "+id)
		var rec=s.recipes[id]
		for it in rec.ingredients:
			if s.HERBS.has(it):ck(p.inventory.get(it,0)==1,"real ingredient "+it)
		if id in ["10002","10102"]:
			ck(p.inventory.get("1100000" if id=="10002" else "1100006")==1,"advanced uses prerequisite pill")
		before=p.duplicate(true);q=s.quote(p,id,"craft",true)
		if not ck(q.ok,"craft quote "+id):continue
		no_change(s.commit(p,q.token,true,func(_x):return {}),before,"craft save failed "+id)
		q=s.quote(p,id,"craft",true);ck(s.commit(p,q.token,true,good).ok,"real prescription "+id)
		ck(not s.commit(p,q.token,true,good).ok,"no repeat craft "+id)
		for it in rec.ingredients:ck(not p.inventory.has(it),"ingredient consumed exactly once "+it)
		var saved_inv:Dictionary=read_save().inventory;var equal=saved_inv.size()==p.inventory.size()
		for key in p.inventory:equal=equal and saved_inv.has(key) and int(saved_inv[key])==int(p.inventory[key])
		ck(p.inventory.get(rec.product,0)==1 and equal,"persistent finished medicine "+rec.product)
		p=read_save()
	ck(s.remaining(p)==0 and not s.quote(p,"10002","collect",true).ok,"all four unique opportunities spent")
	ck(int(p.gold)==248 and int(p[Service.KEY].commissions)==4,"288 win silver minus 40 local cost")
	ck(not p.inventory.has("1100000") and not p.inventory.has("1100006"),"both precursor pills spent")
	sim.start(p,41);var med=s.med
	for id in ["1100001","1100007"]:
		# Reach a real active HUMAN through the combat engine.
		for n in 30:
			if sim.actor in ["hero1","hero2"] and sim.units[sim.actor].get("bind",0)==0 and sim.units[sim.actor].get("sleep",0)==0:break
			sim.auto_step()
		var a=sim.actor;var stat=med.items[id].stat;var u:Dictionary=sim.units[a];var cap=int(u["max_"+stat]);u[stat]=cap-57
		var t=med.turn_key(sim);var used=med.use(p,sim,id,a,t,rootdata,true,good)
		ck(used.ok and used.actual==57 and u[stat]==cap and t!=med.turn_key(sim) and not p.inventory.has(id),"ordinary battle actually consumes crafted "+id)
		ck(not read_save().inventory.has(id),"consumption persists")
	var pg=Page.new();root.add_child(pg);pg.persist_profile=good
	ck(pg.setup(p,rootdata).ok and pg.choices.size()==39 and pg.bag_labels.size()==109,"visible source page")
	actual_win(918);pg.request_btn.pressed.emit();ck(pg.token!=0 and pg.confirm.visible,"visible quote")
	var oldgold=p.gold;pg.cancel.pressed.emit();ck(p.gold==oldgold and pg.token==0,"UI cancel")
	pg.request_btn.pressed.emit();pg.confirm.pressed.emit();pg.brew_btn.pressed.emit();pg.confirm.pressed.emit();ck(p.inventory.get("1100000",0)==1 and p.gold==oldgold-8,"UI click supply → craft")
	pg.queue_free()
	var poor=p.duplicate(true);poor.gold=0;poor.wins+=1;poor.claimed.append("separate_test_receipt")
	ck(not s.check(poor,"10001","collect",true).ok,"no credit purchase")
	var corrupt=p.duplicate(true);corrupt.inventory["4130001"]=-1;ck(not s.check(corrupt,"10001","craft",true).ok,"negative ingredient rejected")
	corrupt=p.duplicate(true);corrupt[Service.KEY]={"version":1,"commissions":-1};ck(not s.check(corrupt,"10001","collect",true).ok,"negative commissions rejected")
	actual_win(742);var q=s.quote(p,"10101","collect",true);p.gold+=1;var stale=p.duplicate(true);no_change(s.commit(p,q.token,true,good),stale,"stale balance rejected")
	var fcap=FileAccess.open("user://alchem-grade.json",FileAccess.WRITE);fcap.store_string('{"boiler_grade":1}');fcap.close()
	ck(s.load_local(rootdata,"user://alchem-grade.json","").ok and not s.check(p,"10102","collect",true).ok and not s.check(p,"10002","craft",true).ok,"grade one blocks advanced collect and craft")
	var no=s.load_local(rootdata+"/absent","","");ck(not no.ok and not s.loaded and s.recipes.is_empty(),"source removed")
	var f=FileAccess.open("user://alchem-wrong.json",FileAccess.WRITE);f.store_string('{"first_tier_fee":0}');f.close();ck(not s.load_local(rootdata,"user://alchem-wrong.json","").ok,"no free override")
	var tmp=DirAccess.create_temp("kx-alchem-source-")
	if tmp:
		tmp.make_dir_recursive("ini/sdb_tsv");var test_root=tmp.get_current_dir()
		s.db.root_path=rootdata;var it=s.db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
		if not it.is_empty():
			DirAccess.copy_absolute(it,test_root+"/ini/sdb_tsv/ItemType.tsv")
			var src=s.db._safe_file(["ini","PrescriptionType.ini"])
			var original=FileAccess.get_file_as_bytes(src)
			var buf=s.db._decode(original,false)
			for corrupt_recipe in [buf.replace("Newnum=1","Newnum=10"),buf.replace("Item1=4130001","Item1=0"),buf.replace("Baby_num=0","Baby_num=5"),buf+"\n[10001]\nName=重复"]:
				var dest=FileAccess.open(test_root+"/ini/PrescriptionType.ini",FileAccess.WRITE);dest.store_string(corrupt_recipe);dest.close()
				ck(not s.load_local(test_root,"","").ok and s.recipes.is_empty(),"malformed recipes cannot mint goods")
	print("ALCHEMY ",JSON.stringify({"checks":checks,"failures":failures,"after":p.gold}))
	await process_frame;quit(0 if failures.is_empty() else 1)
