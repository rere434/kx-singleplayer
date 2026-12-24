extends SceneTree
## Read-only check against actual legal paid Tianmo actions. Does not replay
## gameplay, modify a save, generate sound, or infer absent source media.
const D=preload("res://fx/immortal_demon_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const R=preload("res://game/martial_ranks.gd")
const S=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
const Arena=preload("res://app/arena.gd")
var n=0;var errors=[];var facts={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("DEMON_EARNED_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size() not in [4,6]:quit(2);return
	var f=FileAccess.open(a[2],FileAccess.READ)
	if not f or f.get_length()>33554432 or FileAccess.get_sha256(a[2])!=a[3]:quit(2);return
	var data=JSON.parse_string(f.get_as_text())
	var rows=data.values() if data is Dictionary else data if data is Array else []
	if rows.is_empty() or rows.size()>64:quit(2);return
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual source/cache")
	N.install(fx,a[0],D.NAMES);var graded=S.graded_status_refs(a[0])
	for row in rows:
		if not row is Dictionary or not row.get("snapshot") is Dictionary or not row.get("events") is Array:ck(false,"actual receipt shape");continue
		var snap=row.snapshot;var es=row.events;var looks={};var ind=-1
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		for i in es.size():
			if es[i].get("kind")=="cast" and es[i].get("skill")==D.ID:
				ck(ind==-1,"only one actual Tianmo cast in action");ind=i
		if ind<0:continue # Allow same file to contain actual unrelated turn receipts.
		var c=es[ind];var grade=N.rank(c);var key=D.ID+":"+str(grade)+":"+str(c.get("source_mode",""));var route=fx.describe(D.ID,grade)
		ck(D.original(grade,route) and R.exact_route(c.get("source_route",{}),route),"actual exact grade original route "+key)
		ck(D.cast_valid(snap,looks,c),"actual authorized body/gate/mode, exact 200MP and 500GP "+key)
		var p=D.plan(snap,looks,es,ind);ck(not p.is_empty(),"actual single self compound receipt "+key)
		if p.is_empty():continue
		var b=es[p.index];var st=graded.get(D.ID+":"+str(p.state_rank),{})
		ck(st.get("state")=={"name":D.STATE,"field":"strStatusEffect","anchor":"target"} and not st.has("event"),"actual source exact persistent group and periodic NULL")
		ck(p.motions==[{"code":401,"at":0.}] and p.pulses==[{"contacts":[]}],"original own401 only, no 901 or fake self320")
		ck(b.get("source_body")==c.source_body and b.get("target_body")==c.source_body and p.label.contains("攻击+") and p.label.contains("敏捷+"),"actual same individual and two attributes, one label")
		ck(not es.any(func(e):return e.get("skill")==D.ID and e.get("kind") in ["damage","defeat","evade"]),"no fake direct/tick HP effect for self buff")
		for j in range(ind+1,es.size()):
			if es[j].get("kind")=="god_power_gain":ck(not D.gain_label(snap,looks,es,j).is_empty(),"actual GP recovery after real debit")
		fx.retire_turn_fx();var old=[fx.issued_fx,fx.issued_sounds];var cues=[]
		var cb=func(s,ph,code):
			if s==D.ID:cues.append([ph,code])
		fx.action_cue.connect(cb);fx.play_skill(D.ID,Vector2(90,70),Vector2(90,70),grade,p.pulses);fx._process(.2)
		ck(cues==[["attack",401]],"only original 401 source cue")
		var audio_missing=fx.missing_audio_refs(D.ID,grade)
		ck((audio_missing==[D.SOUND] and fx.issued_sounds==old[1]) or (audio_missing.is_empty() and fx.issued_sounds==old[1]+1 and fx.audio.last_ref.to_lower()==D.SOUND),"original belonging WAV once or verified missing/silent")
		ck(fx.active.all(func(q):return q.get("source_group")=="twilightdance_atk" and q.get("anchor_kind")=="caster"),"no other effect or invented hit; original caster group only if present")
		fx.action_cue.disconnect(cb)
		var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
		var ac=[]
		var other=func(s,ph,code):
			if s==D.ID:ac.append([ph,code])
		ar.sk_fx.action_cue.connect(other)
		var cfg=preload("res://fx/turn_presentation_policy.gd").settings(false)
		var rec=ar.present_turn(es,cfg);ar.sk_fx._process(.2);ar.present_gate.step(maxf(1.2,float(rec.get("hold",0.))+.01))
		ck(rec.get("ok",false) and ar.actor_sources.get("hero1")==c.source_body and ac==cues and not ar.toast.contains("未核，不播放"),"actual production Arena native dispatch and same original body "+key)
		ck(ar.tips.filter(func(q):return q.get("id")=="hero1" and q.get("text")==p.label).size()==1,"only one compound actual self status label")
		ck(ar._exact_status_ref(D.ID,int(p.state_rank))==st.state and ar._exact_status_ref(D.ID,int(p.state_rank),true).is_empty(),"actual Arena state source grade, no invented periodic effect")
		ck(not facts.has(key),"single distinct actual rank/source mode result")
		facts[key]={"body":c.source_body,"body_loaded":ar.loaded.get("hero1",false),"own401_available":ar.loaded.get("hero1",false) and ar.actors.hero1.has_source_action(401),"mp_before":c.mp_before,"mp_after":c.mp_after,"gp_before":c.gp_before,"gp_after":c.gp_after,"source_mode":c.source_mode,"stat_fields":b.compound_stats,"atk_before":b.before_atk,"atk_after":b.after_atk,"spd_before":b.before_spd,"spd_after":b.after_spd,"remaining_turns":b.turns,"refreshed":b.refreshed,"source_cues":cues,"original_cast_atlas_present":fx.issued_fx>old[0],"original_state_atlas_prepared":fx.groups.get(D.STATE,{}).has("src"),"original_wav_missing":audio_missing,"original_wav_requests":fx.issued_sounds-old[1]}
		ar.sk_fx.action_cue.disconnect(other);ar.free()
	ck(not facts.is_empty(),"actual legally paid new skill receipts provided")
	if a.size()==6:
		var lf=FileAccess.open(a[4],FileAccess.READ)
		if not lf or lf.get_length()>67108864 or FileAccess.get_sha256(a[4])!=a[5]:quit(2);return
		var life=JSON.parse_string(lf.get_as_text())
		if not life is Array or life.is_empty() or life.size()>128:quit(2);return
		var aged={}
		for q in life:
			if not q is Dictionary or not q.get("snapshot") is Dictionary or not q.get("after") is Dictionary:ck(false,"actual lifetime snapshot shape");continue
			var before=q.snapshot.units.filter(func(u):return u.get("id")=="hero1")
			var after=q.after.units.filter(func(u):return u.get("id")=="hero1")
			if before.size()!=1 or after.size()!=1:ck(false,"one original body throughout life");continue
			var bt=D.state(before[0]);var at=D.state(after[0]);var rank_=int(q.rank)
			ck(not bt.is_empty() and N.rank(bt)==rank_ and bt.turns==q.turns_before and after[0].source_appearance==before[0].source_appearance,"actual prior state identity/grade and same body")
			var expected=int(q.turns_before)-(1 if q.actor=="hero1" else 0)
			ck(expected==q.turns_after and (expected==0 and at.is_empty() and not S.lasting_states(after[0]).has(D.ID) or expected>0 and not at.is_empty() and N.rank(at)==rank_ and S.lasting_states(after[0]).get(D.ID)==expected),"actual following state displayed only until own-turn expiry")
			if q.actor=="hero1":
				if not aged.has(rank_):aged[rank_]=[]
				aged[rank_].append([int(q.turns_before),expected])
			if expected==0:
				var rec=facts.get(D.ID+":"+str(rank_)+":actual_5670",{})
				ck(not rec.is_empty() and after[0].atk==rec.atk_before and after[0].spd==rec.spd_before,"actual own expiry returns pre-buff attack and agility")
		ck(aged=={1:[[4,3],[3,2],[2,1],[1,0]],12:[[4,3],[3,2],[2,1],[1,0]]},"actual I/XII own status lifetime through four accepted personal actions")
	fx.retire_turn_fx();fx.audio.shutdown();fx.free()
	print("DEMON_EARNED_RECEIPTS ",JSON.stringify({"checks":n,"errors":errors,"facts":facts,"scope":"actual paid action receipt and production Arena presentation; no repeated game or altered profile"}))
	quit(0 if errors.is_empty() else 1)
