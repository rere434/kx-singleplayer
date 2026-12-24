extends "res://game/heaven_ascension.gd"
## Original 31–36 in separate Golden history; first real令, then actual盘.
const Gold=preload("res://game/golden_progress_record.gd")
const GoldToken=preload("res://game/golden_token_source.gd")
func _init():token=GoldToken.new()
func rules_config()->Dictionary:return Gold.settings()
func material_id()->String:return Gold.FIRST
func material_ids()->Array:return [Gold.FIRST,Gold.DISK]
func proof_namespace()->String:return Gold.TICKET_PREFIX
func buy(p:Dictionary,selected_mode:String="")->Dictionary:
	if not current() or not cfg.allow_local or not verified_rosters.has("practice") or selected_mode=="":return no("必须实际原种齐全及确认合法付款渠道。")
	return token.buy(p,selected_mode)
func context(p:Dictionary)->Dictionary:
	if not current():return no("当前金仙来源或配置变动；不消耗材料，不改变历史。")
	var actual=Rank.effective_status(p,root_path)
	if not actual.ok or int(actual.rank)<29:return no("先真实完成天仙九阶或合法前一金仙。")
	if int(actual.rank)==Gold.MAX_RANK:return {"ok":true,"rank":actual,"finished":true,"state":{"ok":true,"exists":false,"record":{}},"target":{}}
	if Gold.next_rank(int(actual.rank))==0:return no("官网6阶已到顶后锁。")
	var target=Rank.row_grade(root_path,Gold.next_rank(int(actual.rank)))
	if target.is_empty() or target.sha!=actual.source.sha:return no("原下一金仙阶与实际同源不符。")
	var active=actual.get("golden_stage",{})
	if not active.is_empty() and active.item_sha!=token.signatures.get(Gold.material(int(target.rank)),"-"):return no("已付本轮原金仙令/盘来源不同，保留原账。")
	return {"ok":true,"rank":actual,"target":target,"state":{"ok":true,"exists":not active.is_empty(),"record":active.duplicate(true)},"hero_level":int(p.get("level",0)),"yuan_level":int(p.get(Yuan.KEY,{}).get("level",0)),"local_allowed":cfg.allow_local,"roster_ready":verified_rosters.has("practice")}
func use_token(p:Dictionary)->Dictionary:
	var c=context(p)
	if not c.ok or not c.state.exists or c.state.record.phase!="token" or not cfg.allow_local or not verified_rosters.has("practice") or not token.current(true):return no("只有已真实兑换本轮原盘及资源齐全、同政策才可使用。")
	var e=token.eligibility(p,cfg)
	if not e.ok:return e
	var r=c.state.record;var item=Gold.material(int(r.target))
	if r.policy!=cfg or Gold.amount(p,item)<int(r.purchase.baseline)+1:return no("真实本轮原盘库存/已存政策不一致；不重复消耗。")
	var after=p.duplicate(true);after.inventory[item]=Gold.amount(p,item)-1
	if after.inventory[item]==0:after.inventory.erase(item)
	r.phase="ready";r.consumed=true;after[Gold.CURRENT]=r
	var z=Rank.effective_status(after,root_path)
	return {"ok":true,"profile":after,"message":"本轮实际原金仙令/盘消费一次；仍为前一真实仙阶。"} if z.ok and z.rank==e.rank.rank and z.golden_stage.phase=="ready" else no("消费候选未过核，不扣。")
