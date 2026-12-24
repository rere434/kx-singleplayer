extends "res://game/trio_branch_lessons.gd"
## Exact source root and actual target identity. Independent local status
## lifetime/escape and confusion selection; source server weights unknown.
const STONE="300027"
const CONFUSE="300028"
const CONTROL_IDS=[STONE,CONFUSE]
const SINGLE_STONE="300076"
const SINGLE_CONFUSE="300075"
const ALL_CONTROL_IDS=[STONE,CONFUSE,SINGLE_STONE,SINGLE_CONFUSE]
static func family(id:String)->String:
	return "stone" if id in [STONE,SINGLE_STONE] else "confusion" if id in [CONFUSE,SINGLE_CONFUSE] else ""
static func family_id(u:Dictionary,kind:String)->String:
	for id in ALL_CONTROL_IDS:
		if family(id)==kind and not state(u,id).is_empty():return id
	return ""
static func active_id(active:Dictionary,kind:String)->String:
	for id in ALL_CONTROL_IDS:
		if family(id)==kind and active.has(id):return id
	return ""
const KEY="school_control_status"
const FACT={
	STONE:{"name":"凶兽封灵","level":27,"mp":50,"page":1,"pos":25,"pre":"300526","t":"enemy","targets":2,"percent":0,"uTarget":"4","hits":"1","interval":"0","tokens":["20%几率令2个人","石化","对怪70%","持续2回合","挣脱"],"description":"两名敌人各独立判定：人物/拥有的幻兽/元婴20%，有原普通怪身份的敌怪70%。中招时石化，自己的2次行动机会不能行动，受击不解除；本机可调挣脱率。"},
	CONFUSE:{"name":"凶兽啸天","level":48,"mp":150,"page":1,"pos":15,"pre":"300027","t":"enemy","targets":2,"percent":0,"uTarget":"4","hits":"1","interval":"0","tokens":["20%几率令2个人","混乱","对怪70%","持续2回合","挣脱"],"description":"两名敌人各独立判定：人物/拥有的幻兽/元婴20%，有原普通怪身份的敌怪70%。中招时实际2次个人行动可能误攻活体，本机随机范围与挣脱率可调，不触发物品或逃跑。"}
}
const STATUS={
	STONE:{"strStatusName":"凶兽封灵","strStatusDesc":"令范围目标石化，对怪物命中高","strStatusEffect":"magic_300027_sta","strNameEffect":"bufftip_527"},
	CONFUSE:{"strStatusName":"凶兽啸天","strStatusDesc":"令范围目标混乱，对怪物命中高","strStatusEffect":"magic_300028_sta","strNameEffect":"bufftip_528"}
}
const CONFIG="res://rules/school_control_policy.json"
const LOCAL="user://school_control.local.json"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!="kx.school-control/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="fees" and q.fees is Dictionary:
				for id in q.fees:
					if id not in CONTROL_IDS:return {}
					p.fees[id]=q.fees[id]
			elif k in ["enabled","escape_pct","refresh","confusion_scope","include_self"]:p[k]=q[k]
			else:return {}
	if not p.get("enabled") is bool or not Base.uint(p.get("escape_pct"),100) or not p.get("refresh") is bool or p.get("confusion_scope") not in ["all_sides","own_side"] or not p.get("include_self") is bool or p.fees.size()!=2:return {}
	for id in CONTROL_IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_control(m)->Array:
	error="";status_files=[];status_stamps=[]
	if m.sid!=3:return []
	var p=settings()
	if p.is_empty() or not p.enabled:fail("石化/混乱本机规则关闭或无效。");return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺原石化/混乱状态。");return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	if cols.count("dwSkillID")!=1:fail("缺原状态键。");return []
	var rows_={}
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("原状态行超长。");return []
		var a=line.split("\t")
		if a.size()<=cols.find("dwSkillID"):continue
		var k=a[cols.find("dwSkillID")]
		if k.ends_with("01") and k.trim_suffix("01") in CONTROL_IDS:rows_[k]=a if not rows_.has(k) and a.size()==cols.size() else []
	var proved=[];var ready_=m.rows.keys();var errors=[]
	for id in CONTROL_IDS:
		var d=FACT[id];var record=rows_.get(id+"01",[])
		if not d.pre in ready_:errors.append(id+" 前置原源未证");continue
		if record.size()!=cols.size():errors.append(id+" 原状态缺或重复");continue
		var expect=STATUS[id].duplicate();expect.merge({"dwTurnAmount":"2","eIsGoodStatus":"0","strEventEffect":"NULL","dwCard":"0"})
		var match_=true
		for k in expect:
			if cols.count(k)!=1 or record[cols.find(k)]!=expect[k]:match_=false
		if not match_:errors.append(id+" 原状态规则不符");continue
		var r=load_entry(m,id,d,p)
		if r.is_empty():errors.append(id+" "+error);continue
		r.merge({"turns":2,"person_pct":20,"monster_pct":70,"escape_pct":int(p.escape_pct),"refresh":p.refresh,"confusion_scope":p.confusion_scope,"include_self":p.include_self,"status_group":expect.strStatusEffect})
		proved.append(r);ready_.append(id)
	if not proved.is_empty():status_files.append(path);status_stamps.append(m.stamp(path))
	error="；".join(errors);return proved
