extends SceneTree
## Read actual source rows then use only isolated, temporary minimal source and synthetic guard
## profiles. Never treat these malformed/stale examples as actual player progression.
const Care=preload("res://game/pet_care.gd")
var checks=0
var defects=[]
var writes=0
func ck(a:bool,label:String)->bool:
	checks+=1
	if not a:defects.append(label);printerr("CARE_GUARD_FAIL ",label)
	return a
func persist(_p:Dictionary)->Dictionary:
	writes+=1;return {"ok":true}
func store(path:String,value:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(value);f.close()
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-care-guard-") and ProjectSettings.globalize_path("user://").begins_with(home+"/"),"isolated source guard"):finish();return
	var root_path=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):root_path=x.trim_prefix("--asset-root=")
	var model=Care.new()
	if not ck(model.load_source(root_path) and model.items.size()==3,"all three native item rows: "+model.why):finish();return
	ck(model.items[Care.IDS[0]].amount==10 and model.items[Care.IDS[1]].amount==20 and model.items[Care.IDS[2]].amount==30,"exact native +10/+20/+30")
	var text=FileAccess.get_file_as_string(model.path).trim_prefix("\uFEFF");var lines=text.split("\n")
	var fields=lines[0].trim_suffix("\r").split("\t");var selected=[lines[0]]
	for x in lines:
		if x.get_slice("\t",fields.find("uID")) in Care.IDS:selected.append(x)
	if not ck(selected.size()==4,"verbatim three source rows copied to temporary fixture only"):finish();return
	var fixture=ProjectSettings.globalize_path("user://guard-source");var tab=fixture.path_join("ini/sdb_tsv/ItemType.tsv")
	if not ck(DirAccess.make_dir_recursive_absolute(tab.get_base_dir())==OK,"isolated source directory"):finish();return
	var original="\n".join(selected)+"\n"
	store(tab,original)
	if not ck(model.load_source(fixture),"minimal actual rows recognized; no external icon substituted"):finish();return
	ck(model.icon(Care.IDS[0]).texture==null,"missing original icon gracefully remains absent")
	var p={"gold":72,"level":13,"inventory":{"1100014":1},"pets":{"q":{"type_id":"synthetic_guard","name":"校验宠","deployed":false,"level":1,"loyalty":50}}}
	var before=p.duplicate(true)
	var first=model.quote(p,"q",Care.IDS[0],"use")
	if not ck(first.ok,"valid guard quote"):finish();return
	store(tab,original.replace("提高10点幻兽忠诚度","提高11点幻兽忠诚度"))
	ck(not model.commit(p,first.token,persist).ok and p==before and writes==0,"even same-length changed source cannot honor stale quote")
	ck(not model.load_source(fixture) and not model.check(p,"q",Care.IDS[0],"use").ok,"new source disagrees with original verified effect")
	store(tab,original+selected[1]+"\n")
	ck(not model.load_source(fixture) and model.items.is_empty(),"duplicate item IDs fail closed")
	store(tab,"\n".join(selected.slice(0,3))+"\n")
	ck(not model.load_source(fixture),"missing item rows fail closed")
	store(tab,original)
	if not ck(model.load_source(fixture),"valid original restored"):finish();return
	var q=model.quote(p,"q",Care.IDS[0],"use");p.pets.q.loyalty=51
	var stale=p.duplicate(true)
	ck(not model.commit(p,q.token,persist).ok and stale==p and writes==0,"changed target refuses stale confirmation")
	p=before.duplicate(true)
	q=model.quote(p,"q",Care.IDS[0],"buy");model.cancel()
	ck(not model.commit(p,q.token,persist).ok and p==before and writes==0,"cancelled quote token can't be replayed")
	q=model.quote(p,"q",Care.IDS[0],"buy")
	store(Care.LOCAL,JSON.stringify({"prices":{"1100014":9}}))
	ck(not model.commit(p,q.token,persist).ok and p==before and writes==0,"live local fee change invalidates old quote")
	ck(model.load_source(fixture) and model.cfg.prices["1100014"]==9,"reopen reads validated local override")
	q=model.quote(p,"q",Care.IDS[0],"buy")
	ck(model.commit(p,q.token,persist).ok and p.gold==63 and p.inventory["1100014"]==2 and not model.commit(p,q.token,persist).ok and writes==1,"validated changed price and consumed transaction token")
	store(Care.LOCAL,JSON.stringify({"prices":{"1100014":-1}}))
	ck(not model.load_source(fixture),"negative prices rejected")
	store(Care.LOCAL,JSON.stringify({"prices":{"1100017":3}}))
	ck(not model.load_source(fixture),"unknown raw item not treated as loyalty medicine")
	store(Care.LOCAL,JSON.stringify({"enabled":false}))
	ck(not model.load_source(fixture),"local disable refuses new transactions")
	finish()
func finish():
	print("PET_CARE_GUARD ",JSON.stringify({"passed":checks-defects.size(),"failures":defects,"writes":writes,"scope":"temporary synthetic invalid-state probes with three verified external source rows, not player progression"}))
	quit(0 if defects.is_empty() else 1)
