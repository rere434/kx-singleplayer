extends SceneTree
## Actual source + read-only true archived character, negative live gates;
## independent controlled ledger/simulation shape only, never writes a save
## or pretends unavailable native geometry/entities were actually defeated.
const Source=preload("res://quests/cultivation_followup/source.gd")
const Contract=preload("res://quests/cultivation_followup/contract.gd")
const Prior=preload("res://quests/cultivation_story/contract.gd")
const PSource=preload("res://quests/cultivation_story/source.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Fox=preload("res://game/cultivation_fox_reward.gd")
const Journal=preload("res://game/pet_journal.gd")
const Owner=preload("res://game/local_rest.gd")
const Sim=preload("res://quests/cultivation_followup/sim.gd")
var good=0
var bad=[]
func check(v:bool,s:String):
	if v:good+=1
	else:bad.append(s);push_error(s)
func _initialize():
	var args={}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):args[a.get_slice("=",0)]=a.substr(a.find("=")+1)
	var root=str(args.get("--asset-root",""));var file=str(args.get("--profile",""))
	var raw=FileAccess.get_file_as_string(file);var slot=JSON.parse_string(raw)
	if not slot is Dictionary or not slot.get("profile") is Dictionary:push_error("需要真旧档只读");quit(1);return
	var p:Dictionary=slot.profile;var original=p.duplicate(true);var s=Source.new()
	if not s.prepare(root):push_error("原来源 "+str(s.gaps));quit(1);return
	var ps=PSource.new();ps.prepare(root,"")
	var prev=Prior.new();prev.set_source(ps,100)
	var births=Birth.new();var bc=births.open(root)
	var k=Contract.new();k.set_sources(s,prev,births,100)
	check(bc.ok,"true client species birth ledger")
	check(not k.config.is_empty() and not k.config.local_battle_enabled and not k.config.local_link_enabled,"local guesses off by default")
	check(not k.status(p).ok and k.state(p,true).is_empty(),"true character without proven 6132 cannot receive")
	check(not k.begin(null,p,{},123).ok and k._active==null,"missing source/current arena cannot start")
	check(k.settle(p,Sim.new(),Callable()).ok==false,"non-current battle cannot give anything")
	check(Fox.evidence(p).is_empty() and Fox.combat_pet(p,{},births).is_empty(),"no free fox for genuine unrelated character")
	if not s.species["402100"].model.ok:
		check(not Fox.pet_quote(p,births,root,k.config.fox).ok,"missing exact fox body disables actual grant")
		check(Fox.actual_species(births,root).is_empty(),"no sibling/body substitute")
	check(k.status(p).ok==false and p==original,"all negative actual gates byte/object unchanged")
	# Isolated STRUCTURAL fixture only. This tests reducers with invented
	# detached units because the true source fox/terrain are not present.
	# No current live contract, no writer and no profile mutation.
	var d={"uid":"a".repeat(64),"accepted":true,"done":0,"bag":[]}
	var sim=Sim.new();var t=s.species["402100"];var enemy={"id":"enemy1","side":"enemy","hp":100,"source_type":"402100","source_appearance":"monster_401","name":t.name}
	var other=enemy.duplicate(true);other.id="enemy2"
	sim.units={"enemy1":enemy,"enemy2":other};sim.enroll(t.template);sim.battle_id="";sim.result="win"
	var event=[]
	check(k.reduce_battle(d,"6133",sim,"cultivation-6133-fixture").is_empty(),"living controlled targets do not give materials")
	enemy.hp=0;sim._ev(event,"defeat","hero1","enemy1","attack",0)
	var once=k.reduce_battle(d,"6133",sim,"cultivation-6133-fixture")
	check(not once.is_empty() and once.bag.size()==1 and once.bag[0].item=="2010952" and once.bag[0].enemy=="enemy1","one controlled eligible defeated body -> one independent receipt")
	check(k.reduce_battle(once,"6133",sim,"cultivation-6133-fixture").is_empty(),"same event/ticket not duplicated")
	other.hp=0;other.source_appearance="monster_480";sim._ev(event,"defeat","hero1","enemy2","attack",0)
	check(k.reduce_battle(once,"6133",sim,"cultivation-6133-fixture").is_empty(),"different appearance cannot earn fox crystal")
	other.source_appearance="monster_401"
	var both=k.reduce_battle(once,"6133",sim,"cultivation-6133-fixture")
	check(not both.is_empty() and both.bag.size()==2 and both.bag[0].uid!=both.bag[1].uid,"second distinct controlled body, no exceeding original 2")
	check(k.reduce_battle(both,"6133",sim,"cultivation-6133-fixture").is_empty(),"full original requirement no further issues")
	check(k.reduce_battle(d,"6141",sim,"cultivation-6141-fixture").is_empty(),"source conflict never reduced as battle")
	var dupe=both.bag.duplicate(true);dupe[1]=dupe[0].duplicate(true)
	check(not k._bag_valid(both,"6133",dupe,true),"duplicate receipt rejected after cold validation")
	var fabricated=original.duplicate(true);fabricated[Contract.KEY]={"v":1,"uid":"a".repeat(64),"done":1,"owner":Owner.owner(p),"pre_uid":"b".repeat(64),"stamp":k.stamp(),"accepted":false,"paid":{},"bag":[]}
	check(k.state(fabricated,true).is_empty() and Fox.evidence(fabricated).is_empty(),"structural fake predecessor/paid records refuse as live authority")
	var jpet={"origin":Fox.ORIGIN,"type_id":Fox.ID,"avatar":Fox.BODY,"birth6":{"acquired":{"route":Fox.ORIGIN,"type_id":Fox.ID,"avatar":Fox.BODY,"receipt":"cultivation-6133:"+"c".repeat(64)}}}
	var acquired=Journal.proof(jpet)
	check(acquired.get("route")==Fox.ORIGIN,"new journal shape independent of actual grant authority")
	var j=Journal.fresh();var uid="cult-fox-"+"c".repeat(64)
	j.individuals[uid]={"key":"fixture_fox","type":"402100","name":"秘色狐","fp":"d".repeat(64),"born":{"hp":7,"mp":5,"atk":3,"def":1,"agi":2,"luck":0},"acq":acquired,"released":true,"entered":false,"wins":0,"earned":0,"created":false}
	check(Journal.valid(j),"detached structural journal fixture compatible (not a real fox grant)")
	var wrong=j.duplicate(true);wrong.individuals[uid].acq.receipt="cultivation-6133:"+"e".repeat(64)
	check(not Journal.valid(wrong),"journal receipt cannot be assigned to another UID")
	# Controlled predecessor/award SHAPE alone cannot establish current
	# real authority. Verify same deterministic UID used at issuance, never
	# invoke a writer or attach a pretend imported body.
	var fixture=original.duplicate(true);var owner=Owner.owner(fixture)
	fixture[Prior.KEY]={"owner":owner,"uid":"b".repeat(64),"phase":5,"paid":{"6131":{},"6132":{}},"stamp":"f".repeat(64)}
	var paid={"id":"6133","original_xp":5000,"original_gold":3000,"xp_divisor":100,"silver_divisor":100,"xp":50,"silver":30,"materials":both.bag.duplicate(true),"issued":[]}
	for item in ["181011","180011"]:paid.issued.append({"id":item,"count":1,"uid":JSON.stringify([d.uid,"6133",item,1],"",true).sha256_text()})
	fixture[Contract.KEY]={"v":1,"uid":d.uid,"done":1,"owner":owner,"pre_uid":"b".repeat(64),"stamp":k.stamp(),"accepted":false,"paid":{"6133":paid},"bag":[]}
	var e=Fox.evidence(fixture)
	check(not e.is_empty() and e.uid.begins_with("cult-fox-"),"pure structural deterministic reward UID after two unique receipts")
	paid.fox_uid=e.uid;paid.fox_birth_source="f".repeat(64);paid.fox_mp=60
	check(k._paid(fixture[Contract.KEY],"6133",paid),"atomic planned original reward receipt shape")
	check(k.state(fixture,true).is_empty(),"even correct planned shape lacks real 6132/terrain authority")
	if not s.species["402100"].model.ok:
		check(not Fox.issue(fixture,births,root,k.config.fox).ok and not fixture.get("pets",{}).has(e.key),"no birth or award from a source-only synthetic receipt")
	jpet.avatar="monster_480";check(Journal.proof(jpet).is_empty(),"journal wrong body rejected")
	check(Fox.combat_pet(fabricated,jpet,births).is_empty(),"journal shape or fake progress cannot authorize combat")
	check(raw==FileAccess.get_file_as_string(file) and p==original,"true input slot byte/object unchanged; no save or actual battle run")
	print("CULTIVATION_FOLLOWUP_RUNTIME ",JSON.stringify({"checks":good,"failed":bad,"actual_source_only":true,"detached_reducer_fixture":true,"gaps":s.gaps}))
	quit(0 if bad.is_empty() else 1)
