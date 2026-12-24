extends RefCounted
## New owned divine strikes share original single-beat media. Legacy basic
## 6101360 remains on its own path unless this exact owned art receipt exists.
const C=preload("res://game/pet_batch_art_contract.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Base=preload("res://fx/pet_batch_presentation.gd")
const Role=preload("res://game/role_creation.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const NAMES={"6101355":"粉碎打击","6101367":"神圣一击","6101383":"三重连斩","6101360":"绝命撕咬","6101345":"锥心刺骨","6101373":"灼热吐息","6101371":"闪电风暴"}
static func owns_event(events:Array,i:int)->bool:
	if i<0 or i>=events.size() or not events[i] is Dictionary:return false
	var e:Dictionary=events[i]
	var id=str(e.get("incoming_skill",e.get("skill",""))) if e.get("kind")=="evade" else str(e.get("skill",""))
	if not NAMES.has(id):return false
	if id!=C.BITE:return true
	if e.get("art_scope")=="owned_divine_batch":return true
	# A genuine diversion packet during this new owned bite has no original
	# target proof. Keep it numeric without accidentally dispatching the old
	# sea-lion/chief bite media. Unrelated legacy casts remain untouched.
	if e.get("kind")!="cast":
		for j in range(i-1,-1,-1):
			var cast=events[j]
			if cast is Dictionary and cast.get("kind")=="cast":
				return cast.get("skill")==C.BITE and cast.get("art_scope")=="owned_divine_batch" and cast.get("actor")==e.get("actor")
	return false
static func numeric(v)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v))
static func close_num(v,expected:float)->bool:return numeric(v) and is_equal_approx(float(v),expected)
static func phase(id:String,index:int)->String:
	return "triple" if id==C.TRIPLE else "lightning" if id==C.LIGHTNING else ("front" if index==1 else "rear") if id==C.BREATH else "initial"
static func nominal(id:String,row:Dictionary,c:Dictionary,index:int)->float:
	if id==C.TRIPLE:return float(row.percent) if c.proc_success else 100.
	if id==C.LIGHTNING:return float(row.percent)*pow(1.-.01*int(row.secondary_pct),index-1)
	if id==C.BREATH:return float(row.percent if index==1 else row.rear_pct)
	return float(row.policy.puncture_damage_pct if id==C.PUNCTURE else row.percent)
