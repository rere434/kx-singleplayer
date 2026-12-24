extends "res://game/martial_ranks.gd"
## Two source-proven single target immortal strikes. Optional local admission
## only relaxes the advanced rank gate; never grants title, GP or contribution.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Table=preload("res://game/school_accuracy_ranks.gd")
const BASE="res://rules/immortal_strikes.json"
const OVER="user://immortal_strikes.local.json"
const IDS=["400040","500055"]
const FACT={
	"400040":{"name":"金刚破","sid":4,"pos":32,"rank":16,"need":6,"gp":200,"pct":[152,154,156,158,160,162,164,166,170,172,174,175],"words":"消耗65点法力和200点神力，施展势如金刚震怒的强力袭击，攻击单个敌人，造成%d%%伤害。","attack":"607","delay":"1000","beats":"1","interval":"0","intone":"0","intone_action":"0","fly_index":"0","hit_screen":"2"},
	"500055":{"name":"漫天箭雨","sid":5,"pos":11,"rank":13,"need":3,"gp":300,"pct":[136,137,138,140,142,144,146,148,150,151,152,153],"words":"消耗65点法力和300点神力，以精湛的箭技向单个敌人发出如流星暴雨般的多枚箭矢，造成%d%%伤害。","attack":"610","delay":"2000","beats":"3","interval":"1800","intone":"1","intone_action":"901","fly_index":"2","hit_screen":"0"}
}
const EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const EXP=[483,967,1935,3386,5322,7741,10645,14515,14515,14515,14515,0]
var gap={}
var frozen={}
var status_path=""
var status_stamp=[]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.immortal-strikes/1":return {}
	if FileAccess.file_exists(OVER):
		var h=FileAccess.open(OVER,FileAccess.READ)
		if not h or h.get_length()>4096:return {}
		var v=JSON.parse_string(h.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if k not in ["enabled","gate_mode"]:return {}
			p[k]=v[k]
	if not p.get("enabled") is bool or not p.enabled or p.get("gate_mode") not in ["original_grade","first_ascension_local"]:return {}
	var policy=GP.settings()
	if policy.is_empty() or not policy.enabled:return {}
	policy.gate_mode=p.gate_mode
	return policy
func unchanged(m)->bool:
	return not frozen.is_empty() and settings()==frozen and m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])==status_path and m.stamp(status_path)==status_stamp
static func no_status(path:String,id:String)->bool:
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4194304:return false
	var h=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	if h.count("dwSkillID")!=1 or h.find("dwSkillID")!=0:return false
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768 or ln.get_slice("\t",0).left(6)==id:return false
	return true
