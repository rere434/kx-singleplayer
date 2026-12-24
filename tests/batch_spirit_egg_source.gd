extends SceneTree
const Packs=preload("res://game/egg_package.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const EGG="10100800"
var checked=0;var failures=[]
func _initialize():call_deferred("run")
func ck(ok,why:String):
	checked+=1
	if not ok:failures.append(why)
	return ok
func finish():print("BATCH_EGG_SOURCE ",JSON.stringify({"passed":checked-failures.size(),"failures":failures}));quit(0 if failures.is_empty() else 1)
func run():
	var root_path="";var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):root_path=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	var births=Birth.new()
	if not ck(births.open(root_path,"").ok and FileAccess.file_exists(seed),"actual originals and prior paid cold slot"):finish();return
	var s=Packs.source(root_path,births,true);var sha=FileAccess.get_sha256(seed)
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var w=Wallet.ledger(p)
	if not ck(w.balance==43 and w.count==2 and s.direct_ledger(p).record.spent==5,"ordinary existing 10 wins/2 paid receipts required"):finish();return
	var proposal=s.quote_direct_batch(p,EGG,3);var one=s.quote_direct(p,EGG)
	if not ck(proposal.ok and one.ok and one.price==3 and proposal.total==9,"two quote routes from same audited full price"):finish();return
	for key in ["total","price","binding","serial","stock","owner","balance","offer_mode","limit"]:
		var bad=proposal.duplicate(true);bad[key]=0 if bad[key] is int else "invalid"
		if bad[key]==proposal[key]:bad[key]=-1
		ck(not s.purchase_direct_batch(p,bad).ok,"changed "+key+" rejected")
	var bad_count=proposal.duplicate(true);bad_count.count=2
	ck(not s.purchase_direct_batch(p,bad_count).ok,"quantity changed without fresh total rejected")
	ck(not s.purchase_direct(p,proposal).ok and not s.purchase_direct_batch(p,one).ok,"single/batch receipt APIs cannot consume each other's quote")
	var tx=s.purchase_direct_batch(p,proposal);if not ck(tx.ok,"real batch dry candidate"):finish();return
	var c=tx.profile;var d=c[Packs.DIRECT_KEY];var cw=Wallet.ledger(c)
	ck(w.balance==43 and cw.balance==34 and d.spent==14 and cw.count==5 and c.inventory[EGG]==3 and not p.inventory.has(EGG),"no mutation to previous slot; exactly three real receipts")
	var removed=c.duplicate(true);removed[Packs.DIRECT_KEY].receipts.erase("4")
	ck(s.direct_ledger(removed).is_empty(),"missing one receipt invalidates complete dedicated ledger")
	var doubled=c.duplicate(true);doubled[Packs.DIRECT_KEY].receipts["4"].uid=doubled[Packs.DIRECT_KEY].receipts["3"].uid
	ck(s.direct_ledger(doubled).is_empty(),"duplicated per-egg receipt invalidates ledger")
	var stock=c.duplicate(true);stock.inventory[EGG]=2
	ck(s.ledger(stock).is_empty(),"count is conserved exactly, no partially persisted stock")
	var skew=c.duplicate(true);skew[Wallet.KEY].balance+=1
	ck(s.ledger(skew).is_empty(),"wallet and item cannot diverge")
	var tamper=c.duplicate(true);tamper[Packs.DIRECT_KEY].receipts["3"].price=1
	ck(s.ledger(tamper).is_empty(),"one changed unit price invalidates stock")
	ck(not s.purchase_direct_batch(c,proposal).ok and not s.purchase_direct(c,one).ok,"previous single and bulk quote stale after accepted batch")
	var last_single=s.purchase_direct(p,one)
	ck(last_single.ok and last_single.profile.inventory[EGG]==1 and Wallet.ledger(last_single.profile).balance==40 and not s.purchase_direct_batch(last_single.profile,proposal).ok,"legacy single purchase stays valid and makes prior bulk quote stale")
	var policy_test="user://batch-limit-source-probe.json"
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-batch-egg-source-") and not FileAccess.file_exists(policy_test),"only write disposable private policy checks"):finish();return
	for value in [{},{"max_count":0},{"max_count":31},{"max_count":1.5},{"max_count":"3"},{"max_count":true},{"max_count":3,"extra":2}]:
		var f=FileAccess.open(policy_test,FileAccess.WRITE);f.store_string(JSON.stringify(value));f.close()
		ck(Packs.batch_limit(policy_test)==0,"bad policy rejected "+JSON.stringify(value))
	for val in [1,3,30]:
		var f=FileAccess.open(policy_test,FileAccess.WRITE);f.store_string(JSON.stringify({"max_count":val}));f.close()
		ck(Packs.batch_limit(policy_test)==val,"permitted local cap "+str(val))
	ck(FileAccess.get_sha256(seed)==sha,"original cold save byte-identical")
	finish()
