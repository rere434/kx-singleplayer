extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Native ordinary 8003030, selected person/cultivation or Yuan. Same purchased
## inventory as pet feeding, separate source-verified body daily allowances.
const Feed=preload("res://game/pet_feed.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const Role=preload("res://game/role_creation.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
const POLICY="res://rules/body_expball.json"
const LOCAL="user://body_expball.local.json"
const KEY="body_expball_daily"
const ITEM=Feed.BALL
const MAX_BODY=130
const LIMIT=10
var source_model=Feed.new()
var office=preload("res://game/office_transaction_bonus.gd").new()
var base=""
var growth_values={}
var cfg={}
var clock:Callable
var why=""
var pending={}
var serial=0
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func rules()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not d is Dictionary or d.get("schema")!="kx.body-expball/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var x=JSON.parse_string(f.get_as_text())
		if not x is Dictionary:return {}
		for k in x:
			if k not in ["enabled","hero_xp","breeder_xp","yuan_xp","human_limit","breeder_limit","yuan_limit"]:return {}
			d[k]=x[k]
	if d.size()!=8 or not d.get("enabled") is bool:return {}
	for k in ["hero_xp","breeder_xp","yuan_xp"]:
		if not Role._exact_int(d.get(k),1,1000000):return {}
	for k in ["human_limit","breeder_limit","yuan_limit"]:
		if not Role._exact_int(d.get(k),1,LIMIT):return {}
	return d
func setup(root:String,values:Dictionary,day_source:Callable=Callable())->bool:
	base=root;growth_values=values;clock=day_source;cfg=rules();pending={};why=""
	if cfg.is_empty() or not cfg.enabled:why="本机人物/元婴经验球已关闭或规则无效。";return false
	if not source_model.setup(root,values,null,day_source,true) or source_model.ball_row.is_empty():why="缺少已核原普通经验值球8003030："+source_model.why;return false
	return true
func day()->String:return str(clock.call()) if clock.is_valid() else Time.get_date_string_from_system(false)
func daily(p:Dictionary)->Dictionary:
	var who=Yuan.owner(p);var today=day()
	if who.is_empty() or not Feed.valid_day(today):return {}
	var fresh={"version":1,"owner":who,"day":today,"human":0,"breeder":0,"yuan":0}
	if not p.has(KEY):return fresh
	var a=p[KEY]
	if not a is Dictionary or a.size()!=6 or not Role._exact_int(a.get("version"),1,1) or not Yuan.owner_matches(a.get("owner"),who) or not Feed.valid_day(a.get("day")) or not Role._exact_int(a.get("human"),0,LIMIT) or not Role._exact_int(a.get("breeder"),0,int(a.human)) or not Role._exact_int(a.get("yuan"),0,LIMIT) or a.day>today:return {}
	return a.duplicate(true) if a.day==today else fresh
func target(p:Dictionary,tab:String)->Dictionary:
	var who=Yuan.owner(p)
	if who.is_empty() or Role.opening_mode(p)=="invalid":return no("只能对已正式创建的本人角色使用。")
	if tab not in ["person","yuan"]:return no("未开放此经验球目标。")
	var step=growth_values.get("level_xp")
	if not Role._exact_int(step,1,10000) or not Role._exact_int(p.get("level"),1,1000000) or not Role._exact_int(p.get("xp"),0,1000000000000 if p.has(XPProgress.KEY) else 1000000000):return no("人物等级或本机升级参数无效。")
	var b=Breeder.state(p)
	if b.is_empty():return no("保育状态记录无效，未改档。")
	if tab=="yuan":
		var st=Yuan.status(p);var yc=Yuan.policy()
		if not st.ok or not st.get("exists",false) or yc.is_empty() or not yc.enabled or not Yuan.source_ok(base):return no("先在人物装备/元婴页正式凝结，且保持原元婴表/头像可核。")
		return {"ok":true,"body":"yuan","level":int(st.data.level),"xp":int(st.data.xp),"step":int(st.data.basis),"name":"元婴","identity":who,"record":st.data,"policy":yc}
	if b.active:
		var bc=Breeder.rules();var status=Breeder.status(p,int(step),bc)
		if not status.ok or not status.enabled:return no("当前保育修行未核，请先恢复规则或退出。")
		return {"ok":true,"body":"breeder","level":int(b.level),"xp":int(b.xp),"step":status.threshold,"name":"保育员（修行中）","identity":who,"record":b,"policy":bc}
	return {"ok":true,"body":"hero","level":int(p.level),"xp":int(p.xp),"step":XPProgress.threshold(p,"hero",int(p.level),int(step)),"name":str(who.name),"identity":who}
func preview_growth(p:Dictionary,t:Dictionary)->Dictionary:
	var base_gain=_preview_growth(p,t,int(cfg[str(t.body)+"_xp"]))
	if not base_gain.ok:return base_gain
	var receipt=office.sphere(base,p,str(t.body),int(base_gain.added))
	if receipt.is_empty():return base_gain
	var final=_preview_growth(p,t,int(base_gain.added)+int(receipt.extra))
	if not final.ok:return final
	receipt.extra=int(final.added)-int(base_gain.added)
	final.office_return=receipt
	return final
func _preview_growth(p:Dictionary,t:Dictionary,amount:int)->Dictionary:
	var body=str(t.body);var after=p.duplicate(true);var cap=Yuan.level_cap(p,base)
	if body=="breeder":
		# B.divert is a read-only active-mode XP calculation, not a battle receipt.
		# Use it directly for the officially supported ball with no victory/gold issuance.
		if t.xp>=t.step or t.level>=Breeder.MAX_LEVEL:return no("当前修行经验记录已满或参数改变。")
		var gain=Breeder.divert(p,amount,int(growth_values.level_xp),true)
		if not gain.ok or not gain.diverted:return no(str(gain.get("message","保育员成长不可用。")))
		after[Breeder.KEY]=gain.state
		return {"ok":true,"after":after,"added":gain.xp,"level":int(gain.state.level),"xp":int(gain.state.xp),"step":XPProgress.threshold(p,"breeder",int(gain.state.level),int(growth_values.level_xp))}
	if t.level>=cap or t.xp>=t.step:return no("本机当前体形等级已达%d上限，或经验余额与参数不符；未耗球。"%cap)
	if body=="hero" and p.has(XPProgress.KEY):
		var plan=XPProgress.apply_hero(after,amount,int(growth_values.level_xp),cap)
		if not plan.ok or plan.accepted<1:return no("当前源曲线等级/经验无效或已满，未耗球。")
		return {"ok":true,"after":after,"added":plan.accepted,"level":plan.level,"xp":plan.xp,"step":plan.need}
	var available=(cap-int(t.level))*int(t.step)-int(t.xp)
	amount=mini(amount,available)
	if amount<1:return no("本机体形等级已满，不浪费经验球。")
	if body=="hero":
		# Same owner XP arithmetic used by ordinary unbound reward; no Yuan split.
		Yuan.apply(after,{"hero":amount,"yuan":0,"bound":false},t.step,base)
		return {"ok":true,"after":after,"added":amount,"level":int(after.level),"xp":int(after.xp),"step":t.step}
	# Explicit Yuan tab: reuse its own saved basis and existing development ledger.
	# Pass zero owner XP and refuse any implicit owner normalization.
	Yuan.apply(after,{"hero":0,"yuan":amount,"bound":true},int(growth_values.level_xp),base)
	if after.level!=p.level or after.xp!=p.xp:return no("人物经验余额与当前本机规则不一致；不会借元婴操作重算。")
	var z=Yuan.status(after)
	if not z.ok or not z.exists:return no("元婴养成记录与新等级不匹配。")
	return {"ok":true,"after":after,"added":amount,"level":int(z.data.level),"xp":int(z.data.xp),"step":int(t.step)}
func price()->int:return source_model.price(ITEM)
func check(p:Dictionary,tab:String,op:String)->Dictionary:
	if why!="" or cfg.is_empty() or source_model.ball_row.is_empty():return no(why if why!="" else "经验球原物品未核。")
	if op not in ["buy","use"]:return no("未知人物经验球操作。")
	var target_=target(p,tab)
	if not target_.ok:return target_
	var counter=daily(p)
	if counter.is_empty():return no("日限记录异常、主人不符或本地日历倒退。")
	if not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(ITEM,0),0,999999) or not Role._exact_int(p.get("gold"),0,1000000000):return no("实际库存或银两无效。")
	var count=int(p.inventory.get(ITEM,0));var fee=price();var after=p.duplicate(true);var body=target_.body
	if op=="buy":
		if p.gold<fee or count>=999999:return no("银两不足或球已满。")
		after.gold=int(p.gold)-fee;after.inventory[ITEM]=count+1
		return {"ok":true,"message":"本机补给原经验值球×1，花费%d银两？"%fee,"kind":op,"target":target_,"daily":counter,"after":after}
	if count<1:return no("实际背包没有普通经验值球。")
	if body=="yuan" and int(counter.yuan)>=int(cfg.yuan_limit):return no("元婴今天的独立经验球次数已达上限。")
	if body in ["hero","breeder"] and (int(counter.human)>=int(cfg.human_limit) or (body=="breeder" and int(counter.breeder)>=int(cfg.breeder_limit))):return no("本职与修行今天的共享次数已达上限（保育可设更严格限额）。")
	var growth=preview_growth(p,target_)
	if not growth.ok:return growth
	after=growth.after
	# Only body product and shared bag are written; pet daily receipts untouched.
	if count==1:after.inventory.erase(ITEM)
	else:after.inventory[ITEM]=count-1
	var state=counter.duplicate(true)
	if body=="yuan":state.yuan=int(state.yuan)+1
	else:
		state.human=int(state.human)+1
		if body=="breeder":state.breeder=int(state.breeder)+1
	after[KEY]=state
	var receipt=growth.get("office_return",{})
	var msg="%s：本机XP +%d，Lv.%d→%d，经验余%d/%d；消耗普通经验值球×1？"%[target_.name,growth.added,target_.level,growth.level,growth.xp,growth.step]
	if not receipt.is_empty():msg+="（善道额外实际经验 +%d）"%int(receipt.extra)
	return {"ok":true,"message":msg,"kind":op,"target":target_,"daily":counter,"after":after,"added":growth.added,"level":growth.level,"office_return":receipt}
