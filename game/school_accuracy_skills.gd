extends "res://game/trio_branch_lessons.gd"
const Accuracy=preload("res://game/school_accuracy.gd")
const Support=preload("res://game/school_support.gd")
const COURSE_IDS={2:["200011","200010","200009"],3:["300011","300010","300009"]}
const FACT={
	"200011":{"name":"云体风身","level":55,"mp":39,"page":1,"pos":35,"pre":"200007","t":"ally","targets":2,"percent":20,"uTarget":"2","using":"2","hits":"1","interval":"0","tokens":["2名队友闪躲增加20%","持续2回合"]},
	"200010":{"name":"神目如电","level":72,"mp":50,"page":1,"pos":34,"pre":"200011","t":"ally","targets":2,"percent":20,"uTarget":"2","using":"2","hits":"1","interval":"0","tokens":["2名队友命中增加20%","持续2回合"]},
	"200009":{"name":"清风咒","level":116,"mp":123,"page":1,"pos":33,"pre":"200010","t":"ally","targets":2,"percent":5,"uTarget":"2","using":"2","hits":"1","interval":"0","tokens":["2名队友敏捷增加5%","持续2回合"]},
	"300011":{"name":"迷魂咒","level":55,"mp":26,"page":2,"pos":35,"pre":"300067","t":"enemy","targets":2,"percent":20,"uTarget":"4","using":"2","hits":"1","interval":"500","tokens":["2个目标的闪躲降低20%","持续2回合"]},
	"300010":{"name":"扰心咒","level":76,"mp":43,"page":2,"pos":34,"pre":"300011","t":"enemy","targets":2,"percent":20,"uTarget":"4","using":"2","hits":"1","interval":"500","tokens":["2个目标的命中降低20%","持续2回合"]},
	"300009":{"name":"迟缓咒","level":88,"mp":48,"page":2,"pos":33,"pre":"300010","t":"enemy","targets":2,"percent":5,"uTarget":"4","using":"2","hits":"1","interval":"500","tokens":["2个目标的敏捷降低5%","持续2回合"]}
}
const EXPECT={
	"200011":["范围提高闪躲","magic611_2","bufftip_611","10047","1","magic_200011"],
	"200010":["范围提高命中","magic610_2","bufftip_610","10038","1","NULL"],
	"200009":["范围提高敏捷","magic609_2","bufftip_609","10036","1","NULL"],
	"300011":["范围降低闪躲","magic511_2","bufftip_511","10046","0","NULL"],
	"300010":["范围降低命中","magic510_2","bufftip_510","10037","0","NULL"],
	"300009":["范围降低敏捷","magic509_2","bufftip_509","10035","0","NULL"]
}
const CONFIG="res://rules/school_accuracy_policy.json"
const LOCAL="user://school_accuracy.local.json"
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!="kx.school-accuracy/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k=="fees" and o.fees is Dictionary:
				for id in o.fees:
					if id not in Accuracy.IDS:return {}
					p.fees[id]=o.fees[id]
			elif k in ["enabled","refresh","hit_scale","hit_scope","speed_rounding"]:p[k]=o[k]
			else:return {}
	if p.fees.size()!=Accuracy.IDS.size() or not p.enabled is bool or not p.refresh is bool or not Accuracy.number(p.get("hit_scale"),0,5) or p.get("hit_scope") not in ["all_direct","physical"] or p.get("speed_rounding") not in ["nearest","truncate"]:return {}
	for id in Accuracy.IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_accuracy(m)->Array:
	error="";status_files=[];status_stamps=[]
	var ids=COURSE_IDS.get(m.sid,[])
	if ids.is_empty():return []
	var p=settings()
	if p.is_empty() or not p.enabled:fail("本机命中/闪躲/敏捷术关闭或参数无效。");return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺原六属性术状态表。");return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var records={}
	if cols.count("dwSkillID")!=1:fail("缺原状态ID。");return []
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("原状态行超长。");return []
		var a=line.split("\t");if a.size()<=cols.find("dwSkillID"):continue
		var key=a[cols.find("dwSkillID")]
		if key.ends_with("01") and key.trim_suffix("01") in ids:records[key]=a if not records.has(key) and a.size()==cols.size() else []
	var result=[];var errors=[]
	for id in ids:
		var d=FACT[id].duplicate(true)
		if not m.rows.has(d.pre) and not result.any(func(x):return x.id==d.pre):errors.append(id+" 原前置未证");continue
		var raw=records.get(id+"01",[]);var ok=raw.size()==cols.size();var a=EXPECT[id]
		var want={"strStatusName":d.name,"strStatusDesc":a[0],"strStatusEffect":a[1],"strNameEffect":a[2],"dwCard":a[3],"eIsGoodStatus":a[4],"dwTurnAmount":"2","strAddEffect":a[5],"strEventEffect":"NULL","bShow":"1"}
		if ok:
			for key in want:
				if cols.count(key)!=1 or raw[cols.find(key)]!=want[key]:ok=false
		if not ok:errors.append(id+" 原状态不符");continue
		var signed_pct=-int(d.percent) if id in Accuracy.NEGATIVE else int(d.percent)
		if id in Accuracy.SPEED:d.description="两名实际存活目标的永久敏捷基数%s%d%%，持续各两个行动回合；独立绝对敏捷丹，下一整轮重新排位。"%["减少" if signed_pct<0 else "提高",absi(signed_pct)]
		else:d.description="两名实际存活目标的%s%s%d%%，持续各两个行动回合。原命中公式未证，本机按每1%%折合%.2f概率百分点，%s，与内丹共一次抽检，不人为添加基础失误。"%["闪躲" if Accuracy.STAT[id]=="dodge_pct" else "命中","减少" if signed_pct<0 else "提高",absi(signed_pct),float(p.hit_scale),"仅物理" if p.hit_scope=="physical" else "直接攻击"]
		var r=load_entry(m,id,d,p,"0",id=="300011")
		if r.is_empty():errors.append(id+" "+error);continue
		r.merge({"turns":2,"percent":signed_pct,"scope":Accuracy.STAT[id],"refresh":p.refresh,"status_group":a[1],"tick_group":"NULL","scale":float(p.hit_scale),"hit_scope":p.hit_scope,"rounding":p.speed_rounding},true)
		result.append(r)
	if not result.is_empty():status_files.append(path);status_stamps.append(m.stamp(path))
	error="；".join(errors);return result
