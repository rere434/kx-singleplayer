extends SceneTree
## Lightweight production-model transaction against a private duplicate of an
## actual prior earned slot. Not a UI or a battle; no fabricated currency,
## source body, learned level, or personal win. The isolated hatch duration is
## explicitly 1s for QA and the elapsed real timer is still enforced.
const T=preload("res://game/pet_thorns_art.gd")
const Art=preload("res://game/pet_arts.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Pack=preload("res://game/egg_package.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const J=preload("res://game/pet_journal.gd")
var checks=0
var errors=[]
var proof={}
func _initialize():call_deferred("run")
func ck(ok:bool,n:String)->bool:
	checks+=1
	if not ok:errors.append(n)
	return ok
func sink(p:Dictionary)->Dictionary:
	var f=FileAccess.open("user://thorns-owned-profile.json",FileAccess.WRITE)
	if f==null:return {"ok":false}
	f.store_string(JSON.stringify(p,"",true));var r=f.get_error();f.close()
	return {"ok":r==OK}
func finish():
	print("THORNS_OWNED_SOURCE ",JSON.stringify({"passed":checks-errors.size(),"errors":errors,"proof":proof,"home":OS.get_environment("HOME")}));quit(0 if errors.is_empty() else 1)
func run():
	var root="";var prior="";var sha="";var resume=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root=a.trim_prefix("--asset-root=")
		if a.begins_with("--prior-file="):prior=a.trim_prefix("--prior-file=")
		if a.begins_with("--prior-sha="):sha=a.trim_prefix("--prior-sha=")
		if a.begins_with("--resume-file="):resume=a.trim_prefix("--resume-file=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-thorns-owned-") and sha.length()==64 and FileAccess.get_sha256(prior)==sha and not FileAccess.file_exists("user://thorns-owned-profile.json"),"isolated actual prior archive byte verified"):finish();return
	var ledger=Birth.new()
	if not ck(ledger.open(root,"").ok,"real original individual ranges"):finish();return
	var model=Pack.source(root,ledger,true)
	var prior_data=JSON.parse_string(FileAccess.get_file_as_string(prior))
	if not ck(prior_data is Dictionary and prior_data.get("profile") is Dictionary,"actual archive"):finish();return
	var old:Dictionary=prior_data.profile;var p=old.duplicate(true);var cash=Wallet.ledger(p)
	if not ck(not cash.is_empty() and int(cash.balance)>=2 and not p.pets.values().any(func(x):return x.get("type_id")==T.TYPE),"existing actually earned wallet and no previously owned lamp"):finish();return
	var h=Hatch.new()
	if resume.is_empty():
		var q=model.quote_direct(p,"10100700")
		if not ck(q.ok and q.price==2 and model.facts["10100700"].type_id==T.TYPE and model.facts["10100700"].avatar==T.BODY and model.portrait("10100700")!=null,"exact dedicated source egg, price and true original face"):finish();return
		var bought=model.purchase_direct(p,q)
		if not ck(bought.ok and Wallet.ledger(bought.profile).balance==cash.balance-2 and bought.profile.inventory.get("10100700")==1 and bought.profile.gold==p.gold and bought.profile.pets==p.pets,"actual earned wallet production debit; only new held egg"):finish();return
		p=bought.profile
		if not ck(sink(p).ok,"private duplicate purchase committed"):finish();return
	else:
		var saved=JSON.parse_string(FileAccess.get_file_as_string(resume))
		if not ck(saved is Dictionary and Wallet.ledger(saved).balance==cash.balance-2 and saved.gold==old.gold and not saved.get("egg_hatch",{}).get("job",{}).is_empty() and saved.egg_hatch.job.pet.type_id==T.TYPE and saved.egg_hatch.job.held and model.receipt_valid(saved,saved.egg_hatch.job),"resume already paid same actual egg only; no second purchase"):finish();return
		p=saved
	if not ck(h.setup(root,p,ledger,sink) and h.select_species(T.TYPE,true),"actual independent held-egg production model admission: "+h.selection_reason):finish();return
	if resume.is_empty():
		var offer=h.quote()
		if not ck(offer.ok and offer.payment=="held_egg" and offer.price==0 and offer.seconds==1 and offer.count==1,"explicit QA 1s incubation, no extra wallet debit"):finish();return
		var g=h.buy(offer.price,offer.seconds,offer.species,offer.binding,offer.payment,offer.count,offer.serial)
		if not ck(g.ok and not h.job().is_empty() and not p.inventory.has("10100700"),"actual held egg consumed once"):finish();return
	var uid=h.job().pet.birth6.uid
	await create_timer(maxf(1.0,float(h.remaining())+0.5)).timeout
	print("THORN_CLAIM_GUARD ",JSON.stringify(h.can_claim())," remaining ",h.remaining())
	var claim=h.claim()
	if not ck(claim.ok and p.pets.has(claim.pet_id) and p.pets[claim.pet_id].birth6.uid==uid and p.pets[claim.pet_id].type_id==T.TYPE and p.pets[claim.pet_id].avatar==T.BODY and p[J.KEY].individuals[uid].wins==0,"actual elapsed claim, new stable individual, honestly zero personal wins: "+str(claim)):finish();return
	var key=claim.pet_id;var a=Art.new();a.load_local(root)
	var t=a.offer(p,key,ledger)
	if not ck(t.ok and t.thorn_rank==1 and t.uid==uid and t.fee==36 and t.individual.acquisition.egg_item=="10100700","proper exact own held egg eligible under prior owner's real wins"):finish();return
	var old_gold=p.gold;var before=p.duplicate(true)
	var bad=t.duplicate(true);bad.uid="wrong"
	if not ck(not a.learn(p,bad,sink,ledger).ok and p==before,"tampered UID confirmed quote rejected, no charge"):finish();return
	if not ck(a.learn(p,t,sink,ledger).ok and p.gold==old_gold-36 and p.pets[key][T.KEY].rank==1 and p.pets[key].birth6==before.pets[key].birth6 and a.pet_row(p.pets[key]).is_empty(),"actual learned I payment on same UID only; no active menu"):finish();return
	if not ck(not a.next_rank(p,key,ledger).ok and p[J.KEY].individuals[uid].wins==0 and h.index.combat_pet(p.pets[key]).is_empty(),"no personal win; cloud missing original body refuses actual combat and II"):finish();return
	var cold=JSON.parse_string(FileAccess.get_file_as_string("user://thorns-owned-profile.json"))
	ck(a.thorn.rank_of(cold.pets[key])==1 and a.thorn.identity.individual(cold,key,ledger).uid==uid and FileAccess.get_sha256(prior)==sha,"private persisted exact identity/cost; old actual archive untouched")
	proof={"egg":"10100700","type":"100700","currency_spent":2,"silver_fee":36,"rank":1,"uid":uid,"actual_personal_wins":0,"original_body_missing":true,"verified_prior_sha":sha,"private_profile_sha":FileAccess.get_sha256("user://thorns-owned-profile.json")}
	finish()
