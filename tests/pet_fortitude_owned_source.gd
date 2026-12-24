extends SceneTree
## Actual production purchase/hatch/education model, isolated copy of an
## honestly acquired currency archive. No UI or cloud body combat. 1s QA
## incubation is explicitly local; personal wins and stats remain real.
const H=preload("res://game/pet_fortitude_art.gd")
const A=preload("res://game/pet_arts.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Pack=preload("res://game/egg_package.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Wallet=preload("res://game/local_spirit_shop.gd")
const J=preload("res://game/pet_journal.gd")
var passed=0
var errors=[]
var receipts=[]
func _initialize():call_deferred("run")
func ck(ok:bool,n:String)->bool:
	if ok:passed+=1
	else:errors.append(n)
	return ok
func sink(p:Dictionary)->Dictionary:
	var f=FileAccess.open("user://fortitude-owned-profile.json",FileAccess.WRITE)
	if f==null:return {"ok":false}
	f.store_string(JSON.stringify(p,"",true));var err=f.get_error();f.close()
	return {"ok":err==OK}
func finish():
	print("FORTITUDE_OWNED_SOURCE ",JSON.stringify({"passed":passed,"errors":errors,"receipts":receipts,"home":OS.get_environment("HOME"),"profile_sha":FileAccess.get_sha256("user://fortitude-owned-profile.json")}))
	quit(0 if errors.is_empty() else 1)
func run():
	var source="";var prior="";var sha="";var resume="";var resume_sha=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--prior-file="):prior=a.trim_prefix("--prior-file=")
		if a.begins_with("--prior-sha="):sha=a.trim_prefix("--prior-sha=")
		if a.begins_with("--resume-file="):resume=a.trim_prefix("--resume-file=")
		if a.begins_with("--resume-sha="):resume_sha=a.trim_prefix("--resume-sha=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-fortitude-owned-") and FileAccess.get_sha256(prior)==sha and sha.length()==64 and not FileAccess.file_exists("user://fortitude-owned-profile.json"),"actual isolated prior archive"):finish();return
	var ledger=Birth.new()
	if not ck(ledger.open(source,"").ok,"actual original six-value source"):finish();return
	var pack=Pack.source(source,ledger,true);var data=JSON.parse_string(FileAccess.get_file_as_string(prior))
	if not ck(data is Dictionary and data.get("profile") is Dictionary,"true prior profile"):finish();return
	var old:Dictionary=data.profile;var p=old.duplicate(true);var w=Wallet.ledger(p)
	if not ck(not w.is_empty() and w.balance>=4 and p.gold>=72 and not p.pets.values().any(func(v):return H.SPEC.has(v.get("type_id"))),"actual available earned currency, no prior fortitude pets"):finish();return
	var art=A.new();art.load_local(source)
	var h=Hatch.new();var shared=null
	var targets=["401600","413500"]
	if resume!="":
		# The first run's actual paid/claimed Mengma is immutable. Resume it,
		# not a second purchase or edited avatar. Both original archives are
		# independently SHA-frozen and compared to the same original balance.
		if not ck(FileAccess.get_sha256(resume)==resume_sha and resume_sha.length()==64,"actual first-purchase archive hash"):finish();return
		var paid=JSON.parse_string(FileAccess.get_file_as_string(resume))
		var rkeys=paid.pets.keys().filter(func(k):return paid.pets[k].get("type_id")=="401600")
		if not ck(rkeys.size()==1 and paid.gold==old.gold-36 and Wallet.ledger(paid).balance==w.balance-2 and paid.wins==old.wins and paid.pets.size()==old.pets.size()+1,"resume exact first actual purchase/learning preexisting ledger"):finish();return
		var key=rkeys[0];var proof=art.fortitude.owned(paid,key,ledger)
		if not ck(not proof.is_empty() and proof.wins==0 and proof.acquisition.egg_item=="10401600" and art.fortitude.rank_of(paid.pets[key])==1,"already paid actual same UID I"):finish();return
		receipts.append({"type":"401600","egg":"10401600","uid":proof.uid,"key":key,"price":2,"lesson":36,"rank":1,"actual_personal_wins":0,"body_missing":true})
		p=paid;targets=["413500"]
	for sid in targets:
		var egg=H.SPEC[sid][2];var before=p.duplicate(true);var balance=Wallet.ledger(p).balance;var q=pack.quote_direct(p,egg)
		if not ck(q.ok and q.price==2 and pack.facts[egg].type_id==sid and pack.facts[egg].avatar=="monster_"+H.SPEC[sid][1] and pack.portrait(egg)!=null,"original dedicated price, face, actual egg "+sid+": "+str(q)):finish();return
		var bought=pack.purchase_direct(p,q)
		if not ck(bought.ok and Wallet.ledger(bought.profile).balance==balance-2 and bought.profile.gold==before.gold and bought.profile.inventory[egg]==1 and bought.profile.pets==before.pets,"one independent real earned wallet debit "+sid):finish();return
		p=bought.profile
		if not ck(sink(p).ok,"private actual purchase stored"):finish();return
		if not ck(h.setup(source,p,ledger,sink,Callable(),shared) and h.select_species(sid,true),"actual held-egg selection "+sid+" "+h.selection_reason):finish();return
		shared=h.index
		var offer=h.quote()
		if not ck(offer.ok and offer.price==0 and offer.payment=="held_egg" and offer.count==1 and offer.seconds==1,"actual held egg, QA 1s, no extra silver"):finish();return
		var started=h.buy(offer.price,offer.seconds,offer.species,offer.binding,offer.payment,offer.count,offer.serial)
		if not ck(started.ok and not h.job().is_empty() and not p.inventory.has(egg),"actual incubation consumed once"):finish();return
		var uid=h.job().pet.birth6.uid
		var until=Time.get_ticks_msec()+12000
		while h.remaining()>0 and Time.get_ticks_msec()<until:await create_timer(.1).timeout
		await create_timer(.25).timeout
		if not ck(h.can_claim().ok,"actual elapsed 1s QA interval: "+str(h.can_claim())):finish();return
		var claimed=h.claim()
		if not ck(claimed.ok and p.pets.get(claimed.get("pet_id"),{}).get("type_id")==sid and p.pets[claimed.pet_id].birth6.uid==uid and p[J.KEY].individuals[uid].wins==0,"actual new exact individual: "+str(claimed)):finish();return
		var key=claimed.pet_id
		var lesson=art.offer(p,key,ledger)
		if not ck(lesson.ok and lesson.skill==H.ID and lesson.fortitude_rank==1 and lesson.fee==36 and lesson.uid==uid and lesson.individual.acquisition.egg_item==egg,"actual same individual learning I "+str(lesson)):finish();return
		var cash=p.gold;var unchanged=p.duplicate(true);var other=lesson.duplicate(true);other.uid="not-this-individual"
		if not ck(not art.learn(p,other,sink,ledger).ok and unchanged==p,"cross-UID quote rejects atomically"):finish();return
		if not ck(art.learn(p,lesson,sink,ledger).ok and p.gold==cash-36 and p.pets[key][H.KEY].rank==1 and p.pets[key][H.KEY].uid==uid and p.pets[key].birth6==unchanged.pets[key].birth6 and p.pets[key].attrs==unchanged.pets[key].attrs and p.pets[key].total_stars==0,"actual only I rank paid, no stats/mana edits"):finish();return
		if not ck(not art.next_rank(p,key,ledger).ok and h.index.combat_pet(p.pets[key]).is_empty(),"zero actual personal wins blocks II; actual source model unavailable"):finish();return
		receipts.append({"type":sid,"egg":egg,"uid":uid,"key":key,"price":2,"lesson":36,"rank":1,"actual_personal_wins":0,"body_missing":true})
	var cold=JSON.parse_string(FileAccess.get_file_as_string("user://fortitude-owned-profile.json"))
	if not ck(receipts[0].uid!=receipts[1].uid and Wallet.ledger(cold).balance==w.balance-4 and cold.gold==old.gold-72 and cold.pets.size()==old.pets.size()+2 and cold.wins==old.wins and cold.local_immortal_progress_v1==old.local_immortal_progress_v1 and FileAccess.get_sha256(prior)==sha and (resume=="" or FileAccess.get_sha256(resume)==resume_sha),"two separate actual unchanged-side-effect purchases/learns, no fabricated battle or original prior archive update"):finish();return
	for v in receipts:
		if not ck(art.fortitude.rank_of(cold.pets[v.key])==1 and art.fortitude.owned(cold,v.key,ledger).uid==v.uid,"both exact earned own I records survive persisted reload"):finish();return
	finish()
