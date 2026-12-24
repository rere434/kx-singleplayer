extends SceneTree
## Exact previously settled actual profile and both real battle snapshots.
## No gameplay replay and no generated role/gold/source asset writes.
const D=preload("res://game/native_divine_art.gd")
const Art=preload("res://game/pet_arts.gd")
var checks=[]
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=5 or FileAccess.get_sha256(a[1])!=a[2] or FileAccess.get_sha256(a[3])!=a[4]:quit(2);return
	var acts=JSON.parse_string(FileAccess.get_file_as_string(a[1]));var p=JSON.parse_string(FileAccess.get_file_as_string(a[3])).profile;var art=Art.new();art.load_local(a[0]);var pet=p.pets.starter;var uid=pet.birth6.uid
	checks.append(art.native.species.size()==6 and art.native.grades.size()==9 and art.native.rank_of(pet)==9 and pet.type_id=="402700" and p.wins==33)
	if not acts is Array or acts.size()!=2:quit(2);return
	for i in acts.size():
		var r=acts[i];var n=[1,9][i];var u={}
		for unit in r.snapshot.units:
			if unit.id=="pet1":u=unit
		var q=u.get(D.KEY,{});var grade=art.native.grades.get(n,{})
		checks.append(r.rank==n and not grade.is_empty() and r.portrait_only and r.source_before.birth6.uid==uid and u.get("birth_source_uid")==uid and q.get("uid")==uid and q.get("id")==D.ID and q.get("rank")==n and q.get("percent")==D.PCT[n-1] and q.get("type")=="402700" and q.get("body")=="monster_537" and q.get("status_group")==D.STATUS and q.get("tick_group")=="NULL" and not D.ID in u.get("skills",[]))
		checks.append(D.STATS.all(func(k):return int(q.delta.get(k,-1))==roundi(float(q.base[k])*D.PCT[n-1]/100.0)))
		checks.append(r.state_label==D.label(u) and r.state_label.contains(str(D.PCT[n-1])+"%"))
	checks.append(FileAccess.get_sha256(a[1])==a[2] and FileAccess.get_sha256(a[3])==a[4])
	print("NATIVE_DIVINE_EARNED_COLD ",JSON.stringify({"checks":checks,"rank":art.native.rank_of(pet),"wins":p.wins,"sha":FileAccess.get_sha256(a[3]),"scope":"real saved individual and two true battle source stat proofs, portrait-only"}));quit(1 if checks.has(false) else 0)