static func state(u:Dictionary,id:String)->Dictionary:
	var states=u.get(KEY,{})
	var r=states.get(id,{}) if states is Dictionary else {}
	return r if r is Dictionary and int(r.get("turns",0))>0 and proof_for_receiver(r,u) else {}
static func clear_one(u:Dictionary,id:String):
	var d=u.get(KEY,{})
	if d is Dictionary:
		d.erase(id)
		if d.is_empty():u.erase(KEY)
static func clear(u:Dictionary):
	u.erase(KEY)
	clear_sleep(u)
static func susceptible_pct(u:Dictionary,sk:Dictionary)->int:
	# Do not confuse the source of a sprite with owned-pet classification.
	# Verified wild encounters explicitly mark their original monster rows.
	var wild=wild_target(u)
	return int(sk.monster_pct if wild else sk.person_pct)
static func resist_pct(u:Dictionary,id:String)->int:
	return Resist.native_pct(u,family(id))
static func cast(sim,e:Array,u:Dictionary,id:String,target:String,legal:Array,sk:Dictionary):
	var kind=family(id)
	if kind=="":return
	var picks=[target];var tier=int(sk.get("rank",1))
	for uid in legal:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	if not e.is_empty() and e[-1].get("kind")=="cast" and e[-1].get("actor")==u.id and e[-1].get("skill")==id:
		e[-1].merge(control_actor_proof(u,tier),true);e[-1].merge({"control_targets":picks.duplicate(),"target_count":picks.size(),"target_body":str(sim.units[target].get("source_appearance",""))},true)
	for uid in picks:
		var v=sim.units[uid];var pct=susceptible_pct(v,sk)
		var roll=sim.rng.randf()
		if pct<100 and roll>=pct*.01:
			sim._ev(e,"resist",u.id,uid,id);e[-1].reason="原中招判定未成功";attempt_meta(e[-1],u,v,sk,pct);continue
		if Resist.resists(sim,e,u,v,id,kind):
			attempt_meta(e[-1],u,v,sk,pct);continue
		var old_id=family_id(v,kind);var changed=old_id=="" or sk.refresh
		if changed:
			for other in ALL_CONTROL_IDS:
				if family(other)==kind:clear_one(v,other)
			if not v.has(KEY):v[KEY]={}
			var row={"turns":int(sk.turns),"escape_pct":int(sk.escape_pct),"confusion_scope":str(sk.confusion_scope),"include_self":bool(sk.include_self)}
			row.merge(control_state_proof(u,v,id,sk),true);v[KEY][id]=row
		var active=family_id(v,kind);var actual=state(v,active)
		sim._ev(e,kind,u.id,uid,id,int(actual.turns))
		var proof=actual.duplicate(true);proof.erase("turns");proof.erase("escape_pct");proof.erase("confusion_scope");proof.erase("include_self")
		applied_meta(e[-1],proof,active,tier,changed,pct)

static func advance_control(sim,e:Array,u:Dictionary)->Dictionary:
	var active={}
	for id in ALL_CONTROL_IDS:
		var r=state(u,id)
		if r.is_empty():
			if u.get(KEY,{}) is Dictionary and u.get(KEY,{}).has(id):clear_one(u,id)
			continue
		var roll=sim.rng.randf()
		if int(r.escape_pct)>=100 or roll<float(r.escape_pct)*.01:
			clear_one(u,id);sim._ev(e,"resist",u.id,u.id,id);e[-1].reason="挣脱";e[-1].rank=int(r.get("rank",1));e[-1].active_skill=id;continue
		active[id]=r.duplicate(true);r.turns=int(r.turns)-1
		if r.turns<=0:clear_one(u,id)
	return active
static func confusion_targets(sim,u:Dictionary,r:Dictionary)->Array:
	var out=[]
	for k in sim.units:
		var v=sim.units[k]
		if v.hp<=0 or (k==u.id and not r.include_self) or (r.confusion_scope=="own_side" and v.side!=u.side):continue
		out.append(k)
	out.sort()
	return out
static func forced_attack(sim,e:Array,u:Dictionary,r:Dictionary,spell:String=CONFUSE):
	var choices=confusion_targets(sim,u,r)
	if choices.is_empty():
		sim._ev(e,"skip",u.id,u.id,spell);return
	var k=str(choices[sim.rng.randi_range(0,choices.size()-1)])
	var v=sim.units[k];sim._ev(e,"confusion_attack",u.id,v.id,spell)
	e[-1].merge({"rank":int(r.get("rank",1)),"active_skill":spell,"status_source_id":str(r.get("source_id","")),"status_source_body":str(r.get("source_body",""))},true)
	var guard=preload("res://game/active_protect.gd")
	var declared=guard.intercept(sim,e,u,v)
	if not declared.is_empty():v=declared.by
	var first=e.size()
	var landed=sim._apply(e,u,v,"attack",sim._damage(u,v,1.),1,declared)
	guard.finish(sim,declared,landed)
	for i in range(first,e.size()):
		if e[i].skill=="attack" and e[i].kind in ["damage","defeat"]:e[i].phase="confusion"
	# A genuine forced normal action only, never an arbitrary selected item,
	# summon, magic or flee. Use otherwise ordinary mana regeneration.
	if u.hp>0:u.mp=mini(u.max_mp,u.mp+sim._v.basic_mana)
