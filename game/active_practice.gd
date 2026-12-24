extends RefCounted
## Actual official contribution exchange + explicitly opted-in local equivalent
## completion. Original maps, NPC script and full reincarnation remain locked.
const Facts=preload("res://game/active_practice_facts.gd")
const Rec=preload("res://game/active_practice_record.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Rest=preload("res://game/local_rest.gd")
const Breeder=preload("res://game/breeder_policy.gd")
var facts=Facts.new()
var root=""
var cfg={}
func no(s:String)->Dictionary:return {"ok":false,"message":s}
func prepare(base:String)->Dictionary:
	root=base;cfg=Rec.settings();facts=Facts.new()
	if cfg.is_empty() or not facts.prepare(base):return no("原5670历练任务、三法宝、特殊属性或本机参数不能核验。")
	return {"ok":true,"original_map_count":facts.map_present.size(),"original_map_total":Facts.MAPS.size(),"message":"原三路线及特殊属性可核；完整原地图/战果/转世机制未证，原场景严格锁。"}
func current(deep:bool=false)->bool:return not cfg.is_empty() and cfg==Rec.settings() and facts.current(deep)
func context(p:Dictionary,t:int=-1)->Dictionary:
	if not current(false):return no("原历练资料或本机策略改变；不读为新资格。")
	if t<0:t=Rest.now()
	if not Role._exact_int(t,1,Rest.MAX_TIME):return no("本机日期不可核验。")
	var r=Rank.effective_status(p,root);var s=Rec.status(p)
	if not r.ok or not s.ok or not Rec.valid_rank(int(r.rank)) or Role.opening_mode(p)!="adventure" or Breeder.active(p):return no("需要真实已得地仙/天仙/金仙资格的同一正式人物；不冒领或借保育员。")
	var a=s.record if s.exists else Rec.blank(Yuan.owner(p),r.record.source_sha,int(cfg.day_offset_minutes));var now_day=Rec.day(t,int(a.day_offset))
	var opts={}
	for k in Facts.MATERIALS:opts[k]=Rec.options(k,int(r.rank),s.free,s.special,s.allocated_total,s.potential,bool(cfg.higher_heaven_catchup))
	return {"ok":true,"rank":r,"status":s,"account":a,"day":now_day,"time":t,"clock_matches":int(a.day_offset)==int(cfg.day_offset_minutes),"daily_closed":now_day<=int(s.last_day) or t<int(s.last_time),"routes":opts,"local_allowed":cfg.enabled and cfg.allow_local,"original_map_count":facts.map_present.size()}
func preview_buy(p:Dictionary,tier:String,t:int=-1)->Dictionary:
	var c=context(p,t)
	if not c.ok:return c
	if not cfg.enabled or not cfg.allow_local:return no("严格默认未证原场景/主动转世锁；可明确启用本机等价入口，不声称原完整流程。")
	if not c.clock_matches or c.daily_closed:return no("同一真实人物每日只可历练一次；冻结本机日期/时区不能回退或更改。")
	if not Facts.MATERIALS.has(tier) or c.routes.get(tier,[]).is_empty() or not c.account.active.is_empty():return no("不满足实际旧自由9、特殊50/100或潜力15原分期，或已有一件真实已付法宝。")
	var row=Facts.MATERIALS[tier];var wallet=Credit.ledger(p);var q=Credit.config();var base=Rec.amount(p,row.id)
	if wallet.is_empty() or q.is_empty() or not q.enabled or int(wallet.last_claimed_count)<1 or Credit.balance(wallet)<int(row.price) or base<0 or base>=999999:return no("须实际已赚%d师门贡献、正式胜场流水及有效库存；不白发。"%row.price)
	return {"ok":true,"tier":tier,"id":row.id,"name":row.name,"price":int(row.price),"balance":Credit.balance(wallet),"rank":int(c.rank.rank),"choices":c.routes[tier],"time":c.time}
func buy(p:Dictionary,tier:String,t:int=-1)->Dictionary:
	var q=preview_buy(p,tier,t)
	if not q.ok:return q
	if not current(true) or facts.signatures.get(tier)!=Facts.item_signature(tier):return no("实际原物/任务/来源变化；不扣。")
	var c=context(p,int(q.time));var a=c.account;var wallet=Credit.ledger(p);var base=Rec.amount(p,q.id);var spent=int(wallet.spent)
	var purchase={"tier":tier,"rank":int(c.rank.rank),"catchup":bool(cfg.higher_heaven_catchup),"time":int(q.time),"item":q.id,"item_sha":str(facts.signatures[tier]),"price":q.price,"currency":"guide_contribution","baseline":base,"earned":int(wallet.earned),"spent_before":spent,"spent_after":spent+int(q.price),"claim_count":p.claimed.size(),"uid":Rec.uid(a.owner,a.rank_sha,tier,str(facts.signatures[tier]),int(q.time),spent,base,p.claimed.size())}
	var after=p.duplicate(true);wallet.spent=spent+int(q.price);after[Credit.KEY]=wallet;after.inventory[q.id]=base+1;a.active=purchase;after[Rec.KEY]=a
	var checked=Rec.status(after)
	return {"ok":true,"profile":after,"message":"官网师门价%d实付购得本次唯一%s；仍未历练、未发一点。当前本机等价入口。"%[q.price,q.name]} if checked.ok and checked.record.active.uid==purchase.uid else no("付款候选未过真实同档/原日限/来源校验，不扣。")
func preview_claim(p:Dictionary,choice:String,t:int=-1)->Dictionary:
	var c=context(p,t)
	if not c.ok:return c
	if not cfg.enabled or not cfg.allow_local or not c.clock_matches or c.daily_closed or c.account.active.is_empty():return no("需当前真正已付原物且当日历练未完成；原完整转世严格锁，选择本机确认才可消费。")
	var a=c.account.active;var s=c.status
	# A previously earned, legal purchase remains bound to its real previous
	# grade. A higher current grade does not mint new qualification, nor does
	# it erase that already-paid material. Keep its explicit original/catch-up mode.
	if int(c.rank.rank)<int(a.rank) or bool(a.catchup)!=bool(cfg.higher_heaven_catchup) or int(c.time)<int(a.time) or choice not in Rec.options(str(a.tier),int(a.rank),s.free,s.special,s.allocated_total,s.potential,bool(a.catchup)) or Rec.amount(p,a.item)<int(a.baseline)+1:return no("当前已付原法宝、历史资格、真实剩余点数或确认时点不一致。")
	var row=Facts.MATERIALS[a.tier]
	return {"ok":true,"tier":a.tier,"item":a.item,"name":row.name,"choice":choice,"uid":a.uid,"time":c.time,"day":c.day,"allocated":s.allocated_total}
func claim(p:Dictionary,choice:String,t:int=-1)->Dictionary:
	var q=preview_claim(p,choice,t)
	if not q.ok:return q
	if not current(true) or facts.signatures.get(q.tier)!=Facts.item_signature(q.tier):return no("原法宝或任务源变化；不消费。")
	var c=context(p,int(q.time));var a=c.account;var pay=a.active.duplicate(true);var after=p.duplicate(true)
	after.inventory[q.item]=Rec.amount(p,q.item)-1
	if after.inventory[q.item]==0:after.inventory.erase(q.item)
	a.history.append({"purchase":pay,"completed":int(q.time),"day":int(q.day),"allocated_before":int(q.allocated),"reward":choice});a.active={};after[Rec.KEY]=a
	var checked=Rec.status(after)
	var key=choice if choice!="special" else "special"
	if not checked.ok or checked[key]!=int(c.status[key])+1 or int(checked.last_day)!=int(q.day) or not checked.record.active.is_empty():return no("真实化劫日、一次消费与独立点收据未过核，未写。")
	var name_="历史自由点（通过原人物配点分配）" if choice=="free" else "特殊属性点（待独立分配）" if choice=="special" else "独立金仙潜力点"
	return {"ok":true,"profile":after,"message":"本机真实历练确认：消耗本次实际%s一枚，获得1%s。保留原人物等级、元婴、仙阶、既有点与战斗记录。原被动转世限制及恢复细节尚未全证。"%[q.name,name_]}
func allocate(p:Dictionary,delta:Array)->Dictionary:
	if not current(true) or not cfg.enabled:return no("特殊属性原表/规则不能核验，不分配。")
	return Rec.allocate_candidate(p,delta)
