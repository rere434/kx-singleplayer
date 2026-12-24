extends RefCounted
const S=preload("res://quests/multi_hunt/source.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Handoff=preload("res://quests/handoff/contract.gd")
const XP=preload("res://game/experience_progression.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://quests/cave_patrol/sim.gd")
const KEY="native_multi_hunt_v1"
const CFG="res://rules/multi_hunt.json"
const LOCAL="user://multi_hunt.local.json"
var src=S.new()
var rules={}
var id=""
var level_step=100
var _active
var _at_profile:Dictionary={}
var _ticket=""
var _template=""
var _prior={}
var _contact={}
func _err(m:String)->Dictionary:return {"ok":false,"message":m}
func policy()->Dictionary:
	var b=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not b is Dictionary or b.get("schema")!="kx.multi-hunt-policy/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","entry_policy","minimum_level","hero_xp_divisor","enemy_stats"]:return {}
			if k=="enemy_stats":
				if not o[k] is Dictionary:return {}
				b[k].merge(o[k],true)
			else:b[k]=o[k]
	if not b.get("enabled") is bool or b.get("entry_policy") not in ["local_entry","strict"] or not Role._exact_int(b.get("minimum_level"),1,300) or not Role._exact_int(b.get("hero_xp_divisor"),1,100000) or not b.get("enemy_stats") is Dictionary or b.enemy_stats.size()!=5:return {}
	for k in ["hp","mp","atk","def","spd"]:
		if not Role._exact_int(b.enemy_stats.get(k),1,100000):return {}
	return b
func load_local(root:String,extra:String,id_:String,admitted:Dictionary,step:int)->bool:
	cancel();id=id_;level_step=step;rules=policy()
	return src.load_local(root,extra,id,admitted) and not rules.is_empty() and Role._exact_int(step,1,1000000)
func _blank()->Dictionary:
	var counts={}
	for t in src.targets:counts[t.template]=0
	return {"v":1,"stamp":src.stamp,"accepted":false,"completed":0,"counts":counts,"receipts":{},"last_xp":0}
func _state(p:Dictionary)->Dictionary:
	var all=p.get(KEY,{})
	if not all is Dictionary or all.size()>2:return {}
	if not all.has(id):return _blank()
	var r=all[id];var owner=Yuan.owner(p);var marker=Handoff.new()._owner_marker(p)
	if not r is Dictionary or r.size()!=9 or r.get("v")!=1 or r.get("stamp")!=src.stamp or not r.get("accepted") is bool or owner.is_empty() or marker.is_empty() or r.get("owner_uid")!=marker.uid or not Yuan.owner_matches(r.get("owner"),owner) or not Role._exact_int(r.get("completed"),0,1000000) or not Role._exact_int(r.get("last_xp"),0,99999999) or not r.get("counts") is Dictionary or not r.get("receipts") is Dictionary or r.counts.size()!=src.targets.size() or r.receipts.size()>40:return {}
	var totals={}
	for t in src.targets:
		if not Role._exact_int(r.counts.get(t.template),0,20):return {}
		totals[t.template]=0
	for ticket in r.receipts:
		var x=r.receipts[ticket]
		if not ticket is String or not ticket.begins_with("multi-"+id+"-") or ticket.length()>128 or not x is Dictionary or x.size()!=2 or not totals.has(x.get("template")) or not Role._exact_int(x.get("count"),1,2):return {}
		totals[x.template]+=int(x.count)
	for k in totals:
		if totals[k]!=r.counts[k] or (not r.accepted and totals[k]!=0):return {}
	if int(r.completed)==0 and int(r.last_xp)!=0:return {}
	return r
func status(p:Dictionary)->Dictionary:
	if src.data.is_empty():return _err("；".join(src.issues) if not src.issues.is_empty() else "原资料未核。")
	var out=src.readiness();out.ok=true;out.blocked=""
	if rules.is_empty() or not rules.get("enabled",false):out.blocked="本机多目标策略未启用或无效。"
	elif Role.opening_mode(p)!="adventure" or Yuan.owner(p).is_empty():out.blocked="仅本人正式冒险角色办理。"
	elif not out.targets_ready or not out.entry_ready:out.blocked="；".join(out.issues+out.target_issues+out.entry_issues)
	elif rules.entry_policy=="strict":out.blocked="原前置3546未具真实结算；严格模式不办理。"
	elif not Role._exact_int(p.get("level"),int(rules.minimum_level),300):out.blocked="未达本机启用的等级门槛。"
	elif not Role._exact_int(p.get("xp"),0,XP.threshold(p,"hero",int(p.level),level_step)-1):out.blocked="当前人物经验账不合法。"
	elif p.has(Handoff.OWNER_KEY) and Handoff.new()._owner_marker(p).is_empty():out.blocked="当前人物任务账UID不符。"

	var s=_state(p)
	if s.is_empty():return _err("任务源身份、实际次数或战斗收据不同；不补发、不重置。")
	out.counts=s.counts.duplicate(true);out.completed=int(s.completed);out.mode="offer" if not s.accepted else "turnin";out.next={}
	if not s.accepted and int(s.completed)>=1000000:out.blocked="本机循环收据已满。"
	if s.accepted:
		for t in src.targets:
			if int(s.counts[t.template])<20:out.mode="hunt";out.next=t;break
	out.award=floori(float(src.data.hero_xp)/int(rules.get("hero_xp_divisor",100)))
	return out