func current()->bool:return source_model.current() and rules()==cfg
func quote(p:Dictionary,tab:String,op:String)->Dictionary:
	pending={}
	if not current():return no("原物品、本机价格或用途规则已变，请重开。")
	var q=check(p,tab,op)
	if not q.ok:return q
	serial+=1;pending=q.duplicate(true);pending.token=serial;pending.tab=tab;pending.before=p.duplicate(true)
	return {"ok":true,"message":q.message,"token":serial}
func cancel():pending={}
func commit(p:Dictionary,token:int,write:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=token:return no("确认已取消、过期或完成。")
	var q=pending.duplicate(true);pending={}
	if not current() or not Same.same_data(p,q.before) or not write.is_valid():return no("来源、角色、持有数或规则已改变，未操作。")
	var now=check(p,q.tab,q.kind)
	if not now.ok:return now
	for k in ["target","daily","after"]:
		if not Same.same_data(now[k],q[k]):return no("目标、日限或经验预览已变化，未操作。")
	if not Same.same_data(now.get("office_return",{}),q.get("office_return",{})):return no("善道官职或本机范围已变，未耗球。")
	var saved=write.call(now.after)
	if not saved is Dictionary or saved.get("ok")!=true:return no("保存失败：银两、经验球、身体经验、修行、日限全部不变。")
	p.assign(now.after)
	return {"ok":true,"message":"普通经验值球×1 已放入实际背包。" if q.kind=="buy" else "%s：本机XP +%d，当前Lv.%d；今日用量已存。"%[q.target.name,q.added,q.level]}
