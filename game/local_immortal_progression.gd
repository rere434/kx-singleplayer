extends RefCounted
## An explicitly local high-immortal quest. Original quest, item names,
## required levels and exchange amounts are source pinned. No original
## server instance is claimed; local drop/difficulty and day rule are visible.
const Source=preload("res://game/immortal_soul_source.gd")
const Icons=preload("res://runtime/native_item_frame0.gd")
const TrialCandidates=preload("res://game/immortal_trial_candidates.gd")
const Record=preload("res://game/immortal_progress_record.gd")
const Points=preload("res://game/immortal_points.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Role=preload("res://game/role_creation.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const GP=preload("res://game/god_power.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Feed=preload("res://game/pet_feed.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Formation=preload("res://game/local_battle_formation.gd")
const Trial=preload("res://game/disaster_trial.gd")
const Vital=preload("res://game/vital_draughts.gd")
const KEY="local_immortal_quest_v1"
const SCHEMA="kx.local-immortal-quest/1"
const BASE="res://rules/local_immortal_progression.json"
const OVER="user://local_immortal_progression.local.json"
var source=Source.new()
var trial_candidates=TrialCandidates.new()
var item_icons={}
var cfg={}
var live={}
var settled=false
static func no(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func config()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not p is Dictionary or p.get("schema")!=SCHEMA:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if k=="schema" or not p.has(k):return {}
			p[k]=q[k]
	for k in ["enabled","allow_local","repeat_same_day"]:
		if not p.get(k) is bool:return {}
	if p.get("exchange_route") not in ["client_token","historical_banner"]:return {}
	for a in [["stones_per_foe",1,5],["collect_slots",1,6],["trial_slots_base",2,6],["hp_base",1,30000],["hp_step",0,5000],["atk_base",1,5000],["atk_step",0,1000],["def_base",1,3000],["def_step",0,500],["spd",1,1000]]:
		if not Role._exact_int(p.get(a[0]),a[1],a[2]):return {}
	if p.size()!=15:return {}
	return p
func prepare(base:String)->Dictionary:
	cfg=config();live={};settled=false
	if cfg.is_empty() or not cfg.enabled:return no("本机高级仙阶配置未启用或有误。")
	var pre=source.prepare(base)
	if pre.ok:
		trial_candidates.prepare(base)
		source.report.trial_candidates=trial_candidates.report.duplicate(true)
		item_icons=Icons.read_exact(base,Source.ITEMS.keys())
	return pre
func ready()->bool:return not cfg.is_empty() and cfg==config() and cfg.enabled and source.current() and trial_candidates.current()
static func amount(p:Dictionary,id:String)->int:
	var a=p.get("inventory")
	if not a is Dictionary or not Role._exact_int(a.get(id,0),0,999999):return -1
	return int(a.get(id,0))
static func ingredient(target:int)->String:return "2012541" if target<=13 else "2012542" if target<=16 else "2012684"
static func token(target:int,route:String)->String:return "2001443" if route=="client_token" else Record.BANNERS[target]
static func collected(r:Dictionary)->int:
	var n=0
	for q in r.collections:n+=int(q.earned)
	return n
func eligibility(p:Dictionary)->Dictionary:
	if not ready():return no("本机替代政策、原文件或当前来源不符；不会按原服冒开。")
	var own=Rank.effective_status(p,source.root);var yp=Yuan.status(p);var points=Points.status(p,source.root)
	if not own.ok or not yp.ok or not yp.get("exists",false) or Role.opening_mode(p)!="adventure" or Breeder.active(p):return no("须为真实已飞升本人和合法元婴，退出保育状态。")
	if own.rank>=Record.MAX_RANK:return {"ok":true,"complete":true,"rank":own.rank,"source":own.source,"local_allowed":cfg.allow_local}
	var target=int(own.rank)+1;var row=Rank.row_grade(source.root,target)
	if row.is_empty() or row.sha!=own.source.sha:return no("下一真实原仙阶行与此档来源不符。")
	var level_ok=int(p.level)>=row.hero_req and int(yp.data.level)>=row.yuan_req
	var point_ok=points.ok and points.remaining==0
	return {"ok":true,"complete":false,"rank":own.rank,"target":target,"source":own.source,"next":row,"hero_level":int(p.level),"yuan_level":yp.data.level,"points":points,"qualified":level_ok and point_ok and cfg.allow_local,"local_allowed":cfg.allow_local,"level_ok":level_ok,"points_ok":point_ok,"history":own.history,"owner":Yuan.owner(p)}
func state(p:Dictionary,e:Dictionary)->Dictionary:
	if not e.ok or e.get("complete",false):return no("已到本机此段可验证上限或资格不符。")
	if not p.has(KEY):return {"ok":true,"exists":false}
	var r=p[KEY]
	if not r is Dictionary or r.size()!=14 or r.get("schema")!=SCHEMA or not Yuan.owner_matches(r.get("owner"),e.owner) or r.get("source_sha")!=source.signature or r.get("rank_sha")!=e.source.sha or r.get("target")!=e.target or r.get("faction") not in Record.STONES or r.get("mode")!="practice" or r.get("policy")!=cfg or r.get("phase") not in ["collect","material","token","ready","pending"] or not r.get("collections") is Array or r.collections.size()>40 or not r.get("day") is String or not Feed.valid_day(r.get("day")) or not Role._exact_int(r.get("day_kills"),0,60 if cfg.repeat_same_day else 16) or not r.get("baseline") is Dictionary or r.baseline.size()!=3 or not r.get("trial") is Dictionary:return no("既有本机高级试炼账、来源或参数已变化；保留原档。")
	var target=int(r.target);var cost=Record.stone_cost(target);var ids=[Record.STONES[r.faction],ingredient(target),token(target,cfg.exchange_route)]
	for id in ids:
		if amount(p,id)<0 or not Role._exact_int(r.baseline.get(id),0,999999):return no("材料库存记录不符。")
	var used={}
	for old in e.history:
		for a in old.collections:used[a.ticket]=true
		used[old.trial.ticket]=true
	var total=0;var stored_day_kills=0
	for q in r.collections:
		if not Record.battle(q,"collect",used) or int(q.earned)>q.foes.size()*int(cfg.stones_per_foe):return no("已有材料战绩收据不符。")
		total+=int(q.earned)
		if q.day==r.day:stored_day_kills+=q.foes.size()
		if q.day>r.day:return no("材料收据日期超出当前阶段。")
	if stored_day_kills!=r.day_kills:return no("当日实际敌人数与收据不符。")
	if total>cost or (r.phase!="collect" and total!=cost) or (r.phase!="pending" and not r.trial.is_empty()) or (r.phase=="pending" and not Record.battle(r.trial,"trial",used)):return no("收石数量、阶段或真实渡劫收据不符。")
	if r.phase=="pending" and ((target>=17 and not r.trial.has("difficulty")) or (r.trial.has("difficulty") and not Vital.same_data(r.trial.difficulty,Record.trial_difficulty(cfg,target)))):return no("真实试炼的冻结局部难度与已确认的目标阶不符。")
	var required=[total if r.phase=="collect" else 0,1 if r.phase=="material" else 0,1 if r.phase=="token" else 0]
	for i in ids.size():
		if amount(p,ids[i])<int(r.baseline[ids[i]])+required[i]:return no("本阶段已赚取材料/实际信物已缺，禁止从旧库存冒消费。")
	return {"ok":true,"exists":true,"data":r.duplicate(true),"cost":cost,"collected":total,"stone":ids[0],"ingredient":ids[1],"token":ids[2]}
static func daily_history(history:Array,today:String)->Dictionary:
	var count=0;var factions=[]
	for d in history:
		for q in d.collections:
			if q.day==today:
				count+=q.foes.size()
				if not d.faction in factions:factions.append(d.faction)
	return {"foes":count,"factions":factions}
func open(p:Dictionary,faction:String,mode:String)->Dictionary:
	var e=eligibility(p)
	if not e.ok or not e.get("qualified",false) or p.has(KEY):return no("须先达到下一原仙阶的人物/元婴等级，完成本阶独立原次数分配，且无进行中挑战。")
	if mode!="practice" or faction not in Record.STONES:return no("原正式妖魂阵/劫星阵的服务器编队与地图未证，不开放原版模式。")
	var daily=daily_history(e.history,Time.get_date_string_from_system(false))
	if not cfg.repeat_same_day and not daily.factions.is_empty() and not faction in daily.factions:return no("今日已选择另一原阵营；严格本机每日只选一方。")
	var ids=[Record.STONES[faction],ingredient(e.target),token(e.target,cfg.exchange_route)];var baseline={}
	for id in ids:
		if amount(p,id)<0:return no("物品库存无效。")
		baseline[id]=amount(p,id)
	var after=p.duplicate(true)
	after[KEY]={"schema":SCHEMA,"owner":e.owner,"source_sha":source.signature,"rank_sha":e.source.sha,"target":e.target,"faction":faction,"mode":"practice","policy":cfg.duplicate(true),"phase":"collect","collections":[],"day":Time.get_date_string_from_system(false),"day_kills":0,"baseline":baseline,"trial":{}}
	var q=state(after,e)
	return {"ok":true,"profile":after,"message":"已选择独立本机原种替代演武；不是原服妖魂阵，不赠材料。"} if q.ok else q
func exchange(p:Dictionary,op:String)->Dictionary:
	var e=eligibility(p)
	if not e.ok or not e.get("qualified",false):return no("当前原仙阶前置不足，不能兑换或晋升。")
	var st=state(p,e)
	if not st.ok or not st.exists:return no("无可兑换的合法试炼任务。")
	var r=st.data;var after=p.duplicate(true)
	match op:
		"exchange":
			if r.phase!="collect" or st.collected!=st.cost or amount(p,st.ingredient)>=999999:return no("须有实际已赚齐的%d个同阵营魄/魂石，不能重复兑换。"%st.cost)
			after.inventory[st.stone]=amount(p,st.stone)-st.cost;after.inventory[st.ingredient]=amount(p,st.ingredient)+1;r.phase="material"
		"master":
			if r.phase!="material" or amount(p,st.token)>=999999:return no("须持本次实际兑换的丹/莲，且未换过信物。")
			after.inventory[st.ingredient]=amount(p,st.ingredient)-1;after.inventory[st.token]=amount(p,st.token)+1;r.phase="token"
		"use":
			if r.phase!="token":return no("须持本次实际换得的原信物；不会重复消耗。")
			after.inventory[st.token]=amount(p,st.token)-1;r.phase="ready"
		"ascend":
			if r.phase!="pending":return no("须真正战胜本机高级渡劫且先保存待飞升。")
			var history=e.history.duplicate(true);var now=int(Time.get_unix_time_from_system())
			history.append({"prior_rank":e.rank,"new_rank":e.target,"owner_level":int(p.level),"yuan_level":int(e.yuan_level),"allocated":int(e.points.spent),"stone_cost":st.cost,"faction":r.faction,"stone_id":st.stone,"route":cfg.exchange_route,"token_item":st.token,"time":now,"collections":r.collections,"trial":r.trial})
			after.erase(KEY);after[Record.KEY]={"schema":Record.SCHEMA,"owner":e.owner,"source_sha":e.source.sha,"history":history}
			var before_auth={"rank":e.rank,"cap":e.source.gp_limit,"source_sha":e.source.sha,"owner":e.owner};var prior=GP.ledger(p,before_auth)
			# Preserve every previously earned/spent GP exactly, only move the
			# already verified ledger to the next original source cap.
			if p.has(GP.KEY):
				if prior.is_empty():return no("旧神力账异常，不改变仙阶。")
				prior.rank=e.target;after[GP.KEY]=prior
			var verified=Rank.effective_status(after,source.root)
			if not verified.ok or verified.rank!=e.target:return no("完整已完成真实晋阶履历校验失败。")
			if p.has(GP.KEY) and GP.ledger(after,{"rank":e.target,"cap":e.next.gp_limit,"source_sha":e.source.sha,"owner":e.owner}).is_empty():return no("旧神力收支不能无损迁移。")
			return {"ok":true,"profile":after,"message":"真实本机高级试炼已完成：%s（内部%d），新原神力上限%d，余额不赠。"%[e.next.name,e.target,e.next.gp_limit]}
		_:return no("无此本机高级仙阶操作。")
	after[KEY]=r
	var ok=state(after,e)
	return {"ok":true,"profile":after,"message":"实际原物品库存及本次独立阶段已更新；只扣一次。"} if ok.ok else ok
# Collection uses scale=0; these four local parameters affect ONLY
# subsequent uncompleted trial battles. A user can explicitly retune a
# paid, still-ready trial without discarding the earned 20/30/40 stones.
func retry_tune(p:Dictionary)->Dictionary:
	var e=eligibility(p)
	if not e.ok or not e.get("qualified",false) or not p.get(KEY) is Dictionary:return no("无当前真实待渡劫。")
	var r=p[KEY];var old=r.get("policy",{})
	if r.get("phase")!="ready" or not old is Dictionary or old.size()!=cfg.size():return no("只有实际信物已耗、尚未获胜的渡劫可以改局部难度。")
	var allowed=["trial_slots_base","hp_step","atk_step","def_step"]
	var changed=[]
	for k in cfg:
		if not old.has(k):return no("旧规则不符。")
		if cfg[k]==old[k]:continue
		if not k in allowed:return no("以前的原材料、阵营、掉落、路线/基础战斗设置须保持同一配置。")
		changed.append(k)
	if changed.is_empty():return no("尚无新的渡劫专用难度调整。")
	var current=cfg;cfg=old
	var verified=state(p,e)
	cfg=current
	if not verified.ok or not verified.exists:return no("原进度/信物消耗收据不能核验。")
	var after=p.duplicate(true);after[KEY].policy=cfg.duplicate(true)
	var result=state(after,e)
	if not result.ok:return result
	return {"ok":true,"profile":after,"message":"仅修改未来未胜本机渡劫的敌数/每阶数值；已赚原石、已耗信物、仙阶、点数、GP及真战收据保持。"}
func start_battle(book,p:Dictionary,kind:String,seed_:int)->Dictionary:
	if not live.is_empty() and not settled:return no("已有未完成独立斗法。")
	var e=eligibility(p)
	if not e.ok or not e.get("qualified",false):return no("尚未达到真实前置等级与属性配点。")
	var st=state(p,e)
	if not st.ok or not st.exists:return no("先正式选择本机试炼路线。")
	var r=st.data;var today=Time.get_date_string_from_system(false)
	if today<r.day:return no("本机日期倒退；不刷材料。")
	var n=0;var offset=0
	if kind=="collect":
		if r.phase!="collect" or st.collected>=st.cost:return no("已完成实际收取，不能刷重复奖励。")
		var day_kills=int(r.day_kills) if today==r.day else 0
		var daily=daily_history(e.history,today)
		if not cfg.repeat_same_day and not daily.factions.is_empty() and not r.faction in daily.factions:return no("今日已选其它阵营。")
		var day_left=10 if cfg.repeat_same_day else 16-day_kills-int(daily.foes)
		if day_left<=0:return no("当前本机每日一阵营最多16位独立敌人；明日可继续。")
		n=mini(int(cfg.collect_slots),mini(day_left,ceili(float(st.cost-st.collected)/int(cfg.stones_per_foe))))
		offset=day_kills
	elif kind=="trial":
		if r.phase!="ready":return no("须先真实使用本次换得的信物，再进本机高级渡劫。")
		n=mini(10,int(cfg.trial_slots_base)+int(r.target)-12)
		offset=int(r.target)-11
	else:return no("无此本机战斗。")
	var actual=Trial.new()._actual_team(book,p)
	if actual.is_empty():return no("需要已保存正式角色与真实出征幻兽。")
	var roster=source.roster(r.faction,n,offset)
	if kind=="trial":roster=trial_candidates.mix(int(r.target),roster)
	if roster.size()!=n:return no("无法取得真实原模型替代阵容。")
	var copy=Book.new();book.snapshot_for_battle(copy)
	if not Formation.extend_disaster(copy.encounter,n):return no("本机独立敌席创建失败。")
	var appearances={};var height=int(r.target)-12
	for i in n:
		var t=roster[i];var u=copy.encounter.units[i+4]
		u.name=t.name+("（原候选·本机）" if t.get("trial_candidate",false) else "（本机演武）");u.source_type=t.type_id;u.source_appearance=t.avatar;u.skills=[];copy.encounter.enemy_auto[str(u.id)]=["attack"]
		var scale=height+1 if kind=="trial" else 0
		u.hp=int(cfg.hp_base)+scale*int(cfg.hp_step);u.mp=200;u.atk=int(cfg.atk_base)+scale*int(cfg.atk_step);u.def=int(cfg.def_base)+scale*int(cfg.def_step);u.spd=int(cfg.spd)
		appearances[u.id]=t.avatar
	if not copy._validate_encounter(copy.encounter,copy.catalog,n,true).is_empty():return no("本机替代阵容校验失败。")
	var team=p.duplicate(true);team.erase(Vital.KEY)
	var sim=Sim.new().setup(copy)
	sim.start(team,seed_,0,false)
	var ticket=sim.battle_id;sim.battle_id=""
	var opponents={}
	var difficulty=Record.trial_difficulty(cfg,int(r.target)) if kind=="trial" else {}
	for id in sim.units:
		var u=sim.units[id];appearances[id]=u.source_appearance
		if u.side=="enemy":
			if kind=="trial":
				var s_=int(r.target)-11
				if int(u.hp)!=int(difficulty.hp_base)+s_*int(difficulty.hp_step) or int(u.atk)!=int(difficulty.atk_base)+s_*int(difficulty.atk_step) or int(u.def)!=int(difficulty.def_base)+s_*int(difficulty.def_step) or int(u.spd)!=int(difficulty.spd):return no("真实准备的渡劫属性与已确认本机难度不符。")
			opponents[id]={"type":str(u.source_type),"body":str(u.source_appearance),"start_hp":int(u.hp)}
		elif id in ["pet1","pet2"]:
			var want=actual.pets.get(id,{})
			if want.is_empty() or str(u.source_type)!=want.type or u.source_pet_id!=want.roster:return no("候选战斗的实际宠主人身份不一致。")
	if opponents.size()!=n or not sim.units.has("hero1") or sim.units.hero1.name!=actual.name:return no("本机战斗实体未由真实队伍建立。")
	for id in actual.pets:
		if not sim.units.has(id):return no("实际出征主体缺源未进入，不借样例。")
	sim._apply_opening(team)
	live={"sim":sim,"before":p.duplicate(true),"ticket":ticket,"kind":kind,"opponents":opponents,"day":today,"difficulty":difficulty}
	settled=false
	return {"ok":true,"sim":sim,"avatars":appearances,"kind":kind,"message":"本机独立真实原种演武/渡劫；不是原服队伍，不发普通XP、金钱、GP或任务奖。"}
func settle(p:Dictionary)->Dictionary:
	if live.is_empty() or settled or p!=live.before or not live.sim.result=="win" or live.sim.battle_id!="":return no("需要本机本次真实胜利、同一原档及未领取的收据。")
	var e=eligibility(p)
	if not e.ok or not e.get("qualified",false):return no("现有原资格不符，未写材料。")
	var st=state(p,e)
	if not st.ok or not st.exists:return no("实际战斗返回的独立任务阶段不符。")
	var r=st.data;var foes=[]
	for id in live.opponents:
		var a=live.opponents[id];var u=live.sim.units.get(id,{})
		if u.is_empty() or u.side!="enemy" or u.hp!=0 or u.source_type!=a.type or u.source_appearance!=a.body:return no("真实击败敌人及原身体证据不符。")
		var rec=a.duplicate();rec.final_hp=0;foes.append(rec)
	var q={"ticket":live.ticket,"kind":live.kind,"rounds":int(live.sim.round_no),"foes":foes,"earned":0,"day":live.day}
	var after=p.duplicate(true)
	if live.kind=="collect" and r.phase=="collect":
		var n=mini(st.cost-st.collected,foes.size()*int(cfg.stones_per_foe))
		if n<=0 or amount(p,st.stone)+n>999999:return no("真实库存已满或已获得足数；不重复领取。")
		var today=Time.get_date_string_from_system(false)
		if today<r.day or today!=live.day:return no("日期变化，重试此场，不重复登记。")
		var day_kills=int(r.day_kills) if r.day==today else 0
		r.day=today;r.day_kills=day_kills+foes.size()
		if not cfg.repeat_same_day and r.day_kills+int(daily_history(e.history,today).foes)>16:return no("当天真实挑战数超限。")
		q.earned=n;r.collections.append(q)
		after.inventory[st.stone]=amount(p,st.stone)+n
	elif live.kind=="trial" and r.phase=="ready":
		q.difficulty=live.difficulty.duplicate(true)
		if not Record.difficulty_valid(q.difficulty,q.foes):return no("真渡劫敌数及原本机冻结难度不符。")
		r.trial=q;r.phase="pending"
	else:return no("实际战局与冻结原独立阶段不符。")
	after[KEY]=r
	var valid=state(after,e)
	if not valid.ok:return valid
	return {"ok":true,"profile":after,"message":"真实独立战斗收据：+%d材料。"%q.earned if live.kind=="collect" else "本机高级渡劫真实获胜，已待飞升；仍需另行确认。"}
func confirm_saved():settled=true
func cancel():live={};settled=false
