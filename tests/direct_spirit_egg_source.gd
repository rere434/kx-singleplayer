extends SceneTree
## Non-persistent acceptance from the previous legitimately earned save.
const Packs=preload("res://game/egg_package.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Shop=preload("res://game/local_spirit_shop.gd")
var results=[];var failures=[]
func _initialize():call_deferred("run")
func ck(ok:bool,explanation:String):
	results.append(explanation)
	if not ok:failures.append(explanation)
func run():
	var src="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		elif a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var births=Birth.new()
	if not births.open(src,"").ok or not FileAccess.file_exists(seed):ck(false,"requires original 5670 directory and an actual earned slot");finish();return
	var source=Packs.source(src,births,true);var original=JSON.parse_string(FileAccess.get_file_as_string(seed));var before=FileAccess.get_sha256(seed)
	if not original is Dictionary or not original.get("profile") is Dictionary:ck(false,"unreadable actual slot");finish();return
	var p=original.profile
	if not ck_seed(p):finish();return
	var rejected=["10100910","10402300","10412900","10212900"]
	var choices=["10200600","10202040","10403000","10403100","10201800","10200800"]
	ck(choices.all(func(e):return source.facts.has(e) and source.portrait(e)!=null and source.direct_rows.has(e)),"six required real DDS and original dedicated price rows")
	ck(rejected.all(func(e):return not source.direct_rows.has(e) and not source.quote_direct(p,e).ok),"conflicting price, differently named egg and unmatched species not treated as verified sale")
	var q=source.quote_direct(p,choices[0])
	if not q.ok:ck(false,"cannot quote against real source");finish();return
	var bad=q.duplicate(true);bad.price=1
	ck(not source.purchase_direct(p,bad).ok,"display price cannot override verified original price")
	var one=source.purchase_direct(p,q)
	if not one.ok:ck(false,"real dry-run purchase candidate failed");finish();return
	var copy=one.profile;var q2=source.quote_direct(copy,choices[0]);var two=source.purchase_direct(copy,q2)
	ck(q2.ok and q2.stock==1 and q2.serial==1 and two.ok,"two explicit independent purchases of same type permitted")
	if not two.ok:finish();return
	var second=two.profile;var records=second[Packs.DIRECT_KEY].receipts
	ck(int(second.inventory[choices[0]])==2 and records["1"].uid!=records["2"].uid and records["1"].price==2 and records["2"].price==2 and Shop.ledger(second).balance==44,"distinct paid receipts and correct remaining balance on repeated type")
	var cold=JSON.parse_string(JSON.stringify(second));ck(source.direct_ledger(cold).counts=={choices[0]:2} and not source.ledger(cold).is_empty(),"cold repeated purchase conserves counts")
	var wrong=cold.duplicate(true);wrong.inventory[choices[0]]=1
	ck(source.ledger(wrong).is_empty(),"mismatched held quantity cannot start incubation")
	var old=cold.duplicate(true);old[Packs.DIRECT_KEY].receipts["1"].binding=""
	ck(source.ledger(old).is_empty(),"unverifiable old price row cannot open held resource")
	ck(not source.purchase_direct(cold,q).ok,"stale confirmation cannot submit in a newer wallet revision")
	ck(FileAccess.get_sha256(seed)==before and not p.has(Packs.DIRECT_KEY),"dry run left source save byte-identical")
	finish()
func ck_seed(p:Dictionary)->bool:
	var w=Shop.ledger(p);var ok=not w.is_empty() and w.balance==48 and w.earned==48 and w.spent==0 and not p.has(Packs.DIRECT_KEY)
	ck(ok,"expected existing ten-win earned wallet, not synthetic starting cash");return ok
func finish():
	print("DIRECT_SPIRIT_SOURCE_GUARD ",JSON.stringify({"passed":results.size()-failures.size(),"failed":failures}));quit(0 if failures.is_empty() else 1)
