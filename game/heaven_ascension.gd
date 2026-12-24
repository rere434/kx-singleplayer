extends "res://game/disaster_trial.gd"
## Source-backed qualification with separate local nine-battle replacement.
## Never claims an original Tianxian server roster or uses old earthly lightning.
const Rec=preload("res://game/heaven_ascension_record.gd")
const Token=preload("res://game/heaven_token_source.gd")
const Rank=preload("res://game/ascension_authority.gd")
const GP=preload("res://game/god_power.gd")
const Icons=preload("res://runtime/native_item_frame0.gd")
var token=Token.new()
var start_profile={}
var start_record={}
var proofs=[]
var settled=false
var item_icons={}
func rules_config()->Dictionary:return Rec.settings()
func material_id()->String:return Rec.TOKEN
func material_ids()->Array:return [material_id()]
func proof_namespace()->String:return "local-heaven/"
func prepare(base:String)->Dictionary:
	if state not in ["unprepared","ready"]:return no("本次天仙替代战已开始，不能换源。")
	root_path=base;cfg=rules_config();verified_rosters={};source_stamps={};missing=[];source_rows={};state="ready";proofs=[];settled=false
	if not token.prepare(base):return no("本次原天仙法宝和兑换来源未核，不开放购用。")
	item_icons=Icons.read_exact(base,material_ids())
	if cfg.is_empty() or not cfg.enabled:return no("本机天仙配置不可用。")
	if not cfg.allow_local:return {"ok":true,"modes":[],"message":"默认严格锁定未证天仙原九场编队；明确启用本机替代方可进行。"}
	var pool=Pool.new();var found=pool.load_local(base);var chosen=[];var used={}
	if found.ok:
		for row in pool.options():
			if row.look in used or str(row.get("second_look",""))!=row.look or str(row.get("avatar",""))!="monster_"+row.look:continue
			used[row.look]=true;chosen.append({"monster_id":str(row.monster_ids[0]),"name":row.name,"type_id":row.type_id,"look":row.look,"avatar":row.avatar})
			if chosen.size()==6:break
	if chosen.size()==6 and _pin("practice",chosen):verified_rosters.practice=chosen
	else:missing.append("实际只核出%d种原敌身体，至少6种独立来源才开本机天仙九战。"%chosen.size())
	return {"ok":true,"modes":verified_rosters.keys(),"message":"独立本机九战原种替代；不声称原天仙九场地图、编队、难度或原雷。"}
func current()->bool:
	return not cfg.is_empty() and cfg==rules_config() and token.current(false)
func context(p:Dictionary)->Dictionary:
	if not current():return no("本机天仙来源或配置变化；保留原记录。")
	var actual=Rank.effective_status(p,root_path)
	var target=Rank.row_grade(root_path,Rec.GRADE)
	if not actual.ok or target.is_empty():return no("原地仙履历或原天仙21行不能核验。")
	var q=Rec.status(p,{"ok":true,"rank":19 if actual.rank>=Rec.GRADE else actual.rank,"history":actual.history},Yuan.owner(p),target.sha)
	if not q.ok:return q
	if q.exists and q.record.item_sha!=token.signature:return no("已付天仙令来源不同，保留原档。")
	return {"ok":true,"rank":actual,"target":target,"state":q,"hero_level":int(p.get("level",0)),"yuan_level":int(p.get(Yuan.KEY,{}).get("level",0)),"local_allowed":cfg.allow_local,"roster_ready":verified_rosters.has("practice")}
func buy(p:Dictionary,selected_mode:String="")->Dictionary:
	if not current() or not cfg.allow_local or not verified_rosters.has("practice"):return no("未实际核六种本机替代身体；不在此页收费。")
	var mode=selected_mode if selected_mode!="" else str(cfg.payment_mode)
	if not Rec.permits(cfg,mode):return no("须明确选择真实原商城或官网师门兑换渠道。")
	return token.buy(p,mode)
func use_token(p:Dictionary)->Dictionary:
	var c=context(p)
	if not c.ok or not c.state.exists or c.state.record.phase!="token" or not cfg.allow_local or not verified_rosters.has("practice") or not token.current(true):return no("须真实已购此天仙令、可运行本机九战、相同来源及开放规则。")
	var e=token.eligibility(p,cfg)
	if not e.ok:return e
	var r=c.state.record
	if r.policy!=cfg or Rec.amount(p)<int(r.purchase.baseline)+1:return no("购令时原策略/库存不符，不重复消耗。")
	var after=p.duplicate(true);after.inventory[Rec.TOKEN]=Rec.amount(p)-1
	if after.inventory[Rec.TOKEN]==0:after.inventory.erase(Rec.TOKEN)
	r.phase="ready";r.consumed=true;after[Rec.KEY]=r
	var z=Rec.status(after,e.rank,e.owner,e.target.sha)
	return {"ok":true,"profile":after,"message":"真实本次飞升令用一次已扣；仅可进入本机替代九战，尚无晋升。"} if z.ok else z
func required_slots(w:int)->int:
	return int(cfg.counts[w]) if w>=0 and w<9 else 0
func lightning_for(w:int)->int:
	return int(cfg.lightning[w]) if w>=0 and w<9 else 0
func wave_roster(mode_:String,w:int)->Array:
	if mode_!="practice" or not verified_rosters.has(mode_) or required_slots(w)==0:return []
	var rows=verified_rosters[mode_];var out=[]
	for i in required_slots(w):
		var q=rows[(i+w)%rows.size()].duplicate(true);q.kind="heaven_local";q.local_wave=w;out.append(q)
	return out
