extends SceneTree
## The prior actual ascended character + actual egg and secret-coin forge
## result, copied into a new slot. New genuine secret source reward,
## actual refinement/merge UI, subsequent earned/egg accounting. No仙兽 creator.
const Hub=preload("res://game/pet_paradise.gd")
const Stone=preload("res://game/pet_stone_workshop.gd")
const L=preload("res://game/pet_stone_ledger.gd")
const S=preload("res://game/pet_expedition.gd")
const E=preload("res://game/egg_package.gd")
const W=preload("res://game/local_spirit_shop.gd")
const Disk=preload("res://app/persistence.gd")
const Star=preload("res://game/local_star_assessment.gd")
var p={};var world={};var sha="";var slot=Disk.slot_path(1);var blocked=false
var paradise;var page;var passes=0;var failed=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passes+=1
	else:failed.append(t)
	print("STONE_CHECK ",t," ",v);return v
func writer(c:Dictionary)->Dictionary:
	if blocked:return {"ok":false,"message":"explicit isolated write refusal"}
	var r=Disk.write_json_if_sha(slot,Disk.pack_slot(c,world,"5670"),sha)
	if r.ok:sha=r.sha256
	return r
func now()->int:return int(Time.get_unix_time_from_system())
func end():
	if is_instance_valid(page):page.free()
	if is_instance_valid(paradise):paradise.free()
	print("STONE_DONE ",JSON.stringify({"passed":passes,"failed":failed,"slot":ProjectSettings.globalize_path(slot),"stone":p.get(L.KEY,{}),"account":p.get(S.KEY,{}),"wallet":W.ledger(p).get("balance"),"gold":p.get("gold")}));quit(0 if failed.is_empty() else 1)
func earned(s,task:String,amount:int)->bool:
	var q=s.preview(p,task,["hatched_1"],now())
	if not ck(q.ok and q.chance==10000 and q.duration==1,"actual original "+task+" dispatch under explicitly fast test policy"):print(q);return false
	var d=s.dispatch(p,q,now(),writer)
	if not d.ok:print(d);return false
	await create_timer(1.3).timeout
	var r=s.settlement_quote(p,d.uid,false,now())
	if not ck(r.ok and r.coins==amount and s.settle(p,r,now(),writer).ok,"actual elapsed original task "+task+" and real claim"):print(r);return false
	return true
