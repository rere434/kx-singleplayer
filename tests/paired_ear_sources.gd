extends SceneTree
const Q=preload("res://game/quality_source.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const DB=preload("res://runtime/content_db.gd")
var path="";var facts={};var sig={};var db=DB.new();var source=Q.new();var cases={}
var counts={"150024":1,"151024":1};var pair={"150024":"151024","151024":"150024"}
func _initialize():run.call_deferred()
func check(mutated:Dictionary,registered:Dictionary,seen:Dictionary,edges:Dictionary)->bool:
	var q=Q.new();q.items=source.items;q.snapshots=source.snapshots
	q.read_ear_exchange(db,mutated,registered,seen,edges)
	return q.converted.has("151024") and q.conversion_bases.has("151020")
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):path=arg.trim_prefix("--asset-root=")
	db.root_path=path;var b=Gear.read_external(path)
	if not b.ok or not source.load_local(path,b.items,false,false):printerr("Missing real baseline: ",source.error);quit(2);return
	var f=FileAccess.open(source.snapshots[2].path,FileAccess.READ);var head=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t")
	while not f.eof_reached():
		var line=f.get_line();var id=line.get_slice("\t",0)
		if id!="150024" and id not in ["151020","151021","151022","151023","151024"]:continue
		var a=line.split("\t",true);var r={}
		if a.size()!=head.size():quit(2);return
		for j in head.size():r[head[j]]=a[j]
		facts[id]=r
	for line in FileAccess.get_file_as_bytes(source.snapshots[3].path).get_string_from_ascii().split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()==18 and facts.has(a[0]):sig[a[0]]=a
	cases.source_only_fourth_and_paid_third=source.converted.has("151024") and source.conversion_bases.has("151020") and not source.supports("151020") and source.target("151023")=="151024" and source.target("151024")==""
	cases.native=check(facts,sig,counts,pair)
	var bad=facts.duplicate(true);bad["151024"].unAttrValueAdd_7="99";cases.unrelated_stat_rejected=not check(bad,sig,counts,pair)
	bad=facts.duplicate(true);bad["151023"].unAttrValueAdd_1="600";cases.dropping_grade_rejected=not check(bad,sig,counts,pair)
	bad=facts.duplicate(true);bad["151024"].usRequiredLevel="35";cases.wrong_level_rejected=not check(bad,sig,counts,pair)
	bad=facts.duplicate(true);bad["151022"].ucGem1="1";cases.alternate_preinlay_rejected=not check(bad,sig,counts,pair)
	bad=facts.duplicate(true);bad.erase("151021");cases.missing_mid_rejected=not check(bad,sig,counts,pair)
	var missing=sig.duplicate(true);missing.erase("151020");cases.missing_register_rejected=not check(facts,missing,counts,pair)
	cases.one_way_rejected=not check(facts,sig,counts,{"150024":"151024"})
	cases.ambiguous_pair_rejected=not check(facts,sig,{"150024":1,"151024":2},pair)
	cases.no_other_shop_routes=not "151020" in Gear.IDS and not "151024" in Gear.IDS and not source.edges.has("151023")
	var errors=[]
	for k in cases:
		if not cases[k]:errors.append(k)
	print("PAIRED_EARRING_SOURCE ",JSON.stringify({"passed":cases.size()-errors.size(),"cases":cases,"errors":errors}));quit(0 if errors.is_empty() else 1)