func parse_root(m)->Dictionary:
	levels={};limit={};gap={};price={};frozen=settings()
	var id="400040" if m.sid==4 else "500055" if m.sid==5 else ""
	if id=="":return {}
	var q=FACT[id];levels[id]={};limit[id]=0;gap[id]="原仙术阶或本机规则未核。"
	if frozen.is_empty():return {}
	price[id]=frozen.upgrade.duplicate()
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	if not no_status(status_path,id):return {}
	var raw=Table.new().table(m.files[2],[id],false,{id:[92]})
	var base=raw.get(id+"01",{})
	if base.is_empty():return {}
	var facts={"uSort":"1002","uSchoolMagic":"0","uTarget":"1","uArea":"0","uBatTypeLimit":"1","strUsrOrPet":"U","nUsingType":"1","dwCostMp":"65","dwCostHp":"0","dwCostGp":str(q.gp),"bHasIntone":q.intone,"uIntoneAction":q.intone_action,"uIntoneDelay":"0","bHasAtk":"1","uAtkAction":q.attack,"uAtkDelay":q.delay,"bHasFly":"0","uFlyIndex":q.fly_index,"bHasHit":"1","uHitAction":"320","uHitCount":q.beats,"uHitInterval":q.interval,"uHitScreen":q.hit_screen,"bHasBack":"0","uNextDelay":"1000"}
	if not facts.keys().all(func(k):return base.raw.get(k)==facts[k]) or not base.route.groups.is_empty() or not base.route.sounds.is_empty():return {}
	var keys=[]
	for n in range(1,13):keys.append(id+"%02d"%n)
	var trees=m.sections(m.text(m.files[1]),keys);var details=m.sections(m.text(m.files[0]),[id]).get(id,{})
	if details.get("Name")!=q.name:return {}
	var first={}
	for n in range(1,13):
		var i=n-1;var key=keys[i];var rec=raw.get(key,{});var nd=trees.get(key,{})
		var desc=q.words%q.pct[i]
		if rec.is_empty() or details.get("Explain"+str(n))!=desc:break
		var want={"Level":"130","ClanType":str(q.sid),"NeedGod":str(q.need),"ClanProffer":"180" if n==1 else "0","Page":"1","Pos":str(q.pos),"Money":"500" if n==1 else "0","EMoney":str(EM[i]),"NeedExp":str(EXP[i])}
		for j in 6:want["Precondition"+str(j)]=keys[i-1] if n>1 and j==0 else "0"
		for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:want[k]="0"
		if not want.keys().all(func(k):return nd.get(k)==want[k]):break
		if not base.raw.keys().all(func(k):return rec.raw.get(k)==(str(n) if k=="uLevel" else base.raw[k])) or rec.route!=base.route:break
		var gate=11 if frozen.gate_mode=="first_ascension_local" else q.rank
		var row={"id":id,"name":q.name,"rank":n,"level":130,"prerequisite":"","requires":[] if n==1 else [keys[i-1]],"page":1,"pos":q.pos,"target_kind":"enemy","targets":1,"hits":1,"cost":65,"gp_cost":q.gp,"percent":q.pct[i],"learned_immortal":true,"source_needgod":q.need,"source_original_god_rank":q.rank,"required_god_rank":gate,"gate_mode":frozen.gate_mode,"source_contribution":180 if n==1 else 0,"source_costs":[500 if n==1 else 0,EM[i],EXP[i]],"branch_fee":int(frozen.first_fee),"route_proof":rec.route,"presentation_rank":n,"source_visual_beats":int(q.beats),"description":desc+" 原地仙%d阶（内部%d）。%s 一次实际HP结算，不乘原画面拍数。"%[q.need,q.rank,"本机明确提前开放：初飞即可，仍需实际神力与贡献。" if gate==11 else "当前严格原仙阶门槛。"]}
		if n==1:first=row
		else:levels[id][n]=row
		limit[id]=n
	if limit[id]==12:gap[id]=""
	return first
static func eligible(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var policy=settings();var a=GP.authority(p,source)
	if policy.is_empty() or row.is_empty() or a.is_empty() or row.get("gate_mode")!=policy.gate_mode or int(a.rank)<int(row.required_god_rank):return {}
	return a
func learning_gate(p:Dictionary,source:String,row:Dictionary)->Dictionary:
	var a=eligible(p,source,row)
	if frozen!=settings() or a.is_empty():return {"ok":false,"message":"需实际飞升及原地仙%d阶（当前本机内部门槛%d）；缺高级试炼时保持锁定。可显式启用本机初飞提前开放。"%[int(row.get("source_needgod",0)),int(row.get("required_god_rank",0))]}
	var n=int(row.source_contribution)
	if n==0:return {"ok":true,"authority":a}
	var cfg=Credit.config();var ledger=Credit.ledger(p)
	if cfg.is_empty() or not cfg.enabled or ledger.is_empty() or Credit.balance(ledger)<n:return {"ok":false,"message":"需实际师门贡献180，当前%s（不赠）。"%str(Credit.balance(ledger) if not ledger.is_empty() else "未核")}
	return {"ok":true,"authority":a,"ledger":ledger,"credit_cfg":cfg,"n":n}
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,sk:Dictionary)->void:
	var identity={"learned_immortal":true,"rank":int(sk.rank),"source_id":str(u.id),"source_body":str(u.source_appearance),"source_appearance":str(u.source_appearance),"target_body":str(v.source_appearance)}
	e[-1].merge(identity,true);e[-1].immortal_direct_targets=[v.id];e[-1].target_count=1
	e[-1].percent=int(sk.percent);e[-1].source_visual_beats=int(sk.source_visual_beats)
	var first=e.size()
	var raw=sim._damage(u,v,1.)
	sim._apply(e,u,v,sk.id,maxi(1,roundi(raw*float(sk.percent)*.01)))
	for j in range(first,e.size()):
		if e[j].get("skill")==sk.id and e[j].get("actor")==u.id and e[j].get("target")==v.id and e[j].kind in ["damage","evade","defeat"]:
			e[j].merge(identity,true);e[j].percent=int(sk.percent);e[j].source_visual_beats=int(sk.source_visual_beats)
