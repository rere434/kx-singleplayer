extends SceneTree
## Actual original static contracts, not learned skill or gameplay proof.
const P=preload("res://fx/immortal_tiger_rainbow_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const S=preload("res://fx/secondary_school.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("TIGER_RAINBOW_SOURCE_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=1:quit(2);return
	var routes=N.routes_from_source(a[0],P.NAMES);var status=S._match_status_rows(a[0],P.source_status_specs())
	ck(routes.size()==26,"24 ordinary plus two independent non-admitted 92 recipes")
	ck(status.size()==21,"real tiger12 and older rainbow9 three-turn original NULL rows")
	for id in P.NAMES:
		for grade in range(1,13):
			var key=id+":"+str(grade);var r=routes.get(key,{})
			ck(P.original(id,grade,r),"exact own source route and groups "+key)
			var bad=r.duplicate(true)
			bad.actions.uAtkAction="401"
			ck(not P.original(id,grade,bad),"do not borrow generic attack motion "+key)
			bad=r.duplicate(true);bad.groups.append({"field":"strHitScreenEffect","phase":"hit","anchor":"screen","name":"unrelated"})
			ck(not P.original(id,grade,bad),"no invented phase "+key)
			bad=r.duplicate(true);bad.sounds.attack="sound/unrelated.wav"
			ck(not P.original(id,grade,bad),"no invented sound "+key)
			ck(status.has(key)==(id==P.TIGER or grade<=9),"actual NULL or truly absent source state row "+key)
			if id==P.RAINBOW and grade in [1,3,5,7,9]:
				for wrong in range(1,13):
					if mini(5,1+floori(float(wrong-1)/2.))!=mini(5,1+floori(float(grade-1)/2.)):
						ck(not P.original(id,wrong,r),"must select exact active group variant "+str(grade)+"/"+str(wrong))
		ck(routes.has(id+":92") and not P.original(id,92,routes[id+":92"]),"independent non-ordinary rank92 not played "+id)
	print("TIGER_RAINBOW_NATIVE_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"ordinary":24,"source_status_rows":21,"scope":"original static route contracts; long rainbow old state mechanical conflict and late missing rows, not admitted or played"}))
	quit(0 if errors.is_empty() else 1)
