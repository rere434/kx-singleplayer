extends "res://tests/test_local_routes.gd"
const Beginner=preload("res://quests/newplayer/catalog.gd")
const Receipt=preload("res://quests/newplayer/flow.gd")
const World=preload("res://world/kx_world.gd")
const Host=preload("res://app/quest_journal_host.gd")
var notes=[]
var ui_
const Disk=preload("res://app/persistence.gd")
func save_qa(candidate:Dictionary)->Dictionary:
	return Disk.write_json(base+"-save/slot.json",Disk.pack_slot(candidate,{},"fixture"))
func finish_()->void:
	if is_instance_valid(ui_):ui_.free()
	print("BEGINNER_ROUTES ",JSON.stringify({"passed":checks,"failed":failures,"evidence":notes}))
	quit(0 if failures.is_empty() else 1)
func step_(yes:bool,label:String)->bool:
	check(yes,label);return yes
func real(path:String)->void:
	var c=Beginner.new();var rep=c.scan(path)
	if not step_(rep.steps.size()==17,"17 identified sample records in two books"):finish_();return
	var a:Dictionary=c.records["3752"];var b:Dictionary=c.records["3753"]
	check(a.start=={} and a.end.id=="1744" and a.end.cell==[373,245] and a.end_check.addr and a.end_check.figure=="引路仙子" and a.end_check.npc_name=="天孙","3752 actual recipient and location, no fake spawn")
	check(b.start.id=="1744" and b.end.id=="2" and b.end.cell==[342,228] and b.pre=="3752","3753 NPCs and predecessor")
	check(c.records["3760"].extra==["2000"] and c.records["3760"].condition.contains("秘色狐"),"genuine combat objective in map 2000")
	for spec in [["1000","centercity03",7020],["2000","bailing",1691],["3010","religion004",509]]:
		var m:Dictionary=c.maps.get(spec[0],{})
		notes.append([spec[0],m.get("id"),m.get("issue"),m.get("found"),m.get("tiles"),m.get("mini")]);check(not m.is_empty() and m.id==spec[1] and not m.dmap and m.tiles==spec[2] and m.found==0,"real physical map missing; same stem PUL is only lead "+spec[0])
	check(not rep.available and a.read_only and a.why.contains("centercity03.dmap"),"no original city substituted by other four scenes")
	var v:Dictionary=c.records["3759"];notes.append([v.start,v.end,v.end_check]);check(not v.end_check.addr,"unverified guard POI does not get a route")
	notes.append({"ms":c.scan_time,"original_field":c.records["3760"].condition})
	finish_()
func setup_sample()->String:
	for folder in ["ini","map/map","map/puzzle","ani","img"]:DirAccess.make_dir_recursive_absolute(base.path_join(folder))
	put("ini/GameMap.dat","[1000]\nFile=map/map/centercity03.dmap\n")
	put("ini/MapFlagNPC.ini","[1744]\nMapID=1000\nPos=4,1\nTips=引路仙子\n");put("ini/map.dat","1000 TestVillage\n");put("ini/NpcID.dat","[1744]\nNickName=Fixture Guide\n")
	binary_map();DirAccess.rename_absolute(base.path_join("map/map/f.dmap"),base.path_join("map/map/centercity03.dmap"))
	var pul=PackedByteArray();pul.resize(274);write_ascii(pul,0,"PUZZLE");write_ascii(pul,8,"ani/f.ani");pul.encode_u32(264,1);pul.encode_u32(268,1);buf("map/puzzle/f.pul",pul)
	put("ani/f.ani","[Puzzle0]\nFrame0=img/t.png\n")
	var img=Image.create_empty(4,4,false,Image.FORMAT_RGBA8);img.fill(Color.GREEN);img.save_png(base.path_join("img/t.png"))
	var q="[quest_id:3752]\nName=Authored QA route (not original)\nType=1\nLv_min=1\nLv_max=300\nCanAccept=1\nRank=1\nAuto=8\nFirst=1\nMap=0\nSex=0\nBeginNpcID=[xxx 0 0 0 0]\nFinishNpcID=[引路仙子 1744 1000 4 1]\nIntentAmount=1\nIntention0=与[npc 引路仙子 1744 1000 4 1]对话[chk_quest 3752 0 7 1]\nContent=An original synthetic practice grid.\nPrize=fixture-only\n"
	put("ini/Questinfo.dat",q);put("ini/QuestInfo2.dat",entry_("20201"));return q
func press_f(w)->void:
	var e=InputEventKey.new();e.keycode=KEY_F;e.pressed=true;w._unhandled_key_input(e)
