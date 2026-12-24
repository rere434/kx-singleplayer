extends "res://game/trio_branch_lessons.gd"
const Layer=preload("res://game/school_vital_layers.gd")
const COURSE_IDS={2:["200000","200001"],3:["300000","300001"]}
const FACT={
	"200000":{"name":"易筋洗髓","level":93,"mp":94,"page":1,"pos":13,"pre":"200007","t":"ally","targets":2,"percent":6,"uTarget":"2","using":"2","hits":"1","interval":"0","tokens":["2名队友总生命值增加6%","持续2回合"],"description":"当前两名活友永久HP上限基数增加6%，各持续两个个人回合。本机默认仅扩上限，不即时回复；独立叠加绝对数值的上限丹。"},
	"200001":{"name":"六识神通","level":94,"mp":96,"page":1,"pos":23,"pre":"200000","t":"ally","targets":2,"percent":6,"uTarget":"2","using":"2","hits":"1","interval":"0","tokens":["2名队友总法力值增加6%","持续2回合"],"description":"当前两名活友永久MP上限基数增加6%，各持续两个个人回合。不即时回蓝；独立叠加绝对值上限丹。"},
	"300000":{"name":"血煞咒","level":94,"mp":140,"page":2,"pos":13,"pre":"300067","t":"enemy","targets":2,"percent":6,"uTarget":"4","using":"2","hits":"1","interval":"500","tokens":["消耗64点法力","2个目标的生命总值降低6%","持续2回合"],"description":"两名活敌永久HP上限基数降低6%，各持续两个个人回合。本机只截断超过新上限的当前生命，非造成伤害。5670实际法术表140MP+500神力，与文字64MP无神力冲突。仅本机明确启用历史普通术模式。"},
	"300001":{"name":"化魔咒","level":95,"mp":65,"page":2,"pos":23,"pre":"300000","t":"enemy","targets":2,"percent":6,"uTarget":"4","using":"2","hits":"1","interval":"500","tokens":["2个目标的法力总值降低6%","持续2回合"],"description":"两名活敌永久MP上限基数降低6%，各持续两个个人回合。仅截断超过新上限的当前MP；解除不凭空回蓝。"}
}
const EXPECT={
	"200000":["范围提高HP上限","magic600_2","bufftip_600","10027","1"],
	"200001":["范围提高MP上限","magic601_2","bufftip_601","10029","1"],
	"300000":["范围降低HP上限","magic500_2","bufftip_500","10026","0"],
	"300001":["范围降低MP上限","magic501_2","bufftip_501","10028","0"]
}
const CONFIG="res://rules/school_vital_skills_policy.json"
const LOCAL="user://school_vital_skills.local.json"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=5 or p.get("schema")!="kx.school-vital-skills/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k=="fees" and o.fees is Dictionary:
				for id in o.fees:
					if not id in Layer.IDS:return {}
					p.fees[id]=o.fees[id]
			elif k in ["enabled","refresh","shura_curse_mode"]:p[k]=o[k]
			else:return {}
	if p.fees.size()!=Layer.IDS.size() or not p.get("enabled") is bool or not p.get("refresh") is bool or p.get("shura_curse_mode") not in ["strict_table","guide_ordinary"]:return {}
	for id in Layer.IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_limits(m)->Array:
	error="";status_files=[];status_stamps=[]
	var ids=COURSE_IDS.get(m.sid,[])
	if ids.is_empty():return []
	var p=settings()
	if p.is_empty() or not p.enabled:fail("本机上限术关闭或参数无效。");return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺原四上限术状态表。");return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var records={}
	if cols.count("dwSkillID")!=1:fail("缺原状态ID。");return []
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("原状态行超长。");return []
		var a=line.split("\t");if a.size()<=cols.find("dwSkillID"):continue
		var key=a[cols.find("dwSkillID")]
		if key.ends_with("01") and key.trim_suffix("01") in ids:records[key]=a if not records.has(key) and a.size()==cols.size() else []
	var result=[];var errors=[]
	for id in ids:
		var d=FACT[id]
		if not m.rows.has(d.pre) and not result.any(func(x):return x.id==d.pre):errors.append(id+" 原前置未证");continue
		var raw=records.get(id+"01",[]);var ok=raw.size()==cols.size()
		var a=EXPECT[id]
		var want={"strStatusName":d.name,"strStatusDesc":a[0],"strStatusEffect":a[1],"strNameEffect":a[2],"dwCard":a[3],"eIsGoodStatus":a[4],"dwTurnAmount":"2","strEventEffect":"NULL"}
		if ok:
			for key in want:
				if cols.count(key)!=1 or raw[cols.find(key)]!=want[key]:ok=false
		if not ok:errors.append(id+" 原状态不符");continue
		var r=load_entry(m,id,d,p,"500" if id=="300000" else "0")
		if r.is_empty():errors.append(id+" "+error);continue
		r.merge({"turns":2,"percent":-6 if id in Layer.NEGATIVE else 6,"scope":Layer.STAT[id],"refresh":p.refresh,"status_group":a[1],"tick_group":"NULL"},true)
		if id=="300000":
			r.source_mp=140;r.source_gp=500;r.guide_mp=64;r.guide_gp=0;r.mp_mode=p.shura_curse_mode
			if p.shura_curse_mode=="strict_table":
				r.gp_cost=500;r.required_god_rank=11;r.learned_immortal=true;r.description="原一级实耗140法力、500神力；只有已实际飞升的本人可施放。"
			else:r.cost=64;r.local_gp=0;r.description+=" 已明确启用本机历史官网普通术口径64MP/0GP，并非实际5670法术数值。"
		result.append(r)
	if not result.is_empty():status_files.append(path);status_stamps.append(m.stamp(path))
	error="；".join(errors);return result
