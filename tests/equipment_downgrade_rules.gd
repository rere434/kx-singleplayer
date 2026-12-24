extends SceneTree
const Down=preload("res://game/equipment_downgrade.gd")
var passed=0;var errors=[]
func ck(ok:bool,why:String):
	if ok:passed+=1
	else:errors.append(why)
func fixture(d):
	var f=FileAccess.open(Down.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func _initialize():call_deferred("run")
func run():
	var h=OS.get_environment("HOME").simplify_path();var root_="";var prior=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
		if a.begins_with("--earned-slot="):prior=a.trim_prefix("--earned-slot=")
	if not h.get_file().begins_with("kx-downgrade-rules-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not root_.is_absolute_path() or not FileAccess.file_exists(prior) or FileAccess.file_exists(Down.LOCAL):quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(prior)).profile
	var original=p.duplicate(true);var d=Down.new()
	ck(d.setup(root_) and d.src.price==380 and not d.src.gift_facts.get("enabled",true),"independent naked stone original price")
	var stats={};var graph_ok=true
	for id in d.routes:
		var prev=str(d.routes[id])
		if prev=="":continue
		var a=d.forge.goods[id];var b=d.forge.goods[prev]
		graph_ok=graph_ok and d.forge.target(prev)==id and a.level>b.level and a.kind==b.kind and a.slot==b.slot and a.get("quality_rank",0)==b.get("quality_rank",0) and id.left(3)==prev.left(3)
		stats[a.kind]=stats.get(a.kind,0)+1
	ck(graph_ok and d.routes.size()>500 and stats.get("weapon",0)>10 and stats.get("accessory",0)>10,"every supported downward edge has original compatible upward evidence; no guessed numeric subtraction")
	ck(d.routes.get("140044")=="140034" and d.routes.get("150044")=="150034" and d.routes.get("140000","")=="" and not d.quote_data(p,"lower","999999").ok,"qualified lower tiers; unknown and lowest fail closed")
	ck(d.stock(p)==0 and d.quote_data(p,"buy","").code=="funds" and p.gold>=380,"genuine silver cannot substitute earned spirit")
	var q=p.duplicate(true);q.inventory[Down.Source.ID]=1
	ck(d.stock(q)==-1 and d.quote_data(q,"lower","140044").code=="ledger","plain stack not sufficient")
	q=p.duplicate(true);q[Down.RECEIPT]=1
	ck(d.stock(q)==-1 and d.quote_data(q,"buy","").code=="ledger","receipt without physical item not sufficient")
	q=p.duplicate(true);q.inventory[Down.Source.GIFT]=1
	ck(d.stock(q)==0 and not d.quote_data(q,"lower","140044").ok,"arena package cannot act as loose stone")
	for patch in [{"other":1},{"enabled":0},{"local_counter":1},{"price":1}]:
		fixture(patch);ck(Down.config().is_empty() and d.quote_data(p,"buy","").code=="source","invalid rules rejected "+str(patch))
	for patch in [{"enabled":false},{"local_counter":false}]:
		fixture(patch);ck(not Down.config().is_empty() and d.quote_data(p,"buy","").code=="source","closed feature/counter rejects prepared request")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Down.LOCAL))
	ck(Down.config()==d.cfg and p==original and d.stock(p)==0,"clean defaults restored without mutating the earned slot")
	print("PAVONINE_RULES ",JSON.stringify({"passed":passed,"errors":errors,"item_edges_by_kind":stats}));quit(0 if errors.is_empty() else 1)