func current()->bool:return policy()==rules and src.fresh()
func at_npc(w:Dictionary)->bool:
	if not src.match_domain(w,S.NPC.map,S.DESERT) or w.get("poi_domain","")!=S.NPC.map or w.get("poi_npc_id","")!=S.NPC.id or w.get("poi_cell",[])!=S.NPC.cell:return false
	var a=w.get("cell",[])
	return a is Array and a.size()==2 and Role._exact_int(a[0],0,8191) and Role._exact_int(a[1],0,8191) and maxi(absi(int(a[0])-103),absi(int(a[1])-166))<=1
func at_target(w:Dictionary)->bool:
	return src.match_domain(w,S.CAVE,S.FIELD) and w.get("poi_domain","")==S.CAVE and w.get("poi_npc_id","")=="" and w.get("cell",[])==[51,61] and w.get("poi_cell",[])==[51,61]
func route(world,p:Dictionary)->bool:
	_contact.clear();var s=status(p)
	if not s.ok or s.blocked!="" or not current() or not is_instance_valid(world):return false
	var w=world.state()
	if s.mode=="hunt":
		if not src.match_domain(w,S.CAVE,S.FIELD) or world._loaded_dmap!=src.source.fingerprints.get("map/map/"+S.FIELD+".dmap","") or not world.is_reachable_cell(S.POINT) or not world.move_to_cell(S.POINT):return false
		world._apply_poi(S.CAVE,S.POINT,"原多目标 · "+str(s.next.enemy),"");return true
	if not src.match_domain(w,S.NPC.map,S.DESERT) or world._loaded_dmap!=src.source.fingerprints.get("map/map/"+S.DESERT+".dmap",""):return false
	return world.navigate_source_quest(S.NPC.map,S.NPC.id,Vector2i(103,166))
func contact(p:Dictionary,world,domain:String,npc:String,cell:Vector2i)->bool:
	_contact.clear();var s=status(p)
	if not s.ok or s.blocked!="" or s.mode not in ["offer","turnin"] or not current() or not is_instance_valid(world) or not world.can_talk_source_quest(false) or not at_npc(world.state()) or domain!=S.NPC.map or npc!=S.NPC.id or cell!=Vector2i(103,166) or world._loaded_dmap!=src.source.fingerprints.get("map/map/"+S.DESERT+".dmap",""):return false
	_contact={"mode":s.mode,"world":world.get_instance_id()};return true
func _store(p:Dictionary,r:Dictionary,award:int,writer:Callable)->Dictionary:
	if not writer.is_valid():return _err("无正式原子写档器。")
	var c=p.duplicate(true);var helper=Handoff.new();var owner=helper._owner_marker(c)
	if owner.is_empty():
		if c.has(Handoff.OWNER_KEY):return _err("当前任务账UID异常。")
		owner={"v":1,"owner":Yuan.owner(c),"uid":Crypto.new().generate_random_bytes(32).hex_encode()}
		if not helper._hex_uid(owner.uid):return _err("无法生成本机任务账身份。")
		c[Handoff.OWNER_KEY]=owner
	r.owner=Yuan.owner(c);r.owner_uid=owner.uid
	if not c.has(KEY):c[KEY]={}
	var actual=0
	if award>0:
		var a=XP.apply_hero(c,award,level_step,250)
		if not a.ok:return a
		actual=a.accepted;r.last_xp=actual
	c[KEY][id]=r.duplicate(true)
	if _state(c).is_empty():return _err("拟写入的多目标计数未通过守恒核验。")
	var result=writer.call(c)
	if not result is Dictionary or result.get("ok")!=true:return _err("存档失败；次数、计数及经验保留原样。")
	p.assign(c);return {"ok":true,"xp":actual}
