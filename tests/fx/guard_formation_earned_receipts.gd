extends SceneTree
## Read-only replay of genuinely earned array activation receipts, not a new
## simulated fight, edited profile, substitute pet, or invented original layout.
const F=preload("res://fx/guard_formation_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
const Arena=preload("res://app/arena.gd")
var n=0;var errors=[];var facts={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("GUARD_FORMATION_EARNED_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=4:quit(2);return
	var f=FileAccess.open(a[2],FileAccess.READ)
	if not f or f.get_length()>33554432 or FileAccess.get_sha256(a[2])!=a[3]:quit(2);return
	var records=JSON.parse_string(f.get_as_text())
	if not records is Array or records.is_empty() or records.size()>32:quit(2);return
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual external source and cache")
	Native.install(fx,a[0],F.NAMES);var arrays=S.direct_array_refs(a[0]);var g=fx.groups.get("lineupchange",{})
	ck(g.get("status")=="ready" and int(g.get("sourceFrames",0))==61 and g.get("missing",[]).is_empty() and g.get("extra",{}).get("inferMaterialLayers",[]).is_empty() and fx._material_texture("lineupchange")!=null,"actual exact original C3 and atlas decoded")
	var arena_checked={}
	for row in records:
		if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"invalid actual receipt");continue
		var snap=row.snapshot;var events=row.events;var looks={};var ci=-1
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		for i in events.size():
			if events[i].get("kind")=="cast" and F.NAMES.has(str(events[i].get("skill",""))):
				ck(ci<0,"one actual formation cast");ci=i
		if ci<0:ck(false,"no formation cast");continue
		var c=events[ci];var id=str(c.skill);var grade=Native.rank(c);var key=id+":"+str(grade);var exact=fx.describe(id,grade);var p=F.plan(snap,looks,events,ci)
		ck(F.original(id,grade,exact) and Ranks.exact_route(c.get("source_route",{}),exact) and F.match_array_groups(c,arrays.get(key,[])),"actual precise rank/source/lifecycle references "+key)
		ck(F.office_valid(snap,c) and F.cast_valid(snap,looks,c),"true guard identity/stars/source MP "+key)
		ck(not p.is_empty(),"actual live formation receipts "+key)
		if p.is_empty():continue
		var applied=events.slice(ci+1).filter(func(e):return e.get("kind")=="buff" and e.get("skill")==id)
		ck(applied.size()==c.target_count and p.labels.size()==applied.size() and p.motions==[{"at":0.,"code":901}] and p.pulses==[{"contacts":[]}],"actual allies one state each/no fake hit")
		ck(not events.any(func(e):return e.get("skill")==id and e.get("kind") in ["damage","defeat"]),"no additional HP damage")
		var cues=[];var cb=func(s,phase,code):
			if s==id:cues.append([phase,code])
		fx.retire_turn_fx();fx.action_cue.connect(cb)
		var before=[fx.issued_fx,fx.issued_sounds];var caster=Vector2(440,240)
		ck(fx.play_skill(id,caster,Vector2(40,50),grade,p.pulses),"actual recorded eligible activation "+key)
		ck(cues==[["intone",901],["attack",0]] and fx.issued_fx==before[0]+1 and fx.active.size()==1 and fx.active[0].source_group=="lineupchange" and fx.active[0].pos==caster and fx.active[0].anchor_kind=="caster","one original activation and no target hits")
		var missing=fx.missing_audio_refs(id,grade)
		ck((missing==[F.SOUND[id]] and fx.issued_sounds==before[1]) or (missing.is_empty() and fx.issued_sounds==before[1]+1 and fx.audio.last_ref.to_lower()==F.SOUND[id]),"only its own original audio, absent remains silent")
		fx._process(.55)
		ck(fx.active.size()==1 and fx.active[0].time>.5 and cues.size()==2,"real group animates, no additional pulses")
		fx.action_cue.disconnect(cb)
		var source_slot=F.selected(snap,looks,c).hero1
		ck(int(source_slot.mp)==int(c.mp_before) and int(c.mp_before)-int(c.mp_after)==int(c.mp_cost),"actual owner pre/post MP receipt")
		ck(not facts.has(key),"one independently provided actual end grade")
		facts[key]={"actual_targets":applied.map(func(e):return e.target),"actual_star":c.office_stars,"mp_cost":c.mp_cost,"source_appearance":c.source_body,"actual_percent":applied.map(func(e):return [e.out_pct,e.in_pct,e.speed_pct]),"actual_replaced_formation":applied.map(func(e):return e.previous_id),"actual_first_turn_remaining":c.get("first_turn_remaining",[]),"native_cues":cues,"sound_requested":fx.issued_sounds-before[1],"lifecycle_refs":arrays[key],"actual_source_frame_count":g.sourceFrames}
		# A representative receipt also passes the real Arena dispatcher, at
		# the actual local caster position. No new gameplay or framebuffer
		# evidence is asserted in headless mode.
		if not arena_checked.has(grade):
			var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
			ck(ar.actor_sources.get(c.actor)==c.source_body,"actual Arena owner body")
			var arena_cues=[];var act_cb=func(s,phase,code):
				if s==id:arena_cues.append([phase,code])
			ar.sk_fx.action_cue.connect(act_cb);var old=[ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds]
			var cfg=preload("res://fx/turn_presentation_policy.gd").settings(false)
			var r=ar.present_turn(events,cfg)
			var displayed=ar.sk_fx.active.filter(func(q):return q.get("skill_id")==id)
			ck(r.get("ok",false) and r.get("usable_media",false) and float(r.get("raw_span",0.))>0. and arena_cues==[["intone",901],["attack",0]] and ar.sk_fx.issued_fx==old[0]+1 and displayed.size()==1 and displayed[0].source_group=="lineupchange" and displayed[0].pos.is_equal_approx(ar._chest(c.actor)),"real Arena dispatcher: actual caster position one original group")
			ck(ar.tips.filter(func(q):return str(q.get("text","")).contains(F.NAMES[id]) and str(q.get("text","")).contains("本机")).size()==applied.size(),"actual Arena state labels, no per-ally hit visualization")
			facts[key]["arena_dispatch_checked"]=true
			facts[key]["arena_local_caster_xy"]=[ar._chest(c.actor).x,ar._chest(c.actor).y]
			facts[key]["arena_original_owner_visible"]=ar.loaded.get(c.actor,false)
			ar.sk_fx.action_cue.disconnect(act_cb);ar.free();arena_checked[grade]=true
	ck(not facts.is_empty() and facts.size()==records.size() and not arena_checked.is_empty(),"all supplied independently earned action receipts verified")
	fx.retire_turn_fx();fx.audio.shutdown();fx.free()
	print("GUARD_FORMATION_EARNED_RECEIPTS ",JSON.stringify({"checks":n,"errors":errors,"facts":facts,"scope":"genuinely earned action receipts, actual original activation atlas, representative actual Arena dispatch; no repeated fight or claimed original layout/lifecycle"}))
	quit(0 if errors.is_empty() else 1)
