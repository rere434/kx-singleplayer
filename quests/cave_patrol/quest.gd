extends "res://quests/hunt3557/quest.gd"
const PatrolSource=preload("res://quests/cave_patrol/source.gd")
const PatrolPolicy=preload("res://quests/cave_patrol/policy.gd")
const PatrolSim=preload("res://quests/cave_patrol/sim.gd")
const Handoff=preload("res://quests/handoff/contract.gd")
const DISPATCH_CFG="res://rules/local_npc_dispatch.json"
var _stamp:=""
var _previous_stamp:=""
var _ticket:=""
var _active_profile:Dictionary={}
var _dispatch_previous
func _init(id:String="3606")->void:
	contract_id=id;KEY="native_patrol_"+id;src=PatrolSource.new()
func load_local(root:String,xp_step:int=100,override_path:String=PatrolPolicy.LOCAL)->bool:
	cancel();level_step=xp_step;rules=PatrolPolicy.load_rules(override_path);_stamp="";_previous_stamp="";_dispatch_previous=null
	if rules.is_empty() or xp_step<1 or xp_step>1000000:return src._fail("连环委托本机规则错误。")
	if not src.load_local(root,contract_id):return false
	_stamp=_fingerprint(src.data)
	if contract_id=="3607":
		var first=PatrolSource.new()
		if not first.load_local(root,"3606"):return src._fail("本机无法核对前一段荧光猫任务。")
		_previous_stamp=_fingerprint(first.data)
	return true
func _fingerprint(d:Dictionary)->String:
	return JSON.stringify([d.quest_id,d.row.prequest,d.row.intention0,d.row.beginnpcid,d.row.finishnpcid,d.row.intentiondesp,d.row.prize,d.row.lv_min,d.row.lv_max,d.template,d.type,d.look,d.needed]).sha256_text()
func _validated(p:Dictionary,id:String,stamp:String)->Dictionary:
	var key="native_patrol_"+id
	if not p.has(key):return {"version":1,"stage":id,"phase":"offer","accepted":false,"kills":0,"receipts":{},"last_xp":0,"source_stamp":stamp}
	var st=p[key]
	if stamp.is_empty() or not st is Dictionary or st.get("source_stamp")!=stamp or st.get("version")!=1 or st.get("stage")!=id or st.get("phase") not in ["active","complete"] or not st.get("accepted") is bool or (st.get("accepted")==true)!=(st.get("phase")=="active") or not st.get("receipts") is Dictionary or not _num(st.get("kills"),0,24) or not _num(st.get("last_xp"),0,99999999):return {}
	var counts=0
	if st.receipts.size()>24:return {}
	for k in st.receipts:
		if not k is String or not k.begins_with("patrol-"+id+"-") or k.length()>128 or not _num(st.receipts[k],1,2):return {}
		counts+=int(st.receipts[k])
	if counts!=int(st.kills) or (st.phase=="complete" and counts!=24) or (st.phase=="active" and int(st.last_xp)!=0):return {}
	return st
func _state(p:Dictionary)->Dictionary:return _validated(p,contract_id,_stamp)
func _strict_previous(p:Dictionary,check_current:bool=false)->bool:
	if contract_id!="3606" or rules.entry_policy!="strict":return true
	# No route-rehearsal flag, story receipt, or different NPC handoff suffices.
	var all=p.get(Handoff.KEY,{})
	if not all is Dictionary or not all.get("3605") is Dictionary or all["3605"].get("phase")!=2:return false
	if _dispatch_previous==null:
		_dispatch_previous=Handoff.new()
		# Original table/identity and DMAP SHA only for the completed predecessor.
		# No terrain preparation or touchable NPC/payment endpoint in this object.
		_dispatch_previous.load_local(src.root,"","3605",{},level_step,DISPATCH_CFG,"",true)
	return _dispatch_previous.paid_predecessor(p,check_current)
func status(p:Dictionary)->Dictionary:
	if src.data.is_empty():return _err(src.error if src.error!="" else "尚未读取本机任务。")
	var st=_state(p)
	if st.is_empty() or not _num(p.get("level"),1,9999999) or not _num(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),level_step)-1):return _err("击杀或经验收据无效；保留原档，不计数。")
	var phase=str(st.phase)
	var s={"ok":true,"mode":"done" if phase=="complete" else ("offer" if phase=="offer" else ("turnin" if int(st.kills)==24 else "hunt")),"quantity":int(st.kills),"completed":1 if phase=="complete" else 0,"blocked":"","policy":rules.entry_policy,"award":floori(float(src.data.hero_xp)/int(rules.hero_xp_divisor))}
	if phase=="complete":s.award=int(st.last_xp) # report what was actually paid, even after changing local scaling
	if contract_id=="3607":
		var prev=_validated(p,"3606",_previous_stamp)
		if prev.is_empty() or prev.phase!="complete":
			if phase!="offer":return _err("第二段缺少已落盘、已交付的3606前置收据。")
			s.blocked="先当面交付第一段24只荧光猫；练习也不跳过。"
	if phase!="complete" and rules.entry_policy=="strict":
		if int(p.level)<int(src.data.row.lv_min) or int(p.level)>int(src.data.row.lv_max):s.blocked="严格模式要求原等级93～300。"
		elif not _strict_previous(p):s.blocked="严格模式：须本角色实际结算3605，与原资料、任务账收据相符。无奖走访或3600不算。"
	return s
func _world_ok(w:Dictionary)->bool:
	return super._world_ok(w) and not w.get("tour",false) and w.get("known_travel_domain","") in ["","10089"]
