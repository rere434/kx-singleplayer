extends SceneTree
## Read only a genuine prior and genuine completed host slot under the
## updated *release default*: previous isolated 1XP/100 divisor events
## must keep the rank actually earned, never recompute on new policy.
const Raw=preload("res://game/raw_collection.gd")
const Prof=preload("res://game/harvest_profession.gd")
const C=preload("res://quests/bamboo_trial/trial.gd")
const Tools=preload("res://game/production_tools.gd")
const Rest=preload("res://game/local_rest.gd")
var n=0
var errors=[]
func ck(ok:bool,why:String):
	n+=1
	if not ok:errors.append(why);printerr("HARVEST_PROFESSION_COLD_FAIL ",why)
func _initialize():call_deferred("run")
func run():
	var a={}
	for x in OS.get_cmdline_user_args():a[x.get_slice("=",0)]=x.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-harvest-prof-") or not a.has("--source") or not a.has("--before") or not a.has("--actual") or a["--before"]==a["--actual"]:quit(2);return
	var h1=FileAccess.get_sha256(a["--before"]);var h2=FileAccess.get_sha256(a["--actual"])
	var b=JSON.parse_string(FileAccess.get_file_as_string(a["--before"])).profile
	var p=JSON.parse_string(FileAccess.get_file_as_string(a["--actual"])).profile
	var r=Raw.new()
	if not r.prepare(a["--source"],true) or not r.profession_ready:quit(1);return
	ck(r.profession.policy.xp_per_unit==100 and r.profession.policy.threshold_divisor==1 and not r.profession.policy.strict_tool_level,"real release policy, no test override")
	var review=r.profession.inspect(p)
	if review.is_empty():quit(1);return
	var h=review.ledger.events
	ck(h.size()==4 and review.stats["4001"].rank==2 and review.stats["3001"].rank==2 and review.stats["4001"].xp==500 and review.stats["3001"].xp==500,"exact historical earned ranks unchanged under new default")
	var records=true
	for i in h.size():
		var e=h[i];records=records and e[6]==["121","200","120","210"][i] and int(e[8])==500 and int(e[9])==1 and int(e[10])==100 and int(e[3])==147 and int(e[12])==(0 if i<2 else 500)
	ck(records,"historical actual source jobs and independent per-event test settings retained")
	ck(r.ledger(p).cargo.is_empty() and int(p.gold)==9072 and int(b.gold)==9079,"four actual processed materials, 5 real axe plus 2 upgrade silver")
	var goods=true
	for id in ["121","200","120","210"]:
		var product=r.raw[id].product
		goods=goods and int(p.inventory.get(product,0))==int(b.inventory.get(product,0))+500
	ck(goods,"all four actual source products exact 500 increase; no duplicate")
	var before=r.production.state(b);var after=r.production.state(p)
	ck(not after.is_empty() and after.families["811"].uid==before.families["811"].uid and after.families["811"].current=="811020" and after.families["840"].uid==before.families["840"].uid and after.families["812"].current=="812010","genuine same pick/cart and real axe individual")
	ck(h[0][5]==after.families["811"].uid and h[1][5]==after.families["812"].uid and h[2][5]==after.families["811"].uid and h[3][5]==after.families["812"].uid,"four new work proofs refer to actual held UID (original pick before upgrade)")
	ck(int(p.level)==147 and p.wins==b.wins and p.xp==b.xp and Rest.owner(p)==Rest.owner(b),"no fabricated hero or ordinary battle growth")
	var budget=r.profession.record_budget(review.stats,h.size(),int(r.settings.batch_units))
	ck(budget.remaining==8188 and not budget.insufficient and FileAccess.get_sha256(a["--before"])==h1 and FileAccess.get_sha256(a["--actual"])==h2,"actual old slot and new slot unchanged; updated capacity")
	print("HARVEST_PROFESSION_COLD ",JSON.stringify({"checks":n,"errors":errors,"actual_sha":h2,"read_only":true,"budget":budget}));quit(0 if errors.is_empty() else 1)
