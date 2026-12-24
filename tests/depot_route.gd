extends "res://tests/beginner_routes.gd"
const Inter=preload("res://app/interaction_policy.gd")
const Dep=preload("res://quests/newplayer/warehouse.gd")
var w_
var j_
var a_
func finish_depot()->void:
	if is_instance_valid(ui_):ui_.free()
	print("M17_EARLY_DEPOT ",JSON.stringify({"passed":checks,"failed":failures,"evidence":notes}));quit(0 if failures.is_empty() else 1)
func real(path:String)->void:
	var c=Beginner.new();c.scan(path);var r=c.records.get("3807",{})
	if not step_(not r.is_empty(),"original source row found"):finish_depot();return
	check(r.min=="1" and r.max=="50" and r.pre=="无原表前置" and r.book=="Questinfo.dat","genuine 5670 low-level tutorial; separate from high-level caves")
	check(r.start.id=="10801" and r.start.map=="1000" and r.start.cell==[356,234] and r.start_check.addr and r.start_check.figure=="圣衣娘娘织女","first 5670 source endpoint and flag")
	check(r.end.id=="914" and r.end.map=="1000" and r.end.cell==[301,266] and r.end_check.addr and r.end_check.figure=="可存取物品和金钱","second 5670 source endpoint and flag")
	check(r.end_check.npc_name=="秦老板" and r.start_check.npc_name=="织女" and r.prize.contains("100000") and r.prize.contains("250"),"aliases and preview only; not assigned by website version")
	check(r.read_only and r.why.contains("centercity03.dmap") and not c.maps["1000"].dmap and c.maps["1000"].found==0,"real sample cannot enable physical city or service")
	notes.append({"source":r.book,"id":r.id,"levels":[r.min,r.max],"from":r.start,"to":r.end,"original":r.prize,"blocked":r.why});finish_depot()
func pick()->void:
	var i=a_.order.find("3807");a_.page.listing.select(i);a_.page.listing.item_selected.emit(i);a_.mode.button_pressed=true
func walking()->void:
	for t in 400:
		if w_.state().steps_left==0:break
		w_._process(.05)
func route()->bool:
	a_.render()
	if a_.nav.disabled:return false
	a_.nav.pressed.emit();walking();press_f(w_)
	return j_.page.visible and a_.spoken and not a_.confirm.disabled
func saved()->Dictionary:
	var file=Disk.read_json(base+"-save/slot.json");return Disk.unpack_slot(file.value).profile if file.ok else {}