func confirm(p:Dictionary,world,writer:Callable)->Dictionary:
	var s=status(p)
	if not s.ok or s.blocked!="" or _active!=null or not is_instance_valid(world) or not world.can_talk_source_quest(false) or not at_npc(world.state()) or world._loaded_dmap!=src.source.fingerprints.get("map/map/"+S.DESERT+".dmap","") or not current() or _contact.get("mode","")!=s.mode or _contact.get("world",0)!=world.get_instance_id() or s.mode not in ["offer","turnin"]:return _err("只在原洞外仙的实际F接触后按顺序办理。")
	var r=_state(p).duplicate(true);var award=0
	if s.mode=="offer":
		r.accepted=true
	else:
		if r.completed>=1000000:return _err("本机循环收据已满。")
		r.completed+=1;r.accepted=false;r.receipts.clear();r.last_xp=0
		for k in r.counts:r.counts[k]=0
		award=s.award
	var out=_store(p,r,award,writer)
	if out.ok:_contact.clear();out.message="已受领原多目标委托，脸谱或原动作依实际来源。" if s.mode=="offer" else "当面复命结算本机人物经验 +%d；元婴未发。"%out.xp
	return out
func build_battle(book,p:Dictionary,d:Dictionary,seed_value:int)->Dictionary:
	# Source fight builder is separate from live task gate: an isolated engine
	# test can verify real defeated bodies without pretending a missing NPC was visited.
	if not src.readiness().targets_ready or d not in src.targets or rules.is_empty() or book==null or book.encounter.is_empty():return _err("原怪目标证据或规则不全。")
	var c=Book.new();book.snapshot_for_battle(c)
	if c.encounter.units.size()!=6:return _err("本机任务战编队不兼容。")
	var visual=("monster_" if d.presentation=="model" else "face_")+str(d.look)
	for i in [4,5]:
		var en:Dictionary=c.encounter.units[i]
		if en.id not in ["enemy1","enemy2"]:return _err("敌方栏位不符。")
		en.name=d.enemy;en.source_type=d.type;en.source_appearance=visual;en.skills=[];en.merge(rules.enemy_stats,true);c.encounter.enemy_auto[en.id]=["attack"]
	if not c._validate_encounter(c.encounter,c.catalog).is_empty():return _err("原目标单机编队校验失败。")
	var sim=Sim.new().setup(c);sim.start(p.duplicate(true),seed_value);var ticket="multi-"+id+"-"+sim.battle_id;sim.battle_id="";sim.enroll(d.template)
	var avatars={};for u in sim.units:avatars[u]=sim.units[u].source_appearance
	return {"ok":true,"sim":sim,"ticket":ticket,"avatars":avatars,"portrait":d.face if d.presentation=="portrait" else null}
func begin(book,p:Dictionary,w:Dictionary,seed_value:int)->Dictionary:
	var s=status(p)
	if not s.ok or s.blocked!="" or s.mode!="hunt" or _active!=null or not at_target(w) or w.get("loaded_dmap_sha256","")!=src.source.fingerprints.get("map/map/"+S.FIELD+".dmap","") or not current():return _err("须确认原洞外仙受领、原图猎场及目标，未通过不会开任务战。")
	var out=build_battle(book,p,s.next,seed_value)
	if not out.ok:return out
	_active=out.sim;_at_profile=p;_ticket=out.ticket;_template=s.next.template;_prior=_state(p).duplicate(true)
	out.message="本机双敌原目标："+s.next.enemy+"。本场只登记实际目标本体，切换独立目标在第一组满20后。";return out
func credit(r:Dictionary,d:Dictionary,sim,ticket:String)->Dictionary:
	# Pure result reduction for genuine defeated events; writing is owned by settle.
	if d not in src.targets or not ticket.begins_with("multi-"+id+"-") or ticket.length()>128 or sim.result!="win" or sim.battle_id!="" or not r.counts.has(d.template) or r.receipts.has(ticket):return {}
	var delta=mini(20-int(r.counts[d.template]),sim.eligible_defeats(d))
	if delta<1:return {}
	var c=r.duplicate(true);c.counts[d.template]+=delta;c.receipts[ticket]={"template":d.template,"count":delta};return c
func settle(p:Dictionary,sim,writer:Callable)->Dictionary:
	var s=status(p)
	if not s.ok or s.blocked!="" or s.mode!="hunt" or _active==null or not is_same(_active,sim) or not is_same(p,_at_profile) or _template!=s.next.template or _state(p)!=_prior or not current():return _err("非当前未结任务战，或原资料/记录已变。")
	if sim.result=="lose":cancel();return {"ok":true,"message":"本次落败，无目标计数。"}
	if sim.result!="win":return _err("任务战尚未胜利。")
	var r=credit(_prior,s.next,sim,_ticket)
	if r.is_empty():cancel();return {"ok":true,"message":"本次无真正合格目标本体败亡，不计数。"}
	var d=s.next;var total=int(r.counts[d.template]);var out=_store(p,r,0,writer)
	if out.ok:cancel();out.message="实际击败原%s，累计该目标 %d/20；不能转记到另一目标。"%[d.enemy,total]
	return out
func cancel()->void:_active=null;_at_profile={};_ticket="";_template="";_prior={};_contact.clear()