func run():
	var source="";var seed="";var resumed=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
		elif a=="--mixed-resume":resumed=true
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-stone-proof-") and not FileAccess.file_exists(slot),"isolated genuine previously earned stone and forge slot"):end();return
	var f=FileAccess.open(slot,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close();sha=FileAccess.get_sha256(slot)
	var d=Disk.unpack_slot(Disk.read_json(slot).value);p=d.profile;world=d.world
	if resumed:
		resume_mixed(source);return
	var gold=int(p.gold);var wallet=int(W.ledger(p).balance)
	if not ck(gold==15963 and wallet==70 and int(p[S.KEY].stones.get("0"))==3 and int(p[S.KEY].coins)==2 and p[S.KEY].parcels.size()==3 and not p.has(L.KEY),"actual prior source three stones, real gear and unopened rewards"):end();return
	f=FileAccess.open(S.LOCAL,FileAccess.WRITE);f.store_string('{"time_divisor":9000,"probability_denominator":1,"star_bonus_bp_per_star":0}');f.close()
	root.size=Vector2i(1120,680);paradise=preload("res://app/pet_paradise_page.gd").new();root.add_child(paradise);paradise.size=Vector2(1100,640);paradise.persist_profile=writer;paradise.setup(p,source)
	paradise.buttons["3"].pressed.emit();var hub=paradise.logic
	var q=hub.quote(p,"3")
	if not ck(q.ok and hub.stone_source.crystals.size()==9 and hub.stone_source.rates.size()==124 and hub.stone_source.prices.size()==9,"actual original 9 crystals, 124×9 rows and true four-slot synthesis GUI"):print(q);print(hub.stone_source.error if hub.stone_source!=null else "missing");end();return
	var model=hub.stone_source;var s=model.secret
	ck(model.rates["100300"]["0"]=={"per_stone_raw":2500,"max_stones":4} and model.prices["0"].purchase_raw==68 and model.prices["8"].purchase_raw==17280 and not hub.quote(p,"8").ok,"exact original 5670 stone stage, Bubu probability source, unproven quality facility still blocked")
	paradise.build_button.pressed.emit();paradise.verify.get_ok_button().pressed.emit();paradise.verify.hide();await process_frame
	if not ck(hub.can_open(p,"3").ok and int(p.gold)==gold-100 and not p.has(L.KEY),"actual build flight station fee, no fake gift or pet"):end();return
	var facility=func(candidate):return hub.can_open(candidate,"3").ok
	ck(not model.quote(p,"refine","2014856",1,facility).ok and not model.quote(p,"refine","2014892",1,facility).ok,"absent real crystal and unearned higher-grade both refused")
	if not await earned(s,"86",23):end();return
	d=s.ledger(p)
	if not ck(int(d.stones["0"])==4 and d.parcels.get("2014856")==1 and int(d.coins)==25 and int(d.spent)==10,"actual original task86 award 2014856 initial crystal, prior ordinary forge unchanged"):end();return
	page=preload("res://app/pet_stone_page.gd").new();root.add_child(page);page.size=Vector2(1100,660);page.setup(p,source,hub,writer);await process_frame
	var b=page.board.find_child("StoneRefine_2014856",true,false)
	if not ck(b!=null and not b.disabled,"actual real acquired initial crystal visible in synthesis window"):end();return
	var saved_sha=sha
	b.pressed.emit();page.verify.get_cancel_button().pressed.emit();page.verify.hide();await process_frame
	ck(not p.has(L.KEY) and sha==saved_sha,"cancel original crystal leaves exact prior ledger/file")
	b=page.board.find_child("StoneRefine_2014856",true,false);b.pressed.emit();blocked=true;page.verify.get_ok_button().pressed.emit();page.verify.hide();blocked=false;await process_frame
	ck(not p.has(L.KEY) and int(p[S.KEY].parcels.get("2014856"))==1 and sha==saved_sha,"write refusal no original crystal or stone loss")
	page.board.find_child("StoneRefine_2014856",true,false).pressed.emit();page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	var book=model.ledger(p)
	if not ck(not book.is_empty() and book.record.receipts.size()==1 and int(book.money.stones["0"])==5 and not book.money.parcels.has("2014856") and book.money.parcel_history.opened.get("2014856")==1,"actual original initial crystal→one configured grade0, old stone migration only from 4 present"):print(page.feedback);end();return
	ck(not model.quote(p,"refine","2014856",1,facility).ok and not model.quote(p,"merge","8",4,facility).ok,"no repeat refine or fictitious grade9")
	page.board.find_child("StoneQty4",true,false).pressed.emit();page.board.find_child("StoneMerge",true,false).pressed.emit()
	if not ck(page.pending.get("chance")==10000 and page.pending.get("qty")==4,"actual four original slot intervention with disclosed default local 100%, no claimed original formula"):end();return
	var before_merge=page.pending.duplicate(true)
	page.verify.get_ok_button().pressed.emit();page.verify.hide();await process_frame
	book=model.ledger(p)
	if not ck(not book.is_empty() and book.record.receipts.size()==2 and int(book.money.stones.get("0"))==1 and int(book.money.stones.get("1"))==1 and book.record.receipts[1].used==4 and book.record.receipts[1].made==1,"actual four grade0 consumed, one grade1 gained, unique receipts"):print(page.feedback);end();return
	ck(not model.apply(p,before_merge,facility,writer,now()).ok and not model.quote(p,"merge","0",2,facility).ok,"stale quote or insufficient actual low-grade stone rejected")
	var altered=p.duplicate(true);altered[L.KEY].receipts[1].grade=1
	ck(model.ledger(altered).is_empty(),"tampered synthetic output grade not admitted")
	page.tab("pet");await process_frame
	var pre=model.pet_preview(p,"starter");var stars=Star.new();var cap=0
	for k in Star.KEYS:cap+=int(stars.cfg.weights[k])
	ck(pre.ok and not pre.gate and int(cap/1000)==35 and page.board.find_child("PetAscentLocked",true,false).disabled,"actual kept pet below original90, current initial-score cap35, no fabricated ascension")
	# New true settlement after workshop migrates its earned history, then
	# original reward egg uses same mixed parcel guard.
	if not await earned(s,"1",4):end();return
	book=model.ledger(p)
	if not ck(not book.is_empty() and int(book.money.stones["0"])==2 and int(book.money.stone_history.received["0"])==6 and int(book.money.stone_history.used["0"])==4 and int(book.money.coins)==29,"actual later secret reward updates cumulative stone history"):end();return
	var egg=s.egg_quote(p,"2014870")
	if not ck(egg.ok and s.egg_open(p,egg,now(),writer).ok and not model.ledger(p).is_empty(),"actual original egg reward coexists with true refined crystal history"):print(egg);end();return
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile
	book=model.ledger(cold)
	var f0=hub.forging_ready()
	var gear=hub.forge_source.ledger(cold) if f0 else {}
	ck(not book.is_empty() and book.record.receipts.size()==2 and int(book.money.parcel_history.opened["2014856"])==1 and int(book.money.parcel_history.opened["2014870"])==1 and int(book.money.stones["0"])==2 and int(book.money.stones["1"])==1 and int(cold.inventory["10100200"])==1 and int(cold.gold)==gold-100 and int(W.ledger(cold).balance)==wallet and not gear.is_empty() and gear.held.size()==1 and gear.money.coins==29,"true cold mixed crystal/stone/egg and old gear/coin custody, no fake pet ascent")
	end()

func resume_mixed(source:String)->void:
	var hub=Hub.new()
	if not ck(hub.prepare(source) and hub.can_open(p,"3").ok and hub.forging_ready(),"actual prior cold finished stone/build/forge source"):end();return
	var model=hub.stone_source;var s=model.secret;var before=model.ledger(p)
	if not ck(not before.is_empty() and before.record.receipts.size()==2 and before.money.stones=={"0":2.0,"1":1.0} and int(before.money.coins)==29 and int(before.money.parcel_history.opened["2014856"])==1,"actual old completed stone and later earned source retained"):print(before);end();return
	var egg=s.egg_quote(p,"2014870")
	if not ck(egg.ok and s.egg_open(p,egg,now(),writer).ok,"actual new egg operation from old true profile with verified crystal receipt"):print(egg);end();return
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile;var a=model.ledger(cold);var gear=hub.forge_source.ledger(cold)
	ck(not a.is_empty() and a.record.receipts.size()==2 and int(a.money.parcel_history.opened["2014856"])==1 and int(a.money.parcel_history.opened["2014870"])==1 and int(a.money.stones["0"])==2 and int(a.money.stones["1"])==1 and int(cold.inventory["10100200"])==1 and int(cold.gold)==15863 and int(W.ledger(cold).balance)==70 and not gear.is_empty() and gear.held.size()==1 and gear.money.coins==29,"true cold mixed crystal, stone, original egg/gear/coin custody, no fake pet ascent")
	var tamper=cold.duplicate(true);tamper[L.KEY].receipts[0].parcel="2014892"
	ck(s.ledger(tamper).is_empty() and E.source(source,s.camp.births,true).ledger(tamper).is_empty(),"both real source ledgers reject mismatched other grade crystal receipt")
	end()