func run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sample="):real(arg.trim_prefix("--sample="));return
	base=OS.get_environment("KX_ROUTES_FIXTURE").simplify_path()
	if not base.is_absolute_path() or not base.get_file().begins_with("kx-route-fixture-") or not DirAccess.get_files_at(base).is_empty():quit(3);return
	var original=setup_sample()
	var w=World.new();ui_=w;w.size=Vector2(1024,650);root.add_child(w);w.set_avatar_enabled(false)
	if not step_(w.setup(base,"centercity03"),"authored complete loose DMAP/PUL/ANI/PNG rendered by independent world components"):finish_();return
	var j=Host.new();w.add_child(j);var p={"version":1,"level":1,"gold":32,"xp":12,"pets":{},"inventory":{},"claimed":[]};j.story_writer=bad_write;j.setup(base,p,w);w.source_quest_requested.connect(j.show_newplayer_here)
	j.open_newplayer()
	var a=j.newplayer;var until=Time.get_ticks_msec()+30000
	while not a.loaded and Time.get_ticks_msec()<until:await process_frame
	if not step_(a.loaded and a.data.report.available and a.data.maps["1000"].found==1,"sole supported talk condition with matched geometry enabled"):notes.append(a.data.report);finish_();return
	var r:Dictionary=a.current();check(j.page.visible and j.page.tab=="beginner" and a.nav.disabled,"journal is genuinely open; navigation off before opt-in")
	check(not j.show_newplayer_here("1000","1744",Vector2i(4,1)),"cannot initiate remote F")
	a.mode.button_pressed=true
	if not step_(not a.nav.disabled,"eligible verified spot turns on navigate"):notes.append(j.page.status_note.text);finish_();return
	var start=w.state().cell.duplicate();a.nav.pressed.emit()
	if not step_(not j.page.visible and w.state().steps_left>0 and not w.can_talk_source_quest(),"UI navigation enqueued actual path instead of remote turn-in"):
		notes.append(w.state());notes.append(a.note);finish_();return
	press_f(w);check(not j.page.visible,"F cannot skip motion")
	for t in 300:
		if w.state().steps_left==0:break
		w._process(.05)
	check(w.state().cell==[4,1] and w.state().cell!=start,"walked to authored destination grid")
	var fake=w.state().duplicate();fake.poi_domain="1234"
	check(not a.flow.receive(p,a.data,fake,true,true,good_write).ok,"same map appearance, wrong logical domain cannot claim")
	check(not a.flow.receive(p,a.data,w.state(),false,true,good_write).ok,"state without actual F confirmation cannot save")
	check(not j.show_newplayer_here("1000","1750",Vector2i(4,1)),"different NPC cannot trigger")
	press_f(w)
	if not step_(j.page.visible and j.page.tab=="beginner" and not a.confirm.disabled,"actual world F signal reopens journal and enables visit"):notes.append(w.state());notes.append(a.note);finish_();return
	a.confirm.pressed.emit();check(not p.has(Receipt.KEY) and a.note.contains("保存失败"),"failed write does not advance state or hand out prize")
	j.story_writer=save_qa;a.confirm.pressed.emit();check(a.flow.phase(p,r)==1 and a.confirm.disabled,"visit persisted only after real NPC confirmation")
	check(a.note.contains("引路仙子") and a.note.contains("Fixture Guide"),"display names distinguished from task role, verified exact ID")
	var read_back=Disk.read_json(base+"-save/slot.json");var saved=Disk.unpack_slot(read_back.value).profile if read_back.ok else {};var prior=p.duplicate(true);a.confirm.pressed.emit()
	check(p==prior and p.xp==12 and p.gold==32 and a.flow.phase(saved,r)==1,"reopen serialized receipt and deny repeats; no original prize simulated")
	var f=Receipt.new();var unseen={"level":1,"gold":32}
	DirAccess.rename_absolute(base.path_join("img/t.png"),base.path_join("img/missing.png"))
	check(not f.receive(unseen,a.data,w.state(),true,true,good_write).ok and not unseen.has(Receipt.KEY),"art disappeared during route, no commit")
	var c=Beginner.new();c.scan(base);check(not c.report.available and c.records["3752"].why.contains("0/1"),"missing tile locks route on rescan")
	buf("img/t.png",PackedByteArray([1,2,3,4]));c.scan(base);check(not c.report.available and c.records["3752"].why.contains("图像头"),"present corrupt tile not treated as map material")
	DirAccess.remove_absolute(base.path_join("img/t.png"))
	DirAccess.rename_absolute(base.path_join("img/missing.png"),base.path_join("img/t.png"))
	put("ini/Questinfo.dat",original+"HiddenCondition=1\n");c.scan(base);check(not c.report.available,"unrecognized extra condition cannot execute or continue")
	put("ini/Questinfo.dat",original);put("ini/QuestInfo2.dat",original);c.scan(base);check(not c.report.available,"duplicate across two books is suppressed")
	put("ini/QuestInfo2.dat",entry_("20201"));put("ini/MapFlagNPC.ini","[1744]\nMapID=1000\nPos=4,2\nTips=引路仙子\n");c.scan(base);check(not c.report.available,"map flag and source coordinate disagree")
	notes.append({"fixture":true,"steps_start":start,"walked_to":[4,1],"declared_pul":"map/puzzle/f.pul"})
	finish_()