static func plan(snap:Dictionary,appearances:Dictionary,events:Array,start:int,route:Dictionary)->Dictionary:
	if start<0 or start>=events.size() or not events[start] is Dictionary:return {}
	var c:Dictionary=events[start];var id=str(c.get("skill",""));var who=str(c.get("actor",""));var n=c.get("rank")
	if c.get("kind")!="cast" or not C.STRIKES.has(id) or not Role._exact_int(n,1,9) or not c.get("source_route") is Dictionary or not Ranks.exact_route(C.route(id),route) or not Ranks.exact_route(route,c.source_route):return {}
	var ctx=Base.SnapshotContext.new()
	for u in snap.get("units",[]):
		if not u is Dictionary or ctx.units.has(u.get("id")):return {}
		ctx.units[u.id]=u
	var owner:Dictionary=ctx.units.get(who,{})
	var row=owner.get(C.KEY,{})
	var target=str(c.get("target",""))
	if not row is Dictionary or not Batch.stamp_ok(owner,row) or row.get("id")!=id or row.get("rank")!=n or not C.runnable(id,n,row.policy) or int(owner.get("hp",0))<=0 or not ctx.units.has(target):return {}
	if appearances.get(who)!=owner.get("source_appearance") or appearances.get(target)!=ctx.units[target].get("source_appearance") or not Base.same_proof(c,Batch.provenance(owner,ctx.units[target],row)):return {}
	if c.get("policy")!=row.policy or c.get("mp_before")!=owner.get("mp") or c.get("mp_cost")!=row.cost or c.get("amount")!=row.cost or c.get("mp_after")!=int(owner.mp)-int(row.cost) or int(c.get("mp_after",-1))<0 or c.get("source_visual_beats")!=1:return {}
	if c.get("secondary_pct")!=row.secondary_pct or c.get("source_status_turns")!=row.source_status_turns or c.get("guide_turns")!=row.turns or c.get("source_add_group")!=row.source_add_group or c.get("source_target_cap")!=row.targets:return {}
	var expected=Batch.chosen(ctx,owner,target,row);var selected=c.get("batch_targets")
	if expected.is_empty() or not selected is Array or selected.is_empty() or c.get("target_count")!=selected.size() or selected[0]!=target:return {}
	var listed={}
	for dst in selected:
		if listed.has(dst) or not ctx.units.has(dst) or ctx.units[dst].side==owner.side or int(ctx.units[dst].hp)<=0:return {}
		listed[dst]=true
	if id!=C.LIGHTNING and selected!=expected:return {}
	var attempts=c.get("attack_attempts");var max_attempts=expected.size()
	if id==C.TRIPLE:
		if not Role._exact_int(c.get("proc_roll"),1,100) or c.get("proc_chance")!=row.secondary_pct or c.get("proc_success")!=(int(c.proc_roll)<=int(row.secondary_pct)):return {}
		max_attempts=3 if c.proc_success else 1 if row.policy.triple_failure=="ordinary_single" else 0
		if c.get("planned_hits")!=max_attempts:return {}
	elif id==C.LIGHTNING:
		max_attempts=int(row.targets)+(1 if row.policy.chain_cap=="additional" else 0)
		if c.get("chain_cap")!=max_attempts or c.get("chain_attenuation_pct")!=row.secondary_pct or c.get("chain_success_pct")!=50 or attempts!=selected.size():return {}
	elif id==C.BREATH:
		if c.get("rear_pct")!=row.rear_pct or c.get("guide_rear_count")!=row.guide_rear_count or c.get("rear_mode")!=row.policy.breath_mode:return {}
	if not Role._exact_int(attempts,1 if max_attempts>0 else 0,max_attempts):return {}
	var strikes={};var procs={};var loss={};var status_seen={};var results=[];var hits=[];var additions=[];var activations=[];var prior_step=0
	for j in range(start+1,events.size()):
		if not events[j] is Dictionary:return {}
		var q:Dictionary=events[j];var kind=str(q.get("kind",""));var dst=str(q.get("target",""))
		if kind=="cast":break
		if q.get("art_scope")!="owned_divine_batch" or q.get("phase")=="batch_dot_tick":continue
		if q.get("skill")!=id and q.get("incoming_skill")!=id:continue
		if q.get("actor")!=who or dst not in selected or not ctx.units.has(dst) or appearances.get(dst)!=ctx.units[dst].get("source_appearance"):return {}
		var victim:Dictionary=ctx.units[dst];var proof=Batch.provenance(owner,victim,row)
		if not Base.same_proof(q,proof,kind=="debuff"):return {}
		if kind=="divine_proc":
			var step=q.get("strike_index")
			if id not in [C.TRIPLE,C.LIGHTNING] or not Role._exact_int(step,0,int(attempts)) or procs.has(step) or not Role._exact_int(q.get("roll"),1,100):return {}
			var chance=int(row.secondary_pct) if id==C.TRIPLE else 50
			if q.get("chance_pct")!=chance or q.get("success")!=(int(q.roll)<=chance) or q.get("amount")!=(1 if q.success else 0):return {}
			if id==C.TRIPLE:
				if step!=0 or dst!=target or q.get("strike_phase")!="triple_proc" or q.roll!=c.proc_roll or q.success!=c.proc_success or prior_step!=0:return {}
				if not q.success:results.append({"target":dst,"text":"连斩概率未中","damage":false,"contact":false,"offset":0.})
			elif step<1 or dst!=selected[int(step)-1] or q.get("strike_phase")!="chain_proc" or q.success!=(int(step)<int(attempts)):return {}
			procs[step]=q.success
			continue
		if kind in ["damage","evade","defeat"]:
			var step=q.get("strike_index")
			if not Role._exact_int(step,1,int(attempts)) or int(step)<prior_step:return {}
			var want_target=target if id==C.TRIPLE else str(selected[int(step)-1]) if int(step)<=selected.size() else ""
			if dst!=want_target or q.get("strike_phase")!=phase(id,int(step)) or q.get("source_visual_beats")!=1 or not close_num(q.get("nominal_percent"),nominal(id,row,c,int(step))) or q.get("ignore_defense_pct")!=(row.percent if id==C.PUNCTURE else 0):return {}
			if kind=="evade" and q.get("incoming_skill")!=id:return {}
			var raw=q.get("normal_hit_baseline");var hp=q.get("hp_before");var amount=q.get("amount");var after=q.get("hp_after")
			if not Role._exact_int(raw,1,1000000000) or not Role._exact_int(hp,1,int(victim.get("max_hp",0))) or not Role._exact_int(amount,0,int(hp)) or not Role._exact_int(after,0,int(hp)) or not numeric(q.get("defense_before")) or not numeric(q.get("effective_defense")):return {}
			var request=maxi(1,E.round_amount(float(raw)*float(q.nominal_percent)*.01,str(row.policy.rounding)))
			if q.get("requested_damage")!=request:return {}
			if kind=="defeat":
				if amount!=0 or after!=0 or strikes.get(step)!="damage" or not loss.has(dst) or loss[dst].hp_after!=0:return {}
				strikes[step]="defeat";loss[dst].defeated=true;continue
			if strikes.has(step) or (kind=="evade" and (amount!=0 or after!=hp)) or (kind=="damage" and after!=hp-amount):return {}
			strikes[step]=kind;prior_step=int(step)
			var contact=kind=="damage" and int(amount)>0
			if contact:
				if not dst in hits:hits.append(dst)
				loss[dst]={"amount":int(amount),"hp_after":int(after),"defeated":false}
			var text=("−%d"%int(amount)) if contact else "闪避" if kind=="evade" else "伤害 0"
			results.append({"target":dst,"text":text,"contact":contact,"damage":contact,"offset":float(step-1)*13. if id==C.TRIPLE else 0.})
			continue
		if kind not in ["debuff","resist"] or id not in C.DEFENSE+C.DOT or status_seen.has(dst) or not loss.has(dst) or loss[dst].defeated or loss[dst].hp_after<=0 or q.get("attempt_rank")!=n:return {}
		status_seen[dst]=true
		if kind=="resist":
			if q.get("amount")!=0 or int(q.get("combined_resist_pct",0))<=0:return {}
			results.append({"target":dst,"text":"状态抵抗","contact":false,"damage":false,"offset":26.})
			continue
		# Use the actual HP receipt on a deep copy solely to validate the
		# expected state result; never draw RNG, subtract HP, or mutate source.
		var copy=victim.duplicate(true);copy.hp=loss[dst].hp_after
		var checked=E.apply_strike(owner.duplicate(true),copy,row,int(loss[dst].amount))
		if checked.is_empty():return {}
		var state:Dictionary=checked.state
		if q.get("rank")!=state.rank or q.get("percent")!=state.percent or q.get("amount")!=state.turns or q.get("status_source")!=state.source or q.get("refreshed")!=checked.refreshed or q.get("source_status_group")!=state.source_status_group or q.get("source_event_group")!="NULL" or q.get("source_add_group")!=state.source_add_group or q.get("source_status_turns")!=state.source_status_turns or q.get("guide_turns")!=state.guide_turns or q.get("basis_kind")!=str(state.get("basis_kind","")) or q.get("basis")!=int(state.get("basis",0)) or q.get("initial_damage")!=loss[dst].amount or q.get("stat")!=("defense_reduction" if id in C.DEFENSE else "divine_periodic_damage"):return {}
		var refresh=checked.refreshed
		var label=("%s%d%% / %d回合"%["减防" if id in C.DEFENSE else "持续伤",int(state.percent),int(state.turns)]) if refresh else "保留旧状态"
		results.append({"target":dst,"text":label,"contact":false,"damage":false,"offset":26.})
		if refresh:
			if state.source_add_group!="NULL":additions.append(dst)
			if state.source_status_group!="NULL":activations.append({"target":dst,"group":state.source_status_group})
	if id==C.TRIPLE and not procs.has(0):return {}
	if id==C.LIGHTNING:
		for index in range(1,int(attempts)):
			if procs.get(index)!=true:return {}
	var extra_refs=[]
	if not additions.is_empty():
		extra_refs.append({"ref":{"name":str(row.source_add_group).to_lower(),"field":"SkillStatus.strAddEffect","anchor":"target"},"targets":additions})
	var notes=[]
	if id in [C.TRIPLE,C.LIGHTNING]:notes.append("实际尝试%d次／原单拍"%int(attempts))
	# A missing selected damage receipt e.g. legitimate diversion never
	# generates a contact. All genuine strike packets are displayed numerically.
	return {"id":id,"actor":who,"rank":int(n),"target":target,"selected":selected,"results":results,"hits":hits,"motion":int(route.actions.uAtkAction),"target_motion":int(route.actions.uHitAction),"hit_at":float(route.actions.uAtkDelay)*.001,"route":route,"extra_hit_refs":extra_refs,"state_activations":activations,"notes":notes}