func run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sample="):real(arg.trim_prefix("--sample="));return
	base=OS.get_environment("KX_ROUTES_FIXTURE").simplify_path()
	if not base.is_absolute_path() or not base.get_file().begins_with("kx-route-fixture-") or not DirAccess.get_files_at(base).is_empty():quit(3);return
	var original=setup_sample()
	# Tiny original-authored grid, sender=1,1 recipient=3,3. Not the official 5670 city's geography.
	var q="[quest_id:3807]\nType=20\nName=仓库在哪里\nCanAccept=0\nLv_min=1\nLv_max=50\nRank=1\nAuto=8\nFirst=1\nMap=0\nSex=0\nBeginNpcID=[圣衣娘娘 10801 1000 1 1]\nFinishNpcID=[仓库老板 914 1000 3 3]\nPrize=synthetic reward; not granted\nIntentAmount=1\nIntention0=找[npc 仓库老板 914 1000 3 3]了解仓库的使用方法[chk_quest 4979 0 1 1]\nContent=Authored miniature visitor route for QA.\n"
	var flags=FileAccess.get_file_as_string(base.path_join("ini/MapFlagNPC.ini"))+"[10801]\nmapid=1000\npos=1,1\nTips=圣衣娘娘织女\n[914]\nmapid=1000\npos=3,3\nTips=可存取物品和金钱\n"
	put("ini/Questinfo.dat",original+q);put("ini/MapFlagNPC.ini",flags)
	var p={"version":1,"level":1,"gold":32,"xp":12,"pets":{},"inventory":{},"claimed":[],"created_role":{"version":1,"school_id":1,"leader":0,"name":"QA玩家","avatar":"player_0001","starter_type":"402700"}}
	w_=World.new();ui_=w_;w_.size=Vector2(1024,650);root.add_child(w_);w_.set_avatar_enabled(false)
	if not step_(w_.setup(base,"centercity03"),"authored miniature terrain instantiates"):finish_depot();return
	j_=Host.new();w_.add_child(j_);j_.setup(base,p,w_);w_.source_quest_requested.connect(j_.show_newplayer_here);j_.open_newplayer();a_=j_.newplayer
	var until=Time.get_ticks_msec()+30000
	while not a_.loaded and Time.get_ticks_msec()<until:await process_frame
	if not step_(a_.loaded and not a_.data.records["3807"].read_only,"source-matched endpoints enabled on connected genuine-format fixture"):notes.append(a_.data.report);finish_depot();return
	pick();check(a_.nav.disabled and a_.confirm.disabled,"read-only host cannot advertise save; opt-in alone insufficient")
	j_.depot_writer=bad_write;a_.render();var r=a_.current();var f=a_.depot
	check(not j_.show_newplayer_here("1000","10801",Vector2i(1,1)),"remote F cannot bypass motion and identity")
	p.level=51;a_.render();check(a_.nav.disabled,"above native 50 cannot accept");p.level=1
	var role=p.created_role;p.erase("created_role");a_.render();check(a_.nav.disabled,"temporary/training profile cannot open");p.created_role=role;a_.render()
	if not step_(route(),"real F after path to first source NPC"):notes.append(w_.state());notes.append(a_.note);finish_depot();return
	check(w_.state().cell==[1,1] and w_.state().poi_npc_id=="10801" and Dep.phase(p,r)==0,"first live map endpoint")
	a_.confirm.pressed.emit();check(not p.has(Dep.KEY) and a_.note.contains("保存失败"),"failing first write makes no receipt")
	j_.depot_writer=save_qa;a_.confirm.pressed.emit();check(Dep.phase(saved(),r)==1 and Dep.phase(p,r)==1,"first visit persisted & recoverable")
	check(a_.confirm.disabled and not Dep.commit(p,a_.data,r,w_.state(),true,save_qa,"visit").ok,"cannot turn in immediately at sender")
	if not step_(route(),"walk across terrain and F at different physical target"):notes.append(w_.state());notes.append(a_.note);finish_depot();return
	check(w_.state().cell==[3,3] and w_.state().poi_npc_id=="914","second live endpoint");var live=w_.state();var fake=live.duplicate(true);fake.known_travel_domain="other"
	check(not Dep.onsite(p,a_.data,r,fake),"wrong sibling logical map rejected")
	fake=live.duplicate(true);fake.tour=true;check(not Dep.onsite(p,a_.data,r,fake),"tour cannot settle");fake=live.duplicate(true);fake.cell=[0,0];check(not Dep.onsite(p,a_.data,r,fake),"remote feet rejected")
	j_.depot_writer=bad_write;a_.confirm.pressed.emit();check(Dep.phase(p,r)==1 and Dep.phase(saved(),r)==1,"failing second write stays pending")
	j_.depot_writer=save_qa;a_.confirm.pressed.emit();check(Dep.phase(saved(),r)==2 and p.gold==32 and p.xp==12,"completion before any banking; no original prize issued")
	check(not Dep.commit(p,a_.data,r,live,true,save_qa,"visit").ok,"repeat turn-in cannot pay")
	a_.confirm.pressed.emit()
	if not step_(is_instance_valid(f.bank) and f.bank.visible,"interaction opens optional independent silver service"):finish_depot();return
	f.amount.text="12";j_.depot_writer=bad_write;f.deposit_btn.pressed.emit();check(p.gold==32 and saved().gold==32 and p[Dep.KEY].silver==0,"atomic failure preserves both balances")
	j_.depot_writer=save_qa;f.amount.text="12";f.deposit_btn.pressed.emit();check(p.gold==20 and p[Dep.KEY].silver==12 and saved()[Dep.KEY].silver==12,"deposit persisted and conserved")
	f.deposit_btn.pressed.emit();f.transfer();check(p.gold==20 and p[Dep.KEY].silver==12 and f.amount.text=="" and not f.confirm.visible,"old amount cleared; double-click/stale callback rejected without modal")
	a_.open_guide();check(not f.bank.visible and not a_.spoken,"leaving page closes money dialog and clears onsite token")
	pick();check(route(),"second real visit after completion");a_.confirm.pressed.emit();p.level=51;f.amount.text="7";f.withdraw_btn.pressed.emit();check(saved().gold==27 and saved()[Dep.KEY].silver==5,"completed owner may retrieve personal money above Lv50")
	f.amount.text="6";f.withdraw_btn.pressed.emit();check(p.gold==27 and p[Dep.KEY].silver==5,"cannot overdraft balance")
	var o=FileAccess.open(Inter.LOCAL_FILE,FileAccess.WRITE);o.store_string('{"confirm_ordinary":true}');o.close()
	f.amount.text="1";f.stage("deposit");var old=f.pending.duplicate();p.gold+=1;f.transfer();check(p.gold==28 and p[Dep.KEY].silver==5,"wallet changed after staging requires reconfirmation")
	p.gold-=1;f.stage("deposit");f.close();f.transfer();check(p.gold==27 and saved().gold==27,"close cancels opted-in pending transfer");DirAccess.remove_absolute(ProjectSettings.globalize_path(Inter.LOCAL_FILE))
	fake=live.duplicate(true);fake.engaged=true;check(not Dep.commit(p,a_.data,r,fake,true,save_qa,"withdraw",1,int(p[Dep.KEY].rev),27).ok,"combat cannot withdraw")
	fake=live.duplicate(true);fake.steps_left=1;check(not Dep.commit(p,a_.data,r,fake,true,save_qa,"withdraw",1,int(p[Dep.KEY].rev),27).ok,"movement cannot withdraw")
	j_.page.hide();check(not f.valid_site(r),"manual close cleared contact")
	check(not Dep.commit(p,a_.data,r,live,true,save_qa,"deposit",1,int(old.rev)-1,27).ok,"stale revision cannot replay")
	var c=Beginner.new();put("ini/Questinfo.dat",original+q+"AdditionalGoal=never-run\n");c.scan(base);check(c.records["3807"].read_only and c.records["3752"].read_only==false,"unknown extra condition blocks only that row")
	put("ini/Questinfo.dat",original+q);put("ini/QuestInfo2.dat",q);c.scan(base);check(c.records["3807"].read_only,"cross-book duplicate quarantined");put("ini/QuestInfo2.dat",entry_("20201"))
	put("ini/MapFlagNPC.ini",flags.replace("pos=3,3","pos=3,4"));c.scan(base);check(c.records["3807"].read_only,"independent NPC mismatch cannot enable a bank")
	check(not Dep.commit(p,a_.data,r,live,true,save_qa,"withdraw",1,int(p[Dep.KEY].rev),27).ok and p[Dep.KEY].silver==5,"source changed after route: no debit from existing bank")
	put("ini/MapFlagNPC.ini",flags);DirAccess.rename_absolute(base.path_join("img/t.png"),base.path_join("img/not-a-tile.png"));c.scan(base);check(c.records["3807"].read_only,"missing declared original tile disables route")
	var blank=Image.create_empty(4,4,false,Image.FORMAT_RGBA8);blank.fill(Color.TRANSPARENT);blank.save_png(base.path_join("img/t.png"))
	var newindex=Beginner.new();newindex.scan(base);a_.data=newindex;a_.depot.proof=null
	check(not a_.depot.terrain_ok(newindex.records["3807"]) and a_.depot.proof.why.contains("可见"),"an all-transparent but correctly formatted floor must not allow playable tutorial")
	var corrupt=p.duplicate(true);corrupt[Dep.KEY].silver=-4;check(Dep.phase(corrupt,r)==-1,"damaged personal balance quarantined")
	notes.append({"fixture":true,"first":[1,1],"second":[3,3],"final_wallet":27,"bank":5,"xp_unchanged":12});finish_depot()
