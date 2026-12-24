extends SceneTree
## Genuine already-ascended slot, actual paid one egg, real wait, actual
## dispatch/settle (explicit faster local rules), construction and visible forge.
const P=preload("res://game/pet_paradise.gd")
const F=preload("res://game/pet_forging.gd")
const E=preload("res://game/egg_package.gd")
const H=preload("res://game/family_incubator.gd")
const S=preload("res://game/pet_expedition.gd")
const W=preload("res://game/local_spirit_shop.gd")
const Disk=preload("res://app/persistence.gd")
var p={};var world={};var sha="";var path=Disk.slot_path(1)
var page;var paradise;var passes=0;var failed=[];var blocked=false
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passes+=1
	else:failed.append(t)
	print("FORGE_CHECK ",t," ",v);return v
func writer(c:Dictionary)->Dictionary:
	if blocked:return {"ok":false,"message":"explicit isolated CAS refusal fixture"}
	var r=Disk.write_json_if_sha(path,Disk.pack_slot(c,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func write_tx(r:Dictionary)->bool:
	if not r.get("ok",false):print(r);return false
	if not writer(r.profile).ok:return false
	p.assign(r.profile);return true
func same_counts(a:Dictionary,b:Dictionary)->bool:
	if a.size()!=b.size():return false
	for key in a:
		if not b.has(key) or not int(a[key])==int(b[key]):return false
	return true
func now()->int:return int(Time.get_unix_time_from_system())
func end():
	if is_instance_valid(page):page.free()
	if is_instance_valid(paradise):paradise.free()
	print("FORGE_DONE ",JSON.stringify({"passed":passes,"failed":failed,"slot":ProjectSettings.globalize_path(path),"gold":p.get("gold"),"wallet":W.ledger(p).get("balance"),"forge":p.get(F.KEY,{})}));quit(0 if failed.is_empty() else 1)
func run():
	var seed="";var source="";var cold_only=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
		elif a=="--cold-only":cold_only=true
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-forge-proof-") and not FileAccess.file_exists(path),"isolated prior actual ascended slot"):end();return
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_buffer(FileAccess.get_file_as_bytes(seed));file.close();sha=FileAccess.get_sha256(path)
	var saved=Disk.unpack_slot(Disk.read_json(path).value);p=saved.profile;world=saved.world
	if cold_only:
		var x=P.new()
		if not ck(x.prepare(source) and x.can_open(p,"5").ok,"actual final cold source/paid construction"):end();return
		var model=x.forge_source;var zoo=model.ledger(p)
		var facility=func(candidate):return x.can_open(candidate,"5").ok
		if not ck(not zoo.is_empty() and zoo.pending.is_empty() and zoo.held.size()==1 and zoo.money.coins==2 and zoo.money.spent==10,"real prior clean receipt cold, exactly one held item"):end();return
		var original_sha=FileAccess.get_sha256(path)
		ck(not model.collect(p,zoo.held[0].uid,facility,writer).ok and same_counts(zoo.money.parcels,{"2014870":1,"2014876":1,"2014875":1}) and same_counts(zoo.money.stones,{"0":3}) and original_sha==FileAccess.get_sha256(path),"repeat collect refused, original reward parcels/stone untouched")
		end();return
	var gold=int(p.gold);var balance=int(W.ledger(p).balance)
	if not ck(gold==16063 and balance==72 and not p.has(F.KEY),"actual prior paid four buildings, genuine existing currency"):end();return
	file=FileAccess.open(S.LOCAL,FileAccess.WRITE);file.store_string('{"time_divisor":900,"probability_denominator":1,"star_bonus_bp_per_star":0}');file.close()
	file=FileAccess.open(H.OVER,FileAccess.WRITE);file.store_string('{"seconds":2}');file.close()
	file=FileAccess.open(F.LOCAL,FileAccess.WRITE);file.store_string('{"next_tier_bp":10000}');file.close()
	root.size=Vector2i(1120,665)
	paradise=preload("res://app/pet_paradise_page.gd").new();root.add_child(paradise);paradise.size=Vector2(1100,640);paradise.persist_profile=writer;paradise.setup(p,source);await process_frame
	var hub=paradise.logic;paradise.buttons["5"].pressed.emit()
	var open_=hub.quote(p,"5")
	if not ck(open_.ok and not hub.can_open(p,"5").ok and hub.forge_source.rows.size()==480 and hub.forge_source.equip.size()==480 and hub.forge_source.prices.size()==5,"actual original construction and 480×13 equipment rows/5 prices verified"):print(open_);print(hub.forge_source.error if hub.forge_source!=null else "missing forge");end();return
	var forge=hub.forge_source
	ck(forge.prices["1"].coins==10 and forge.prices["5"].coins==160 and forge.prices["4"].summon_raw==40 and forge.rows["600011"]["0"]==[0,500,72],"actual source price differs historical screen; raw summon cost not silently charged")
	ck(not hub.quote(p,"8").ok,"unrestored quality facility remains blocked; stone workshop has separate actual guard")
	paradise.build_button.pressed.emit();paradise.verify.get_ok_button().pressed.emit();paradise.verify.hide();await process_frame
	if not ck(hub.can_open(p,"5").ok and int(p.gold)==gold-100 and W.ledger(p).balance==balance and not p.has(F.KEY),"real paid original forge building no fake reward"):print(paradise.note.text);end();return
	var facility=func(candidate):return hub.can_open(candidate,"5").ok
	ck(not forge.quote(p,1,facility).ok,"zero real earned coin cannot forge")
	var s=forge.secret
	var m=E.source(source,s.camp.births,true);var h=H.new()
	if not ck(h.open(m) and h.eligible_family("10100300")=="海洋系","actual new Bubu original direct family/portrait source"):end();return
	var q=h.quote(p,"海洋系","10100300",1,"exchange")
	if not ck(q.ok and q.total==2 and write_tx(h.place(p,q)),"actual paid two already-earned spirit egg starts"):print(q);end();return
	var j=h.state(p).slots[q.slots[0]]
	await create_timer(2.5).timeout
	if not ck(write_tx(h.collect(p,q.slots[0],j.id,j.pet.birth6.uid)) and int(W.ledger(p).balance)==balance-2 and p.pets[j.id].birth6.uid==j.pet.birth6.uid,"actual wait, original Bubu acquired, wallet consumed exactly two"):end();return
	var station=s.camp.station_quote(p,"roster",j.id)
	if not ck(station.ok and s.camp.station(p,station,now(),writer).ok and not p.pets.has(j.id),"real camp resident from paid original hatch"):print(station);end();return
	for task in ["1","3","5"]:
		var start=s.preview(p,task,[j.id],now())
		if not ck(start.ok and start.duration==1 and start.chance==10000,"real original task dispatch "+task):print(start);end();return
		var job=s.dispatch(p,start,now(),writer)
		if not job.ok:print(job);end();return
		await create_timer(1.3).timeout
		var claim=s.settlement_quote(p,job.uid,false,now())
		if not ck(claim.ok and s.settle(p,claim,now(),writer).ok and claim.coins==4,"actual completed source task and earned coin "+task):print(claim);end();return
	var earned=s.ledger(p)
	if not ck(int(earned.coins)==12 and int(earned.earned)==12 and int(earned.spent)==0 and int(earned.stones["0"])==3,"genuine 12 earned secret coins, original rewards remain"):end();return
	page=preload("res://app/pet_forging_page.gd").new();root.add_child(page);page.size=Vector2(1100,640);page.setup(p,source,hub,writer);await process_frame
	var first=page.board.find_child("ForgeTier1",true,false)
	ck(first!=null and not first.disabled and page.board.find_child("ForgeTier2",true,false).disabled,"actual five-tier UI gates unearned next tier")
	first.pressed.emit();page.verify.get_cancel_button().pressed.emit();page.verify.hide();await process_frame
	ck(int(s.ledger(p).coins)==12 and not p.has(F.KEY),"actual cancel no coin or gear")
	first=page.board.find_child("ForgeTier1",true,false);first.pressed.emit();blocked=true;page.verify.get_ok_button().pressed.emit();page.verify.hide();blocked=false;await process_frame
	ck(int(s.ledger(p).coins)==12 and not p.has(F.KEY),"writer refusal preserves currency and gear")
	first=page.board.find_child("ForgeTier1",true,false);first.pressed.emit();var prior=page.pending.duplicate(true);page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var d=forge.ledger(p)
	if not ck(not d.is_empty() and d.pending.size()==1 and d.money.coins==2 and d.money.spent==10 and d.tickets.get("2")==1,"actual 10 coin forge with deterministic configured 100% next chance"):print(page.feedback);end();return
	var item=d.pending[0];var original=forge.equip[item.item]
	ck(forge.equip.has(item.item) and forge.rows[item.item].size()==13 and not p.inventory.has(item.item) and not forge.apply(p,prior,facility,writer,now()).ok and not forge.quote(p,2,facility).ok,"actual original gear separate from player inventory; stale confirmation and insufficient next-tier balance blocked")
	var refused=p.duplicate(true);refused[F.KEY].receipts[0].item="641124"
	ck(forge.ledger(refused).is_empty(),"tampered different item rejected by receipt outcome proof")
	var all=page.board.find_child("ForgePickAll",true,false);blocked=true;all.pressed.emit();blocked=false;await process_frame
	ck(forge.ledger(p).pending.size()==1,"failed storage write retains real waiting gear")
	page.board.find_child("ForgePickAll",true,false).pressed.emit();await process_frame
	var cold=Disk.unpack_slot(Disk.read_json(path).value).profile
	var final=forge.ledger(cold)
	ck(final.pending.is_empty() and final.held.size()==1 and final.held[0].uid==item.uid and final.held[0].item==item.item and int(final.money.coins)==2 and int(cold.gold)==gold-100 and int(W.ledger(cold).balance)==balance-2 and s.camp.ledger(cold).stationed[j.id].pet.birth6.uid==j.pet.birth6.uid,"real take-all cold preserves unique item, genuine camp pet, actual paid silver/spirit, only 10 earned coins spent")
	ck(not forge.collect(cold,item.uid,facility,writer).ok and same_counts(cold[S.KEY].parcels,earned.parcels) and same_counts(cold[S.KEY].stones,earned.stones),"repeat collect refused, original reward parcels/stone untouched")
	page.mode("storage");await process_frame
	ck(page.board.find_child("ForgeItem_"+item.uid,true,false)!=null,"actual independent equipment storage visible after receipt")
	print("FORGE_ITEM ",JSON.stringify(original))
	end()
