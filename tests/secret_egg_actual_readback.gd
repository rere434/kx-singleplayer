extends SceneTree
## Real prior reward and mature hatch outputs, strictly read-only.
const S=preload("res://game/pet_expedition.gd")
const E=preload("res://game/egg_package.gd")
const W=preload("res://game/local_spirit_shop.gd")
const J=preload("res://game/pet_journal.gd")
var checks=0
var failures=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	checks+=1
	if not ok:failures.append(label)
func run():
	var a={}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):a[arg.get_slice("=",0)]=arg.substr(arg.find("=")+1)
	for k in ["--source","--before","--after","--mixed"]:
		if not a.has(k):quit(2);return
	var logic=S.new()
	if not logic.prepare(a["--source"]):push_error(logic.error);quit(2);return
	var model=E.source(a["--source"],logic.camp.births,true)
	var profiles=[]
	var hashes={}
	for k in ["--before","--after","--mixed"]:
		var f=a[k]
		hashes[f]=FileAccess.get_sha256(f)
		var z=JSON.parse_string(FileAccess.get_file_as_string(f))
		if not z is Dictionary or not z.get("profile") is Dictionary:quit(2);return
		profiles.append(z.profile)
		var ledger=logic.ledger(z.profile)
		ck(not ledger.is_empty() and ledger.coins==5 and ledger.stones.get("0")==2 and ledger.completed==2 and ledger.aborted==1,"actual expedition account "+k)
		ck(not model.ledger(z.profile).is_empty(),"actual held egg ledger "+k)
	var old=profiles[0]
	var one=profiles[1]
	var mixed=profiles[2]
	ck(logic.ledger(old).parcels.get(E.SECRET_PARCEL)==1 and not old.has(E.SECRET_KEY) and logic.egg_quote(old).ok,"actual independently earned unopened package")
	ck(not model.secret_binding.is_empty() and model.secret_binding.type==E.SECRET_TYPE,"reviewed source, not invented foreign key")
	for i in [1,2]:
		var p=profiles[i]
		var d=logic.ledger(p)
		if d.is_empty():continue
		ck(d.parcels.is_empty() and d.parcel_history.received.get(E.SECRET_PARCEL)==1 and d.parcel_history.opened.get(E.SECRET_PARCEL)==1 and not logic.egg_quote(p).ok,"exact single reward consumed")
		var supply=model.secret_supply(p,p[E.KEY].receipts)
		ck(not supply.is_empty() and supply.count==1 and supply.started==1,"exact consumed reward provenance")
		var nonce=p[E.SECRET_KEY].receipts.keys()[0]
		var receipt=p[E.SECRET_KEY].receipts[nonce]
		var matched=0
		for pet in p.pets.values():
			if pet.get("birth6",{}).get("uid")==receipt.hatch_uid and pet.type_id==E.SECRET_TYPE and pet.birth6.acquired.get("secret_parcel_receipt")==nonce:matched+=1
		ck(matched==1,"real born distinct UID exactly once")
		var tampered=p.duplicate(true)
		tampered[E.SECRET_KEY].receipts[nonce].proof="c".repeat(64)
		ck(model.ledger(tampered).is_empty(),"altered reviewed source proof rejected")
		ck(p.gold==old.gold and p.pets.size()==old.pets.size()+i and W.ledger(p).balance==14-2*(i-1),"real gold and approved separate paid balance")
	for f in hashes:
		ck(FileAccess.get_sha256(f)==hashes[f],"input unmodified")
	print("SECRET_EGG_ACTUAL_READBACK ",JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
