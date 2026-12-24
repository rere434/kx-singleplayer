extends SceneTree
## Read-only original media validation of genuine paid action receipts.
## Neither edits nor regenerates gameplay or the actual archive.
const P=preload("res://fx/immortal_tiger_rainbow_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const Ranks=preload("res://game/martial_ranks.gd")
const S=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const Arena=preload("res://app/arena.gd")
var n=0;var errors=[];var facts={};var ticks=[];var arena_casts={};var arena_tick=false
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_DAMAGE_EARNED_FAIL ",msg)
func _initialize():run.call_deferred()
func point(id:String)->Vector2:return Vector2(50+float(id.to_utf8_buffer()[id.length()-1]),70)
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=4:quit(2);return
	var f=FileAccess.open(a[2],FileAccess.READ)
	if not f or f.get_length()>33554432 or FileAccess.get_sha256(a[2])!=a[3]:quit(2);return
	var records=JSON.parse_string(f.get_as_text())
	if not records is Array or records.is_empty() or records.size()>64:quit(2);return
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual source/cache")
	Native.install(fx,a[0],P.NAMES);var graded=S.graded_status_refs(a[0])
	for row in records:
		if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"actual receipt shape");continue
		var snap=row.snapshot;var events=row.events;var looks={};var found=false
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		for i in events.size():
			var e=events[i]
			var id=str(e.get("skill",""));var k=str(e.get("kind",""));var grade=Native.rank(e)
			if id==P.TIGER and k=="damage" and e.get("phase")=="tick":
				found=true
				ck(P.tick_valid(snap,looks,e),"true prior state/owner/body/grade and actual HP basis")
				ck(graded.get(id+":"+str(grade),{}).get("null_state",false) and not graded.get(id+":"+str(grade),{}).has("event"),"actual original periodic NULL group")
				ticks.append({"rank":grade,"loss":int(e.amount),"source_body":e.source_body,"target_body":e.target_body,"raw_requested":int(e.raw_max_hp_damage),"basis":int(e.max_hp_basis),"state_remaining":int(e.turns)})
				if not arena_tick:
					var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
					var native_cues=[];ar.sk_fx.action_cue.connect(func(s,phase,code):
						if s==id:native_cues.append([phase,code]))
					var old=[ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds]
					var cfg=preload("res://fx/turn_presentation_policy.gd").settings(false)
					var rec=ar.present_turn(events,cfg)
					ar.present_gate.step(maxf(1.2,float(rec.get("hold",0.))+.01))
					ck(rec.get("ok",false) and native_cues.is_empty() and ar.sk_fx.active.filter(func(q):return q.get("skill_id")==id).is_empty() and ar.sk_fx.issued_fx==old[0],"actual Arena tick has no replayed cast/hit/media")
					ck(ar.tips.any(func(q):return q.get("id")==e.target and q.get("text")=="星煞内伤 −%d"%int(e.amount)),"actual periodic HP loss only, true target label")
					ar.free();arena_tick=true
				continue
			if not P.NAMES.has(id) or k!="cast":continue
			found=true;var key=id+":"+str(grade);var ray=id==P.RAINBOW
			var exact=fx.describe(id,grade);var p=P.plan(snap,looks,events,i,point,point)
			ck(P.original(id,grade,exact) and Ranks.exact_route(e.source_route,exact),"actual native exact grade "+key)
			ck(P.cast_valid(snap,looks,e) and not p.is_empty(),"actual paid owner/body/MP GP mode and real outcomes "+key)
			if p.is_empty():continue
			var actual=events.slice(i+1).filter(func(v):return v.get("active_skill")==id and v.get("kind")=="damage" and v.get("phase")=="initial")
			var contacts=[]
			for pulse in p.pulses:
				for contact in pulse.contacts:contacts.append(contact.id)
			ck(contacts==actual.map(func(v):return v.target) and p.pulses.size()==(3 if ray else 1),"one true contact per actual unique initial damage; unused/evades no fake hit")
			var popups=p.labels.values()
			ck(popups.filter(func(v):return str(v).begins_with("−")).size()==actual.size(),"one true initial HP number per actual damage")
			for j in range(i+1,events.size()):
				if events[j].get("kind")=="god_power_gain":ck(not P.gain_label(snap,looks,events,j).is_empty(),"true post-cost GP award")
			fx.retire_turn_fx();var cues=[];var cb=func(s,phase,code):
				if s==id:cues.append([phase,code])
			fx.action_cue.connect(cb);var before=[fx.issued_fx,fx.issued_sounds]
			fx.play_skill(id,point(e.actor),point(e.target),grade,p.pulses)
			if not ray:
				ck(cues==[["attack",607]],"original 607 only from actual cast");fx._process(.99);ck(cues.size()==1,"original hit not early");fx._process(.02)
				ck(cues==([["attack",607],["hit",320]] if contacts.size()==1 else [["attack",607]]) and fx.issued_fx==before[0] and fx.issued_sounds==before[1],"white tiger one own source hit if true contact, original image/audio NULL")
			else:
				ck(cues.slice(0,2)==[["intone",901],["attack",751]],"original rainbow source motions")
				fx._process(.151);fx._process(.151)
				ck(cues.count(["hit",320])==contacts.size(),"rainbow exact native hit count equals actual independent HP contacts")
				var miss=fx.missing_audio_refs(id,grade)
				ck((miss==[P.SOUND] and fx.issued_sounds==before[1]) or (miss.is_empty() and fx.issued_sounds==before[1]+1 and fx.audio.last_ref.to_lower()==P.SOUND),"only original proper sound or silence")
			fx.action_cue.disconnect(cb)
			facts[key]={"actual_targets":actual.map(func(v):return v.target),"actual_damage":actual.map(func(v):return int(v.amount)),"actual_mp":e.amount,"actual_gp":e.gp_cost,"native_cues":cues,"sound_requests":fx.issued_sounds-before[1],"active_skill":id,"source_mode":e.source_mode}
			if not arena_casts.has(key):
				var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
				var arena_cues=[];var cb2=func(s,phase,code):
					if s==id:arena_cues.append([phase,code])
				ar.sk_fx.action_cue.connect(cb2)
				var cfg=preload("res://fx/turn_presentation_policy.gd").settings(false)
				var rec=ar.present_turn(events,cfg);ar.sk_fx._process(1.02);ar.present_gate.step(maxf(1.2,float(rec.get("hold",0.))+.01))
				ck(rec.get("ok",false) and ar.actor_sources.get(e.actor)==e.source_body and arena_cues==cues and not ar.toast.contains("未核，不播放"),"actual production Arena exact source dispatch and same body "+key)
				ck(ar.tips.filter(func(q):return str(q.get("text","")).begins_with("−")).size()==actual.size(),"actual Arena display no repeated damage number")
				facts[key]["arena_dispatch"]=true
				facts[key]["actual_owner_visible"]=ar.loaded.get(e.actor,false)
				if not ray:facts[key]["actual_owner_607_available"]=ar.loaded.get(e.actor,false) and ar.actors[e.actor].has_source_action(607)
				ar.sk_fx.action_cue.disconnect(cb2);ar.free();arena_casts[key]=true
		ck(found,"direct or periodic actual new skill in every provided receipt")
	ck(not facts.is_empty(),"real cast provided")
	fx.retire_turn_fx();fx.audio.shutdown();fx.free()
	print("IMMORTAL_DAMAGE_EARNED_RECEIPTS ",JSON.stringify({"checks":n,"errors":errors,"casts":facts,"ticks":ticks,"scope":"actual legally paid action receipts and true Arena presentation; no repeated game or edited profile"}))
	quit(0 if errors.is_empty() else 1)
