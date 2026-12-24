extends "res://tests/handoff_contract.gd"
## Original 3561 evidence + a wholly authored, walkable map to exercise the
## exchange mutation. Never substitutes authored terrain or items for original.
const WATER="930101"
const EMPTY="930110"
const FULL="930111"
func setup_water()->Dictionary:
	for folder in ["ini/sdb_tsv","map/map","map/puzzle","ani","img"]:DirAccess.make_dir_recursive_absolute(base.path_join(folder))
	put("ini/GameMap.dat","[70001]\nFile=map/map/fixturea.dmap\n")
	put("ini/MapFlagNPC.ini","[9001]\nMapID=70001\nPos=1,1\nTips=FixtureA\n")
	binary_map();DirAccess.rename_absolute(base+"/map/map/f.dmap",base+"/map/map/fixturea.dmap")
	var pul=PackedByteArray();pul.resize(274);write_ascii(pul,0,"PUZZLE");write_ascii(pul,8,"ani/f.ani");pul.encode_u32(264,1);pul.encode_u32(268,1);buf("map/puzzle/f.pul",pul)
	put("ani/f.ani","[Puzzle0]\nFrame0=img/t.png\n")
	var img=Image.create_empty(4,4,false,Image.FORMAT_RGBA8);img.fill(Color.GREEN);img.save_png(base+"/img/t.png")
	var npc="[FixtureA 9001 70001 1 1]";var point="[map FixtureWater 70001 3 3]"
	var objective="前往%s使用FixtureEmpty，获得FixtureFull[chk_item 1 %s 1]"%[point,FULL]
	var content="Entirely authored test: get an empty container from A, fill at the point, then return."
	var fixture="[quest_id:"+WATER+"]\nType=31\nName=Authored water fixture\nCanAccept=0\nLv_min=1\nLv_max=300\nRank=1\nAuto=2\nFirst=1\nprequest=0\nmap=0\nSex=0\nBeginNpcID="+npc+"\nFinishNpcID="+npc+"\nPrize=经验:9080 元婴经验:10896\nIntentionDesp=Authored fixture only\nIntentAmount=1\nIntention0="+objective+"\nUseItem="+EMPTY+"\nContent="+content+"\n"
	put("ini/Questinfo.dat",fixture);put("ini/QuestInfo2.dat",entry_("99"))
	var items="uID\tszName\tstrTypeDesc\tuPrice\tuIDAction\tuAmountLimit\tucUseRule\n"+EMPTY+"\tFixtureEmpty\t任务物品\t0\t9200000\t1\t0\n"+FULL+"\tFixtureFull\t任务物品\t0\t0\t1\t0\n"
	put("ini/sdb_tsv/ItemType.tsv",items)
	var plan={"id":WATER,"book":"Questinfo.dat","start":npc,"end":npc,"kind":"waypoint_swap","objective":objective,"waypoint":point,"previous":"0","item":EMPTY,"item_name":"FixtureEmpty","result_item":FULL,"result_name":"FixtureFull","use_action":"9200000","supply":"npc_grant","reviewed":true,"content_sha":content.sha256_text(),"note":"Authored data only; not original.","allow_same_domain":true}
	put("definition.json",JSON.stringify({"schema":"kx.source-handoff/1","enabled":true,"hero_xp_divisor":100,"owner_bound":true,"plans":[plan]}))
	return {"raw":fixture,"items":items,"admitted":{"70001":"fixturea"}}