static func cast(sim,e:Array,u:Dictionary,id:String,target:String,legal:Array,sk:Dictionary)->bool:
	var picks=[target];var ordered=legal.duplicate()
	if id not in Accuracy.NEGATIVE:
		var lineup=["hero1","hero2","pet1","pet2"];var center=lineup.find(target)
		ordered.sort_custom(func(a,b):
			var ia=lineup.find(a);var ib=lineup.find(b)
			return absi(ia-center)<absi(ib-center) if absi(ia-center)!=absi(ib-center) else ia<ib)
	for uid in ordered:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	var rank_=int(sk.get("rank",1))
	e[-1].merge(Support.actor_proof(u,rank_))
	e[-1].merge({"target_count":picks.size(),"attribute_targets":picks.duplicate(),"target_body":str(sim.units[target].get("source_appearance",""))})
	var fresh=false
	for uid in picks:
		var v=sim.units[uid]
		var next={"turns":int(sk.turns),"percent":int(sk.percent),"scope":sk.scope,"scale":float(sk.scale),"hit_scope":sk.hit_scope,"rounding":sk.rounding}
		next.merge(Support.actor_proof(u,rank_))
		next.target_body=str(v.get("source_appearance",""));next.target_seat=uid
		if id in Accuracy.NEGATIVE and (Accuracy.state(v,id).is_empty() or sk.refresh) and preload("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,v,id):
			e[-1].merge(Support.actor_proof(u,rank_));e[-1].target_body=next.target_body;e[-1].attempt_rank=rank_
			continue
		var r=Accuracy.set_status(v,id,next,sk.refresh)
		if not r.get("ok",false):continue
		var actual=r.state
		sim._ev(e,"debuff" if id in Accuracy.NEGATIVE else "buff",u.id,uid,id,int(actual.turns))
		e[-1].merge({"stat":str(actual.scope),"percent":int(actual.percent),"refreshed":r.refreshed,"attempt_rank":rank_,"target_body":str(actual.get("target_body",next.target_body))})
		e[-1].merge(Support.stored_proof(actual))
		if id in Accuracy.SPEED:
			var a=r.plan
			e[-1].merge({"speed_delta":a.speed_delta,"layer_speed_delta":a.delta,"base_spd":a.base,"absolute_spd":a.absolute,"before_spd":a.before_spd,"after_spd":a.after_spd,"next_round_only":true})
		else:e[-1].merge({"chance_delta":float(actual.percent)*float(actual.scale),"hit_scope":str(actual.hit_scope)})
		if uid==u.id and r.refreshed:fresh=true
	return fresh
