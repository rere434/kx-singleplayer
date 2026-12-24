extends SceneTree
## Read-only preexisting legally acquired formation actions; no new battle,
## edited archive, acquired stars, original image or sound fabrication.
const F=preload("res://fx/immortal_array_presentation.gd")
const G=preload("res://fx/guard_formation_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const R=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
const Arena=preload("res://app/arena.gd")
var n=0;var errors=[];var facts={}
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_ARRAY_REAL_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=4:quit(2);return
	var f=FileAccess.open(a[2],FileAccess.READ)
	if not f or f.get_length()>67108864 or FileAccess.get_sha256(a[2])!=a[3]:quit(2);return
	var data=JSON.parse_string(f.get_as_text())
	var records=data.values() if data is Dictionary else data if data is Array else []
	if records.is_empty() or records.size()>128:quit(2);return
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual original local cache")
	N.install(fx,a[0],F.NAMES);var source_slots=S.direct_array_refs(a[0]);var status=S._match_status_rows(a[0],F.source_status_specs())
	for q in records:
		if not q is Dictionary or not q.get("snapshot") is Dictionary or not q.get("events") is Array:ck(false,"actual input receipt shape");continue
		var snap=q.snapshot;var es=q.events;var looks={};var ci=-1
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		for i in es.size():
			if es[i].get("kind")=="cast" and F.NAMES.has(str(es[i].get("skill",""))):
				ck(ci<0,"one actual paid cast");ci=i
		if ci<0:continue
		var c=es[ci];var id=str(c.skill);var grade=N.rank(c);var key=id+":"+str(grade);var mode=str(c.source_mode);var exact=fx.describe(id,grade)
		ck(F.original(id,grade,exact) and R.exact_route(c.source_route,exact),"actual precise original ordinary grade route "+key)
		ck(G.match_array_groups(c,source_slots.get(key,[])) and status.get(key)==[id+"%02d"%grade,"noconfirm074","NULL","0"],"actual exact three independent original slots and raw0 status, never autoplay")
		ck(F.cast_valid(snap,looks,c),"actual qualification source mode, true MP/GP and actual guard requirement/UID "+key)
		var p=F.plan(snap,looks,es,ci);ck(not p.is_empty(),"actual same body/unique ally results/values and actual state changes "+key)
		if p.is_empty():continue
		var labels=[];var outcomes=[]
		for j in p.labels:
			var e=es[j];labels.append({"target":e.target,"text":p.labels[j]})
			outcomes.append({"target":e.target,"body":e.target_body,"row":e.row_role,"out_pct":e.out_pct,"in_pct":e.in_pct,"spd_pct":e.speed_pct,"before_speed":e.before_speed,"after_speed":e.after_speed,"turns":e.turns,"previous":e.previous_id})
		ck(labels.size()==c.target_count and p.pulses==[{"contacts":[]}] and p.motions==[{"code":902,"at":0.}],"one original self activation, all real ally results; no recipient hit")
		ck(not es.any(func(e):return e.get("skill")==id and e.get("kind") in ["damage","defeat","evade"]),"no fabricated array damage or hit")
		for j in range(ci+1,es.size()):
			if es[j].get("kind")=="god_power_gain":ck(not F.gain_label(snap,looks,es,j).is_empty(),"actual GP recovery after actual debit")
		fx.retire_turn_fx();var before=[fx.issued_fx,fx.issued_sounds];var cues=[]
		var cb=func(s,ph,code):
			if s==id:cues.append([ph,code])
		fx.action_cue.connect(cb);fx.play_phase(id,"intone",Vector2(85,90),Vector2(85,90),grade);fx._process(.4)
		ck(cues==[["intone",902]] and fx.issued_fx==before[0] and fx.issued_sounds==before[1] and fx.active.is_empty(),"true original 902 action only, raw NULL visuals/audio")
		fx.action_cue.disconnect(cb)
		var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
		var actual_cues=[];var ac=func(s,ph,code):
			if s==id:actual_cues.append([ph,code])
		ar.sk_fx.action_cue.connect(ac);var ar_pre=[ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds]
		var rec=ar.present_turn(es,preload("res://fx/turn_presentation_policy.gd").settings(false));ar.sk_fx._process(.4);ar.present_gate.step(maxf(1.,float(rec.get("hold",0.))+.02))
		ck(rec.get("ok",false) and ar.actor_sources.get("hero1")==c.source_body and actual_cues==cues and not ar.toast.contains("未核，不播放") and ar.toast.contains("原发动图音NULL"),"formal Arena exact original dispatch and no false group "+key)
		ck(ar.sk_fx.issued_fx==ar_pre[0] and ar.sk_fx.issued_sounds==ar_pre[1],"actual Arena null no audio/FX or old formation group")
		for l in labels:ck(ar.tips.filter(func(t):return t.get("id")==l.target and t.get("text")==l.text).size()==1,"one actual status label on true ally "+l.target)
		var post=q.get("after",q.get("post",{}))
		if post is Dictionary and post.get("units") is Array:
			for u in post.units:
				if u.id not in c.array_targets:continue
				var z=F.state(u);ck(not z.is_empty() and z.skill==id and N.rank(z)==grade and S.support_status(u).has(F.state_label(u)),"actual subsequent state of same individual")
		var k=key+":"+mode;ck(not facts.has(k),"unique actual rank/source mode")
		facts[k]={"owner_body":c.source_body,"body_loaded":ar.loaded.get("hero1",false),"own902_available":ar.loaded.get("hero1",false) and ar.actors.hero1.has_source_action(902),"actual_god_rank":snap.units.filter(func(u):return u.id=="hero1")[0].god_rank,"office_required":c.office_required,"office_uid":c.office_uid,"office_stars":c.office_stars,"mp_cost":c.mp_cost,"gp_cost":c.gp_cost,"gp_before":c.gp_before,"gp_after":c.gp_after,"source_slots":c.battle_array_groups,"actual_targets":outcomes,"native_cues":actual_cues,"actual_null_source_art_audio":true}
		ar.sk_fx.action_cue.disconnect(ac);ar.free()
	ck(not facts.is_empty(),"actual paid immortal array action receipts provided")
	fx.audio.shutdown();fx.free()
	print("IMMORTAL_ARRAY_EARNED ",JSON.stringify({"checks":n,"errors":errors,"actual":facts,"scope":"actual legally acquired original source modes and real Arena presentation only; no repeated gameplay/edited save"}))
	quit(0 if errors.is_empty() else 1)