func stats(row_:Dictionary)->Dictionary:
	var w=int(row_.local_wave)
	return {"hp":int(cfg.hp_base)+w*int(cfg.hp_step),"mp":int(cfg.mp),"atk":int(cfg.atk_base)+w*int(cfg.atk_step),"def":int(cfg.def_base)+w*int(cfg.def_step),"spd":int(cfg.spd)}
func begin(base,p:Dictionary,mode_:String,seed_value:int)->Dictionary:
	if not current() or mode_!="practice" or not cfg.allow_local or not verified_rosters.has(mode_) or not token.current(true):return no("原天仙编队未证，只有明确本机替代且原种身体齐可开战。")
	var e=token.eligibility(p,cfg);var q=context(p)
	if not e.ok or not q.ok or not q.state.exists or q.state.record.phase!="ready" or q.state.record.policy!=cfg:return no("真实本次天仙令必须已消耗且未完成，本机政策相同。")
	start_profile=p.duplicate(true);start_record=q.state.record.duplicate(true);proofs=[];settled=false;history=[]
	return super.begin(base,p,mode_,seed_value)
func update_result()->String:
	var n=history.size();var phase=super.update_result()
	if history.size()==n:return phase
	if history.size()!=n+1 or start_record.is_empty() or sim==null or sim.battle_id!="" or int(index)!=n:
		state="aborted";return state
	var loss=0
	for a in wave.losses:
		if not Role._exact_int(a.get("loss"),0,1000000) or int(a.from)-int(a.hp)!=int(a.loss):
			state="aborted";return state
		loss+=int(a.loss)
	var foes=[]
	for i in wave.rows.size():
		var r=wave.rows[i];var id="enemy%d"%(i+1);var u=sim.units.get(id,{})
		if u.get("side")!="enemy" or u.get("source_type")!=r.type_id or u.get("source_appearance")!=r.avatar:
			state="aborted";return state
		foes.append({"type":str(u.source_type),"body":str(u.source_appearance),"start_hp":int(u.max_hp),"final_hp":int(u.hp)})
	var receipt={"index":n+1,"ticket":proof_namespace()+str(start_record.purchase.uid)+"/"+str(n+1),"rounds":int(sim.round_no),"result":sim.result,"lightning_pct":int(wave.percent),"actual_lightning_loss":loss,"foes":foes}
	if not Rec._wave(receipt,n,start_record,sim.result=="win",proof_namespace()):
		state="aborted";return state
	proofs.append(receipt)
	return phase
func advance()->Dictionary:
	if not current() or not cfg.allow_local or not token.current(true):state="aborted";return no("本机天仙原资料或政策发生变化，不保存。")
	return super.advance()
func candidate(p:Dictionary)->Dictionary:
	if settled or not current() or not token.current(true) or not source_current(mode) or start_profile!=p or sim==null or sim.battle_id!="":return no("真实同档、原来源或战票发生变化；未写天仙履历。")
	var phase=update_result()
	var done=phase=="complete" and index==8 and completed==9 and proofs.size()==9 and sim.result=="win"
	var failed=phase=="failed" and not cfg.retry_on_defeat and proofs.size()==index+1 and sim.result=="lose"
	if not done and not failed:return no("只有真实九场连续胜利才可保存待天仙；失败默认明确本机可重试，不授。")
	var e=token.eligibility(p,cfg)
	if not e.ok:return e
	var r=start_record.duplicate(true);r.phase="pending" if done else "failed";r.waves=proofs.duplicate(true)
	var after=p.duplicate(true);after[Rec.KEY]=r
	var z=Rec.status(after,e.rank,e.owner,e.target.sha)
	return {"ok":true,"profile":after,"pending":done,"message":"真正完成本机九战，待天仙一阶（原21）确认；没有普通奖励或神力赠发。" if done else "真实本机失败锁定；原失败转世/雪魄冰晶未完成，不自动晋升。"} if z.ok else z
func ascend(p:Dictionary)->Dictionary:
	var c=context(p)
	if not c.ok or not c.state.exists or c.state.record.phase!="pending" or c.state.record.policy!=cfg or not cfg.allow_local or not token.current(true):return no("需同一真实九胜待天仙和同源，不能提前确认。")
	var e=token.eligibility(p,cfg)
	if not e.ok:return e
	var r=c.state.record;r.phase="ascended";var after=p.duplicate(true);after[Rec.KEY]=r
	var old_auth={"rank":19,"cap":int(e.rank.source.gp_limit),"source_sha":e.target.sha,"owner":e.owner}
	if p.has(GP.KEY):
		var ledger=GP.ledger(p,old_auth)
		if ledger.is_empty():return no("原地仙神力账无法无损迁移。")
		ledger.rank=Rec.GRADE;after[GP.KEY]=ledger
		if GP.ledger(after,{"rank":Rec.GRADE,"cap":Rec.CAP,"source_sha":e.target.sha,"owner":e.owner}).is_empty():return no("原神力余额/赚取/消耗不符。")
	var check=Rank.effective_status(after,root_path)
	if not check.ok or check.rank!=Rec.GRADE:return no("真实九胜原21资格未通过最终校验。")
	return {"ok":true,"profile":after,"message":"真实本机天仙一阶（原21）；原神力2358上限/回复列19，现有余额不赠，地仙原20次数不重复发。"}
