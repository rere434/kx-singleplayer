extends RefCounted
## Original three tutorial contracts, plus explicitly local visit between
## the real school guard and that school alone's proven back-mountain.
const S=preload("res://quests/school_park/source.gd")
const R=preload("res://game/school_park_rules.gd")
const State=preload("res://game/school_park_state.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const Seal=preload("res://quests/cultivation_story/contract.gd")
const XP=preload("res://game/experience_progression.gd")
const Native=preload("res://world/native_gate.gd")
const Cargo=preload("res://game/cargo_movement.gd")
var source=S.new()
var step=100
var witness={}
func set_source(s,xp_step:int):source=s;step=xp_step;cancel()
func cancel():witness={}
func no(m:String)->Dictionary:return R.no(m)
func state(p:Dictionary)->Dictionary:
	if Seal.sealed(p) or R.school(p)!=source.active or not source.source_ok:return {}
	var d=State.state(p)
	if d.is_empty():return {}
	# A conflicting tutorial source locks its own awards, not the separately
	# identified local park or the owner's ability to leave it.
	return d
func normal(w,domain:String,standing:bool=true)->bool:
	if not source.terrain.has(domain) or not is_instance_valid(w) or w.is_queued_for_deletion() or not w.is_visible_in_tree() or (w.has_method("market_visitor_domain") and w.market_visitor_domain()!=""):return false
	var v=w.state();var rec=source.terrain[domain];var physical=S.target_file(source.active,domain)
	return v.get("map")==physical and Native.allows_domain(str(v.get("known_travel_domain","")),domain,source.native.by_file[physical]) and v.get("external",false) and v.get("source")==source.root and str(v.get("supplement_root","")).replace("\\","/").trim_suffix("/")==source.extra.replace("\\","/").trim_suffix("/") and not v.get("tour",true) and not v.get("engaged",true) and not v.get("jumping",false) and not v.get("sword_flying",false) and (not standing or v.get("steps_left",1)==0) and not w._merchant_open() and w._loaded_dmap==rec.sha and v.get("tile_references")==rec.check.total and v.get("tile_present")==rec.check.total
func at(w,n:Dictionary)->bool:
	if n.is_empty() or not normal(w,n.map):return false
	var v=w.state();var t=Vector2i(n.cell[0],n.cell[1]);var c=v.get("cell",[])
	if v.get("poi_domain")!=n.map or v.get("poi_npc_id")!=n.id or v.get("poi_cell")!=n.cell or not w.can_talk_source_quest(false) or not w.is_reachable_cell(t) or c.size()!=2:return false
	var a=Vector2i(c[0],c[1]);return maxi(absi(a.x-t.x),absi(a.y-t.y))<=1 and (a==t or w._can_step(a,t))
static func targets(p:Dictionary)->Array:
	var d=State.state(p);if d.is_empty() or Seal.sealed(p):return []
	var s=int(d.school)
	if State.active(p):return [S.point(s,"exit")]
	var out=[S.point(s,"guardian")]
	# Tutorial points are only intercepted for an applicable active phase.
	match int(d.tutorial.phase):
		0:
			if S.exact_guard(s) and R.n(p.get("level"),30,70):out.append(S.point(s,"mentor"))
		5:out.append(S.CITY.duplicate(true))
	return out
func contact(p:Dictionary,w,dom:String,id:String,pos:Vector2i)->bool:
	cancel()
	if state(p).is_empty():return false
	for n in targets(p):
		if n.map==dom and n.id==id and n.cell==[pos.x,pos.y] and at(w,n) and source.current(dom):
			witness={"n":n.duplicate(true),"p":p.duplicate(true),"w":w.get_instance_id()};return true
	return false
func witnessed(p:Dictionary,w,n:Dictionary)->bool:
	return n in targets(p) and at(w,n) and source.current(n.map) and witness.get("n")==n and witness.get("w")==w.get_instance_id() and Compare.same_data(witness.get("p",{}),p)
func route(p:Dictionary,w,n:Dictionary)->bool:
	cancel()
	if state(p).is_empty() or not n in targets(p) or not normal(w,n.map) or not source.current(n.map):return false
	var t=Vector2i(n.cell[0],n.cell[1]);w._ensure_poi_dialog()
	if w._poi_dialog._worker!=null:return false
	if not w._poi_dialog._loaded or w._poi_dialog._root!=source.root:
		w._poi_dialog.db.load_local(source.root);w._poi_dialog._root=source.root;w._poi_dialog._loaded=true
	for card in w._poi_dialog.db.cards(w,n.map):
		if card.kind=="原NPC图标" and str(card.get("npc_id"))==n.id and card.cell==n.cell and card.reachable and w.move_to_cell(t):
			w._apply_poi(n.map,t,n.name,n.id);return true
	return false
func tutorial_goal(p:Dictionary)->Dictionary:
	var d=state(p);if d.is_empty() or not S.exact_guard(source.active) or State.active(p):return {}
	var ph=int(d.tutorial.phase)
	if ph==0:return S.point(source.active,"mentor") if R.n(p.get("level"),30,70) else {}
	if ph in [1,2,3,4]:return S.point(source.active,"guardian")
	return S.CITY.duplicate(true) if ph==5 else {}
func tutorial_quote(p:Dictionary,w)->Dictionary:
	var d=state(p);var n=tutorial_goal(p)
	if d.is_empty() or n.is_empty() or not witnessed(p,w,n) or not source.policy.get("enabled",false):return no("实际对应原任务NPC、图域和任务序列未核，须先当面按F。")
	var stamp=source.tutorial_stamp()
	if stamp=="" or (int(d.tutorial.phase)>0 and d.tutorial.stamp!=stamp):return no("原师门任务三前序或原地表有变；保留已领任务、不猜奖。")
	var ph=int(d.tutorial.phase)
	if ph in [0,2,4] and not R.n(p.get("level"),30,70):return no("原新任务须正式人物30～70级；已接任务仍可完成，不自动接下一项。")
	var caught=State.native_capture_after(d)
	if ph==3 and caught=="":return no("须领受『幻兽捕手』之后实际捕获至少一只本门原生宠；既有出生/旧宠不计。")
	var id=State.Q[int(d.school)][int(ph/2)]
	var msg=["领取原后山抓宠。","向守护使复命，原经验3600。","接受原幻兽捕手；只记之后的新实际捕获。","已有本人新捕获收据，原经验3600。","接受原幻化之道【壹】，实际前往仙隐1000李乙。","实际向李乙交原任务，原经验1500、金币3000。"][ph]
	return {"ok":true,"phase":ph,"id":id,"stamp":stamp,"captured":caught if ph==3 else "","message":msg+" 原经验/金币以当前明确本机换算配置发放。"}
func tutorial_confirm(p:Dictionary,w,quoted:Dictionary,t:int,writer:Callable)->Dictionary:
	var d=state(p);var q=tutorial_quote(p,w)
	if not q.ok:return q
	if not Compare.same_data(q,quoted) or not State.n(t,maxi(1,int(d.last)),R.Rest.MAX_TIME) or not writer.is_valid():return no("当前任务确认已变化，原状态保留。")
	var c=p.duplicate(true);var v=d.duplicate(true);var r=v.tutorial;var ph=q.phase
	if ph==0:r.uid=Crypto.new().generate_random_bytes(32).hex_encode();r.stamp=q.stamp
	if ph==2:r.catch_base=v.catches.size()
	var message=q.message
	if ph in [1,3,5]:
		var orig=1500 if ph==5 else 3600;var gold=3000 if ph==5 else 0;var div=int(source.policy.hero_xp_divisor);var silver_div=int(source.policy.silver_divisor);var silver=floori(float(gold)/silver_div)
		if r.paid.has(q.id) or not R.n(c.get("gold"),0,2147483000-silver):return no("原任务奖项已经签收或余额异常。")
		var xp=XP.apply_hero(c,floori(float(orig)/div),step,300)
		if not xp.ok:return no(xp.message)
		c.gold=int(c.gold)+silver
		r.paid[q.id]={"id":q.id,"uid":State.grant_id(v.owner,r,q.id),"original_xp":orig,"original_gold":gold,"xp_divisor":div,"silver_divisor":silver_div,"xp":int(xp.accepted),"silver":silver}
		if ph==3:r.witness=q.captured
		message="原任务%s真实签收：本机经验%d、银两%d（原经验%d/金币%d）；一次保存。"%[q.id,xp.accepted,silver,orig,gold]
	r.phase=ph+1;v.last=t;c[State.KEY]=v
	if State.state(c).is_empty():return no("原任务序号/奖励候选不守恒。")
	var saved=writer.call(c)
	if not saved is Dictionary or saved.get("ok")!=true:return no("保存失败；原任务回执与经验保留。")
	p.assign(c);cancel();return {"ok":true,"message":message}
func cross_quote(p:Dictionary,w,enter:bool,t:int)->Dictionary:
	var d=state(p);if d.is_empty():return no("本人后山日票、原表或正式人物身份未核。")
	var s=int(d.school);var school=S.SCHOOL[s].map;var park=R.park_domain(s)
	var n=S.point(s,"guardian" if enter else "exit");var where_=park if enter else school
	if not witnessed(p,w,n) or not source.current(where_) or source.visit_stamp()=="":return no("须实际走到对应NPC、F确认，且双方真实完整原图和逻辑域均核。")
	var cargo=Cargo.status(p)
	if not cargo.ok or int(cargo.cargo)!=0:return no("携带货载/账异常不可用本机后山路线，原货保留。")
	# Separate documented local visit, not an original R/native transfer.
	if enter:
		if State.active(p) or not source.policy.get("enabled") or not source.policy.get("local_visit_enabled") or not R.n(p.get("level"),int(source.policy.min_visit_level),1000000) or not source.media_current() or State.day(t)<=int(d.day):return no("实际原生宠多部件来源、当日一次、本机访问配置或人物等级未满足。")
	else:
		if not State.active(p) or d.visit.ground!=source.visit_stamp():return no("未核实际原入园身份及双图来源；不重新发票。")
	if not State.n(t,maxi(1,int(d.last)),R.Rest.MAX_TIME):return no("当前本机时间与保存票冲突。")
	var z=source.terrain[where_];var dest=Vector2i(z.check.start)
	var m="明确本机教学访问：到"+R.PARK[s][0]+"后山，独立原逻辑域 "+park+"；每日一次，原服传送脚本未证。" if enter else "确认从实际护宠师返回本门。今日已用的入园票不返还。"
	return {"ok":true,"enter":enter,"from":n.map,"domain":where_,"map":S.target_file(s,where_),"cell":[dest.x,dest.y],"ground":source.visit_stamp(),"media":source.media.get("binding","") if enter else d.visit.media,"target_sha":z.sha,"day":State.day(t),"message":m}
func cross(p:Dictionary,w,quoted:Dictionary,t:int,writer:Callable)->Dictionary:
	var q=cross_quote(p,w,bool(quoted.get("enter",false)),t)
	if not q.ok:return q
	if not writer.is_valid() or not Compare.same_data(q,quoted):return no("后山双方证据/时间/在场状态变化；未转场。")
	var c=State.entry(p,q.ground,q.media,t,source.policy) if q.enter else State.exit_(p,t)
	if not c.ok:return c
	var landing=Vector2i(q.cell[0],q.cell[1]);var pos={"map":q.map,"cell":q.cell,"leader":w._avatar_index,"zoom":1.1,"logical_arrival":q.domain}
	var proof=witness.duplicate(true)
	var check=func(old:Dictionary,proposed:Dictionary,destination:Dictionary,_scene:Dictionary)->bool:
		var current=cross_quote(old,w,q.enter,t)
		return current.ok and Compare.same_data(current,q) and Compare.same_data(proposed,c.profile) and Compare.same_data(destination,pos) and Compare.same_data(witness,proof)
	var ok=w._install_map(q.map,landing,q.domain,source.terrain[q.domain].check.raw,writer.bind(c.profile,pos,w,p,source.root,State.KEY,check),source.reader,q.target_sha,false)
	if not ok:return no("原图加载或同一人物事务失败；保留原场和日票。")
	p.assign(c.profile);cancel();return {"ok":true,"message":q.message}
