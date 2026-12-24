extends "res://game/trio_branch_lessons.gd"
## Three original single-target control continuations, and two original Zen
## attacks with actual living-target status conditions. No invented damage
## for a pure control, and no extra native status roll.
const ControlState=preload("res://game/school_control.gd")
const Support=preload("res://game/school_support.gd")
const COURSE_IDS={3:["300026","300076","300075"],4:["400306","400304"]}
const FOLLOWUP_IDS=["300026","300076","300075","400306","400304"]
const FACT={
	"300026":{"name":"游魂术","level":75,"mp":43,"page":1,"pos":24,"pre":"300027","t":"enemy","targets":1,"percent":0,"uTarget":"1","using":"1","hits":"1","interval":"500","tokens":["消耗43点法力","60%的几率","昏睡","对怪100%","持续3回合"]},
	"300076":{"name":"锁石术","level":79,"mp":44,"page":1,"pos":23,"pre":"300026","t":"enemy","targets":1,"percent":0,"uTarget":"1","using":"1","hits":"1","interval":"0","tokens":["消耗51法力","50%的几率","石化","对怪100%","持续3回合"]},
	"300075":{"name":"天魔术","level":83,"mp":46,"page":1,"pos":13,"pre":"300028","t":"enemy","targets":1,"percent":0,"uTarget":"1","using":"1","hits":"1","interval":"0","tokens":["消耗46点法力","50%的几率","混乱","对怪100%","持续3回合"]},
	"400306":{"name":"断念佛光","level":81,"mp":45,"page":1,"pos":34,"pre":"400027","t":"enemy","targets":1,"percent":110,"uTarget":"1","using":"1","hits":"1","interval":"0","tokens":["攻击单个敌人","造成110%伤害","对睡眠目标再附加15%的伤害"]},
	"400304":{"name":"苍宇流星","level":93,"mp":63,"page":1,"pos":33,"pre":"400306","t":"enemy","targets":1,"percent":110,"uTarget":"1","using":"1","hits":"1","interval":"800","tokens":["攻击单个敌人","造成110%点伤害","对石化目标再附加15%的伤害"]}
}
const STATUS={
	"300026":["游魂术","令单体昏睡","2","Magic300526_StatusLast","bufftip_526","magic_300526"],
	"300076":["锁石术","石化","3","NULL","NULL","NULL"],
	"300075":["天魔术","混乱","3","magic_300028_sta","NULL","NULL"]
}
const CONFIG="res://rules/school_control_followups_policy.json"
const LOCAL="user://school_control_followups.local.json"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=12 or p.get("schema")!="kx.control-followups/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="fees" and q.fees is Dictionary:
				for id in q.fees:
					if id not in FOLLOWUP_IDS:return {}
					p.fees[id]=q.fees[id]
			elif k in ["enabled","escape_pct","refresh","confusion_scope","include_self","sleep_wake_on_damage","sleep_duration_mode","stone_mana_mode","bonus_mode","damage_classification"]:p[k]=q[k]
			else:return {}
	if p.fees.size()!=FOLLOWUP_IDS.size() or not Base.uint(p.get("escape_pct"),100) or p.get("confusion_scope") not in ["all_sides","own_side"] or p.get("sleep_duration_mode") not in ["client_table","guide_text"] or p.get("stone_mana_mode") not in ["client_table","guide_text"] or p.get("bonus_mode") not in ["base_add","after_base"] or p.get("damage_classification") not in ["physical","nonphysical"]:return {}
	for k in ["enabled","refresh","include_self","sleep_wake_on_damage"]:
		if not p.get(k) is bool:return {}
	for id in FOLLOWUP_IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_followups(m)->Array:
	error="";status_files=[];status_stamps=[]
	var ids=COURSE_IDS.get(m.sid,[])
	if ids.is_empty():return []
	var p=settings()
	if p.is_empty() or not p.enabled:fail("本机高级控制/条件攻击关闭或规则无效。");return []
	var records={};var cols=PackedStringArray();var path=""
	if m.sid==3:
		path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not f or f.get_length()>4*1024*1024:fail("缺原高级控制状态表。");return []
		cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
		if cols.count("dwSkillID")!=1:fail("原状态ID缺失。");return []
		while f.get_position()<f.get_length():
			var line=f.get_line();if line.length()>32768:fail("原状态行超长。");return []
			var a=line.split("\t");if a.size()<=cols.find("dwSkillID"):continue
			var key=a[cols.find("dwSkillID")]
			if key.ends_with("01") and key.trim_suffix("01") in ids:records[key]=a if not records.has(key) and a.size()==cols.size() else []
	var result=[];var errors=[]
	for id in ids:
		var d=FACT[id].duplicate(true)
		if not m.rows.has(d.pre) and not result.any(func(x):return x.id==d.pre):errors.append(id+" 原前置未证");continue
		var extra={}
		if STATUS.has(id):
			var actual=records.get(id+"01",[]);var a=STATUS[id];var ok=actual.size()==cols.size()
			var want={"strStatusName":a[0],"strStatusDesc":a[1],"dwTurnAmount":a[2],"strStatusEffect":a[3],"strNameEffect":a[4],"strAddEffect":a[5],"strEventEffect":"NULL","dwCard":"0","eIsGoodStatus":"0","bShow":"1"}
			if ok:
				for k in want:
					if cols.count(k)!=1 or actual[cols.find(k)]!=want[k]:ok=false
			if not ok:errors.append(id+" 原状态不符");continue
			var turns=3 if id!="300026" or p.sleep_duration_mode=="guide_text" else 2
			var person=60 if id=="300026" else 50
			var kind="sleep" if id=="300026" else "stone" if id=="300076" else "confusion"
			var effect={"sleep":"昏睡","stone":"石化","confusion":"混乱"}[kind]
			d.description="单个实际存活敌人，仅施加%s（人物、本人宠、元婴%d%%，真原野怪100%%）；持续本人%d个行动机会，挣脱%d%%为本机配置。已命中后与原内丹/原药共享一次抵抗，不另造伤害。"%[effect,person,turns,int(p.escape_pct)]
			extra={"kind":kind,"turns":turns,"person_pct":person,"monster_pct":100,"escape_pct":int(p.escape_pct),"refresh":p.refresh,"confusion_scope":p.confusion_scope,"include_self":p.include_self,"sleep_escape_pct":int(p.escape_pct),"sleep_refresh":p.refresh,"sleep_wake_on_damage":p.sleep_wake_on_damage,"source_status_group":a[3],"status_group":a[3],"source_turns":int(a[2])}
			if id=="300026":
				extra.guide_turns=3;extra.duration_mode=p.sleep_duration_mode
				d.description+=" 原状态表2回合、官网与本机文字3回合。当前明确%s；不称原服务器已证。"%("采用原状态2回合" if p.sleep_duration_mode=="client_table" else "采用文字3回合")
			if id=="300076":
				extra.source_mp=44;extra.guide_mp=51;extra.mana_mode=p.stone_mana_mode
				d.description+=" 原法术表44MP、官网与原解释51MP，当前明确采用%dMP。"%(44 if p.stone_mana_mode=="client_table" else 51)
		else:
			var cond="sleep" if id=="400306" else "stone"
			extra={"condition":cond,"bonus_pct":15,"bonus_mode":p.bonus_mode,"conditional_physical":p.damage_classification=="physical"}
			d.description="对单个活敌造成普通伤害110%%。仅该目标此刻存在真实%s状态时额外15%%；本机默认普通伤害基数相加125%%，乘法选项110%%×1.15。未命中无真实额外损伤。"%("睡眠" if cond=="sleep" else "石化")
		var r=load_entry(m,id,d,p)
		if r.is_empty():errors.append(id+" "+error);continue
		r.merge(extra,true)
		if id=="300076" and p.stone_mana_mode=="guide_text":r.cost=51
		result.append(r)
	if m.sid==3 and not result.is_empty():status_files.append(path);status_stamps.append(m.stamp(path))
	error="；".join(errors);return result
