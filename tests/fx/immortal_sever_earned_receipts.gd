extends SceneTree
## Only read actual source and fixed paid action receipts. No real gameplay
## replay, edited HP/role archive, synthetic sound or original asset creation.
const F=preload("res://fx/immortal_sever_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const R=preload("res://game/martial_ranks.gd")
const FX=preload("res://fx/skill_fx.gd")
const Arena=preload("res://app/arena.gd")
var checks=0;var errors=[];var facts=[]
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_SEVER_REAL_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=4:quit(2);return
	var f=FileAccess.open(a[2],FileAccess.READ)
	if not f or f.get_length()>67108864 or FileAccess.get_sha256(a[2])!=a[3]:quit(2);return
	var data=JSON.parse_string(f.get_as_text())
	var records=data.values() if data is Dictionary else data if data is Array else []
	if records.is_empty() or records.size()>128:quit(2);return
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual prepared local source/cache")
	N.install(fx,a[0],F.NAMES)
	ck(F.actual_absent_status(a[0]),"actual original SkillStatus has no ordinary or special 100027 rows")
	for q in records:
		if not q is Dictionary or not q.get("snapshot") is Dictionary or not q.get("events") is Array:ck(false,"actual receipt shape");continue
		var snap=q.snapshot;var events=q.events;var looks={};var ci=-1
		for u in snap.get("units",[]):looks[u.id]=u.get("source_appearance","")
		for i in events.size():
			if events[i].get("kind")=="cast" and events[i].get("skill")==F.ID:
				ck(ci<0,"single true 100027 cast in actual action");ci=i
		if ci<0:continue
		var c=events[ci];var g=N.rank(c);var key=F.ID+":"+str(g);var exact=fx.describe(F.ID,g)
		ck(F.original(g,exact) and R.exact_route(c.source_route,exact),"actual exact ordinary rank source, special nonordinary excluded "+key)
		ck(F.cast_valid(snap,looks,c),"actual Heaven1 owner/body, raw current HP and actual MP/GP debit "+key)
		var p=F.plan(snap,looks,events,ci);ck(not p.is_empty(),"actual single HP-cut outcome, raw percentage and cap, true identities "+key)
		if p.is_empty():continue
		var e=events[p.primary_index];var actual_enemy=F.enemy(snap,looks,c.target,c.target_body)
		ck(int(c.current_hp_basis)==int(actual_enemy.hp) and c.requested_hp_cut==F.requested(int(actual_enemy.hp),g,c.rounding) and p.actual_loss<=int(c.requested_hp_cut),"true current HP (not maxHP) source principal and actual bounded loss")
		ck(p.contact==(e.kind=="damage" and e.amount>0) and (e.kind!="damage" or int(e.hp_before)-int(e.hp_after)==int(e.amount)),"actual positive loss only is a true original 320 contact")
		for j in range(ci+1,events.size()):
			if events[j].get("kind")=="god_power_gain":ck(not F.gain_label(snap,looks,events,j).is_empty(),"actual postcost recovery")
		fx.retire_turn_fx();var old=[fx.issued_fx,fx.issued_sounds];var cues=[]
		var cb=func(s,ph,code):
			if s==F.ID:cues.append([ph,code])
		fx.action_cue.connect(cb);fx.play_phase(F.ID,"intone",Vector2(85,90),Vector2(160,80),g)
		if p.contact:fx.play_phase(F.ID,"hit",Vector2(85,90),Vector2(160,80),g,{"contacts":[{"id":c.target,"pos":Vector2(160,80)}]})
		fx._process(.2)
		ck(cues==([["intone",902],["hit",320]] if p.contact else [["intone",902]]) and fx.issued_fx==old[0] and fx.issued_sounds==old[1],"only actual native phase cues and source NULL group/audio on true action")
		fx.action_cue.disconnect(cb)
		var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);ar.finish_entry()
		var actual_cues=[];var ac=func(s,ph,code):
			if s==F.ID:actual_cues.append([ph,code])
		ar.sk_fx.action_cue.connect(ac);var before=[ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds]
		var rec=ar.present_turn(events,preload("res://fx/turn_presentation_policy.gd").settings(false));ar.sk_fx._process(.3);ar.present_gate.step(maxf(1.2,float(rec.get("hold",0.))+.02))
		ck(rec.get("ok",false) and ar.actor_sources.get("hero1")==c.source_body and ar.actor_sources.get(c.target)==c.target_body and actual_cues==cues and ar.toast.contains("原主图音NULL") and not ar.toast.contains("未核，不播放"),"actual same-body production Arena/media source "+key)
		ck(ar.sk_fx.issued_fx==before[0] and ar.sk_fx.issued_sounds==before[1],"actual raw NULL no unrelated stage source")
		for j in p.labels:
			var result=events[j]
			ck(ar.tips.filter(func(z):return z.get("id")==result.target and z.get("text")==p.labels[j]).size()==1,"actual true result one label, no generic duplicate")
		facts.append({"rank":g,"source_mode":c.source_mode,"damage_mode":c.damage_mode,"rounding":c.rounding,"native_evade_policy":c.respect_native_evade,"god_rank":snap.units.filter(func(u):return u.id=="hero1")[0].god_rank,"owner_body":c.source_body,"body_loaded":ar.loaded.get("hero1",false),"owner_902_available":ar.loaded.get("hero1",false) and ar.actors.hero1.has_source_action(902),"actual_target_body":c.target_body,"target_320_available":ar.loaded.get(c.target,false) and ar.actors[c.target].has_source_action(320),"mp":c.mp_cost,"gp_cost":c.gp_cost,"gp_before":c.gp_before,"gp_after":c.gp_after,"current_hp":c.current_hp_basis,"max_hp":actual_enemy.max_hp,"pct":c.hp_cut_pct,"cap":c.hp_cut_cap,"requested":c.requested_hp_cut,"actual_loss":p.actual_loss,"actual_kind":e.kind,"actual_hp_after":e.hp_after,"native_cues":actual_cues,"source_null_art_audio":true})
		ar.sk_fx.action_cue.disconnect(ac);ar.free()
	ck(not facts.is_empty(),"actual legally acquired action receipts provided")
	fx.audio.shutdown();fx.free()
	print("IMMORTAL_SEVER_EARNED ",JSON.stringify({"checks":checks,"errors":errors,"actual":facts,"scope":"actual earned true actions and production Arena; no replay of real battle, no save edit or invented original source media"}))
	quit(0 if errors.is_empty() else 1)
