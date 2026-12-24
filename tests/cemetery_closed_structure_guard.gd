extends SceneTree
## STRUCTURE-ONLY test, no user reward, site, movement, or real completion
## represented here. Prior continuous F/author-surface integration test
## proves gameplay; this cheap guard exercises post-load option closure and
## stronger ancestry/custody invariants without replaying the 18-chain.
const C=preload("res://quests/bulk_native/catalog.gd")
const K=preload("res://quests/bulk_native/contract.gd")
const H=preload("res://game/school_heart_ledger.gd")
const R=preload("res://quests/bulk_native/reviewed_cemetery.gd")
const Disk=preload("res://app/persistence.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Owner=preload("res://game/yuan_ying.gd")
var n=0
var errors=[]
func _initialize():call_deferred("run")
func ck(b:bool,s:String)->bool:
	n+=1;print("CEMETERY_STRUCTURE_",("OK " if b else "FAIL "),s)
	if not b:errors.append(s)
	return b
func done():
	print("CEMETERY_STRUCTURE_GUARD ",JSON.stringify({"checks":n,"errors":errors,"purpose":"authored ledger shape only; no site or real receipt","player_writes":0}))
	quit(0 if errors.is_empty() else 1)
func source_record(c,id:String,d:Dictionary,phase:int)->Dictionary:
	var q=c.rows[id];var prior=d.records.get(q.previous,{})
	var r={"uid":K.uid(d.uid,id,q.stamp),"stamp":q.stamp,"phase":phase,"kind":q.kind,"previous":q.previous,"prior_proof":prior.get("receipt",""),"item":q.item,"bag":{},"original":q.reward.duplicate(true),"hero_divisor":100,"silver_divisor":100,"hero":0,"silver":0,"receipt":""}
	if q.has("reviewed"):
		var kind="field" if q.kind=="field" else "heart" if q.reviewed.heart else "alt"
		r.extra={"variant":kind,"tool":q.reviewed.tool,"done":{},"heart_units":1 if kind=="heart" else 0}
		if kind=="field":
			if phase==1:
				r.bag[R.TOOL]=1
				r.bag["2011333"]=1;r.extra.done["2011333"]=R.point_uid(r.uid,"2011333")
			else:
				for z in q.reviewed.goals:r.extra.done[z.item]=R.point_uid(r.uid,z.item)
	if phase==2:r.hero=floori(float(q.reward.hero)/100);r.silver=floori(float(q.reward.gold)/100);r.receipt=K.receipt(r)
	return r
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-bulk-proof-"):quit(3);return
	var old_hash=FileAccess.get_sha256(args[1]);var p=Disk.unpack_slot(Disk.read_json(args[1]).value).profile
	var policy={"allow_auto16_manual":true,"allow_closed_root_manual":true,"local_task_satchel":true,"reviewed_cemetery":true,"heart_units":1}
	if not ck(Disk.write_json(C.LOCAL,policy).ok,"isolated structure test options"):done();return
	var c=C.new();if not ck(c.prepare(args[0]),"genuine source metadata, no terrain or actual player writes"):done();return
	var d=K.blank();d.uid="d".repeat(64);d.owner=Owner.owner(p)
	# All states in this test are deliberately authored ledger shapes for the
	# structural parser, not claimed gameplay or durable rewards.
	for i in range(5):
		var id=R.CHAIN[i];d.records[id]=source_record(c,id,d,1 if id=="6601" else 2)
	p[K.KEY]=d
	var model=K.new();model.setup(c,100);var active=p.duplicate(true)
	if not ck(not K.ledger(p).is_empty() and model.status(p,"6601",false).target.item=="2011334","authored one-point-partial shape retains shovel; next point is exact second"):done();return
	policy.reviewed_cemetery=false
	if not ck(Disk.write_json(C.LOCAL,policy).ok,"close extra local option"):done();return
	var strict=C.new();strict.prepare(args[0]);model.setup(strict,100)
	ck(model.status(p,"6601",false).blocked!="" and Compare.same_data(p,active) and K.ledger(p).records["6601"].bag.size()==2,"closure blocks new action without removing already held task-only shovel/point")
	# Candidate shape for checking two independent wallet sources, not a
	# completed historical user record. Only verified gameplay test pays.
	d.records["6601"]=source_record(c,"6601",d,2)
	d.records["6602"]=source_record(c,"6602",d,1)
	p[K.KEY]=d
	var candidate=p.duplicate(true);candidate[K.KEY].records["6602"]=source_record(c,"6602",candidate[K.KEY],2)
	var bad=candidate.duplicate(true);bad.inventory["2011659"]=10
	ck(not H.stage_bulk_heart_reward(p,bad,"6602"),"extra unreceipted inventory at award stage rejects")
	if not ck(H.stage_bulk_heart_reward(p,candidate,"6602") and H.inspect(candidate).hearts==1,"one exact candidate source stage with no inventory side-effect, no school qualification"):done();return
	ck(not H.stage_bulk_heart_reward(candidate,candidate.duplicate(true),"6602"),"same signed source UID cannot issue again")
	var snapshot=candidate.duplicate(true)
	ck(model.status(candidate,"6602",false).phase==2 and model.status(candidate,"6602",false).blocked.contains("永久") and H.inspect(candidate).hearts==1 and Compare.same_data(candidate,snapshot),"closed option retains earned valid heart and old completed no-repeat")
	var orphan=candidate.duplicate(true);orphan[K.KEY].records.erase("6601")
	ck(K.ledger(orphan).is_empty() and H.inspect(orphan).is_empty(),"reviewed receipt without exact predecessor invalid")
	var bypass=candidate.duplicate(true);var r=bypass[K.KEY].records["6602"];r.previous="6600";r.prior_proof=bypass[K.KEY].records["6600"].receipt;r.receipt=K.receipt(r)
	ck(K.ledger(bypass).is_empty(),"new reviewed receipt cannot point to alternate existing previous ID")
	ck(FileAccess.get_sha256(args[1])==old_hash,"genuine source history file unchanged")
	done()
