extends SceneTree
## Read only actual pre-upgrade / fully paid host slot; no transaction or
## new work started. Useful after integrated feature merges.
const Raw=preload("res://game/raw_collection.gd")
const T=preload("res://game/production_tools.gd")
var count=0;var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:count+=1
	else:errors.append(s)
	return v
func done():
	print("PRODUCTION_TOOLS_COLD ",JSON.stringify({"passed":count,"failed":errors}));quit(0 if errors.is_empty() else 1)
func run():
	var src="";var before="";var after=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):src=a.trim_prefix("--source=")
		elif a.begins_with("--before="):before=a.trim_prefix("--before=")
		elif a.begins_with("--after="):after=a.trim_prefix("--after=")
	if not ck(FileAccess.file_exists(before) and FileAccess.file_exists(after),"both actual source slots exist"):done();return
	var sh0=FileAccess.get_sha256(before);var sh1=FileAccess.get_sha256(after);var p0=JSON.parse_string(FileAccess.get_file_as_string(before)).profile;var p1=JSON.parse_string(FileAccess.get_file_as_string(after)).profile
	var g=Raw.new()
	if not ck(g.prepare(src) and g.production_ready and g.production.rows.size()==110,"true original tool source"):
		done();return
	var l0=g.ledger(p0);var l1=g.ledger(p1);var d=g.production.state(p1)
	if not ck(not l0.is_empty() and not l1.is_empty() and not d.is_empty() and d.families.size()==2,"cold old raw and two genuine new tool account records"):
		done();return
	var pick=d.families.get("811",{});var cart=d.families.get("840",{})
	ck(not pick.is_empty() and pick.current=="811021" and pick.steps.size()==2 and pick.steps[0].stone==1 and pick.steps[1].fee==2 and g.tool_info(g.tool_for("121",p1)).effect==121,"actual original level2 good pick, paid stone/fee chain")
	ck(not cart.is_empty() and cart.current=="840021" and cart.steps.size()==2 and cart.steps[0].fee==2 and cart.steps[1].stone==1 and cart.uid!=pick.uid,"actual same independent upgraded cart UID")
	ck(T.hold(p1,"812")=="812010" and not p1.inventory.has(T.STONE) and p1.gold==17 and p1.wins==2 and p0.wins==1 and p0.gold==57,"actual funds and other tool conservation")
	ck(g.capacity(p0)==10000 and g.capacity(p1)==15000 and g.cargo_total(l1)==15000 and l1.cargo.get("121")==10000 and l1.cargo.get("200")==5000,"actual >old capacity persisted")
	ck(is_equal_approx(g.duration("121",p0),15.2) and is_equal_approx(g.duration("121",p1),12.8),"original source-based duration difference")
	ck(not g.upgrade_quote(p1,"840","quality").ok and not g.upgrade_quote(p1,"811","level").ok,"loaded cart prevents any upgrade")
	ck(FileAccess.get_sha256(before)==sh0 and FileAccess.get_sha256(after)==sh1,"both actual files remained untouched")
	done()