static func cast(sim,e:Array,u:Dictionary,id:String,target:String,legal:Array,sk:Dictionary)->bool:
	var picks=[target];var ordered=legal.duplicate()
	if id not in Layer.NEGATIVE:
		var lineup=["hero1","hero2","pet1","pet2"];var center=lineup.find(target)
		ordered.sort_custom(func(a,b):
			var ia=lineup.find(a);var ib=lineup.find(b)
			return absi(ia-center)<absi(ib-center) if absi(ia-center)!=absi(ib-center) else ia<ib)
	for uid in ordered:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	var fresh=false
	for uid in picks:
		var v=sim.units[uid]
		if id in Layer.NEGATIVE and (not Layer.states(v).has(id) or sk.refresh) and preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,v,id):continue
		var r=Layer.set_status(v,id,int(sk.turns),int(sk.percent),sk.refresh,{"rank":int(sk.get("rank",1)),"source_body":str(u.source_appearance),"target_body":str(v.source_appearance),"source_seat":u.id,"target_seat":uid})
		if not r.get("ok",false):continue
		if id==Layer.SPRING:
			var hp=r.plans.max_hp;var mp=r.plans.max_mp
			sim._ev(e,"buff",u.id,uid,id,int(r.state.turns))
			e[-1].merge({"stat":"both","percent":int(r.state.percent),"rank":r.state.get("rank",1),"learned_immortal":true,"source_body":r.state.get("source_body",u.source_appearance),"target_body":r.state.get("target_body",v.source_appearance),"refreshed":r.refreshed,"hp_cap_before":hp.before_max,"hp_cap_after":hp.after_max,"mp_cap_before":mp.before_max,"mp_cap_after":mp.after_max})
			if uid==u.id and r.refreshed:fresh=true
			continue
		var calc=r.plan;var actual=r.state
		sim._ev(e,"debuff" if id in Layer.NEGATIVE else "buff",u.id,uid,id,int(actual.turns))
		e[-1].merge({"rank":int(actual.get("rank",1)),"source_body":actual.get("source_body",u.source_appearance),"target_body":actual.get("target_body",v.source_appearance),"stat":str(actual.scope),"percent":int(actual.percent),"refreshed":r.refreshed,"base_max":calc.base,"absolute_max":calc.absolute,"skill_delta":calc.delta,"before_max":calc.before_max,"after_max":calc.after_max,"before_current":calc.before_current,"after_current":calc.after_current})
		if uid==u.id and r.refreshed:fresh=true
	return fresh
