extends SceneTree
## Entire input below is an authored synthetic local fixture, not exported client data.
const Index=preload("res://quests/local_routes/catalog.gd")
const Progress=preload("res://quests/local_routes/progress.gd")
var base=""
var checks=0
var failures=[]
func check(ok:bool,label:String)->void:
	if ok:checks+=1
	else:failures.append(label)
func put(path:String,s:String)->void:
	var f=FileAccess.open(base.path_join(path),FileAccess.WRITE);f.store_string(s);f.close()
func buf(path:String,b:PackedByteArray)->void:
	var f=FileAccess.open(base.path_join(path),FileAccess.WRITE);f.store_buffer(b);f.close()
func write_ascii(b:PackedByteArray,at:int,s:String)->void:
	var v=s.to_ascii_buffer()
	for i in v.size():b[at+i]=v[i]
func binary_map(wall:bool=false)->void:
	var b=PackedByteArray();b.resize(276+(5*6+4)*5+8);b.encode_u32(0,1005);b.encode_u32(268,5);b.encode_u32(272,5);write_ascii(b,8,"map/puzzle/f.pul")
	if wall:
		for y in 5:b.encode_u16(276+y*(5*6+4)+2*6,1)
	buf("map/map/f.dmap",b)
func entry_(id:String,note:String="Message.",target_:String="对话[chk_quest 4979 0 1 1]")->String:
	return "[quest_id:"+id+"]\nType=31\nName=Test courier\nCanAccept=0\nLv_min=87\nLv_max=300\nRank=1\nAuto=2\nFirst=1\nprequest=8\nmap=0\nSex=0\nBeginNpcID=[A 21 7 1 1]\nFinishNpcID=[B 22 7 3 1]\nPrize=1\nIntentionDesp=Deliver a message\nIntentAmount=1\nIntention0=与[npc B 22 7 3 1]"+target_+"\nContent="+note+"\n"
