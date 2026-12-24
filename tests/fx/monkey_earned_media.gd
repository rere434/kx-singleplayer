extends SceneTree
## Actual paid original 6101342 action receipts and the exact final
## persisted owner. No new gameplay or save edits during this audit.
const M=preload("res://game/ascension_monkey_reward.gd")
const J=preload("res://game/pet_journal.gd")
const B=preload("res://game/pet_birth_stats.gd")
const Art=preload("res://game/pet_arts.gd")
const F=preload("res://fx/monkey_ranked_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const Arena=preload("res://app/arena.gd")
var checks=0;var errors=[];var facts=[]
func ck(b:bool,msg:String):
	checks+=1
	if not b:errors.append(msg);printerr("MONKEY_EARNED_MEDIA_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=6 or FileAccess.get_sha256(a[2])!=a[3] or FileAccess.get_sha256(a[4])!=a[5]:quit(2);return
	var rows=JSON.parse_string(FileAccess.get_file_as_string(a[2]));var profile=JSON.parse_string(FileAccess.get_file_as_string(a[4])).profile
	var claim=profile.get(M.KEY,{});var pet=profile.get("pets",{}).get(claim.get("key",""),{})
	var birth=B.new();ck(birth.open(a[0]).ok,"actual original initial range")
	ck(not M.combat_pet(profile,pet,birth).is_empty(),"actual owned earned rank21 claim and exact body")
	var records=J.project(profile,birth).individuals.filter(func(v):return v.uid==claim.get("uid"))
	if records.size()==1:
		var desc=J.detail(records[0])
		ck(desc.contains("本机飞升领取") and desc.contains("已结算胜场 9") and desc.contains("非原40星发放") and not desc.contains("怪物 "),"actual saved pet detail after source-route fix, no nonexistent monster field")
	else:ck(false,"actual unique saved individual")
	var art=Art.new();art.load_local(a[0]);ck(art.pet_row(pet).rank==9 and pet.total_stars==0,"real paid ninth grade and unchanged zero-star record")
	var route=N.routes_from_source(a[0]);var grades=[]
	for q in rows:
		var s=q.snapshot;var es=q.events;var i=-1;var looks={}
		for u in s.units:looks[u.id]=u.source_appearance
		for n in es.size():
			if es[n].get("kind")=="cast" and es[n].get("skill")==M.ART:i=n;break
		if i<0:ck(false,"actual cast required");continue
		var c=es[i];var g=int(c.rank);grades.append(g);var native=route.get(M.ART+":"+str(g),{})
		ck(F.actual_route(native) and F.verified(s,looks,es,i,native),"original source exact true current state/owned receipt "+str(g))
		var hits=es.filter(func(v):return v.kind=="damage" and v.skill==M.ART);var states=es.filter(func(v):return v.kind in ["stun","resist"] and v.skill==M.ART)
		ck(hits.size()==1 and hits[0].amount>0 and c.source_pet_uid==claim.uid and c.source_pet_key==claim.key,"true original one HP receipt same earned UID "+str(g))
		var wrong=es.duplicate(true);wrong[i].source_pet_uid="borrowed:"+claim.uid
		ck(not F.verified(s,looks,wrong,i,native),"wrong receipt UID cannot borrow actual art")
		wrong=es.duplicate(true);wrong[i].rank=10
		ck(not F.verified(s,looks,wrong,i,native),"nonexistent grade blocked")
		facts.append({"rank":g,"mp":c.mp_cost,"damage_pct":c.damage_pct,"chance_pct":c.chance_pct,"damage":hits[0].amount,"state":states[0].kind if not states.is_empty() else "","target_body":c.target_body})
		if g in [1,9]:
			var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},s);ar.finish_entry()
			var cues=[];var cb=func(id,ph,code):
				if id==M.ART:cues.append([ph,code])
			ar.sk_fx.action_cue.connect(cb);var before=[ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds];var old_clip=int(ar.clips[c.actor])
			var r=ar.present_turn(es,preload("res://fx/turn_presentation_policy.gd").settings(false))
			ar.sk_fx._process(1.02);ar.present_gate.step(maxf(1.4,float(r.get("hold",0.))+.02))
			ck(r.ok and ar.loaded.get(c.actor,false) and ar.actor_sources[c.actor]=="monster_443" and ar.actors[c.actor].has_source_action(975) and ar.actors[c.target].has_source_action(320),"actual original two bodies and source clip availability "+str(g))
			ck(int(ar.clips[c.actor])==old_clip+1 and cues==[["intone",975],["attack",975],["hit",320]],"same-time original two phases are one physical 975, one 320 contact "+str(g))
			ck(ar.tips.filter(func(v):return v.id==c.target and v.text=="−%d"%int(hits[0].amount)).size()==1 and ar.toast.contains("缺2组原演出") and [ar.sk_fx.issued_fx,ar.sk_fx.issued_sounds]==before,"one real damage label, original cloud groups absent and original audio NULL "+str(g))
			ar.sk_fx.action_cue.disconnect(cb);ar.free()
	ck(grades==[1,2,3,4,5,6,7,8,9],"exact nine true rank commands not duplicate receipts")
	ck(FileAccess.get_sha256(a[2])==a[3] and FileAccess.get_sha256(a[4])==a[5],"actual source and final private profile read only")
	print("MONKEY_EARNED_MEDIA ",JSON.stringify({"checks":checks,"errors":errors,"actual":facts,"scope":"actual earned source receipts + patched individual details + original two-body endpoint Arena; no new battle or profile edit"}))
	quit(0 if errors.is_empty() else 1)
