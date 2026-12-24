extends SceneTree
const R=preload("res://game/pet_star_environment.gd")
const S=preload("res://game/pet_star_melee.gd")
var n=0
var errs=[]
func _initialize():call_deferred("run")
func ck(ok:bool,name_:String)->bool:
	if ok:n+=1
	else:errs.append(name_)
	return ok
func run():
	var a=OS.get_cmdline_user_args()
	if ck(a.size()==2 and a[1].length()==64 and FileAccess.get_sha256(a[0])==a[1],"private exact prior real archive"):
		var raw=JSON.parse_string(FileAccess.get_file_as_string(a[0]))
		if ck(raw is Dictionary and raw.get("outcome") is Dictionary and raw.get("receipts") is Array,"actual prior game telemetry"):
			var o=raw.outcome;var p=o.proof;var expected=R.gate_facts(R.CHIEF,10)
			if ck(R.band_ok(o.entry) and o.entry.clock=="wall" and o.entry.map=="bamboo" and o.entry.ids==["202"] and p.environment==o.entry and preload("res://quests/bamboo_trial/trial.gd").same_data(p.fact,expected) and p.source_stars==18 and p.source_body=="monster_480" and p.speed_pct==1 and p.night_pct==expected[o.entry.band],"exact current wall-clock source domain, real star fact") and ck(R.valid_policy(p.policy) and raw.receipts.size()==o.actual_legal_turns and raw.receipts.size()==6,"six actual actions and valid original source configuration"):
				for k in ["atk","def","spd"]:
					var pct=p.night_pct+p.speed_pct if k=="spd" else p.night_pct
					ck(p.delta[k]==R.delta(p.base[k],pct,p.policy.rounding) and p.after[k]==int(p.base[k])+int(p.delta[k]),"exact entry base/pct delta "+k)
				for row in raw.receipts:
					var snap=row.snapshot;var matches=snap.units.filter(func(u):return u.get("birth_source_uid")==p.source_uid)
					if not ck(matches.size()==1 and snap.battle_environment==o.entry and row.events is Array,"same actual unit and frozen entry"):
						break
					var u=matches[0]
					ck(u.get(R.KEY)==p and u.atk==p.after.atk and u.def==p.after.def and u.spd==p.after.spd and not S.state(u).is_empty() and S.state(u).accuracy==10 and S.state(u).counter==10 and not u.skills.any(func(x):return R.FACT.has(x)),"no cumulative stats/duplicate original accuracy or fake cast")
				ck(FileAccess.get_sha256(a[0])==a[1],"private file unchanged")
	print("PET_STAR_ENV_EARNED ",JSON.stringify({"passed":n,"errors":errs}))
	quit(0 if errs.is_empty() else 1)
