extends "res://game/disaster_trial.gd"
## A separate, local single-player promotion contract on the previously
## validated nine-wave simulator. Practice continues to be entirely read-only.
const KEY="local_ascension_v1"
const SCHEMA="kx.local-ascension/1"
const ASCEND_POLICY="res://rules/local_ascension.json"
const ASCEND_OVERRIDE="user://local_ascension.local.json"
const Ready=preload("res://game/disaster_readiness.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Codec=preload("res://runtime/content_db.gd")
var asc_cfg={}
var start_profile={}
var level_source={}
var settled=false
static func options()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(ASCEND_POLICY))
	if not p is Dictionary or p.size()!=4 or p.get("schema")!="kx.local-ascension-policy/1":return {}
	if FileAccess.file_exists(ASCEND_OVERRIDE):
		var f=FileAccess.open(ASCEND_OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k not in ["enabled","allow_substitute","retry_on_defeat"]:return {}
			p[k]=q[k]
	for k in ["enabled","allow_substitute","retry_on_defeat"]:
		if not p.get(k) is bool:return {}
	return p
static func row11(base:String)->Dictionary:
	if Yuan.read(base,"version.dat").get_string_from_ascii().strip_edges()!="5670":return {}
	var bytes=Yuan.read(base,"ini/GodLevelType.dat",65536)
	if bytes.is_empty() or bytes.find(0)>=0:return {}
	var codec=Codec.new();codec._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var s=codec._decode(bytes,codec._utf8_probe(bytes));var lines=s.split("\n",false)
	if lines.is_empty() or not lines[0].begins_with(";level name req_level req_godbaby_level godbaby_type godbaby_time hinder_type") or not "god_power_limit" in lines[0] or not "仙阶对应的灵气回复速度" in lines[0]:return {}
	var rows={}
	for line in lines:
		if line.begins_with(";"):continue
		var a=line.strip_edges().split("\t")
		if a.is_empty() or str(a[0]) not in ["0","1","2","3","4","5","6","11"]:continue
		if rows.has(a[0]) or a.size()!=20:return {}
		for i in range(2,20):
			if not a[i].is_valid_int():return {}
		rows[a[0]]=a
	for i in range(0,7):
		var a=rows.get(str(i),[])
		if a.size()!=20 or a[13]!="0":return {}
	var lo=rows.get("6",[]);var hi=rows.get("11",[])
	if lo.size()!=20 or lo[2]!="130" or lo[3]!="130" or lo[6]!="1":return {}
	if hi.size()!=20 or hi[1]!="初级地仙下阶" or hi[2]!="130" or hi[3]!="130" or hi[6]!="2" or hi[13]!="1000" or hi[19]!="10":return {}
	var ctx=HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256)!=OK or ctx.update(bytes)!=OK:return {}
	return {"rank":11,"name":hi[1],"hero_req":130,"yuan_req":130,"gp_limit":1000,"raw_recovery":10,"sha":ctx.finish().hex_encode()}
static func valid_sha(v)->bool:
	if not v is String or v.length()!=64:return false
	for c in v:
		if not c in "0123456789abcdef":return false
	return true
static func status(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"ok":true,"phase":"mortal","rank":0}
	var r=p[KEY];var ident=Yuan.owner(p)
	if not r is Dictionary or r.size()!=8 or r.get("schema")!=SCHEMA or ident.is_empty() or not Yuan.owner_matches(r.get("owner"),ident) or r.get("phase") not in ["pending","ascended","failed"] or r.get("mode") not in ["original","practice"] or not valid_sha(r.get("source_sha")) or not Role._exact_int(r.get("rank"),0,11) or not r.get("waves") is Array or not Role._exact_int(r.get("finished_at"),1,99999999999):return no("原有单机飞升记录异常；保留原档，不覆盖。")
	var finished=r.phase in ["pending","ascended"]
	if (finished and r.waves.size()!=9) or (not finished and (r.waves.is_empty() or r.waves.size()>9)) or (int(r.rank)!=(11 if r.phase=="ascended" else 0)):return no("单机晋升的真实战绩数或阶位记录不符；不覆盖。")
	for i in r.waves.size():
		var q=r.waves[i];var win=finished or i<r.waves.size()-1
		if not q is Dictionary or q.size()!=5 or q.get("index")!=i+1 or q.get("result")!=("win" if win else "lose") or q.get("enemy_count")!=slot_count(i) or q.get("lightning_pct")!=int(Source.LIGHTNING[i]) or not Role._exact_int(q.get("actual_lightning_loss"),0,4000000000):return no("单机晋升真实波次记录不一致；不覆盖。")
	return {"ok":true,"phase":r.phase,"rank":int(r.rank),"record":r.duplicate(true)}
