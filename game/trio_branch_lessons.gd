extends RefCounted
## Independently admitted first-grade branch. Malformed/missing new rows cannot
## invalidate the previously proven entry skill or erase a learned old record.
const Policy="res://rules/trio_branch_policy.json"
const Override="user://trio_branches.local.json"
const Base=preload("res://game/school_training.gd")
const Resist=preload("res://game/control_resistance_bridge.gd")
const Rank=preload("res://game/martial_ranks.gd")
const IDS={3:"300526",4:"400027",5:"501003"}
const DATA={
	"300526":{"name":"凶兽离魂","level":2,"mp":5,"page":1,"pos":26,"pre":"","t":"enemy","targets":2,"turns":2,"monster_pct":70,"person_pct":20,"uTarget":"4","hits":"1","interval":"0",
		"tokens":["有20%几率令2个人","昏睡","对怪70%","持续2回合","有一定几率被挣脱"],"description":"至多两名敌人进入昏睡；普通怪70%，人物类20%，各持续2次行动。挣脱几率和伤害惊醒按本机可调约定，不造成直接伤害。"},
	"400027":{"name":"猛虎破","level":15,"mp":7,"page":1,"pos":25,"pre":"400028","t":"enemy","targets":1,"percent":110,"uTarget":"1","hits":"1","interval":"300",
		"tokens":["攻击单个敌人","造成110%伤害"],"description":"对一名单独敌人造成普通攻击110%的伤害。"},
	"501003":{"name":"万箭穿心","level":15,"mp":7,"page":1,"pos":15,"pre":"501001","t":"enemy","targets":1,"percent":105,"uTarget":"1","hits":"5","interval":"150",
		"tokens":["单个敌人","造成105%伤害"],"description":"对一名单独敌人造成合计普通攻击105%的伤害；原五段演出不将伤害乘五。"}
}
var error:=""
var status_files=[]
var status_stamps=[]

