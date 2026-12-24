extends SceneTree
const F=preload("res://game/pet_star_firecloud.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,name_:String)->bool:
	if ok:passed+=1
	else:errors.append(name_)
	return ok
func run():
	var args=OS.get_cmdline_user_args()
	if ck(args.size()==2 and args[1].length()==64 and FileAccess.get_sha256(args[0])==args[1],"exact real private earlier receipt"):
		var d=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
		if ck(d is Dictionary and d.get("outcome") is Dictionary and d.get("receipts") is Array,"actual stored outcome and actions"):
			var o=d.outcome;var count=0
			ck(o.motion.id==F.BODY and o.motion.path=="c3/monster/101/401.c3" and o.motion.native and o.motion.action=="attack","actual original playback, not a proposed second action")
			if ck(o.source.source_stars==21 and o.source.chance==10 and o.source.mana_choice.pct==0 and o.has_positive_contact ,"earlier actual same 21star qualification and no high-star mana gain"):
				for row in d.receipts:
					if row.action!="attack":continue
					count+=1
					var owners=row.snapshot.units.filter(func(x):return x.get("birth_source_uid")==o.source.source_uid)
					if not ck(owners.size()==1 and not F.state(owners[0]).is_empty(),"same actual source owner"):
						continue
					var hits=row.events.filter(func(e):return e.kind=="damage" and e.actor==owners[0].id and e.skill=="attack")
					if not ck(hits.size()==1 and hits[0].has("pet_star_human") and hits[0].has("pet_star_hit"),"one actual ordinary contact, no extra injury event"):
						continue
					var h=hits[0].pet_star_human;var a=hits[0].pet_star_hit
					ck(h.source_uid==o.source.source_uid and h.id==F.L1 and h.chance==10 and h.client_chance==20 and a.proof.id==F.A and a.proof.uid==h.source_uid and a.proof.points==10 and h.proc==(h.roll<=h.chance) and h.pre_pipeline_extra==(roundi(h.pre_pipeline_base*.2) if h.proc else 0) and h.after==h.pre_pipeline_base+h.pre_pipeline_extra,"exact same original probability, actual result only")
					ck(not row.events.any(func(e):return e.kind=="cast" and e.skill in [F.L1,F.L2]),"no active cast from a passive ordinary trait")
			ck(count==1 and FileAccess.get_sha256(args[0])==args[1],"one actual attack and unchanged receipt")
	print("PET_STAR_FIRECLOUD_EARNED ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
