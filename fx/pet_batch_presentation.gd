extends RefCounted
## Six exact earned original divine-art routes. Visuals consume accepted
## receipts only; never a forged cast, borrowed creature, dormant intone,
## old-status refresh, undefined action, unbound atlas or extra calculation.
const C=preload("res://game/pet_batch_art_contract.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Role=preload("res://game/role_creation.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const NAMES={"6101365":"花剑之舞","6101361":"翻江倒海","6101354":"狂扫八方","6101359":"坚不可摧","6101380":"琼浆玉露","6101358":"鬼迷心窍"}
class SnapshotContext extends RefCounted:
	var units:Dictionary={}

static func same_proof(e:Dictionary,p:Dictionary,attempt:=false)->bool:
	for k in p:
		if attempt and k in ["rank","percent"]:continue
		if e.get(k)!=p[k]:return false
	return true
static func plan(snap:Dictionary,appearances:Dictionary,events:Array,start:int,route:Dictionary)->Dictionary:
	if start<0 or start>=events.size() or not events[start] is Dictionary:return {}
	var c:Dictionary=events[start];var id=str(c.get("skill",""));var who=str(c.get("actor",""));var n=c.get("rank")
	if c.get("kind")!="cast" or not id in C.IDS or not Role._exact_int(n,1,9) or not Ranks.exact_route(C.route(id),route) or not c.get("source_route") is Dictionary or not Ranks.exact_route(route,c.source_route):return {}
	var ctx=SnapshotContext.new()
	for u in snap.get("units",[]):
		if not u is Dictionary or ctx.units.has(u.get("id")):return {}
		ctx.units[u.id]=u
	var owner:Dictionary=ctx.units.get(who,{})
	var row=owner.get(C.KEY,{})
	var target=str(c.get("target",""))
	if not row is Dictionary or not Batch.stamp_ok(owner,row) or row.get("id")!=id or row.get("rank")!=n or owner.get("hp",0)<=0 or not ctx.units.has(target):return {}
	if appearances.get(who)!=owner.get("source_appearance") or appearances.get(target)!=ctx.units[target].get("source_appearance") or not same_proof(c,Batch.provenance(owner,ctx.units[target],row)):return {}
	if c.get("policy")!=row.policy or c.get("mp_before")!=owner.get("mp") or c.get("mp_cost")!=row.cost or c.get("amount")!=row.cost or c.get("mp_after")!=int(owner.mp)-int(row.cost) or int(c.get("mp_after",-1))<0 or c.get("source_visual_beats")!=1:return {}
	var picked=Batch.chosen(ctx,owner,target,row)
	if picked.is_empty() or c.get("batch_targets")!=picked or c.get("target_count")!=picked.size():return {}
	var hits=[];var results=[];var seen={};var last=-1;var shared=-1
	for j in range(start+1,events.size()):
		if not events[j] is Dictionary:return {}
		var q:Dictionary=events[j];var kind=str(q.get("kind",""));var dst=str(q.get("target",""))
		if kind=="cast":break
		# Other true events (e.g. diversion, counter or revival) are not
		# proof of a new contact by this skill.
		if q.get("art_scope")!="owned_divine_batch":continue
		if q.get("skill")!=id and q.get("incoming_skill")!=id:continue
		if q.get("actor")!=who or dst not in picked or not ctx.units.has(dst) or appearances.get(dst)!=ctx.units[dst].get("source_appearance"):return {}
		var victim:Dictionary=ctx.units[dst];var proof=Batch.provenance(owner,victim,row)
		if not same_proof(q,proof,id in [C.SHIELD,C.WOUND] and kind in ["buff","debuff"]):return {}
		var i=picked.find(dst)
		if kind=="defeat" and id in C.DIRECT:
			if not seen.has(dst) or seen[dst]!="damage" or i!=last or q.get("amount")!=0:return {}
			seen[dst]="defeat";continue
		if seen.has(dst) or i<=last:return {}
		var actual=false;var text=""
		if id in C.DIRECT:
			if kind not in ["damage","evade"] or (kind=="evade" and q.get("incoming_skill")!=id):return {}
			var raw=q.get("normal_hit_baseline");var hp=q.get("hp_before");var amount=q.get("amount")
			if not Role._exact_int(raw,1,1000000000) or not Role._exact_int(hp,1,int(victim.get("max_hp",0))) or not Role._exact_int(amount,0,int(hp)):return {}
			var request=maxi(1,roundi(float(raw)*int(row.percent)*.01) if row.policy.rounding=="nearest" else floori(float(raw)*int(row.percent)*.01))
			if q.get("requested_damage")!=request or (kind=="evade" and amount!=0):return {}
			actual=kind=="damage" and int(amount)>0;text=("−%d"%int(amount)) if actual else "闪避" if kind=="evade" else "伤害 0"
		elif id==C.CLEANSE:
			if not Role._exact_int(q.get("roll"),1,100) or q.get("chance_pct")!=row.percent or q.get("success")!=(int(q.roll)<=int(row.percent)):return {}
			if row.policy.cleanse_chance=="shared":
				if shared<0:shared=int(q.roll)
				elif shared!=q.roll:return {}
			if q.success:
				if kind!="cleanse":return {}
				var copy=victim.duplicate(true);var removed=Recovery.cleanse(copy,true)
				if q.get("removed")!=removed or q.get("amount")!=removed.size():return {}
				actual=not removed.is_empty();text="解除 %d 项"%removed.size() if actual else "无不良状态"
			else:
				if kind!="resist" or q.get("amount")!=0:return {}
				text="概率未中"
		else:
			if id==C.WOUND and kind=="resist":
				if q.get("amount")!=0 or int(q.get("combined_resist_pct",0))<=0:return {}
				text="抵抗"
			else:
				if kind!=("buff" if id==C.SHIELD else "debuff") or q.get("attempt_rank")!=n:return {}
				var old=E.state(victim,id);var refresh=old.is_empty() or row.policy.refresh=="replace" or int(old.percent)<int(row.percent)
				var state={"rank":n,"percent":row.percent,"turns":2,"source":C.identity(owner)} if refresh else old
				if q.get("refreshed")!=refresh or q.get("rank")!=state.rank or q.get("percent")!=state.percent or q.get("amount")!=state.turns or q.get("status_source")!=state.source or q.get("source_status_group")!=C.status_group(id) or q.get("source_event_group")!="NULL" or q.get("stat")!=("received_damage_reduction" if id==C.SHIELD else "received_healing_reduction"):return {}
				actual=refresh;text=("%s%d%% / %d回合"%["减伤" if id==C.SHIELD else "减疗",int(state.percent),int(state.turns)]) if refresh else "保留旧状态"
		seen[dst]=kind;last=i
		results.append({"target":dst,"text":text,"contact":actual,"damage":id in C.DIRECT and actual})
		if actual:hits.append(dst)
	# Guardian diversion or caster defeat may end a direct attack early. No
	# receipt for a selected target is ever promoted into a synthetic contact.
	if id not in C.DIRECT and results.size()!=picked.size():return {}
	return {"id":id,"actor":who,"rank":int(n),"target":target,"selected":picked,"results":results,"hits":hits,"motion":int(route.actions.uAtkAction),"target_motion":int(route.actions.uHitAction),"hit_at":float(route.actions.uAtkDelay)*.001,"route":route}

static func active_refs(route:Dictionary)->Array:
	var out=[]
	var gates={"intone":"bHasIntone","attack":"bHasAtk","hit":"bHasHit","back":"bHasBack"}
	for ref in route.get("groups",[]):
		if gates.has(ref.get("phase")) and route.get("actions",{}).get(gates[ref.phase])=="1":out.append(ref)
	return out
static func real_body(a,who:String)->bool:
	return a.actors.has(who) and a.loaded.get(who,false) and a.actors[who].unit_id==a.actor_sources.get(who) and not a.starter_faces.has(who) and not a.hunt_faces.has(who)
static func group_proof(a,ref:Dictionary)->Dictionary:
	return a.sk_fx.pet_direct_media.check_child(str(ref.name),a.sk_fx.groups)
static func missing_note(a,ref:Dictionary)->String:
	var name_=str(ref.name);var g=a.sk_fx.groups.get(name_,{});var kind=str(g.get("status",""))
	if name_=="windfire":return "原组同名父路径未决 "+name_
	match kind:
		"source_group_missing":return "缺原组 "+name_
		"no_renderable_material":return "有原C3、缺精确材质 "+name_
		"source_texture_only_no_c3":return "有原贴图、缺原C3 "+name_
		"source_directory_ambiguous","unsupported_or_bad_data":return "原组未能安全解码 "+name_
		"ready","partial":return "原源/图集校验未过 "+name_
	return "原组尚未准备 "+name_
static func status_ref(a,u:Dictionary,id:String,source_route:Variant=null)->Dictionary:
	var st=E.state(u,id);var who=str(u.get("id",""))
	if st.is_empty() or int(u.get("hp",0))<=0 or not real_body(a,who) or a.actor_sources.get(who)!=u.get("source_appearance"):return {}
	var route:Dictionary=source_route if source_route is Dictionary else a.sk_fx.describe(id,int(st.rank))
	if not Ranks.exact_route(C.route(id),route):return {}
	var status=C.status_group(id)
	if status=="NULL":return {}
	var ref={"name":status.to_lower(),"field":"SkillStatus.strStatusEffect","anchor":"target"}
	return ref if group_proof(a,ref).get("ok",false) else {}
static func state_key(a,who:String,group:String)->String:
	return who+":"+group.to_lower()+":"+str(a._seat_generation.get(who,0))
static func present(a,events:Array,start:int)->void:
	var cast:Dictionary=events[start];var id=str(cast.get("skill",""));var n=int(cast.get("rank",0));var route=a.sk_fx.describe(id,n)
	var p=plan(a.source_state,a.actor_sources,events,start,route)
	if p.is_empty():a.toast=str(NAMES.get(id,"神技"))+" · 原阶/本宠/实际结算未核，不播";a.title_time=1.5;return
	render_plan(a,p,str(NAMES[id]))

# Shared by both cohorts. A plan has only accepted actual contacts. Numeric
# multi-strikes do not turn into duplicate original target or screen layers.
static func render_plan(a,p:Dictionary,label:String)->void:
	var id:String=p.id;var route:Dictionary=p.route
	var who:String=p.actor;var notes:Array=[]
	notes.append_array(p.get("notes",[]))
	var own=real_body(a,who)
	if not own:notes.append("缺原身体，仅实际数值")
	else:
		a.flags[who].last_order=int(a.flags[who].get("last_order",0))+1
		if not a._secondary_motion(who,[{"at":0.,"code":p.motion}],int(a.flags[who].last_order)).is_empty():notes.append("缺自身%d动作"%p.motion)
	var native_hits=[]
	for dst in p.hits:
		if real_body(a,dst):
			if not dst in native_hits:native_hits.append(dst)
		else:notes.append("受术者缺原身体")
	for ref in active_refs(route):
		var proof=group_proof(a,ref)
		if not proof.get("ok",false):notes.append(missing_note(a,ref));continue
		if a.sk_fx.groups[ref.name].get("status")=="partial":notes.append("原组部分 "+str(ref.name))
		if not own:continue
		if ref.phase=="attack" and ref.anchor=="caster":
			a.sk_fx._push_layer(id,ref,a._chest(who))
		elif ref.phase=="hit" and not native_hits.is_empty():
			if a._present_build and a.sk_fx._material_texture(str(ref.name))!=null:
				a._present_media=true
				a._present_motion_span=maxf(a._present_motion_span,p.hit_at+clampf(float(a.sk_fx.groups[ref.name].get("duration",0.)),0.,20.))
			if ref.anchor=="target":
				for dst in native_hits:
					a._after(p.hit_at,func():a.sk_fx._push_layer(id,ref,a._chest(dst)),[who,dst])
			elif ref.anchor=="screen":
				var screen_pos=a.sk_fx.get_global_transform_with_canvas().affine_inverse()*a.sk_fx.get_viewport_rect().get_center()
				a._after(p.hit_at,func():a.sk_fx._push_layer(id,ref,screen_pos),[who]+native_hits)
	# SkillStatus.strAddEffect is an independent one-shot, never an extra
	# damage packet or persistent animation. Only an actual refreshed state
	# names a receiving body and enters this list.
	for row in p.get("extra_hit_refs",[]):
		var ref:Dictionary=row.ref;var proof=group_proof(a,ref)
		if not proof.get("ok",false):notes.append("新增："+missing_note(a,ref));continue
		if a.sk_fx.groups[ref.name].get("status")=="partial":notes.append("新增原组部分 "+str(ref.name))
		if not own:continue
		for dst in row.targets:
			if not real_body(a,dst):continue
			if a._present_build and a.sk_fx._material_texture(str(ref.name))!=null:
				a._present_media=true
				a._present_motion_span=maxf(a._present_motion_span,p.hit_at+clampf(float(a.sk_fx.groups[ref.name].get("duration",0.)),0.,20.))
			a._after(p.hit_at,func():a.sk_fx._push_layer(id,ref,a._chest(dst)),[who,dst])
	var posed={}
	# A genuinely applied persistent group should start no earlier than the
	# actual source impact, while an older already-active layer may remain.
	for row in p.get("state_activations",[]):
		var dst:String=row.target;var group:String=row.group
		if group=="NULL" or not real_body(a,dst) or not group_proof(a,{"name":group.to_lower()}).get("ok",false):continue
		var key=state_key(a,dst,group);a.control_serial+=1;var serial:int=a.control_serial;a.control_pending[key]=serial
		a._after(maxf(.01,p.hit_at),func():
			if a.control_pending.get(key)==serial:
				a.control_pending.erase(key);a._sync_control_layers(),[dst])
	for result in p.results:
		var dst:String=result.target
		if not a.actors.has(dst):continue
		var impact=own and result.damage and p.target_motion>0 and not posed.has(dst) and real_body(a,dst) and a.actors[dst].has_source_action(p.target_motion)
		if impact:posed[dst]=true
		elif own and result.damage and p.target_motion>0 and not posed.has(dst):notes.append("缺目标自身%d动作"%p.target_motion)
		a._after(maxf(p.hit_at,.01),func():
			if impact and not a.flags[dst].has("ko"):a._source_cast(dst,p.target_motion)
			a._pop(dst,result.text,Color("#ffde59") if result.damage else Color("#ded0ff"),float(result.get("offset",0.))),[who,dst])
	var state_group=C.status_group(id)
	if state_group!="NULL" and not group_proof(a,{"name":state_group.to_lower()}).get("ok",false):notes.append("持续："+missing_note(a,{"name":state_group.to_lower()}))
	var unique=[]
	for note in notes:
		if not note in unique:unique.append(note)
	a.toast=label+" %d阶"%p.rank+(" · "+" / ".join(unique) if not unique.is_empty() else " · 原阶段媒体")
	a.title_time=1.5