func run():
	base=OS.get_environment("KX_HANDOFF_FIXTURE").simplify_path()
	var sample="";var supplement=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sample="):sample=a.trim_prefix("--sample=")
		if a.begins_with("--supplement="):supplement=a.trim_prefix("--supplement=")
	if not base.is_absolute_path() or not base.get_file().begins_with("kx-handoff-fixture-") or not DirAccess.get_files_at(base).is_empty() or sample=="":quit(3);return
	def=base+"/definition.json";local=base+"/overlay.json";slot=base+"/water-slot.json"
	var original=H.new()
	var ok:bool=original.load_local(sample,supplement,"3561",{"2080":"newdesert","11321":"newdesert"},100,"res://rules/local_npc_dispatch.json","")
	var rd:Dictionary=original.readiness()
	if not must(not ok and not rd.ok and "缺原物理地图 map/map/newdesert.dmap" in rd.gaps,"original 3561 unavailable without original desert terrain"):evidence.append(rd.gaps);done();return
	check(rd.gaps.size()==1,"no additional source item, objective or endpoint failure")
	if not must(rd.facts.item=="2011208" and rd.facts.result_item=="2011209" and rd.facts.row.useitem=="2011208" and rd.facts.waypoint.npc.cell==[174,148] and rd.facts.start.npc.id=="4160" and rd.facts.start.flag and rd.facts.waypoint.npc.map=="2080" and rd.facts.award==90,"actual original input/output, waypoint, NPC and local award fields"):done();return
	evidence.append({"actual_id":"3561","input":rd.facts.item,"output":rd.facts.result_item,"original_domain":rd.facts.waypoint.npc.map,"target":rd.facts.waypoint.npc.cell,"gaps":rd.gaps})
	var f=setup_water();gate=H.new();p={"version":1,"level":13,"xp":0,"gold":0,"pets":{},"inventory":{EMPTY:2,FULL:3},"claimed":[],"created_role":{"version":1,"leader":0,"school_id":4,"name":"FixtureHero","avatar":"player_0001","starter_type":"402500","opening_mode":"adventure"}}
	var before=p.duplicate(true);var normal_inventory=p.inventory.duplicate(true)
	put("ini/Questinfo.dat",f.raw.replace("UseItem="+EMPTY,"UseItem="+FULL))
	check(not gate.load_local(base,"",WATER,f.admitted,100,def,""),"different original use input rejected")
	put("ini/Questinfo.dat",f.raw)
	put("ini/sdb_tsv/ItemType.tsv",f.items.replace("9200000","999"))
	check(not gate.load_local(base,"",WATER,f.admitted,100,def,""),"changed raw task action rejected")
	put("ini/sdb_tsv/ItemType.tsv",f.items)
	if not must(gate.load_local(base,"",WATER,f.admitted,100,def,""),"authored original-shape point contract and map decoded"):evidence.append(gate.readiness().gaps);done();return
	root.size=Vector2i(1024,650);world=World.new();root.add_child(world);world.size=Vector2(1000,640);world.set_avatar_enabled(false);world.source_quest_requested.connect(on_f)
	if not must(world.setup(base,"fixturea") and world.state().external,"actual engine installs authored terrain"):done();return
	check(not gate.use_at_point(p,world,_previous,write_result).ok and p==before,"normal player inventory cannot bypass acceptance")
	check(not gate.confirm(p,world,0,_previous,write_result).ok,"no NPC accept without F")
	if not must(gate.route(p,world,_previous),"actual NPC path"):done();return
	step_walk();key_f()
	if not must(received and gate.confirm(p,world,0,_previous,write_result).ok and p[H.KEY][WATER].bag=={EMPTY:1} and p.inventory==normal_inventory and p.xp==0,"accept one empty task container, zero XP"):done();return
	var first_bytes=FileAccess.get_file_as_bytes(slot)
	check(not gate.use_at_point(p,world,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==first_bytes,"wrong source grid cannot fill")
	if not must(gate.route(p,world,_previous) and world.state().steps_left>0,"walk to raw authored map point"):done();return
	check(not gate.use_at_point(p,world,_previous,write_result).ok,"cannot fill while moving")
	step_walk()
	if not must(world.state().cell==[3,3] and world.state().poi_npc_id=="" and gate._here(world,gate.status(p,_previous).target),"arrived exact point with no fabricated NPC"):done();return
	key_f();check(not received and not gate.confirm(p,world,1,_previous,write_result).ok,"F or direct phase confirm cannot substitute use")
	check(DirAccess.make_dir_absolute(slot+".writing")==OK,"real file lock for exchange")
	check(not gate.use_at_point(p,world,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==first_bytes and p[H.KEY][WATER].bag=={EMPTY:1},"locked swap preserves empty and no XP")
	DirAccess.remove_absolute(slot+".writing")
	put("ini/Questinfo.dat",f.raw+"\n;changed")
	check(not gate.use_at_point(p,world,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==first_bytes,"source change blocks swap")
	put("ini/Questinfo.dat",f.raw)
	if not must(gate.use_at_point(p,world,_previous,write_result).ok and p[H.KEY][WATER].phase==2 and p[H.KEY][WATER].bag=={FULL:1} and p.xp==0 and p.inventory==normal_inventory,"one swap empty→full, no XP or inventory mutation"):done();return
	var after=FileAccess.get_file_as_bytes(slot);check(not gate.use_at_point(p,world,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==after,"duplicate use cannot mint another output")
	var forged=p.duplicate(true);forged[H.KEY][WATER].erase("owner_uid")
	check(not gate.status(forged,_previous).ok,"new waypoint receipt requires its original local task UID")
	# Reconstruct fresh instance from real disk bytes.
	var saved=Disk.unpack_slot(Disk.read_json(slot).value);p=saved.profile
	world.free();world=World.new();root.add_child(world);world.size=Vector2(1000,640);world.set_avatar_enabled(false);world.source_quest_requested.connect(on_f)
	if not must(world.setup(base,"fixturea") and world.restore_state(saved.world),"actual cold world resume"):done();return
	gate=H.new();if not must(gate.load_local(base,"",WATER,f.admitted,100,def,"") and gate.status(p,_previous).get("phase")==2 and gate.status(p,_previous).bag.get(FULL)==1 and not gate.status(p,_previous).done,"real disk full bucket survives without payment"):done();return
	check(not gate.confirm(p,world,2,_previous,write_result).ok,"cold read cannot pay without onsite F")
	if not must(gate.route(p,world,_previous),"return to original fixture NPC path"):done();return
	step_walk();key_f()
	if not must(received and gate.confirm(p,world,2,_previous,write_result).ok and p[H.KEY][WATER].phase==3 and p[H.KEY][WATER].bag.is_empty() and p.xp==90 and p.level==13 and p.inventory.get(EMPTY)==2 and p.inventory.get(FULL)==3,"turn-in consumes exactly one task full, one 90 XP award"):done();return
	var final=FileAccess.get_file_as_bytes(slot)
	var cold=Disk.unpack_slot(Disk.read_json(slot).value).profile
	check(gate.status(cold,_previous).done and not gate.confirm(cold,world,2,_previous,write_result).ok and not gate.use_at_point(cold,world,_previous,write_result).ok and FileAccess.get_file_as_bytes(slot)==final,"final receipt prevents repeat award")
	evidence.append({"authored_fixture_only":true,"phase":cold[H.KEY][WATER].phase,"paid_xp":90,"inventory_untouched":true,"actual_original_claim":false})
	done()
