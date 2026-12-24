extends SceneTree
## Genuine distinct previously earned egg outputs. Only reads two private QA saves.
const S=preload("res://game/pet_expedition.gd")
const E=preload("res://game/egg_package.gd")
const W=preload("res://game/local_spirit_shop.gd")
var passes=0
var failures=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	if ok:passes+=1
	else:failures.append(label)
func run():
	var a={}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):a[arg.get_slice("=",0)]=arg.substr(arg.find("=")+1)
	for k in ["--source","--before","--after"]:
		if not a.has(k):quit(2);return
	var logic=S.new()
	if not logic.prepare(a["--source"]):push_error(logic.error);quit(2);return
	var m=E.source(a["--source"],logic.camp.births,true)
	ck(m.secret_bindings.size()==10 and not m.secret_bindings.has("2014878"),"actual ten reviewed bridges, unknown locked")
	var records=[]
	var shas={}
	for k in ["--before","--after"]:
		var f=a[k]
		shas[f]=FileAccess.get_sha256(f)
		var x=JSON.parse_string(FileAccess.get_file_as_string(f))
		if not x is Dictionary or not x.get("profile") is Dictionary:quit(2);return
		records.append(x.profile)
		ck(not m.ledger(x.profile).is_empty() and not logic.ledger(x.profile).is_empty(),"actual persisted provenance and expedition "+k)
	var old=records[0]
	var p=records[1]
	var d=logic.ledger(p)
	ck(not d.is_empty() and d.coins==9 and d.stones.get("0")==3 and d.completed==3 and d.aborted==1 and d.parcels.is_empty(),"actual new exploration receipt and conserved rewards")
	ck(p.gold==old.gold and W.ledger(p).balance==W.ledger(old).balance and p.pets.size()==old.pets.size()+1,"actual one new earned individual without paid deduction")
	var supply=m.secret_supply(p,p[E.KEY].receipts)
	ck(not supply.is_empty() and supply.count==2 and supply.started==2 and supply.counts.get("10100200")==1 and supply.counts.get("10100300")==1,"separate earned species counts")
	var past=old[E.SECRET_KEY].receipts
	var now_=p[E.SECRET_KEY].receipts
	var nonce=past.keys()[0]
	ck(now_.get(nonce)==past[nonce] and p.pets.hatched_31==old.pets.hatched_31,"original crocodile provenance and UID wholly unchanged")
	ck(p.pets.hatched_32.type_id=="100300" and p.pets.hatched_32.birth6.uid!=p.pets.hatched_31.birth6.uid,"actual distinctive Bubu birth")
	var other=""
	for id in now_:
		if id!=nonce:other=id
	ck(other!="" and p.pets.hatched_32.birth6.acquired.get("secret_parcel_receipt")==other and now_[other].hatch_uid==p.pets.hatched_32.birth6.uid,"true new Bubu reward nonce and UID exactly associated")
	if other!="":
		var bad=p.duplicate(true)
		bad[E.SECRET_KEY].receipts[other].egg="10100200"
		ck(m.ledger(bad).is_empty(),"can't relabel Bubu award as crocodile")
	for f in shas:ck(FileAccess.get_sha256(f)==shas[f],"read-only source receipt")
	print("SECRET_BATCH_ACTUAL_READBACK ",JSON.stringify({"passed":passes,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
