extends SceneTree
const Quest=preload("res://quests/hunt3557/quest.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const World=preload("res://world/kx_world.gd")
const Journal=preload("res://app/quest_journal_host.gd")
var total=0
var fails=[]
var writes=0
var emitted=[]
func ck(b:bool,t:String)->void:
	total+=1
	if not b:fails.append(t);push_error(t)
func done(extra:Dictionary={})->void:
	extra.merge({"assertions":total,"failures":fails});print("HUNT_3557 ",JSON.stringify(extra));quit(1 if fails.size()>0 else 0)
func _yes(_p:Dictionary)->Dictionary:writes+=1;return {"ok":true}
func _no(_p:Dictionary)->Dictionary:return {"ok":false}
func _walk(w):for i in 2400:
	if w.state().steps_left==0:return
	w._process(.03)
func _initialize()->void:_run.call_deferred()
func _run():
	var dir=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):dir=arg.trim_prefix("--asset-root=")
	var blank=Quest.new();ck(not blank.load_local("",100,""),"无源不开放")
	if dir.is_empty():done();return
	var cfg=FileAccess.create_temp(FileAccess.READ_WRITE,"fish-policy","json")
	if cfg!=null:
		var original_file=cfg.get_path_absolute()
		cfg.store_string('{"scales_per_victory":0}');cfg.flush()
		ck(Quest.Policy.load_policy(original_file).is_empty(),"非法规则不自动启用")
		cfg.seek(0);cfg.resize(0);cfg.store_string('{"fish_stats":{"hp":420},"scales_per_victory":2,"entry_policy":"require_original_level"}');cfg.flush()
		var custom=Quest.Policy.load_policy(original_file)
		ck(custom.get("scales_per_victory")==2 and custom.fish_stats.hp==420 and custom.fish_stats.def==13,"可选规则与局部模板可用")
		cfg.seek(0);cfg.resize(0);cfg.store_string('{"source_quest_id":"fake"}');cfg.flush()
		ck(Quest.Policy.load_policy(original_file).is_empty(),"不能用规则替换原目标")
		cfg.close()
	var q=Quest.new();ck(q.load_local(dir,100,""),"真原任务读取："+q.src.error)
	if q.src.data.is_empty():done();return
	var d:Dictionary=q.src.data;var original={"acts":d.presentation,"width":q.src.face.get_width() if q.src.face else 0,"monster_ids":d.monster_ids.size(),"src_xp":d.hero_xp}
	ck(d.target==Vector2i(51,61) and d.npc.cell==[54,73] and d.type=="101000" and d.look=="478" and d.needed==5,"原身份地图数量")
	ck(d.row.prequest=="3546" and d.row.lv_min=="87" and d.hero_xp==5611 and d.yuan_xp==6733,"原门槛报酬")
	ck(d.presentation=="portrait" and q.src.face!=null and q.src.face.get_width()>8 and q.src.face.get_image().get_used_rect().has_area(),"实解Face478，不借其他动画")
	ck(q.src.item_icon==null and d.item=="2011206" and d.item_name=="鲶鱼卫的鱼鳞","原鱼鳞道具已核、缺2019117贴图不借图")
	var book=Book.new();ck(book.setup().ok,"规则可载入")
	var g=Growth.new().setup(book);var p=g.new_profile();var before=p.duplicate(true)
	var w=World.new();root.add_child(w);w.size=Vector2(1280,760);ck(w.setup(dir,"5topure05-01"),"真实洞窟可走");w.resume_world()
	ck(not q.talk(p,w.state(),"offer",_yes).ok and not q.begin(book,p,w.state(),101).ok,"在出生地不能领/战")
	var j=Journal.new();root.add_child(j);j.story_level_step=100;j.story_writer=_yes;j.setup(dir,p,w)
	j.hunt_start_requested.connect(func(v):emitted.append(v));j.open_hunt_journal();await process_frame
	ck(j.page.tab=="hunt" and j.page.hunt_action.disabled and not j.page.hunt_go.disabled,"复用任务簿，仅寻路可点")
	var h=j.hunt;j.page.hunt_go.pressed.emit();ck(w.state().steps_left>0 and not j.page.visible,"原任务簿走真正的路径")
	_walk(w);ck(w.state().cell==[54,73] and w.can_talk_source_quest(),"抵达原NPC")
	ck(not j.show_hunt_here("10089","4175",Vector2i(54,73)),"拒绝同格错身份")
	ck(j.show_hunt_here("10089","4180",Vector2i(54,73)) and not j.page.hunt_action.disabled,"仙婆婆F只开放本任务")
	ck(not h.talk(p,w.state(),"offer",_no).ok and not p.has(h.KEY),"写档失败无状态变化")
	j.page.hunt_action.pressed.emit();ck(h.status(p).mode=="hunt" and h.status(p).scales==0,"相同面板当面接取")
	ck(not h.talk(p,w.state(),"offer",_yes).ok and not h.begin(book,p,w.state(),102).ok,"不能重领或在NPC身边开战")
	j.page.hunt_go.pressed.emit();_walk(w);ck(w.state().cell==[51,61] and h.at_target(w.state()),"走到原目标脚格")
	j.open_hunt_journal();j.page.hunt_action.pressed.emit();ck(emitted==[h] and not j.page.visible,"玩家按钮发起专用战，不自动开战")
	var normal=Sim.new().setup(book);normal.start(p,9)
	ck(not h.settle(p,normal,_yes).ok,"普通战不能代交")
	var acts=0;var dirty=p.duplicate(true);dirty[h.KEY].scales=9
	ck(not h.status(dirty).ok,"坏档拒绝")
	for n in range(5):
		var fight=h.begin(book,p,w.state(),731+n);ck(fight.ok,"真实任务战 %d"%n)
		if not fight.ok:break
		var sim=fight.sim;ck(not h.begin(book,p,w.state(),7).ok and not h.settle(p,sim,_yes).ok,"不能同时双开或未赢领鳞")
		ck(sim.snapshot().units.filter(func(u):return u.side=="enemy" and u.source_type=="101000" and u.source_appearance=="face_478").size()==2,"只打两个原物种头像")
		for t in 250:
			if sim.result!="":break
			if not sim.auto_step().ok:break
			acts+=1
		ck(sim.result=="win" and not g.claim_reward(p,sim.snapshot()).ok,"实际获胜；普通奖励拒绝")
		ck(not h.settle(p,sim,_no).ok and h.status(p).scales==n,"磁盘失败可重试且不多发")
		ck(h.settle(p,sim,_yes).ok and int(h.status(p).scales)==n+1 and not h.settle(p,sim,_yes).ok,"获胜一次只记一片")
		if n==1:
			var serialized=JSON.parse_string(JSON.stringify(p));ck(h.status(serialized).scales==2,"可从JSON存档续玩")
	ck(not h.begin(book,p,w.state(),1).ok and not h.talk(p,w.state(),"turnin",_yes).ok,"满5片不能继续、不能隔空提交")
	ck(h.route(w,p),"返回真实NPC")
	_walk(w);ck(h.at_npc(w.state()) and h.talk(p,w.state(),"turnin",_yes).ok,"原NPC交5片")
	ck(h.status(p).completed==1 and h.status(p).scales==0 and h.status(p).mode=="offer" and not h.talk(p,w.state(),"turnin",_yes).ok,"循环需重领，多点不多奖")
	ck(int(p.level)*100+int(p.xp)==int(before.level)*100+int(before.xp)+56,"人物经验+56")
	for key in before:
		if key not in ["level","xp"]:ck(p[key]==before[key],"不污染 "+key)
	var blocked=h._state(p);ck(blocked.last_xp==56,"保存收据")
	var p2=before.duplicate(true);h.rules.entry_policy="require_original_level";ck(not h.talk(p2,w.state(),"offer",_yes).ok,"启用原等级时拒绝13级")
	p2.level=90;h.rules.entry_policy="require_original_level_and_3546";ck(not h.talk(p2,w.state(),"offer",_yes).ok,"不伪造3546")
	h.rules.entry_policy="local_entry";h.rules.scales_per_victory=4;h.rules.hero_xp_divisor=10
	ck(h.talk(p2,w.state(),"offer",_yes).ok and h.status(p2).award==561,"按规则缩放")
	ck(h.route(w,p2),"重复委托可走");_walk(w)
	for k in range(2):
		var l=h.begin(book,p2,w.state(),12+k)
		for t in 250:
			if l.sim.result!="":break
			l.sim.auto_step()
		ck(h.settle(p2,l.sim,_yes).ok and h.status(p2).scales==mini(5,4*(k+1)),"定制掉落按原需求5封顶")
	q.cancel();h.cancel();j.free();w.free()
	original.actions=acts;done(original)
