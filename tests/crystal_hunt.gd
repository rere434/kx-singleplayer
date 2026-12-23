extends SceneTree
const Quest=preload("res://quests/hunt3557/quest.gd")
const World=preload("res://world/kx_world.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
var pass_=0
var errors:Array=[]
func ck(value:bool,label_:String)->void:
	if value:pass_+=1
	else:errors.append(label_);push_error(label_)
func save_ok(_candidate)->Dictionary:return {"ok":true}
func save_no(_candidate)->Dictionary:return {"ok":false}
func done()->void:print("M11_CRYSTAL ",JSON.stringify({"passed":pass_,"failures":errors}));quit(0 if errors.is_empty() else 1)
func walk(w):
	for _i in 2000:
		if w.state().steps_left==0:break
		w._process(.07)
func _initialize()->void:_run.call_deferred()
func _run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var c=Quest.new("3556");ck(not c.load_local("",100,""),"missing original: never playable")
	ck(not Quest.new("3100").load_local(src,100,""),"unknown contract: never interpreted")
	var tmp=FileAccess.create_temp(FileAccess.READ_WRITE,"kx-crystal-rules","json")
	if tmp:
		tmp.store_string('{"crystals_per_victory":2,"enemy_stats":{"def":15}}');tmp.flush()
		var values=Quest.Policy.load_policy(tmp.get_path_absolute(),"3556")
		ck(values.get("crystals_per_victory")==2 and values.enemy_stats.hp==390 and values.enemy_stats.def==15,"dedicated local crystal configuration")
		tmp.seek(0);tmp.resize(0);tmp.store_string('{"source_item":"anything"}');tmp.flush()
		ck(Quest.Policy.load_policy(tmp.get_path_absolute(),"3556").is_empty(),"cannot replace any source identity")
		ck(not c.load_local(src,100,tmp.get_path_absolute()),"bad config never retries defaults")
		tmp.close()
	if src.is_empty():done();return
	ck(c.load_local(src,100,""),"actual original 3556 installed: "+c.src.error)
	if c.src.data.is_empty():done();return
	var d=c.src.data
	ck(d.type=="425200" and d.look=="468" and d.enemy=="荧光猫" and d.monster_ids==["23847"] and c.src.contract.species=="蝴蝶宠","strict instance to type to look, despite two names")
	ck(d.target==Vector2i(52,42) and d.npc.cell==[54,73] and d.npc.map=="10089" and d.item=="2011205" and d.item_name=="荧光结晶" and d.needed==5,"world and item match")
	ck(c.src.item_icon==null and d.presentation=="portrait" and c.src.face.get_width()==64 and c.src.face.get_height()==64,"source portrait; no missing item art replacement")
	ck(d.hero_xp==5611 and d.yuan_xp==6733 and d.row.lv_min=="87" and d.row.prequest=="3546","raw rewards, prerequisites")
	var q=Quest.new();q.load_local(src,100,"")
	var w=World.new();root.add_child(w);w.set_avatar_enabled(false)
	ck(w.setup(src,d.physical),"actual map")
	var b=Book.new();b.setup();var g=Growth.new().setup(b);var p=g.new_profile();var prev=p.duplicate(true)
	ck(c.route(w,p),"original NPC routable");walk(w);ck(c.at_npc(w.state()),"reached original issuer")
	ck(not c.talk(p,w.state(),"offer",save_no).ok and not p.has(c.KEY),"failed acceptance writes nothing")
	c.rules.entry_policy="require_original_level";ck(not c.talk(p,w.state(),"offer",save_ok).ok,"actual level gate when selected")
	c.rules.entry_policy="require_original_level_and_3546";p.level=90;ck(not c.talk(p,w.state(),"offer",save_ok).ok,"no invented completion of 3546");p.level=prev.level
	c.rules.entry_policy="local_entry";ck(c.talk(p,w.state(),"offer",save_ok).ok and p[c.KEY].crystals==0 and not p[c.KEY].has("scales"),"independent persistent crystal ledger")
	ck(q.status(p).mode=="offer" and not p.has(q.KEY),"fish untouched")
	var original=d.row.intention0;d.row.intention0=original+" changed";ck(not c.status(p).ok,"changed source contract disables old active receipt");d.row.intention0=original
	ck(c.status(JSON.parse_string(JSON.stringify(p))).ok,"clean JSON roundtrip")
	ck(c.route(w,p),"route to 3556");walk(w);ck(w.state().cell==[52,42] and c.at_target(w.state()),"original reachable cell")
	var battle=c.begin(b,p,w.state(),1001);ck(battle.ok and battle.mode=="source_hunt_3556","own contract starts here")
	if battle.ok:
		for i in 200:
			if battle.sim.result!="":break
			battle.sim.auto_step()
		ck(battle.sim.result=="win" and not q.settle(p,battle.sim,save_ok).ok,"fish cannot claim a crystal fight")
		ck(not c.settle(p,battle.sim,save_no).ok and p[c.KEY].crystals==0,"failed victory write does not award progress")
		ck(c.settle(p,battle.sim,save_ok).ok and p[c.KEY].crystals==1 and not c.settle(p,battle.sim,save_ok).ok,"victory once only")
	c.cancel();q.cancel();w.free();done()
