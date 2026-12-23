extends SceneTree
const A=preload("res://game/alchemy.gd")
const M=preload("res://game/battle_medicine.gd")
const B=preload("res://rules/rule_book.gd")
const G=preload("res://game/progression.gd")
const S=preload("res://game/battle_sim.gd")
var checks=0
var failures=[]
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:failures.append(msg);printerr("M40_GUARD_FAIL ",msg)
func put(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func _initialize():call_deferred("run")
func run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if src.is_empty():quit(2);return
	var model=A.new()
	if not model.load_local(src,"","").ok:printerr(model.reason);quit(2);return
	var book=B.new();book.setup();var p=G.new().setup(book).new_profile()
	# Isolated guard copies, not normal player saves or victory evidence.
	p.gold=1000;p.wins=6;p.claimed=["receipt1","receipt2","receipt3","receipt4","receipt5","receipt6"]
	ck(model.recipes.size()==73 and model.verified_herbs.size()==182,"exact 73+182 from real source")
	ck(model.current_grade(p)==8 and model.grade_gate(p,"10006").ok and model.fee("10006")==36 and model.needed_wins("10006")==6,"local default grade eight gate and fee")
	var dup=p.duplicate(true);dup.claimed=["same","same","same","same","same","same"]
	ck(model.earned(dup)==1 and model.current_grade(dup)==3 and not model.grade_gate(dup,"10006").ok,"duplicate receipts cannot unlock high tier")
	var poor=p.duplicate(true);poor.gold=0
	ck(not model.check(poor,"10006","collect",true).ok and not model.check(p,"10006","craft",true).ok,"no credit and no nonexistent predecessor")
	var corrupt=p.duplicate(true);corrupt.inventory["4131708"]=-1
	ck(not model.valid(corrupt),"new higher herb invalid count cannot transact")
	var custom="user://m40-grade.json"
	put(custom,'{"boiler_grade":2}')
	ck(model.load_local(src,custom,"").ok and model.current_grade(p)==2 and not model.check(p,"10006","collect",true).ok and model.check(p,"10001","collect",true).ok,"explicit previous cap2 honored")
	put(custom,'{"wins_per_extra_grade":2,"higher_tier_surcharge":7}')
	ck(model.load_local(src,custom,"").ok and model.current_grade(p)==5 and model.needed_wins("10006")==12 and model.fee("10006")==54,"both new knobs actually affect availability and cost")
	for bad in ['{"boiler_grade":10}','{"wins_per_extra_grade":0}','{"higher_tier_surcharge":-1}']:
		put(custom,bad);ck(not model.load_local(src,custom,"").ok,"invalid local knob "+bad)
	var fixture=DirAccess.create_temp("kx-m40-source-")
	fixture.make_dir_recursive("ini/sdb_tsv");var trial=fixture.get_current_dir()
	DirAccess.copy_absolute(src.path_join("version.dat"),trial.path_join("version.dat"))
	var ini=src.path_join("ini/PrescriptionType.ini");var tab=src.path_join("ini/sdb_tsv/ItemType.tsv")
	var codec=preload("res://runtime/content_db.gd").new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var original=FileAccess.get_file_as_string(tab);var ini_bytes=FileAccess.get_file_as_bytes(ini)
	var decoded=codec._decode(ini_bytes,codec._utf8_probe(ini_bytes))
	var item_path=trial.path_join("ini/sdb_tsv/ItemType.tsv");var recipe_path=trial.path_join("ini/PrescriptionType.ini")
	DirAccess.copy_absolute(ini,recipe_path)
	var partial=[]
	for line in original.split("\n"):
		if not line.begins_with("1100002\t"):partial.append(line)
	put(item_path,"\n".join(partial))
	ck(model.load_local(trial,"","").ok and model.med.items.size()==10 and model.recipes.size()==69 and model.recipes.has("10002") and not model.recipes.has("10006"),"missing optional higher drug prevents that dependency chain, old and other recipes survive")
	partial=[]
	for line in original.split("\n"):
		if not line.begins_with("4135103\t"):partial.append(line)
	put(item_path,"\n".join(partial))
	ck(model.load_local(trial,"","").ok and model.recipes.size()==62 and not model.recipes.has("10003") and not model.recipes.has("10103") and model.recipes.has("10303") and not model.herb_gate(p,"4135103").ok,"missing shared real herb disables both advanced chains, not old four/loyalty")
	put(item_path,original)
	var section=decoded.find("[10006]");var tail=decoded.find("[10101]",section);var mutated=decoded.left(section)+decoded.substr(section,tail-section).replace("Newnum=1","Newnum=2")+decoded.substr(tail)
	put(recipe_path,mutated)
	ck(model.load_local(trial,"","").ok and model.recipes.size()==72 and not model.recipes.has("10006") and model.recipes.has("10105"),"bad advanced output quantity disables only that recipe")
	put(recipe_path,decoded.replace("Item1=4130001","Item1=0"))
	ck(not model.load_local(trial,"","").ok,"corrupted old rows fail closed")
	put(recipe_path,decoded)
	if not model.load_local(trial,"","").ok:printerr(model.reason);quit(2);return
	var got=model.quote(p,"10006","collect",true);var frozen=p.duplicate(true)
	put(recipe_path,decoded.replace("Time=4500","Time=4501"))
	var sink=func(_x):return {"ok":true}
	ck(got.ok and not model.commit(p,got.token,true,sink).ok and p==frozen,"source changed after preview cannot spend")
	# All seven newly supported nominal amounts, with controlled unit-state guard fixtures
	# to make the deficit exceed the item power. No claim of these artificial HP/MP as played stats.
	var med=M.new()
	if not med.load_source(src,""):printerr(med.why);quit(2);return
	var sim=S.new().setup(book)
	ck(med.items.size()==11 and med.config.source_ids==M.KIT_IDS,"old four only in grant; eleven verified in catalog")
	for id in M.CRAFTED_IDS:
		p.inventory[id]=1;sim.start(p,315);var who="hero1";sim.actor=who;sim.pos=sim.order.find(who)
		var u:Dictionary=sim.units[who];var fact=M.FACTS[id];var key=fact[1];u["max_"+key]=12000;u[key]=100
		var token=med.turn_key(sim)
		var old=p.duplicate(true);var snap=sim.snapshot()
		ck(not med.use(p,sim,id,"pet1",token,src,true,sink).ok and not med.use(p,sim,id,who,token,src,true,func(_x):return {"ok":false}).ok and p==old and sim.snapshot()==snap,"no pet or write-error side effect "+id)
		var used=med.use(p,sim,id,who,token,src,true,sink)
		ck(used.ok and used.actual==fact[2] and int(u[key])==100+int(fact[2]) and not p.inventory.has(id),"exact nominal advanced amount "+id)
		ck(not med.use(p,sim,id,who,token,src,true,sink).ok,"no duplicate use "+id)
	print("ALCHEMY_EXTENDED_GUARD ",JSON.stringify({"checks":checks,"failures":failures}));quit(0 if failures.is_empty() else 1)