func good_write(_v:Dictionary)->Dictionary:return {"ok":true}
func bad_write(_v:Dictionary)->Dictionary:return {"ok":false}
func state(n:Dictionary)->Dictionary:return {"external":true,"source":base,"map":"f","engaged":false,"steps_left":0,"poi_npc_id":n.id,"poi_domain":n.map,"poi_cell":n.cell,"cell":n.cell}
func run()->void:
	base=OS.get_environment("KX_ROUTES_FIXTURE").simplify_path()
	if not base.is_absolute_path() or not base.get_file().begins_with("kx-route-fixture-") or not DirAccess.get_files_at(base).is_empty():quit(3);return
	for name_ in ["ini","map/map","map/puzzle","ani","img"]:DirAccess.make_dir_recursive_absolute(base.path_join(name_))
	put("ini/GameMap.dat","[7]\nFile=map/map/f.dmap\n");var flags="[21]\nMapID=7\nPos=1,1\nTips=A\n[22]\nMapID=7\nPos=3,1\nTips=B\n"
	put("ini/MapFlagNPC.ini",flags);binary_map()
	var pul=PackedByteArray();pul.resize(274);write_ascii(pul,0,"PUZZLE");write_ascii(pul,8,"ani/f.ani");pul.encode_u32(264,1);pul.encode_u32(268,1);buf("map/puzzle/f.pul",pul)
	put("ani/f.ani","[Puzzle0]\nFrame0=img/t.png\n")
	var img=Image.create_empty(4,4,false,Image.FORMAT_RGBA8);img.fill(Color.GREEN);img.save_png(base.path_join("img/t.png"))
	var fake=entry_("9");put("ini/Questinfo.dat",fake);put("ini/QuestInfo2.dat",entry_("10"))
	var c=Index.new();c.read_local(base);check(c.by_status.get("practice")==["9","10"],"new records in BOTH books admitted by shape, no per-quest id")
	var r:Dictionary=c.rows["9"];var p={"gold":40,"level":14};var z=Progress.new();z.load_policy(base.path_join("absent.json"))
	var sm=state(r.start);var dest=state(r.end)
	check(c.is_current(r),"initial source signature valid");check(not z.at(r,0,dest,base,r.start),"other endpoint cannot claim")
	var remote=sm.duplicate(true);remote.cell=[4,4];check(not z.at(r,0,remote,base,r.start),"remote");remote=sm.duplicate(true);remote.steps_left=1;check(not z.at(r,0,remote,base,r.start),"walking");remote=sm.duplicate(true);remote.poi_domain="8";check(not z.at(r,0,remote,base,r.start),"other domain sharing view")
	z.advance(p,r,sm,base,r.start,0,false,good_write);check(not p.has(z.KEY),"no opt-in")
	z.advance(p,r,sm,base,r.start,0,true,bad_write);check(not p.has(z.KEY),"write failure no changes")
	z.policy.require_original_level=true;z.advance(p,r,sm,base,r.start,0,true,good_write);check(not p.has(z.KEY),"optional original level gate")
	z.policy.require_original_level=false;z.advance(p,r,sm,base,r.start,0,true,good_write);check(z.phase(p,r)==1,"local acceptance")
	var accepted=p.duplicate(true);z.advance(p,r,sm,base,r.start,0,true,good_write);check(p==accepted,"no double accepting")
	p=JSON.parse_string(JSON.stringify(p));z.advance(p,r,dest,base,r.end,1,true,good_write);check(z.phase(p,r)==2 and p.gold==40 and p.level==14,"deliver after JSON restore; no rewards")
	var done=p.duplicate(true);z.advance(p,r,dest,base,r.end,1,true,good_write);check(p==done,"no duplicate hand-in")
	put("ini/Questinfo.dat",entry_("9","Updated story."));check(not c.is_current(r),"in-place change invalidates live source")
	c.read_local(base);check(z.phase(done,c.rows["9"])==-1,"changed source cannot reuse saved completion")
	put("ini/Questinfo.dat",fake+fake);c.read_local(base);check(c.rows["9"].status=="other","repeated source id quarantined")
	put("ini/Questinfo.dat",fake);put("ini/QuestInfo2.dat",fake);c.read_local(base);check(c.rows["9"].status=="other","cross-book duplicate id quarantined")
	put("ini/Questinfo.dat",entry_("3557"));put("ini/QuestInfo2.dat",entry_("10"));c.read_local(base);check(c.rows["3557"].status=="owned","bespoke quest not duplicated")
	# Unknown but structurally coherent same-site collection is a read-only candidate.
	var candidate=entry_("11").replace("FinishNpcID=[B 22 7 3 1]","FinishNpcID=[A 21 7 1 1]").replace("与[npc B 22 7 3 1]对话[chk_quest 4979 0 1 1]","收集[map TestItem 7 3 1][chk_item 1 999 5]")
	put("ini/Questinfo.dat",candidate);put("ini/QuestInfo2.dat",entry_("10"))
	c.read_local(base);check(c.rows["11"].status=="candidate" and c.rows["11"].reason.contains("只读") and not c.is_current(c.rows["11"]),"discovered coherent but unverified collection cannot accept or pay")
	put("ini/Questinfo.dat",candidate.replace("chk_item 1 999 5","chk_item 1 999 5][run unknown"));c.read_local(base);check(c.rows["11"].status=="other","extra command does not become candidate")
	for bad in ["对话[chk_item 1 10 5]","对话[chk_quest 4979 0 1 1][run abc]","对话[chk_quest 000 1 0 0]"]:
		put("ini/Questinfo.dat",entry_("9","X",bad));c.read_local(base);check(c.rows["9"].status=="other","unrecognized/extra token never executes")
	put("ini/Questinfo.dat",fake+"SurpriseCondition=1\n");c.read_local(base);check(c.rows["9"].status=="other","unknown raw condition")
	put("ini/Questinfo.dat",fake);put("ini/MapFlagNPC.ini",flags.replace("Pos=3,1","Pos=4,1"));c.read_local(base);check(c.rows["9"].status=="missing","wrong NPC pos")
	put("ini/MapFlagNPC.ini",flags+flags);c.read_local(base);check(c.rows["9"].status=="missing","duplicate NPC mapping")
	put("ini/MapFlagNPC.ini",flags);binary_map(true);c.read_local(base);check(c.rows["9"].status=="missing","separate collision components")
	put("ini/GameMap.dat","[7]\nFile=map/map/more.dmap\n");c.read_local(base);check(c.rows["9"].reason.contains("more.dmap"),"reports exact missing physical map")
	buf("ini/QuestInfo2.dat",PackedByteArray([0,1,0,90]));c.read_local(base);check(not c.warnings.is_empty() and not c.rows.has("10"),"non plain text never opened as script")
	put("invalid.json",'{"enabled":"on"}');z.load_policy(base.path_join("invalid.json"));check(not z.policy_error.is_empty(),"invalid policy blocks actions")
	print("LOCAL_ROUTES_FIXTURE ",JSON.stringify({"passed":checks,"failures":failures}));quit(0 if failures.is_empty() else 1)
func _initialize()->void:call_deferred("run")