func route(world,p:Dictionary)->bool:
	var s=status(p)
	if not _strict_previous(p,true):return false
	if not s.ok or s.mode=="done" or not s.blocked.is_empty() or not is_instance_valid(world) or not _world_ok(world.state()):return false
	var n:Dictionary=src.data.npc;var xy=Vector2i(int(n.cell[0]),int(n.cell[1]))
	if not world.is_reachable_cell(xy) or not world.is_reachable_cell(src.data.target):return false
	if s.mode!="hunt":return world.navigate_source_quest(n.map,n.id,xy)
	if not world.move_to_cell(src.data.target):return false
	world._apply_poi(n.map,src.data.target,"击退"+str(src.data.enemy),"");return true
func _store(p:Dictionary,st:Dictionary,award:int,writer:Callable)->Dictionary:
	if not writer.is_valid():return _err("没有可用存档。")
	var c=p.duplicate(true);c[KEY]=st.duplicate(true)
	if c.has(XPProgress.KEY):
		var acc=XPProgress.apply_hero(c,award,level_step,250)
		if not acc.ok:return _err(acc.message)
	else:
		var total=int(c.xp)+award;c.level=int(c.level)+floori(float(total)/level_step);c.xp=total%level_step
	if c.level>9999999:return _err("等级超出可保存范围。")
	var r=writer.call(c)
	if not r is Dictionary or r.get("ok")!=true:return _err("写档失败；击杀和奖励均未登记，可重试。")
	p[KEY]=c[KEY].duplicate(true);p.xp=c.xp;p.level=c.level;return {"ok":true}
func talk(p:Dictionary,w:Dictionary,expected:String,writer:Callable)->Dictionary:
	var s=status(p);if not s.ok:return s
	if not _strict_previous(p,true):return _err("3605原前置收据或来源已变，未受领/交付。")
	if _active!=null or s.mode!=expected or not expected in ["offer","turnin"] or not s.blocked.is_empty() or not at_npc(w):return _err("需要站稳在落难强盗身边，按顺序受领或交付，不能重复。")
	var st=_state(p).duplicate(true);var xp=0
	if expected=="offer":st.accepted=true;st.phase="active"
	else:st.phase="complete";st.accepted=false;xp=s.award;st.last_xp=xp
	var r=_store(p,st,xp,writer)
	if r.ok:r.message=("已受领。去原目标格击败24只%s；返回此处复命。"%src.data.enemy if expected=="offer" else ("已登记唯一完结收据，人物经验 +%d；未发元婴。"%xp)+(" 第二段已解锁。" if contract_id=="3606" else " 连环委托已完成。"))
	return r
func begin(book,p:Dictionary,w:Dictionary,seed_value:int)->Dictionary:
	var s=status(p);if not s.ok:return s
	if not _strict_previous(p,true):return _err("3605原前置收据或来源已变，不开始任务战。")
	if _active!=null or s.mode!="hunt" or not str(s.blocked).is_empty() or not at_target(w) or book==null or book.encounter.is_empty():return _err("须已受领并站稳于原目标格；不能重复开战。")
	var c=Book.new();book.snapshot_for_battle(c)
	if c.encounter.units.size()!=6:return _err("本机战斗编队不符。")
	var d=src.data;var visual=("monster_" if d.presentation=="model" else "face_")+str(d.look)
	for i in [4,5]:
		var en:Dictionary=c.encounter.units[i]
		if en.id not in ["enemy1","enemy2"]:return _err("敌方栏不符。")
		en.name=d.enemy;en.source_type=d.type;en.source_appearance=visual;en.skills=[]
		en.merge(rules.enemy_stats,true);c.encounter.enemy_auto[en.id]=["attack"]
	if not c._validate_encounter(c.encounter,c.catalog).is_empty():return _err("目标编队校验失败。")
	var sim=PatrolSim.new().setup(c);sim.start(p.duplicate(true),seed_value)
	_ticket="patrol-"+contract_id+"-"+sim.battle_id;sim.battle_id="";sim.enroll(d.template)
	_active=sim;_active_profile=p;_count_at_start=int(s.quantity)
	var ids={};for uid in sim.units:ids[uid]=sim.units[uid].source_appearance
	return {"ok":true,"sim":sim,"avatars":ids,"portrait":src.face if d.presentation=="portrait" else null,"message":"%s · 已击退 %d/24。仅本场合格本体计数；双敌与难度是单机适配。"%[d.enemy,s.quantity]}
func settle(p:Dictionary,sim,writer:Callable)->Dictionary:
	var s=status(p);if not s.ok:return s
	if not _strict_previous(p,true):return _err("3605原前置收据或来源已变，不登记击杀。")
	if _active==null or not is_same(_active,sim) or not is_same(p,_active_profile) or not str(s.blocked).is_empty() or s.mode!="hunt" or int(s.quantity)!=_count_at_start or sim.battle_id!="" or _ticket=="":return _err("非本段、未结算的现场任务战。")
	if sim.result=="lose":cancel();return {"ok":true,"kills":0,"message":"落败；本场击杀不登记，可重新挑战。"}
	if sim.result!="win":return _err("尚未取得本场胜利；不计数。")
	var st=_state(p).duplicate(true)
	if st.receipts.has(_ticket):return _err("重复战斗收据。")
	var n=mini(24-int(st.kills),sim.eligible_defeats(src.data))
	if n<=0:cancel();return {"ok":true,"kills":0,"message":"本场没有已核实的合格本体败亡；不计数。"}
	st.kills=int(st.kills)+n;st.receipts[_ticket]=n
	var r=_store(p,st,0,writer)
	if r.ok:
		cancel();r.kills=n;r.message="实际击退%s ×%d，累计 %d/24。"%[src.data.enemy,n,int(st.kills)]+(" 回落难强盗处当面复命。" if int(st.kills)==24 else "")
	return r
func cancel()->void:
	super.cancel();_ticket="";_active_profile={}
