extends SceneTree
## Read-only validation of private, genuine earlier action receipts. No game
## boot, forced turns, forged HP, save write, raw asset or replacement media.
const R=preload("res://game/pet_star_bite.gd")
const P=preload("res://fx/pet_star_bite_presentation.gd")
const Star=preload("res://game/local_star_assessment.gd")
const J=preload("res://game/pet_journal.gd")
var passed=0
var errors=[]
var result={}
func _initialize():call_deferred("run")
func ck(ok:bool,name_:String)->bool:
	if ok:passed+=1
	else:errors.append(name_)
	return ok
func finish():
	print("PET_STAR_REND_EARNED ",JSON.stringify({"passed":passed,"errors":errors,"result":result}))
	quit(0 if errors.is_empty() else 1)
func run():
	var args=OS.get_cmdline_user_args()
	if not ck(args.size()==4 and args[1].length()==64 and args[3].length()==64 and FileAccess.get_sha256(args[0])==args[1] and FileAccess.get_sha256(args[2])==args[3],"private input receipts plus genuine earned qualification archive exact SHA"):finish();return
	var raw=JSON.parse_string(FileAccess.get_file_as_string(args[0]));var q=JSON.parse_string(FileAccess.get_file_as_string(args[2]))
	if not ck(raw is Array and not raw.is_empty() and q is Dictionary and q.get("profile") is Dictionary,"actual action records/qualification format"):finish();return
	var p=q.profile;var key=""
	for k in p.pets:
		if p.pets[k].get("type_id")==R.SID and p.pets[k].get("deployed",false):key=k;break
	if not ck(key!="" and Star.mode_enabled(p) and Star.effective(p.pets[key])>=10 and p.pets[key].total_stars==0 and not Star.saved(p.pets[key]).is_empty() and p.pets[key].level>=30,"genuine retained same owned locally assessed eligible animal"):finish();return
	var uid=p.pets[key].birth6.uid
	var casts=0;var applications=0;var ticks=[];var chosen={};var prior_damage=null
	for action in raw:
		var snap=action.snapshot;var events=action.events;var looks={}
		for u in snap.units:looks[u.id]=u.source_appearance
		for i in events.size():
			var e=events[i]
			if e.get("kind")=="cast" and e.get("skill") in R.IDS:
				casts+=1
				var plan=P.plan(snap,looks,events,i,R.ROUTE)
				if not ck(e.skill==R.II and not plan.is_empty() and plan.motion==901 and plan.delay==1.8 and plan.contact.kind=="damage" and plan.contact.amount>0 and e.source_uid==uid and e.source_key==key and e.source_stars==Star.effective(p.pets[key]) and e.mp_cost==1000 and e.mp_after==e.mp_before-1000,"actual same rank-II original motion plan, one positive damage/pay receipt"):finish();return
				prior_damage=events[plan.contact.index];chosen={"source":e.source_uid,"target":e.target,"target_body":e.target_body,"actual_cost":e.mp_cost,"initial_loss":plan.contact.amount,"before_hp":prior_damage.hp_before}
				var wrong=events.duplicate(true);wrong[i].source_uid="invalid"
				ck(P.plan(snap,looks,wrong,i,R.ROUTE).is_empty(),"wrong individual does not draw native effect")
			if e.get("kind")=="bleed_apply" and e.get("active_skill")==R.II:
				applications+=1
				if not ck(not chosen.is_empty() and e.source_uid==uid and e.target==chosen.target and e.target_body==chosen.target_body and e.turns==3 and e.source_event_group=="NULL" and e.source_status_group=="NULL","one actual same-target state, no invented original media"):finish();return
			if e.get("kind")=="damage" and e.get("phase")=="rend_tick":
				if not ck(not chosen.is_empty() and prior_damage!=null and e.skill==R.II and e.source_uid==uid and e.source_key==key and e.target==chosen.target and e.target_body==chosen.target_body and e.hp_before==prior_damage.hp_after and e.bleed_pct==10 and e.remaining_after==2-ticks.size() and P.tick_ok(snap,looks,events,i),"authentic same-identity actual maximum HP tick and lifecycle"):finish();return
				ticks.append(e.amount);prior_damage=e
				var wrong=events.duplicate(true);wrong[i].target_body="other"
				ck(not P.tick_ok(snap,looks,wrong,i),"wrong recipient original body cannot show native tick")
	if not ck(casts==1 and applications==1 and ticks.size()==3 and FileAccess.get_sha256(args[0])==args[1] and FileAccess.get_sha256(args[2])==args[3],"single cast, single state and exactly3 real ticks, source archives unchanged"):finish();return
	result={"actual":chosen,"ticks":ticks,"final_hp":prior_damage.hp_after,"actions":raw.size(),"effective_local_stars":Star.effective(p.pets[key])}
	finish()
