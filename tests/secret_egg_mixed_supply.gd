extends SceneTree
const S=preload("res://game/pet_expedition.gd")
const E=preload("res://game/egg_package.gd")
const F=preload("res://game/family_incubator.gd")
const W=preload("res://game/local_spirit_shop.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var slot=Disk.slot_path(1);var sha=""
var passed=0;var failed=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:failed.append(t)
	print("MIXED_EGG_CHECK ",t," ",v);return v
func writer(candidate:Dictionary)->Dictionary:
	var r=Disk.write_json_if_sha(slot,Disk.pack_slot(candidate,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func save_tx(r:Dictionary)->bool:
	if not r.get("ok",false) or not writer(r.profile).ok:return false
	p.assign(r.profile);return true
func done():
	print("MIXED_EGG_DONE ",JSON.stringify({"passed":passed,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"gold":p.get("gold"),"wallet":W.ledger(p).get("balance")}));quit(0 if failed.is_empty() else 1)
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-secret-egg-mixed-") and not FileAccess.file_exists(slot),"isolated genuine slot"):done();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sha=FileAccess.get_sha256(slot)
	var u=Disk.unpack_slot(Disk.read_json(slot).value);p=u.profile;world=u.world
	var old_gold=int(p.gold);var old_wallet=int(W.ledger(p).balance);var old_pets=p.pets.size()
	var logic=S.new();if not ck(logic.prepare(source),"actual source"):done();return
	var q=logic.egg_quote(p)
	if not ck(q.ok and logic.egg_open(p,q,S.Rest.now(),writer).ok,"actual earned parcel opened"):done();return
	var nonce=p[E.SECRET_KEY].receipts.keys()[0]
	var m=E.source(source,logic.camp.births,true);var buy=m.quote_direct(p,E.SECRET_EGG)
	if not ck(buy.ok and buy.price==2 and save_tx(m.purchase_direct(p,buy)),"one extra original paid crocodile egg purchased using genuine earned spirit (2)"):print(buy);done();return
	ck(int(W.ledger(p).balance)==old_wallet-2 and p.inventory.get(E.SECRET_EGG)==2 and E.secret_nonce(p,E.SECRET_EGG)=="","two true eggs with paid-first supply selection")
	f=FileAccess.open(F.OVER,FileAccess.WRITE);f.store_string('{"seconds":2}');f.close()
	var service=F.new();if not ck(service.open(m),"original four-family actual source"):done();return
	q=service.quote(p,"海洋系",E.SECRET_EGG,1,"held")
	var first=service.place(p,q)
	if not ck(save_tx(first),"first paid source starts true bay"):print(first);done();return
	var a=service.state(p).slots[first.slots[0]]
	ck(not a.pet.birth6.acquired.has("secret_parcel_receipt") and p[E.SECRET_KEY].receipts[nonce].hatch_serial==0 and E.secret_nonce(p,E.SECRET_EGG)==nonce and p.inventory.get(E.SECRET_EGG)==1,"paid UID not mislabeled; still genuine unopened reward supply")
	var second=service.place(p,service.quote(p,"海洋系",E.SECRET_EGG,1,"held"))
	if not ck(save_tx(second),"second true bay starts earned source"):print(second);done();return
	var b=service.state(p).slots[second.slots[0]];var state=m.secret_supply(p,p[E.KEY].receipts)
	ck(a.pet.birth6.uid!=b.pet.birth6.uid and b.pet.birth6.acquired.secret_parcel_receipt==nonce and p[E.SECRET_KEY].receipts[nonce].hatch_uid==b.pet.birth6.uid and state.count==1 and state.started==1 and not p.inventory.has(E.SECRET_EGG),"exactly one paid and one reward hatch, unique actual UIDs and consumed the single separate nonce")
	await create_timer(2.5).timeout
	if not ck(save_tx(service.collect(p,first.slots[0],a.id,a.pet.birth6.uid)) and save_tx(service.collect(p,second.slots[0],b.id,b.pet.birth6.uid)),"both actual matured unique individuals claimed within dynamic capacity"):done();return
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile
	ck(cold.pets.size()==old_pets+2 and int(W.ledger(cold).balance)==old_wallet-2 and int(cold.gold)==old_gold and cold.pets[a.id].birth6.uid==a.pet.birth6.uid and cold.pets[b.id].birth6.uid==b.pet.birth6.uid and not m.ledger(cold).is_empty(),"cold total stock ledger and correct individual identities, only original paid fee")
	var bad=cold.duplicate(true);bad[E.SECRET_KEY].receipts[nonce].hatch_uid=a.pet.birth6.uid
	ck(m.ledger(bad).is_empty() and not logic.egg_quote(cold).ok,"cannot assign spent reward receipt to the paid UID or open another nonexistent original parcel")
	done()