static func eligibility(p:Dictionary,base:String)->Dictionary:
	var st=status(p);var cfg=options();var src=row11(base);var y=Yuan.status(p);var prep=Ready.status(p)
	if not st.ok:return st
	if cfg.is_empty() or not cfg.enabled:return no("本机晋升配置关闭或无效。")
	if src.is_empty() or not Yuan.source_ok(base):return no("缺5670原仙阶表、原元婴来源；晋升锁定。")
	if Role.opening_mode(p)!="adventure" or not y.ok or not prep.ok or Yuan.owner(p).is_empty():return no("需真实正式本人和有效元婴账、预修记录。")
	var owner_level=int(p.get("level",0));var yuan_level=int(y.data.level) if y.exists else 0
	var eligible=owner_level>=130 and yuan_level>=130 and prep.practice_met and not Breeder.active(p)
	var why=""
	if owner_level<130 or yuan_level<130:why="人物与本人元婴均需实际130。"
	elif not prep.practice_met:why="尚未达本机元婴主战真实普通胜准备次数。"
	elif Breeder.active(p):why="请先合法退出保育员状态。"
	elif st.phase!="mortal":why="已有本机挑战结算，不能重复获得资格。"
	return {"ok":true,"eligible":eligible and st.phase=="mortal","phase":st.phase,"rank":st.rank,"source":src,"hero_level":owner_level,"yuan_level":yuan_level,"practice_count":prep.practice_count,"practice_goal":prep.practice_goal,"reason":why,"may_ascend":eligible and st.phase=="pending" and st.record.source_sha==src.sha,"config":cfg}
func begin(base,p:Dictionary,mode_:String,seed_value:int)->Dictionary:
	var e=eligibility(p,root_path)
	if not e.ok or not e.get("eligible",false):return no(str(e.get("reason",e.get("message","真实资格不符。"))))
	if e.config.allow_substitute==false and mode_=="practice":return no("本机政策禁用替代原种。原候选资料缺则保持锁定。")
	asc_cfg=e.config.duplicate(true);start_profile=p.duplicate(true);level_source=e.source.duplicate(true);settled=false
	return super.begin(base,p,mode_,seed_value)
func safe_to_settle(p:Dictionary)->bool:
	var e=eligibility(p,root_path)
	return not settled and e.ok and e.eligible and e.source==level_source and e.config==asc_cfg and policy()==cfg and source_current(mode) and start_profile==p and sim!=null and sim.battle_id==""
func candidate(p:Dictionary)->Dictionary:
	# Only this actual nine-wave session can stage a real candidate. A
	# normal fight, arbitrary simulator snapshot or practice plan cannot.
	if not safe_to_settle(p):return no("本机资格、同一个人物档或真实来源改变，不保存。")
	var phase=update_result();var finished=phase=="complete" and completed==9 and index==8 and sim.result=="win"
	var locked_loss=phase=="failed" and not bool(asc_cfg.retry_on_defeat) and history.size()==index+1 and sim.result=="lose"
	if not finished and not locked_loss:return no("须实际连续九胜；失败默认可重试，离开无晋升资格。")
	if history.size()!=index+1:return no("真实九战记录未逐一生成。")
	var proof=[]
	for i in history.size():
		var h=history[i];var expected="win" if finished or i<history.size()-1 else "lose"
		if h.get("wave")!=i+1 or h.get("result")!=expected or not h.get("losses") is Array:return no("真实波次结果不符。")
		var loss=0
		for r in h.losses:
			if not r is Dictionary or not Role._exact_int(r.get("loss"),0,1000000000) or int(r.get("from",-1))-int(r.get("hp",-2))!=int(r.loss):return no("真实雷击损失收据不符。")
			loss+=int(r.loss)
		proof.append({"index":i+1,"enemy_count":slot_count(i),"lightning_pct":int(Source.LIGHTNING[i]),"actual_lightning_loss":loss,"result":expected})
	var out=p.duplicate(true)
	out[KEY]={"schema":SCHEMA,"owner":Yuan.owner(p),"phase":"pending" if finished else "failed","rank":0,"mode":mode,"source_sha":level_source.sha,"waves":proof,"finished_at":int(Time.get_unix_time_from_system())}
	if not status(out).ok:return no("待飞升候选内部核对失败，不写。")
	return {"ok":true,"profile":out,"pending":finished,"message":"本机九阵全部真实获胜：待飞升已获得；需另确认飞升，不发普通奖励。" if finished else "本机规则禁止实际败战后重试，失败记录已生成；没有飞升资格。"}
static func ascend(p:Dictionary,base:String)->Dictionary:
	var e=eligibility(p,base)
	if not e.ok or not e.get("may_ascend",false):return no("需要此前真实九胜待飞升与同一原资料；未改变人物。")
	var out=p.duplicate(true);out[KEY].phase="ascended";out[KEY].rank=int(e.source.rank)
	if not status(out).ok:return no("本机飞升候选校验失败。")
	return {"ok":true,"profile":out,"message":"本机已飞升：初级地仙下阶（原仙阶11）。原神力上限1000；神力的战斗生成/消耗尚未接入，不赠当前神力。"}
func advance()->Dictionary:
	if asc_cfg!=options() or cfg!=policy() or level_source!=row11(root_path):
		state="aborted";return no("本机晋升规则或仙阶原表已改变；本次结束，不写资格。")
	return super.advance()
