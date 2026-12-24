extends "res://tests/test_local_routes.gd"
## Authored test maps/items/quest are ONLY an interface/transaction fixture.
## No genuine original full cross-map quest is available in the development sample.
const H=preload("res://quests/handoff/contract.gd")
const World=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
var gate
var world
var p={}
var received=false
var accepted_pre=false
var evidence=[]
const ID="930001"
const PRE="930000"
var slot=""
var def=""
var local=""
func done():
	if is_instance_valid(world):world.free();world=null
	print("HANDOFF_CONTRACT ",JSON.stringify({"passed":checks,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func must(ok:bool,label:String)->bool:check(ok,label);return ok
func _previous(id:String)->bool:return id==PRE and accepted_pre
func write_result(next:Dictionary)->Dictionary:return Disk.write_json(slot,Disk.pack_slot(next,world.save_state(),"authored fixture"))
func write_bad(_next:Dictionary)->Dictionary:return {"ok":false}
func on_f(logical:String,npc:String,cell:Vector2i):received=gate.contact(p,world,logical,npc,cell,_previous)
func key_f():
	received=false;var e=InputEventKey.new();e.pressed=true;e.keycode=KEY_F;world._unhandled_key_input(e)
func step_walk():
	for i in 600:
		if world.state().steps_left==0:break
		world._process(.04)
func setup_fixture()->Dictionary:
	for folder in ["ini/sdb_tsv","map/map","map/puzzle","ani","img"]:DirAccess.make_dir_recursive_absolute(base.path_join(folder))
	put("ini/GameMap.dat","[70001]\nFile=map/map/fixturea.dmap\n[70002]\nFile=map/map/fixtureb.dmap\n")
	put("ini/MapFlagNPC.ini","[9001]\nMapID=70001\nPos=1,1\nTips=FixtureA\n[9002]\nMapID=70002\nPos=3,3\nTips=FixtureB\n")
	binary_map();DirAccess.rename_absolute(base+"/map/map/f.dmap",base+"/map/map/fixturea.dmap");DirAccess.copy_absolute(base+"/map/map/fixturea.dmap",base+"/map/map/fixtureb.dmap")
	var pul=PackedByteArray();pul.resize(274);write_ascii(pul,0,"PUZZLE");write_ascii(pul,8,"ani/f.ani");pul.encode_u32(264,1);pul.encode_u32(268,1);buf("map/puzzle/f.pul",pul)
	put("ani/f.ani","[Puzzle0]\nFrame0=img/t.png\n")
	var img=Image.create_empty(4,4,false,Image.FORMAT_RGBA8);img.fill(Color.GREEN);img.save_png(base+"/img/t.png")
	var start="[FixtureA 9001 70001 1 1]";var finish_="[FixtureB 9002 70002 3 3]";var objective="将FixtureToken带给[npc FixtureB 9002 70002 3 3][chk_item 1 930010 1]";var content="Authored fixture: FixtureA hands you exactly one FixtureToken to deliver to FixtureB."
	var text="[quest_id:"+ID+"]\nType=31\nName=Authored cross-map fixture\nCanAccept=0\nLv_min=1\nLv_max=300\nRank=1\nAuto=2\nFirst=1\nprequest="+PRE+"\nmap=0\nSex=0\nBeginNpcID="+start+"\nFinishNpcID="+finish_+"\nPrize=经验:12345 元婴经验:6789\nIntentionDesp=Author-owned test item only\nIntentAmount=1\nIntention0="+objective+"\nContent="+content+"\n"
	put("ini/Questinfo.dat",text);put("ini/QuestInfo2.dat",entry_("99"))
	put("ini/sdb_tsv/ItemType.tsv","uID\tszName\tstrTypeDesc\n930010\tFixtureToken\t任务物品\n")
	var plan={"id":ID,"book":"Questinfo.dat","start":start,"end":finish_,"kind":"transfer","objective":objective,"previous":PRE,"item":"930010","item_name":"FixtureToken","supply":"npc_grant","reviewed":true,"content_sha":content.sha256_text(),"note":"Entirely authored example; not KX original."}
	var config={"schema":"kx.source-handoff/1","enabled":false,"hero_xp_divisor":100,"owner_bound":true,"plans":[plan]}
	put("definition.json",JSON.stringify(config));put("overlay.json",JSON.stringify({"enabled":true}))
	return {"raw":text,"config":config,"admitted":{"70001":"fixturea","70002":"fixtureb"}}
func run():
	base=OS.get_environment("KX_HANDOFF_FIXTURE").simplify_path()
	var sample="";var supplement=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sample="):sample=a.trim_prefix("--sample=")
		if a.begins_with("--supplement="):supplement=a.trim_prefix("--supplement=")
	if not base.is_absolute_path() or not base.get_file().begins_with("kx-handoff-fixture-") or not DirAccess.get_files_at(base).is_empty() or sample=="":quit(3);return
	def=base+"/definition.json";local=base+"/overlay.json";slot=base+"/slot-fixture.json"
	# Real source audit. Even turning on the local setting alone cannot authorize an incomplete original contract.
	for id in ["3551","3552"]:
		var real=H.new()
		check(not real.load_local(sample,supplement,id,{"10089":"5topure05-01"},100,H.BASE,""),"real "+id+" defaults off")
		var r=real.readiness();evidence.append({"actual_id":id,"gaps":r.gaps,"start":r.facts.get("start",{}),"end":r.facts.get("end",{}),"item":r.facts.get("item","")})
		if not must(r.facts.get("item","")==("2011201" if id=="3551" else "2011202") and "缺原物理地图 map/map/newdesert.dmap" in r.gaps and not r.ok,"real source item and exact missing map proof"):done();return
	put("allow-only.json",JSON.stringify({"enabled":true}))
	var real=H.new();check(not real.load_local(sample,supplement,"3551",{"10089":"5topure05-01","2080":"newdesert"},100,H.BASE,base+"/allow-only.json") and not real.readiness().ok,"toggle + claimed map mapping cannot manufacture missing full original map or supply evidence")
	DirAccess.remove_absolute(base+"/allow-only.json")
	# Distinct authored fixture. Both original-named logical regions belong solely to this synthetic data.
	var f=setup_fixture();gate=H.new();p={"version":1,"level":13,"xp":0,"gold":0,"pets":{},"inventory":{},"claimed":[],"created_role":{"version":1,"leader":0,"school_id":4,"name":"FixtureHero","avatar":"player_0001","starter_type":"402500","opening_mode":"adventure"}}
	var before=p.duplicate(true)
	check(not gate.load_local(base,"",ID,f.admitted,100,def,""),"fixture valid source still off until explicit opt-in")
	check(not gate.load_local(base,"",ID,{"70001":"fixturea"},100,def,local),"both maps must have actual normal-travel binding")
	put("bad-overlay.json",JSON.stringify({"enabled":true,"reviewed":true}))
	check(not gate.load_local(base,"",ID,f.admitted,100,def,base+"/bad-overlay.json"),"user overlay cannot certify original identity")
	if not must(gate.load_local(base,"",ID,f.admitted,100,def,local),"both fixture map layers actually decoded, original shape and task item checked"):evidence.append(gate.readiness());done();return
	check(gate.status(p,_previous).has("blocked") and not gate.confirm(p,null,0,_previous,write_bad).ok and p==before,"predecessor proof required, no remote item or XP")
	accepted_pre=true;root.size=Vector2i(1024,650)
	world=World.new();root.add_child(world);world.size=Vector2(1000,640);world.set_avatar_enabled(false)
	if not must(world.setup(base,"fixturea") and world.state().external and not world.state().tour,"actual engine reads authored first scene"):done();return
	world.source_quest_requested.connect(on_f)
	check(not gate.confirm(p,world,0,_previous,write_result).ok,"no confirm before F")
	if not must(gate.route(p,world,_previous) and world.state().steps_left>0,"actual first path, no teleport"):done();return
	key_f();check(not received,"F while walking cannot bind contact")
	step_walk();key_f()
	if not must(received and world.state().cell==[1,1],"actual F signal at authored first NPC"):done();return
	check(DirAccess.make_dir_absolute(slot+".writing")==OK,"isolated original writer lock")
	check(not gate.confirm(p,world,0,_previous,write_result).ok and p==before and not FileAccess.file_exists(slot),"actual lock blocks pickup, no free test item")
	DirAccess.remove_absolute(slot+".writing")
	if not must(gate.confirm(p,world,0,_previous,write_result).ok and p[H.KEY][ID].bag.size()==1 and p[H.KEY][ID].bag.get("930010")==1 and p.inventory.is_empty() and p.xp==0 and FileAccess.file_exists(slot),"only private task bag from first explicit NPC and one write"):done();return
	check(gate._hex_uid(p[H.OWNER_KEY].uid) and p[H.KEY][ID].owner_uid==p[H.OWNER_KEY].uid,"unique task ledger UID generated only at actual successful acceptance")
	var raw=FileAccess.get_file_as_bytes(slot)
	check(not gate.confirm(p,world,1,_previous,write_result).ok and not gate.route(p,world,_previous) and world.state().map=="fixturea" and FileAccess.get_file_as_bytes(slot)==raw,"cross-map contract cannot magically move player to next NPC or pay remotely")
	# Emulate an authorized host map selection with real KXWorld map install.
	# No claim of original gateway/Win11 or actual 3551/3552 completion.
	if not must(world.switch_map("fixtureb") and world.state().map=="fixtureb","actual fixture second map installed by explicit host action"):done();return
	# The host, not the task, persists its explicit fixture map transition.
	if not must(write_result(p).ok,"actual fixture host persists second map separately"):done();return
	var back=Disk.read_json(slot);var saved=Disk.unpack_slot(back.value)
	raw=FileAccess.get_file_as_bytes(slot);p=saved.profile
	world.free();world=World.new();root.add_child(world);world.size=Vector2(1000,640);world.set_avatar_enabled(false);world.source_quest_requested.connect(on_f)
	if not must(world.setup(base,"fixtureb") and world.restore_state(saved.world) and world.state().map=="fixtureb","cold reconstructed fixture world from actual saved map"):done();return
	gate=H.new()
	if not must(gate.load_local(base,"",ID,f.admitted,100,def,local) and gate.status(p,_previous).get("phase",-1)==1 and not gate.confirm(p,world,1,_previous,write_result).ok,"real disk round trip preserves isolated item and requires new F"):evidence.append({"status":gate.status(p,_previous),"saved":p.get(H.KEY,{}),"stamp":gate._receipt_stamp});done();return
	if not must(gate.route(p,world,_previous),"actual path to second authored NPC"):done();return
	step_walk();key_f()
	if not must(received and world.state().cell==[3,3],"actual second onsite F"):done();return
	put("ini/Questinfo.dat",f.raw+"\n; changed in our test copy")
	check(not gate.confirm(p,world,1,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==raw and p[H.KEY][ID].bag.size()==1 and p[H.KEY][ID].bag.get("930010")==1,"changed source suppresses payment")
	put("ini/Questinfo.dat",f.raw)
	put("overlay.json",JSON.stringify({"enabled":false}))
	check(not gate.confirm(p,world,1,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==raw,"opt-out during pending handoff refuses mutation")
	put("overlay.json",JSON.stringify({"enabled":true}))
	check(DirAccess.make_dir_absolute(slot+".writing")==OK,"lock actual turn-in")
	check(not gate.confirm(p,world,1,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==raw and p[H.KEY][ID].bag.size()==1 and p[H.KEY][ID].bag.get("930010")==1,"actual writer lock keeps one task token and zero XP")
	DirAccess.remove_absolute(slot+".writing")
	if not must(gate.confirm(p,world,1,_previous,write_result).ok and p[H.KEY][ID].phase==2 and p[H.KEY][ID].bag.is_empty() and p[H.KEY][ID].xp==123 and p.level==14 and p.xp==23 and p.gold==0 and p.inventory.is_empty(),"one actual fixture turn-in pays local123 only; task bag consumed"):done();return
	var paid=FileAccess.get_file_as_bytes(slot);var ended=Disk.unpack_slot(Disk.read_json(slot).value).profile
	check(gate.status(ended,_previous).get("done",false) and not gate.confirm(ended,world,1,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==paid,"cold receipt blocks duplicate")
	check(not gate.route(ended,world,_previous),"completed contract no route")
	var proof=H.new()
	check(proof.load_local(base,"",ID,{},100,def,"",true) and proof.paid_predecessor(ended) and proof.checks.is_empty() and proof.readiness().receipt_identity_ready and not proof.readiness().ok,"readonly paid predecessor source identity and actual UID, no map-action admission")
	check(not proof.status(ended,_previous).ok and not proof.route(ended,world,_previous) and not proof.confirm(ended,world,1,_previous,write_result).ok,"proof-only object cannot interact or pay")
	var foreign=ended.duplicate(true);foreign.created_role.name="OtherFixture"
	check(not proof.paid_predecessor(foreign),"other role cannot use earned receipt")
	var mismatch=ended.duplicate(true);mismatch[H.OWNER_KEY].uid="0".repeat(64)
	check(not proof.paid_predecessor(mismatch),"same role name but different local task ledger UID cannot use receipt")
	var legacy=ended.duplicate(true);legacy.erase(H.OWNER_KEY);legacy[H.KEY][ID].erase("owner_uid")
	check(proof.paid_predecessor(legacy) and not legacy.has(H.OWNER_KEY),"M65 legacy owner-signed receipt remains readable, no invented old UID")
	put("ini/Questinfo.dat",f.raw+"\n; changed proof test")
	check(not proof.paid_predecessor(ended) and FileAccess.get_file_as_bytes(slot)==paid,"source change invalidates existing strict previous proof, no side effects")
	put("ini/Questinfo.dat",f.raw)

	evidence.append({"authored_fixture_only":true,"actual_original_task_claim":false,"phase":ended[H.KEY][ID].phase,"paid_local_xp":123,"normal_world_scene_switch":"fixturea→fixtureb"})
	done()
