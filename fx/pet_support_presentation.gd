extends RefCounted
## Seven exact owned support arts, on real target/state/MP receipts. No HP
## contact, no invented target pose/visual burst, no guessed camera drive.
## Existing same-ID legacy actions do NOT enter this owned presentation.
const C=preload("res://game/pet_batch_art_contract.gd")
const Batch=preload("res://game/pet_batch_arts.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Aid=preload("res://game/pet_batch_support.gd")
const Dispel=preload("res://game/pet_batch_dispel.gd")
const Base=preload("res://fx/pet_batch_presentation.gd")
const Role=preload("res://game/role_creation.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const Reader=preload("res://world/source_reader.gd")
const NAMES={"6101349":"灵魂净化","6101352":"佛光普照","6101369":"神之庇护","6101372":"锐不可挡","6101353":"凝神静心","6101382":"天罡秘诀","6101384":"法力削弱"}
static func owns_event(events:Array,i:int)->bool:
	if i<0 or i>=events.size() or not events[i] is Dictionary:return false
	var e:Dictionary=events[i];var id=str(e.get("skill",""))
	if not NAMES.has(id):return false
	if e.get("art_scope")=="owned_divine_batch":return true
	if e.get("kind")=="cast":return false
	for j in range(i-1,-1,-1):
		var cast=events[j]
		if cast is Dictionary and cast.get("kind")=="cast":
			return cast.get("skill")==id and cast.get("art_scope")=="owned_divine_batch" and cast.get("actor")==e.get("actor")
	return false
static func monster_catalog(root_path:String)->Dictionary:
	# Same exact original positive source-table keys as PetArts, not a look
	# or name-based heuristic. Unique original MonsterType record IDs only.
	var r=Reader.new();r.open(root_path)
	if r._bytes("version.dat",4096).get_string_from_ascii().strip_edges()!="5670":return {}
	var raw=r._bytes("ini/monstertype.ini",4*1024*1024)
	if raw.is_empty() or raw.has(0):return {}
	var seen={};var records={}
	for l in raw.get_string_from_ascii().split("\n",false):
		var a=l.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=7 or not a[0].is_valid_int() or not a[2].is_valid_int() or int(a[2])<=0:continue
		if seen.has(a[0]):records.erase(a[0])
		else:records[a[0]]=a[2]
		seen[a[0]]=true
	var types={}
	for sid in records.values():types[sid]=true
	return {"ok":not types.is_empty(),"types":types}
static func actual_monster(v:Dictionary,types:Dictionary)->bool:
	var sid=str(v.get("source_type",""))
	return v.get("side")=="enemy" and v.get("original_monster_target",false)==true and v.get("original_monster_type","")==sid and sid!="" and str(v.get("source_pet_id",""))=="" and types.has(sid)
static func route_for(a,id:String,rank_:int)->Dictionary:
	# Do not write these new owned routes back into the old fallback cache.
	if not a.pet_support_routes_read:
		a.pet_support_routes=Native.routes_from_source(a._appearance_root,NAMES)
		a.pet_support_routes_read=true
	return a.pet_support_routes.get(id+":"+str(rank_),{})
static func plan(snap:Dictionary,appearances:Dictionary,events:Array,start:int,route:Dictionary,monster_proof:Dictionary={})->Dictionary:
	if start<0 or start>=events.size() or not events[start] is Dictionary:return {}
	var c:Dictionary=events[start];var id=str(c.get("skill",""));var who=str(c.get("actor",""));var n=c.get("rank")
	if c.get("kind")!="cast" or not C.SUPPORT.has(id) or not Role._exact_int(n,1,9) or not c.get("source_route") is Dictionary or not Ranks.exact_route(C.route(id),route) or not Ranks.exact_route(route,c.source_route):return {}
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
	if c.get("effective_target_cap")!=C.target_cap(row,row.policy) or c.get("source_status_group")!=row.source_status_group or c.get("source_event_group")!="NULL" or c.get("source_status_turns")!=C.source_duration(id,int(n)):return {}
	var expected=Batch.chosen(ctx,owner,target,row)
	if expected.is_empty() or c.get("batch_targets")!=expected or c.get("support_targets")!=expected or c.get("target_count")!=expected.size():return {}
	if id==C.PURIFY:
		if monster_proof.get("ok")!=true or not monster_proof.get("types") is Dictionary:return {}
		if c.get("source_mode")!=row.policy.purify_mode or c.get("guide_targets")!=row.guide_targets or c.get("client_targets")!=row.targets or c.get("monster_pct")!=row.monster_pct or c.get("chance_mode")!=row.policy.purify_chance:return {}
	elif id==C.MANA_DRAIN:
		if c.get("source_mode")!=row.policy.mana_drain_mode or c.get("guide_mp_amount")!=row.guide_mp_amount or c.get("source_mp_amount")!=row.source_mp_amount or c.get("effective_mp_amount")!=C.mana_amount(row,row.policy):return {}
	elif id==C.MANA_RESTORE:
		if c.get("source_camera")!=row.source_camera or c.get("effective_mp_amount")!=row.percent or c.get("exclude_caster")!=true or who in expected:return {}
	var received=[];var hits=[];var results=[];var activations=[];var shared=-1
	for i in range(start+1,events.size()):
		if not events[i] is Dictionary:return {}
		var q:Dictionary=events[i];var kind=str(q.get("kind",""));var dst=str(q.get("target",""))
		if kind=="cast":break
		if q.get("art_scope")!="owned_divine_batch" or q.get("skill")!=id:continue
		if q.get("actor")!=who or dst not in expected or dst in received or not ctx.units.has(dst) or appearances.get(dst)!=ctx.units[dst].get("source_appearance"):return {}
		var victim:Dictionary=ctx.units[dst];var proof=Batch.provenance(owner,victim,row)
		if not Base.same_proof(q,proof,id in C.BOOST and kind=="buff"):return {}
		var changed=false;var label=""
		if id==C.PURIFY:
			var mob=actual_monster(victim,monster_proof.types)
			var chance=int(row.monster_pct if mob else row.percent)
			if q.get("target_is_original_monster")!=mob or q.get("original_monster_type")!=(str(victim.source_type) if mob else "") or q.get("chance_pct")!=chance or q.get("source_mode")!=row.policy.purify_mode or not Role._exact_int(q.get("roll"),1,100) or q.get("success")!=(int(q.roll)<=chance):return {}
			if row.policy.purify_chance=="shared":
				if shared<0:shared=int(q.roll)
				elif shared!=q.roll:return {}
			var available=Dispel.removable(victim);var copy=victim.duplicate(true)
			var removed=Dispel.remove_known(copy) if q.success else []
			if kind!=("dispel" if q.success else "resist") or q.get("amount")!=removed.size() or q.get("available_positive")!=available or q.get("removed")!=removed:return {}
			changed=not removed.is_empty();label="驱散 %d 项"%removed.size() if changed else "无可驱散增益" if q.success else "概率未中"
		elif id in [C.MANA_RESTORE,C.MANA_DRAIN]:
			var gain=id==C.MANA_RESTORE;var before=int(victim.mp);var maximum=int(victim.max_mp);var nominal=C.mana_amount(row,row.policy)
			if gain and dst==who:return {}
			var actual=clampi(nominal,0,maxi(0,maximum-before) if gain else before)
			var after=before+actual if gain else before-actual
			if kind!=("restore_mp" if gain else "drain_mp") or q.get("amount")!=actual or q.get("before_mp")!=before or q.get("after_mp")!=after or q.get("max_mp")!=maximum or q.get("requested_mp_amount")!=nominal or q.get("source_mode")!=("source_agree" if gain else row.policy.mana_drain_mode) or q.get("source_status_turns")!=0 or q.get("source_status_group")!="NULL" or q.get("source_event_group")!="NULL":return {}
			changed=actual>0;label=("法力 +%d"%actual if gain else "法力 −%d"%actual) if changed else "法力已满" if gain else "法力为0"
		else:
			if id not in C.BOOST or kind!="buff" or q.get("attempt_rank")!=n:return {}
			var old=E.state(victim,id);var refresh=old.is_empty() or row.policy.refresh=="replace" or int(row.percent)>int(old.percent)
			var state={"rank":n,"percent":row.percent,"turns":2,"source":C.identity(owner)} if refresh else old
			if q.get("rank")!=state.rank or q.get("percent")!=state.percent or q.get("amount")!=state.turns or q.get("refreshed")!=refresh or q.get("stat")!=Aid.stat(id) or q.get("status_source")!=state.source or q.get("source_status_group")!=C.status_group(id) or q.get("source_event_group")!="NULL":return {}
			changed=refresh;var title={C.HEAL_BOOST:"受疗",C.DEF_BOOST:"防御",C.CRIT_BOOST:"暴击概率",C.DAMAGE_BOOST:"直伤"}.get(id,"增益")
			label=("%s +%d%s / %d回合"%[title,int(state.percent),"百分点" if id==C.CRIT_BOOST else "%",int(state.turns)]) if refresh else "保留旧增益"
			if refresh:activations.append({"target":dst,"group":C.status_group(id)})
		received.append(dst)
		if changed:hits.append(dst)
		results.append({"target":dst,"text":label,"contact":changed,"damage":false})
	if received!=expected:return {}
	var notes=[]
	if id==C.MANA_RESTORE:notes.append("原镜头候选不自动驱动")
	return {"id":id,"actor":who,"rank":int(n),"target":target,"selected":expected,"results":results,"hits":hits,"motion":int(route.actions.uAtkAction),"target_motion":0,"hit_at":float(route.actions.uAtkDelay)*.001,"route":route,"state_activations":activations,"notes":notes}
static func status_ref(a,u:Dictionary,id:String)->Dictionary:
	var s=E.state(u,id)
	if s.is_empty():return {}
	return Base.status_ref(a,u,id,route_for(a,id,int(s.rank)))
static func present(a,events:Array,start:int)->void:
	var e:Dictionary=events[start];var id=str(e.get("skill",""));var route=route_for(a,id,int(e.get("rank",0)))
	if id==C.PURIFY and not a.pet_support_monsters_read:
		a.pet_support_monsters=monster_catalog(a._appearance_root);a.pet_support_monsters_read=true
	var p=plan(a.source_state,a.actor_sources,events,start,route,a.pet_support_monsters)
	if p.is_empty():a.toast=str(NAMES.get(id,"神技"))+" · 原阶/实际个体和目标结算未核，不播";a.title_time=1.5;return
	Base.render_plan(a,p,str(NAMES[id]))
