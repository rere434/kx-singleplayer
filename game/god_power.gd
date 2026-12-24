extends RefCounted
## Original GodLevelType rank11 raw cap is authentic. Recovery timing is an
## explicit single-player setting, not inferred from a server protocol.
const Rank=preload("res://game/ascension_authority.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const KEY="local_god_power_v1"
const RECEIPT="local_god_power_receipt"
const BASE="res://rules/god_power_policy.json"
const OVER="user://god_power.local.json"
const SKILL="600006"
const COST=300
const COSTS={"600006":300,"200115":500,"300000":500,"400040":200,"500055":300,"300101":500,"300102":500,"300103":500,"200113":500,"200114":500,"400041":300,"500056":300,"600004":500,"100022":100,"100023":100,"100024":100,"100025":300,"100027":500}
const GP_HIGH_KEY="200113:rank1:1000"
static func binds(id:String,row:Dictionary)->bool:
	if id=="100027":return row.get("id")==id and Role._exact_int(row.get("rank"),1,12) and row.get("learned_immortal")==true and row.get("source_mode")=="source_agree" and row.get("source_needgod")==10 and row.get("required_god_rank")==21 and row.get("gp_cost")==500 and row.get("cost")==121
	if id in ["100022","100023","100024","100025"]:
		var mode=row.get("source_mode");var rank_ok=Role._exact_int(row.get("rank"),1,12)
		var source_gp={"100022":100,"100023":100,"100024":100,"100025":300}
		var source_mp={"100022":68,"100023":105,"100024":119,"100025":172}
		var gate=19 if id=="100023" and mode=="historical_guide" else 16 if id in ["100023","100025"] else 13
		return rank_ok and row.get("learned_immortal")==true and row.get("gp_cost")==source_gp[id] and row.get("cost")==source_mp[id] and row.get("required_god_rank")==gate and (mode in ["actual_5670","historical_guide"] if id=="100023" else mode=="source_agree")
	if id=="600004":return row.get("gp_cost")==500 and row.get("cost")==200 and row.get("source_mode") in ["actual_5670","current_explain","historical_guide"] and Role._exact_int(row.get("rank"),1,12)
	if id=="400041":return row.get("gp_cost")==300 and row.get("cost")==121 and row.get("source_mode")=="actual_5670" and Role._exact_int(row.get("rank"),1,12)
	if id=="500056":return row.get("gp_cost")==300 and row.get("cost")==68 and row.get("source_mode")=="official_direct" and Role._exact_int(row.get("rank"),1,12)
	if id in ["200113","200114"]:
		var mode=row.get("source_mode");var n=row.get("rank")
		if mode not in ["actual_5670","historical_guide"] or not Role._exact_int(n,1,12):return false
		if id=="200113":return row.get("gp_cost")==(1000 if n==1 and mode=="actual_5670" else 500) and row.get("cost")==(144 if n==1 and mode=="actual_5670" else 121)
		return row.get("gp_cost")==500 and row.get("cost")==(121 if n==1 and mode=="actual_5670" else 72)
	return id in COSTS and row.get("gp_cost")==COSTS[id] and (id!="300000" or row.get("rank")==1)
static func spend_key(row:Dictionary)->String:
	return GP_HIGH_KEY if row.get("id")=="200113" and int(row.get("gp_cost",0))==1000 else str(row.get("id",""))

static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!="kx.god-power/1":return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","recovery_per_action","needgod_mode","consume_contribution","first_fee","upgrade"]:return {}
			p[k]=o[k]
	if not p.get("enabled") is bool or not p.get("consume_contribution") is bool or p.get("needgod_mode") not in ["client_rank11","historical_rank17"] or not Role._exact_int(p.get("recovery_per_action"),0,100) or not Role._exact_int(p.get("first_fee"),0,1000000) or not p.get("upgrade") is Array or p.upgrade.size()!=2:return {}
	for n in p.upgrade:
		if not Role._exact_int(n,0,50000):return {}
	return p
static func authority(p:Dictionary,source:String)->Dictionary:
	var cfg=settings();var st=Rank.effective_status(p,source)
	if cfg.is_empty() or not cfg.enabled or not st.ok or not st.get("record") is Dictionary or Role.opening_mode(p)!="adventure" or not Role._exact_int(p.get("level"),130,100000):return {}
	var src=st.source;var y=Yuan.status(p)
	if src.is_empty() or not Yuan.source_ok(source) or not y.ok or not y.exists or y.data.level<src.yuan_req or int(p.level)<int(src.hero_req):return {}
	return {"rank":int(src.rank),"cap":int(src.gp_limit),"raw_recovery":int(src.raw_recovery),"source_sha":src.sha,"owner":Yuan.owner(p),"policy":cfg}
static func needgod(p:Dictionary,source:String)->bool:
	var a=authority(p,source)
	return not a.is_empty() and a.rank>=(17 if a.policy.needgod_mode=="historical_rank17" else 11)
static func ledger(p:Dictionary,a:Dictionary)->Dictionary:
	if a.is_empty() or not p.get("claimed") is Array:return {}
	var v=p.get(KEY,{"schema":"kx.local-god-power/1","owner":a.owner,"source_sha":a.source_sha,"rank":a.rank,"gp":0,"earned":0,"spent":0,"last_ticket":""})
	if not v is Dictionary or v.size()!=8 or v.get("schema")!="kx.local-god-power/1" or not Yuan.owner_matches(v.get("owner"),a.owner) or v.get("source_sha")!=a.source_sha or v.get("rank")!=a.rank or not Role._exact_int(v.get("gp"),0,a.cap) or not Role._exact_int(v.get("earned"),0,1000000000) or not Role._exact_int(v.get("spent"),0,v.get("earned",0)) or int(v.earned)-int(v.spent)!=int(v.gp) or not v.get("last_ticket") is String:return {}
	if v.last_ticket=="":
		if v.gp!=0 or v.earned!=0 or v.spent!=0:return {}
	elif not v.last_ticket in p.claimed:return {}
	return v.duplicate(true)
static func enable(sim,p:Dictionary,source:String)->bool:
	# Only the host's actual ordinary-map/drill entrance explicitly invokes
	# this. Start() alone, source previews and disaster no-ticket are inert.
	if not sim.god_context.is_empty() or sim.battle_id.is_empty() or not sim.result.is_empty() or not sim.units.has("hero1") or sim.units.hero1.source_type=="yuan":return false
	var a=authority(p,source);var l=ledger(p,a)
	if a.is_empty() or l.is_empty():return false
	sim.god_context={"auth":a,"ledger":l,"ticket":sim.battle_id,"gain":0,"spend":0,"spells":{},"actions":0}
	var u=sim.units.hero1;u.god_rank=a.rank;u.max_god_power=a.cap;u.god_power=int(l.gp)
	for id in COSTS:
		var row=sim._school_rows.get(id,{})
		if binds(id,row) and a.rank>=int(row.get("required_god_rank",11)) and not id in u.skills and (id not in ["100022","100023","100024","100025","100027"] or int(a.owner.school)==1):
			u.skills.append(id)
			if id=="300000":u.shura_gp_locked_body=true
	return true
static func own(sim,u:Dictionary)->bool:
	return not sim.god_context.is_empty() and sim.god_context.ticket==sim.battle_id and sim.units.has("hero1") and sim.actor=="hero1" and is_same(u,sim.units.hero1) and str(u.get("source_type",""))!="yuan" and u.get("god_rank")==sim.god_context.auth.rank and u.get("max_god_power")==sim.god_context.auth.cap and Role._exact_int(u.get("god_power"),0,u.max_god_power)
static func obstacle(sim,u:Dictionary,sk:Dictionary)->String:
	if not own(sim,u) or not bool(sk.get("learned_immortal",false)) or not binds(str(sk.get("id","")),sk) or int(sk.get("required_god_rank",0))>u.get("god_rank",0):return "须为实际飞升的本人人物；元婴及演武不借用神力。"
	if sk.id in ["100022","100023","100024","100025","100027"] and int(sim.god_context.auth.get("owner",{}).get("school",0))!=1:return "原仙阵须为真实蜀山本人。"
	if int(u.god_power)<int(sk.gp_cost):return "神力不足：%d/%d。"%[int(u.god_power),int(sk.gp_cost)]
	return ""
static func spend(sim,e:Array,u:Dictionary,sk:Dictionary)->bool:
	if obstacle(sim,u,sk)!="" or e.is_empty() or e[-1].kind!="cast" or e[-1].skill!=sk.id:return false
	var before=int(u.god_power);var cost=int(sk.gp_cost);u.god_power=before-cost;sim.god_context.spend+=cost
	var key=spend_key(sk)
	sim.god_context.spells[key]=int(sim.god_context.spells.get(key,0))+1
	e[-1].merge({"gp_cost":cost,"gp_before":before,"gp_after":u.god_power,"learned_immortal":true,"source_body":str(u.source_appearance),"target_count":int(sk.targets)},true)
	return true
static func recover(sim,e:Array,u:Dictionary)->void:
	# Exactly one voluntary accepted action; no missed/skip/passive command,
	# no free swap, no medicine/summon, and no other acting body.
	if not own(sim,u) or u.hp<=0:return
	var c=sim.god_context;var before=int(u.god_power)
	c.actions+=1
	var n=mini(int(c.auth.policy.recovery_per_action),int(u.max_god_power)-before)
	u.god_power=before+n;c.gain+=n
	if n>0:
		sim._ev(e,"god_power_gain",u.id,u.id,"",n)
		e[-1].merge({"gp_before":before,"gp_after":int(u.god_power),"max_god_power":int(u.max_god_power),"god_rank":int(u.god_rank),"source_body":str(u.source_appearance)})
static func receipt(sim)->Dictionary:
	if sim.god_context.is_empty() or sim.result!="win" or sim.battle_id=="" or sim.god_context.ticket!=sim.battle_id:return {}
	var c=sim.god_context;var actual=sim.units.get("hero1",{}) if sim.yuan_active=="hero" else sim.yuan_reserve
	if actual.get("source_type")=="yuan" or actual.get("god_rank")!=c.auth.rank or actual.get("max_god_power")!=c.auth.cap or not Role._exact_int(actual.get("god_power"),0,c.auth.cap) or int(c.ledger.gp)+int(c.gain)-int(c.spend)!=int(actual.god_power):return {}
	return {"schema":"kx.local-god-power-receipt/2","ticket":sim.battle_id,"owner":c.auth.owner.duplicate(true),"source_sha":c.auth.source_sha,"rank":int(c.auth.rank),"before":int(c.ledger.gp),"after":int(actual.god_power),"gain":int(c.gain),"spend":int(c.spend),"spells":c.spells.duplicate(),"actions":int(c.actions),"policy":c.auth.policy.duplicate(true)}
static func reconcile(counts,spend,actions:int)->bool:
	if not counts is Dictionary or counts.size()>COSTS.size()+1 or (counts.has(GP_HIGH_KEY) and counts.has("200113")) or not Role._exact_int(spend,0,actions*1000):return false
	var visits=0;var total=0
	for id in counts:
		if (id not in COSTS and id!=GP_HIGH_KEY) or not Role._exact_int(counts[id],1,actions):return false
		visits+=int(counts[id]);total+=int(counts[id])*(1000 if id==GP_HIGH_KEY else int(COSTS[id]))
	return visits<=actions and total==spend
static func stage(before:Dictionary,after:Dictionary,snap:Dictionary,source:String,ordinary:bool)->Dictionary:
	if not ordinary or not snap.has(RECEIPT):return {"ok":true,"changed":false}
	var q=snap[RECEIPT];var a=authority(before,source);var l=ledger(before,a)
	if a.is_empty() or l.is_empty() or not q is Dictionary or q.size()!=12 or q.get("schema")!="kx.local-god-power-receipt/2" or not Yuan.owner_matches(q.get("owner"),a.owner) or q.get("policy")!=a.policy or q.get("rank")!=a.rank or q.get("source_sha")!=a.source_sha or q.get("ticket")!=snap.get("battle_id") or snap.get("result")!="win" or not q.get("ticket") is String or q.ticket=="" or q.ticket in before.claimed or q.ticket not in after.get("claimed",[]) or after.get("claimed",[]).is_empty() or after.claimed.back()!=q.ticket or int(after.wins)!=int(before.wins)+1 or before.get(KEY)!=after.get(KEY):return no("实际神力收据、当前来源或胜场档不匹配，原档不改。")
	if not Role._exact_int(q.get("actions"),0,10000) or not Role._exact_int(snap.get("round"),1,10000) or q.actions>snap.round or not Role._exact_int(q.get("before"),0,a.cap) or q.before!=l.gp or not Role._exact_int(q.get("after"),0,a.cap) or not Role._exact_int(q.get("gain"),0,int(q.actions)*int(a.policy.recovery_per_action)) or not reconcile(q.get("spells"),q.get("spend"),q.actions) or int(q.before)+int(q.gain)-int(q.spend)!=int(q.after):return no("实际神力行动数或收支不匹配，原档不改。")
	if q.spells.has(GP_HIGH_KEY) and int(a.owner.school)!=2:return no("原蓬莱一级1000神力消费不属于此本人。")
	if q.gain==0 and q.spend==0:return {"ok":true,"changed":false}
	l.gp=int(q.after);l.earned=int(l.earned)+int(q.gain);l.spent=int(l.spent)+int(q.spend);l.last_ticket=q.ticket
	var trial=after.duplicate(false);trial[KEY]=l
	if ledger(trial,a).is_empty():return no("神力真实收支越界，原档不改。")
	after[KEY]=l
	return {"ok":true,"changed":true,"before":q.before,"after":q.after,"gain":q.gain,"spend":q.spend,"message":"本机神力 %d→%d（实际行动回%d、法术耗%d）"%[int(q.before),int(q.after),int(q.gain),int(q.spend)]}