func retry_tune(p:Dictionary)->Dictionary:
	var c=context(p)
	if not c.ok or not cfg.allow_local or not c.state.exists or c.state.record.phase!="ready" or not c.state.record.waves.is_empty():return no("只有真实盘已消耗且本轮九胜未完成可确认调整以后未胜战局。")
	var r=c.state.record;var old=r.policy
	if r.policy==cfg:return no("没有新难度设置。")
	var allowed=["hp_base","hp_step","atk_base","atk_step","def_base","def_step","spd","mp","counts","lightning","lightning_basis","between_waves"]
	for k in cfg:
		if not old.has(k) or (cfg[k]!=old[k] and not k in allowed):return no("原资格、实付渠道、失败契约等已冻；只允许改本轮未来未胜九场编排。")
	var after=p.duplicate(true);r.policy=cfg.duplicate(true);after[Gold.CURRENT]=r
	var z=Rank.effective_status(after,root_path)
	return {"ok":true,"profile":after,"message":"当前仍未胜九场，确认仅改未来本机难度，不改已经消耗的真实法宝、贡献、前阶历史或等级。"} if z.ok and z.rank==c.rank.rank else no("已消费凭证/候选未过核，不写。")
func candidate(p:Dictionary)->Dictionary:
	if settled or not current() or not token.current(true) or not source_current(mode) or start_profile!=p or sim==null or sim.battle_id!="":return no("真实同档、原来源、独立九场战票发生变化；不写后阶。")
	var phase=update_result()
	var done=phase=="complete" and index==8 and completed==9 and proofs.size()==9 and sim.result=="win"
	var failed=phase=="failed" and not cfg.retry_on_defeat and proofs.size()==index+1 and sim.result=="lose"
	if not done and not failed:return no("只有真实九场全部胜利才可保存待晋升；默认失败可重试，仍不授资格。")
	var e=token.eligibility(p,cfg)
	if not e.ok:return e
	var r=start_record.duplicate(true);r.phase="pending" if done else "failed";r.waves=proofs.duplicate(true)
	var after=p.duplicate(true);after[Gold.CURRENT]=r
	var z=Rank.effective_status(after,root_path)
	if not z.ok or z.rank!=e.rank.rank or z.golden_stage.get("phase")!=r.phase:return no("真实后阶九场候选失败，不改变原收据。")
	return {"ok":true,"profile":after,"pending":done,"message":"已真实完成独立本机九胜，待确认原金仙%d；无普通奖励。"%int(r.target) if done else "已真实失败锁定，原失败转世与三花金丹奖励尚缺，不授阶。"}
func ascend(p:Dictionary)->Dictionary:
	var c=context(p)
	if not c.ok or not c.state.exists or c.state.record.phase!="pending" or c.state.record.policy!=cfg or not cfg.allow_local or not token.current(true):return no("先保存同一真实九胜待晋升及同源当前本机规则。")
	var e=token.eligibility(p,cfg)
	if not e.ok:return e
	var r=c.state.record;r.phase="ascended";var after=p.duplicate(true)
	var history=after.get(Gold.KEY,Gold.fresh_history(e.owner,e.target.sha,c.rank.heaven_history.back()));history.stages.append(r);after[Gold.KEY]=history;after.erase(Gold.CURRENT)
	var old={"rank":e.rank.rank,"cap":int(e.rank.source.gp_limit),"source_sha":e.target.sha,"owner":e.owner};var new={"rank":int(e.target.rank),"cap":int(e.target.gp_limit),"source_sha":e.target.sha,"owner":e.owner}
	if p.has(GP.KEY):
		var ledger=GP.ledger(p,old)
		if ledger.is_empty():return no("真实既有神力账不符，不晋升。")
		ledger.rank=new.rank;after[GP.KEY]=ledger
		if GP.ledger(after,new).is_empty():return no("神力真实余额/消费无法无损迁移，不晋升。")
	var verified=Rank.effective_status(after,root_path)
	if not verified.ok or verified.rank!=new.rank or verified.golden_history.size()!=new.rank-Gold.GRADE+1 or not verified.golden_stage.is_empty():return no("连续真实九胜、同原阶和已付原令/盘验证失败，不晋升。")
	return {"ok":true,"profile":after,"message":"实际本机晋升 %s（原%d），新真实原神力上限%d、金仙累计次数%d；已赚余额及旧点不赠不重新发。"%[e.target.name,new.rank,new.cap,int(e.target.golden_points_limit)]}
