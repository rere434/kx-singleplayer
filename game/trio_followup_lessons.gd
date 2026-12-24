extends "res://game/trio_branch_lessons.gd"
## Separate optional next branch. Full source evidence plus explicit local
## options for the 130-point wording conflict and controlled charge lifetime.
const FollowPolicy="res://rules/trio_followup_policy.json"
const FollowOverride="user://trio_followup.local.json"
const FollowIDs={3:"300054",4:"400020"}
const FollowData={
	"300054":{"name":"烈风蚀骨","level":3,"mp":1,"page":1,"pos":6,"pre":"300526","t":"enemy","targets":2,"percent":45,"uTarget":"4","hits":"1","interval":"500",
		"tokens":["腐蚀2个对手","伤害只有原来的45%"],"description":"最多两个敌人，每名受到普通攻击45%的直接伤害。先掌握凶兽离魂I。"},
	"400020":{"name":"天雷返","level":33,"mp":23,"page":1,"pos":15,"pre":"400027","t":"self","targets":1,"percent":30,"uTarget":"10","hits":"1","interval":"0",
		"tokens":["需要蓄气1回合","增加自己30%的敏捷","130点伤害"],"description":"自身蓄气一回合，耗法23；下一本人行动时敏捷+30%，选择释放给一个敌人。"}
}
const CHARGE="tianlei_charge"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(FollowPolicy))
	if not p is Dictionary or p.get("schema")!="kx.trio-followup/1" or p.size()!=5:return {}
	if FileAccess.file_exists(FollowOverride):
		var f=FileAccess.open(FollowOverride,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["enabled","fees","thunder_damage_mode","thunder_cancel_on_control"]:return {}
			if k=="fees":
				if not q.fees is Dictionary:return {}
				for id in q.fees:
					if not FollowData.has(id):return {}
					p.fees[id]=q.fees[id]
			else:p[k]=q[k]
	if not p.get("enabled") is bool or p.get("thunder_damage_mode") not in ["extra","total"] or not p.get("thunder_cancel_on_control") is bool or not p.get("fees") is Dictionary or p.fees.size()!=2:return {}
	for id in FollowData:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p

func load_followup(m)->Dictionary:
	error="";status_files=[];status_stamps=[]
	var id=FollowIDs.get(m.sid,"")
	if id=="":return {}
	var p=settings()
	if p.is_empty() or not p.enabled:return fail("后续分支参数关闭/异常；不影响早期术。")
	var fact=FollowData[id]
	if not m.rows.has(fact.pre):return fail("前置原术资料尚未核实，后续分支留档但暂不可用。")
	var row=load_entry(m,id,fact,p)
	if row.is_empty():return row
	if id!="400020":return row
	# Source target10 and state prove self-cast charge, not a hit on a target.
	# It is not safe to reuse this route for the later actual discharge.
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:return fail("缺原蓄气状态表。")
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var expect={"dwSkillID":"40002001","strStatusName":"天雷返","strStatusEffect":"Magic400020_StatusLast","dwTurnAmount":"0","eIsGoodStatus":"1"}
	for k in expect:
		if cols.count(k)!=1:return fail("蓄气原状态缺列。")
	var count=0
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:return fail("蓄气原状态行异常。")
		if line.get_slice("\t",0)!="40002001":continue
		var a=line.split("\t")
		if a.size()!=cols.size():return fail("蓄气原状态行不齐。")
		for k in expect:
			if a[cols.find(k)]!=expect[k]:return fail("蓄气原状态行不符。")
		count+=1
	if count!=1:return fail("蓄气原状态行不唯一。")
	status_files.append(path);status_stamps.append(m.stamp(path))
	row.merge({"source_status":"Magic400020_StatusLast","status_group":"Magic400020_StatusLast","tick_group":"NULL","charge_speed_pct":30,"charge_flat":130,"charge_total_pct":0,"charge_mode":p.thunder_damage_mode,"charge_cancel_on_control":p.thunder_cancel_on_control})
	row.description+=" 本机采用%s；换身/改用其他行动取消蓄气。"%("普攻+130额外点" if p.thunder_damage_mode=="extra" else "130点基础合计")
	return row

static func pending(u:Dictionary)->bool:
	var q=u.get(CHARGE,{})
	return q is Dictionary and not q.is_empty() and str(q.get("source_body",""))==str(u.get("source_appearance","")) and str(q.get("source_id",""))==str(u.get("id",""))
static func ready_release(u:Dictionary,round_:int)->bool:
	return pending(u) and int(u[CHARGE].get("ready",-1))==round_
static func variant(row:Dictionary,u:Dictionary,r:int)->Dictionary:
	var q=row.duplicate(true)
	if ready_release(u,r):
		q.erase("route_proof");q.erase("source_fx");q.erase("source_audio");q.erase("presentation_rank")
		q.rank=int(u[CHARGE].rank);q.phase="release";q.name="天雷返·释放";q.cost=0;q.target_kind="enemy"
		q.description="释放本体真正已蓄气的第%d阶一击，选择活敌；无已核原释放演出。"%q.rank
	else:q.phase="charge"
	return q
static func cast_meta(e:Dictionary,u:Dictionary,v:Dictionary,sk:Dictionary):
	e.merge(control_actor_proof(u,int(sk.get("rank",1))),true)
	e.merge({"phase":sk.phase,"target_body":str(v.get("source_appearance",""))},true)
static func begin(sim,e:Array,u:Dictionary,sk:Dictionary):
	var p=control_state_proof(u,u,"400020",sk)
	p.merge({"ready":sim.round_no+1,"speed_pct":int(sk.charge_speed_pct),"flat":int(sk.charge_flat),"total_pct":int(sk.get("charge_total_pct",0)),"mode":sk.charge_mode,"cancel_on_control":bool(sk.charge_cancel_on_control)},true)
	u[CHARGE]=p
	sim._ev(e,"charge",u.id,u.id,"400020",1)
	e[-1].merge(p,true);e[-1].merge({"phase":"charge","percent":p.speed_pct,"source_status_group":p.status_group,"source_event_group":p.tick_group},true)
static func release(sim,e:Array,u:Dictionary,v:Dictionary):
	var q=u[CHARGE].duplicate(true);u.erase(CHARGE)
	if not e.is_empty():
		e[-1].merge({"charge_rank":int(q.rank),"charge_mode":q.mode,"charge_total_pct":int(q.total_pct),"charge_flat":int(q.flat)},true)
	var flat=int(q.flat)
	if v.get("guard",false):flat=roundi(flat*float(sim._v.guard_factor))
	# Retain the existing flat modes for I–IV. From V+, the original
	# percentage already includes base damage; no repeated damage or +100 twice.
	var hit=flat if q.mode=="total" else maxi(1,roundi(sim._damage(u,v,1.)*float(q.total_pct)*.01)) if q.mode=="percent_total" else sim._damage(u,v,1.)+flat
	var first=e.size()
	sim._apply(e,u,v,"400020",maxi(1,hit))
	for i in range(first,e.size()):
		var z=e[i]
		if z.get("actor")==u.id and z.get("target")==v.id and (z.get("skill")=="400020" or z.get("incoming_skill")=="400020"):
			z.merge(control_actor_proof(u,int(q.rank)),true)
			z.merge({"phase":"release","target_body":str(v.get("source_appearance","")),"charge_rank":int(q.rank),"charge_mode":q.mode,"charge_total_pct":int(q.total_pct),"charge_flat":int(q.flat)},true)
static func cancel(u:Dictionary)->bool:
	if not u.has(CHARGE):return false
	u.erase(CHARGE);return true
static func abandon(sim,e:Array,u:Dictionary,why:String):
	var prev=u.get(CHARGE,{})
	var q=prev.duplicate(true) if prev is Dictionary else {}
	if cancel(u):
		sim._ev(e,"charge_cancel",u.id,u.id,"400020",0);e[-1].reason=why
		e[-1].merge(control_actor_proof(u,int(q.get("rank",1))),true);e[-1].phase="charge_cancel"
static func expire(u:Dictionary,round_:int):
	if u.has(CHARGE) and (not pending(u) or int(u[CHARGE].ready)<=round_):u.erase(CHARGE)
static func on_control(sim,e:Array,u:Dictionary):
	if not ready_release(u,sim.round_no):return
	if u[CHARGE].cancel_on_control:abandon(sim,e,u,"受控制，蓄气取消")
	else:u[CHARGE].ready=sim.round_no+1 # locally configurable, not official evidence
static func initiative(u:Dictionary,round_:int)->int:
	return roundi(float(u.spd)*(1.+.01*float(u[CHARGE].speed_pct))) if ready_release(u,round_) else int(u.spd)
