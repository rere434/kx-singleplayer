extends SceneTree
const N=preload("res://game/native_production_counter.gd")
const Raw=preload("res://game/raw_collection.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const World=preload("res://world/kx_world.gd")
const Refine=preload("res://game/mineral_refining.gd")
const Rest=preload("res://game/local_rest.gd")
var n=0;var errors=[];var writes=0
func fixture_write(_p:Dictionary)->Dictionary:
	writes+=1;return {"ok":false}
func ck(ok:bool,msg:String)->bool:
	n+=1;if not ok:errors.append(msg);printerr("CITY_PROCESS_FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-city-production-") or not args.has("--source") or not args.has("--slot"):quit(2);return
	var source=args["--source"];var extra=args.get("--supplement","");var slot=args["--slot"];var hash=FileAccess.get_sha256(slot)
	var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var proof=N.new()
	if not ck(proof.prepare(source) and proof.fresh(true) and proof.physical=="centercity03" and proof.facts.size()==2,"actual 5670 independent MapDestination/NpcID/GameMap two exact rows"):quit(1);return
	ck(proof.facts["7316"].name=="石大郎" and proof.facts["7316"].cell==[252,269] and proof.facts["7316"].kind==1 and proof.facts["7317"].name=="林木森" and proof.facts["7317"].cell==[252,276] and proof.facts["7317"].kind==2,"actual current source coords and distinct processing specialty")
	ck(proof.mark(source,"1000","7316",Vector2i(252,269),"centercity03") and not proof.mark(source,"9000","7316",Vector2i(252,269),"centercity03") and not proof.mark(source,"1000","7316",Vector2i(211,101),"centercity03"),"exact route marker only; shared map/old guide coords not substituted")
	var f=FileAccess.open(Refine.OVER,FileAccess.WRITE);f.store_string('{"enabled":true}');f.close()
	var raw=Raw.new()
	if not ck(raw.prepare(source,true) and raw.ledger(p).cargo.get("121",0)==10000 and raw.ledger(p).cargo.get("200",0)==5000,"actual original prior 15k loaded same cart; isolated refining switched on for candidate ledger only"):quit(1);return
	ck(Compare.same_data(N.amount(raw,p,1),{"121":10000}) and Compare.same_data(N.amount(raw,p,2),{"200":5000}),"actual original seven types partitioned, no generic fabricated materials")
	var now=Rest.now();var ore=raw.process_cargo(p,now,1)
	if not ck(ore.ok and Compare.same_data(raw.ledger(ore.profile).cargo,{"200":5000}),"ore candidate leaves wood in original cargo"):printerr("ORE_REASON ",ore.get("message","")," / ",JSON.stringify(raw.ledger(ore.get("profile",{})).get("cargo",{})));quit(1);return
	ck(int(ore.profile.inventory.get("4112100",0))==int(p.inventory.get("4112100",0))+10000 and ore.profile.inventory.get("4120000",0)==p.inventory.get("4120000",0),"actual 10000 original grade1 brass output only")
	ck(not raw.process_cargo(ore.profile,now,1).ok and not raw.process_cargo(p,now,9).ok,"repeat absent family / unsupported service kind rejected")
	var book_before=Refine.inspect(p);var book_after=Refine.inspect(ore.profile)
	ck(not book_before.is_empty() and not book_after.is_empty() and book_after.ledger.events.size()==book_before.ledger.events.size()+1 and book_after.ledger.events[-1][1]=="process" and book_after.ledger.events[-1][2]=="121" and book_after.ledger.events[-1][3]==10000,"only actual converted ore adds one provenance credit, no wood/extra grant")
	var wood=raw.process_cargo(ore.profile,now,2)
	if not ck(wood.ok and raw.ledger(wood.profile).cargo.is_empty(),"subsequent wood candidate only takes retained wood"):quit(1);return
	ck(int(wood.profile.inventory.get("4120000",0))==int(p.inventory.get("4120000",0))+5000 and int(wood.profile.inventory.get("4112100",0))==int(ore.profile.inventory.get("4112100",0)),"wood output no duplicated brass")
	ck(Compare.same_data(wood.profile.get(Refine.KEY),ore.profile.get(Refine.KEY)) and wood.profile.gold==p.gold and wood.profile.wins==p.wins and Compare.same_data(wood.profile.get(Raw.Production.KEY),p.get(Raw.Production.KEY)),"same real tool/currency/wins/refining ledger, wood cannot mint ore credit")
	var combined=raw.process_cargo(p,now)
	ck(combined.ok and raw.ledger(combined.profile).cargo.is_empty() and Compare.same_data(combined.profile.inventory,wood.profile.inventory) and Compare.same_data(combined.profile.get(Refine.KEY),wood.profile.get(Refine.KEY)),"legacy whole-cart practice result unchanged")
	var full=p.duplicate(true);full.inventory["4112100"]=Raw.CAP
	ck(not raw.process_cargo(full,now,1).ok and raw.ledger(full).cargo.get("200",0)==5000 and raw.ledger(full).cargo.get("121",0)==10000,"cap overflow rejects all requested family, all original raw still held")
	var w=World.new();w.size=Vector2(900,600);w.set_avatar_enabled(false);w.set_supplement_root(extra);root.add_child(w)
	if not ck(w.setup(source,"bamboo"),"load actual ordinary original map for invalid service location"):w.free();quit(1);return
	ck(proof.at(w,source,true).is_empty() and not proof.begin(raw,p,w,source,proof.facts["7316"]).ok,"actual unrelated map cannot open original city processor")
	# UI construction/denial fixture only: intentionally bypass offer() to check the
	# button's independent guard; still on actual unrelated bamboo, never a city sale.
	var host=preload("res://world/native_production_host.gd").new();w.add_child(host);host.setup(w,p,source,fixture_write);host.facts=proof;host.raw=raw
	ck(not host.offer() and not host.blocked(),"actual F offer refuses unrelated original terrain")
	host.row=proof.facts["7316"].duplicate(true);host.row.foot=w.state().cell;host._open()
	await process_frame
	ck(host.blocked() and host.pane.name=="OriginalProductionCounter" and host.title_.text.contains("黄铜") and host.title_.text.contains("5000"),"explicit UI-only fixture shows actual selected ore and retained other type")
	host.start_btn.pressed.emit()
	ck(host.job.is_empty() and writes==0,"even directly opened invalid UI cannot start/commit original city transaction")
	host.close();await process_frame
	var local_city=false
	if proof.parser.installed:
		local_city=true
		for id in ["7316","7317"]:
			var row=proof.facts[id]
			# Read-only candidate placement on actual decoded source map; not an actual player journey or payout.
			if not ck(w.setup(source,proof.physical) and w.restore_state({"map":proof.physical,"logical_arrival":"1000","cell":row.cell,"leader":0,"zoom":1.1}),"actual city original safe source cell "+id):continue
			w.resume_world()
			var here=proof.at(w,source,true)
			ck(not here.is_empty() and here.id==id and here.domain=="1000" and here.cell==row.cell,"actual complete map and exact original counter proof "+id)
			if here.is_empty():continue
			var t=proof.begin(raw,p,w,source,here);ck(t.ok and t.parts==N.amount(raw,p,int(row.kind)),"real local terrain begins candidate work quote "+id)
			if t.ok:
				var q=proof.finish(raw,p,w,source,t);ck(q.ok and raw.ledger(q.profile).cargo.size()==1,"memory-only candidate processed exactly requested family "+id)
				var altered=t.duplicate(true);altered.here.foot=[0,0];ck(not proof.finish(raw,p,w,source,altered).ok,"wrong original counter foot rejects candidate")
	else:
		ck(proof.why.contains("缺主根城图") and proof.at(w,source,true).is_empty(),"cloud source missing actual city; no fake original service")
		if args.has("--require-city"):ck(false,"requested actual full city proof, no real city DMap")
	ck(raw.ledger(p).cargo.get("121",0)==10000 and raw.ledger(p).cargo.get("200",0)==5000 and FileAccess.get_sha256(slot)==hash,"no actual source slot write or new products")
	print("NATIVE_PRODUCTION_GUARD ",JSON.stringify({"checks":n,"errors":errors,"native_city_present":local_city,"facts":proof.facts,"fixture_candidate_materials":[10000,5000]}));w.free();quit(0 if errors.is_empty() else 1)