static func condition_met(v:Dictionary,kind:String)->bool:
	if int(v.hp)<=0:return false
	if kind=="sleep":return int(v.get("sleep",0))>0 or int(v.get("shura_sleep",0))>0
	if kind=="stone":return ControlState.family_id(v,"stone")!=""
	return false
static func strike(sim,e:Array,u:Dictionary,v:Dictionary,id:String,sk:Dictionary):
	var met=condition_met(v,sk.condition)
	var effective=float(sk.percent)
	if met:
		effective=effective+float(sk.bonus_pct) if sk.bonus_mode=="base_add" else effective*(1.+float(sk.bonus_pct)*.01)
	var proof=Support.actor_proof(u,int(sk.rank))
	proof.merge({"condition":str(sk.condition),"condition_met":met,"bonus_pct":int(sk.bonus_pct) if met else 0,"effective_damage_pct":effective,"target_body":str(v.get("source_appearance","")),"base_pct":int(sk.percent)},true)
	if not e.is_empty() and e[-1].get("kind")=="cast":e[-1].merge(proof,true);e[-1].target_count=1
	var first=e.size();var raw=sim._damage(u,v,1.)
	sim._apply(e,u,v,id,maxi(1,roundi(float(raw)*.01*effective)))
	for evt in e.slice(first):
		if evt.get("actor")!=u.id or evt.get("target")!=v.id:continue
		if evt.get("skill")==id and evt.get("kind") in ["damage","defeat"]:evt.merge(proof,true)
		elif evt.get("incoming_skill")==id and evt.get("kind")=="evade":
			evt.merge(Support.actor_proof(u,int(sk.rank)),true);evt.target_body=proof.target_body