static func tick_ok(snap:Dictionary,appearances:Dictionary,e:Dictionary)->bool:
	var id=str(e.get("skill",""));var dst=str(e.get("target",""))
	if id not in C.DOT or e.get("kind")!="damage" or e.get("art_scope")!="owned_divine_batch" or e.get("phase")!="batch_dot_tick":return false
	for u in snap.get("units",[]):
		if u.get("id")!=dst:continue
		var state=E.state(u,id)
		if state.is_empty() or appearances.get(dst)!=u.get("source_appearance") or e.get("target_id")!=dst or e.get("target_body")!=state.target.body or e.get("target_type")!=state.target.type or e.get("target_pet_uid")!=state.target.uid or e.get("target_pet_key")!=state.target.key or e.get("source_id")!=state.source.seat or e.get("actor")!=state.source.seat or e.get("source_body")!=state.source.body or e.get("source_type")!=state.source.type or e.get("source_pet_uid")!=state.source.uid or e.get("source_pet_key")!=state.source.key:return false
		if e.get("rank")!=state.rank or e.get("percent")!=state.percent or e.get("basis_kind")!=state.basis_kind or e.get("hp_basis")!=E.basis_now(u,state) or e.get("requested_damage")!=E.dot_request(u,state) or e.get("remaining_after")!=int(state.turns)-1 or e.get("source_status_group")!=state.source_status_group or e.get("source_event_group")!="NULL":return false
		var before=e.get("hp_before");var amount=e.get("amount")
		return Role._exact_int(before,1,int(u.max_hp)) and Role._exact_int(amount,0,int(before)) and e.get("hp_after")==int(before)-int(amount)
	return false
static func present(a,events:Array,start:int)->void:
	var e:Dictionary=events[start];var id=str(e.get("skill",""));var route=a.sk_fx.describe(id,int(e.get("rank",0)))
	var p=plan(a.source_state,a.actor_sources,events,start,route)
	if p.is_empty():a.toast=str(NAMES.get(id,"神技"))+" · 原阶/实际个体和结算未核，不播";a.title_time=1.5;return
	Base.render_plan(a,p,str(NAMES[id]))