static func policy()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(Policy))
	if not p is Dictionary or p.get("schema")!="kx.trio-branches/1" or p.size()!=6:return {}
	if FileAccess.file_exists(Override):
		var f=FileAccess.open(Override,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["enabled","fees","sleep_escape_pct","sleep_refresh","sleep_wake_on_damage"]:return {}
			if k=="fees":
				if not q.fees is Dictionary:return {}
				for id in q.fees:
					if not DATA.has(id):return {}
					p.fees[id]=q.fees[id]
			else:p[k]=q[k]
	if not p.get("enabled") is bool or not p.get("sleep_refresh") is bool or not p.get("sleep_wake_on_damage") is bool or not Base.uint(p.get("sleep_escape_pct"),100) or not p.get("fees") is Dictionary or p.fees.size()!=3:return {}
	for id in DATA:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p

func fail(s:String)->Dictionary:
	error=s;return {}

func load_branch(m)->Dictionary:
	error="";status_files=[];status_stamps=[]
	var id=IDS.get(m.sid,"")
	if id=="":return {}
	var cfg=policy()
	if cfg.is_empty() or not cfg.enabled:return fail("本机分支修习参数关闭/异常；保留已有基础术。")
	return load_entry(m,id,DATA[id],cfg)

# A deliberately scoped first-grade reader: source 300011 has repeated
# Explain9 keys which make the high grades ambiguous, not its unique I row.
# Still reject duplicate sections or duplicate required fields. Never use
# this reader to assert a high grade; the normal full parser stays strict.
static func first_grade_text(raw:String,id:String)->Dictionary:
	var active=false;var hits=0;var out={}
	for line in raw.split("\n",false):
		var ln=line.strip_edges()
		if ln.begins_with("["):
			active=ln=="["+id+"]"
			if active:
				hits+=1
				if hits!=1:return {}
		elif active and ln.contains("="):
			var k=ln.get_slice("=",0)
			if k not in ["Name","Explain1"]:continue
			if out.has(k):return {}
			out[k]=ln.substr(k.length()+1)
	return {id:out} if hits==1 and out.size()==2 else {}
func load_entry(m,id:String,fact:Dictionary,cfg:Dictionary,actual_raw_gp:String="0",only_first:bool=false)->Dictionary:
	var raw_text=m.text(m.files[0])
	var desc=first_grade_text(raw_text,id) if only_first else m.sections(raw_text,[id])
	var tree=m.sections(m.text(m.files[1]),[id+"01"])
	if not desc.has(id) or not tree.has(id+"01"):return fail("缺原分支单一说明或树节点。")
	var n=tree[id+"01"];var d=desc[id];var known=fact.pre+"01" if fact.pre!="" else "0"
	if d.get("Name")!=fact.name or n.get("ClanType")!=str(m.sid) or n.get("Level")!=str(fact.level) or not str(n.get("Pos","")).is_valid_int() or int(n.Pos)!=fact.pos or n.get("Page")!=str(fact.page) or n.get("Precondition0")!=known:return fail("原分支门派/等级/前置/页位不符。")
	for key in ["Precondition1","Precondition2","Precondition3","Precondition4","Precondition5","Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
		if n.get(key)!="0":return fail("有未支持的原分支依赖："+key)
	for token in fact.tokens:
		if not token in str(d.get("Explain1","")):return fail("原一级文本差异，不假定效果。")
	var fees=[]
	for key in ["Money","EMoney","NeedExp"]:
		if not str(n.get(key,"")).is_valid_int() or int(n[key])<0:return fail("原学费字段不符。")
		fees.append(int(n[key]))
	var f=FileAccess.open(m.files[2],FileAccess.READ)
	if not f or f.get_length()>8*1024*1024:return fail("原法术表不可读。")
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var keys={"idType":id,"uLevel":"1","dwCostMp":str(fact.mp),"strUsrOrPet":"U","uTarget":fact.uTarget,"uArea":fact.get("area","0"),"dwCostHp":"0","dwCostGp":actual_raw_gp,"nUsingType":fact.get("using","1"),"uBatTypeLimit":"1","uUseLimit":"0","uUseAmount":"0","uHitCount":fact.hits,"uHitInterval":fact.interval}
	for key in keys:
		if cols.count(key)!=1:return fail("原法术缺列："+key)
	var matched=[]
	while f.get_position()<f.get_length():
		var ln=f.get_line()
		if ln.length()>32768:return fail("原表行长度异常。")
		if ln.get_slice("\t",0)!=id:continue
		var a=ln.split("\t")
		if a.size()!=cols.size():return fail("原分支技能记录不齐。")
		if a[cols.find("uLevel")]!="1":continue
		if not matched.is_empty():return fail("原分支一级记录重复。")
		for key in keys:
			if a[cols.find(key)]!=keys[key]:return fail("原分支一级字段不符："+key)
		matched=Array(a)
	if matched.is_empty():return fail("缺原分支一级法术。")
	var proof=Rank.provenance(cols,matched)
	if proof.is_empty():return fail("原分支时序、动作或音效字段不齐。")
	var row={"id":id,"name":fact.name,"level":fact.level,"cost":fact.mp,"page":fact.page,"pos":fact.pos,"prerequisite":fact.pre,"target_kind":fact.t,
		"targets":fact.targets,"hits":1,"rank":1,"description":fact.description,"source_costs":fees,"source_fx":[matched[cols.find("strAtkEffect")],matched[cols.find("strHitEffect")]],
		"source_audio":[matched[cols.find("strIntoneSound")],matched[cols.find("strAtkSound")]],"route_proof":proof,"branch_fee":int(cfg.fees[id])}
	if id=="300526":
		var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
		var sf=FileAccess.open(path,FileAccess.READ) if path!="" else null
		if not sf or sf.get_length()>4*1024*1024:return fail("缺原昏睡状态表。")
		var c=sf.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
		var expect={"dwSkillID":"30052601","strStatusName":"凶兽离魂","dwTurnAmount":"2","strStatusEffect":"Magic300526_StatusLast","strNameEffect":"bufftip_542"}
		for k in expect:
			if c.count(k)!=1:return fail("原昏睡状态缺列。")
		var count=0
		while sf.get_position()<sf.get_length():
			var line=sf.get_line();if line.length()>32768:return fail("原状态行异常。")
			if line.get_slice("\t",0)!="30052601":continue
			var a=line.split("\t")
			if a.size()!=c.size():return fail("原昏睡状态行不齐。")
			for k in expect:
				if a[c.find(k)]!=expect[k]:return fail("原昏睡状态记录不符。")
			count+=1
		if count!=1:return fail("原昏睡状态行不唯一。")
		status_files.append(path);status_stamps.append(m.stamp(path))
		row.merge({"turns":2,"monster_pct":70,"person_pct":20,"sleep_escape_pct":int(cfg.sleep_escape_pct),"sleep_refresh":cfg.sleep_refresh,"sleep_wake_on_damage":cfg.sleep_wake_on_damage,"source_status":"Magic300526_StatusLast"})
	else:row.percent=int(fact.percent)
	return row

func unchanged(m)->bool:
	for i in status_files.size():
		if m.stamp(status_files[i])!=status_stamps[i]:return false
	return true

# Isolated effect handling: unlike the existing pet sleep field, this local
# curse owns its original 2-turn contract, optional escape, and refresh rules.
# Damage wakeup is a local choice and does not alter old pet control.
# Wild probability requires a real source monster-table type, a non-owned
# hostile individual, and the source-confirmed encounter marker. The
# same monster-shaped sprite on an owned pet never grants wild odds.
static func wild_target(u:Dictionary)->bool:
	var kind=str(u.get("source_type",""))
	return kind.is_valid_int() and int(kind)>0 and u.get("original_monster_target",false)==true and u.get("side")=="enemy" and str(u.get("source_pet_id",""))=="" and str(u.get("original_monster_type",kind))==kind
static func control_actor_proof(u:Dictionary,tier:int)->Dictionary:
	return {"rank":tier,"source_id":str(u.id),"source_body":str(u.get("source_appearance","")),"source_appearance":str(u.get("source_appearance","")),"source_pet_key":str(u.get("source_pet_id","")),"source_pet_uid":str(u.get("assist_uid",""))}
static func control_state_proof(u:Dictionary,v:Dictionary,id:String,sk:Dictionary)->Dictionary:
	var r=control_actor_proof(u,int(sk.get("rank",1)))
	var group=str(sk.get("status_group",sk.get("source_status_group",sk.get("source_status","Magic300526_StatusLast" if id in ["300526","300026"] else "NULL"))))
	if group in ["","NULL"]:group="NULL"
	else:group=group.to_lower()
	r.merge({"active_skill":id,"target_body":str(v.get("source_appearance","")),"target_seat":str(v.id),"status_group":group,"tick_group":"NULL"},true);return r
static func proof_for_receiver(r:Dictionary,v:Dictionary)->bool:
	return not r.has("target_body") or (r.get("target_body")==str(v.get("source_appearance","")) and r.get("target_seat")==str(v.get("id","")))
static func sleep_state_proof(u:Dictionary)->Dictionary:
	var r=u.get("shura_sleep_proof",{})
	return r if r is Dictionary and int(u.get("shura_sleep",0))>0 and proof_for_receiver(r,u) else {}
static func actual_sleep(u:Dictionary)->bool:
	if int(u.get("shura_sleep",0))<=0:return false
	var proof=u.get("shura_sleep_proof",{})
	return proof is Dictionary and proof_for_receiver(proof,u)
static func clear_sleep(u:Dictionary):
	if u.has("shura_sleep"):u.shura_sleep=0
	for key in ["shura_sleep_id","shura_escape_pct","shura_wake_on_damage","shura_sleep_proof"]:u.erase(key)
static func attempt_meta(e:Dictionary,u:Dictionary,v:Dictionary,sk:Dictionary,pct:int):
	var tier=int(sk.get("rank",1))
	e.merge(control_actor_proof(u,tier),true)
	e.merge({"attempt_rank":tier,"target_body":str(v.get("source_appearance","")),"chance_pct":pct},true)
static func applied_meta(e:Dictionary,proof:Dictionary,id:String,tier:int,changed:bool,pct:int):
	e.merge(proof,true)
	e.merge({"active_skill":str(proof.get("active_skill",id)),"attempt_rank":tier,"refreshed":changed,"chance_pct":pct,"source_status_group":proof.get("status_group","NULL"),"source_event_group":proof.get("tick_group","NULL")},true)
static func sleep_id(u:Dictionary)->String:
	return "300026" if u.get("shura_sleep_id")=="300026" else "300526"
static func apply_sleep(sim,e:Array,u:Dictionary,sk:Dictionary,target:String,legal:Array,id:String="300526"):
	var picks=[target];var tier=int(sk.get("rank",1))
	for uid in legal:
		if uid!=target and picks.size()<int(sk.targets):picks.append(uid)
	if not e.is_empty() and e[-1].get("kind")=="cast" and e[-1].get("actor")==u.id and e[-1].get("skill")==id:
		e[-1].merge(control_actor_proof(u,tier),true);e[-1].merge({"control_targets":picks.duplicate(),"target_count":picks.size(),"target_body":str(sim.units[target].get("source_appearance",""))},true)
	for uid in picks:
		var foe=sim.units[uid]
		var pct=int(sk.monster_pct if wild_target(foe) else sk.person_pct)
		var roll=sim.rng.randf()
		if pct<100 and roll>=pct*.01:
			sim._ev(e,"resist",u.id,uid,id,0);e[-1].reason="原中招判定未成功";attempt_meta(e[-1],u,foe,sk,pct)
			continue
		if Resist.resists(sim,e,u,foe,id,"sleep"):
			attempt_meta(e[-1],u,foe,sk,pct);continue
		var changed=sk.sleep_refresh or not actual_sleep(foe)
		if changed:
			foe.shura_sleep=int(sk.turns);foe.shura_escape_pct=int(sk.sleep_escape_pct);foe.shura_wake_on_damage=bool(sk.sleep_wake_on_damage)
			foe.shura_sleep_proof=control_state_proof(u,foe,id,sk)
			if id=="300026":foe.shura_sleep_id=id
			else:foe.erase("shura_sleep_id")
		var active=sleep_id(foe);var proof=sleep_state_proof(foe)
		sim._ev(e,"sleep",u.id,uid,id,int(foe.shura_sleep))
		applied_meta(e[-1],proof,active,tier,changed,pct)

# Called once when a *living* recipient reaches its own turn, including when
# other status will skip it. No extra RNG draws for the previously existing skills.
static func on_turn(sim,e:Array,u:Dictionary)->bool:
	if not actual_sleep(u):clear_sleep(u);return false
	var escape=int(u.get("shura_escape_pct",0));var roll=sim.rng.randf()
	if escape>=100 or roll<float(escape)*.01:
		var id=sleep_id(u);var proof=sleep_state_proof(u).duplicate(true)
		sim._ev(e,"resist",u.id,u.id,id,0);e[-1].reason="挣脱";e[-1].rank=int(proof.get("rank",1));e[-1].active_skill=id
		clear_sleep(u);return false
	u.shura_sleep-=1
	if u.shura_sleep<=0:clear_sleep(u)
	return true

static func on_damage(e:Array,u:Dictionary,v:Dictionary,sim,actual:int):
	if actual>0 and int(v.get("hp",0))>0 and actual_sleep(v) and v.get("shura_wake_on_damage",false):
		var id=sleep_id(v);var proof=sleep_state_proof(v).duplicate(true)
		sim._ev(e,"resist",v.id,v.id,id,0);e[-1].reason="受伤惊醒";e[-1].rank=int(proof.get("rank",1));e[-1].active_skill=id;clear_sleep(v)
