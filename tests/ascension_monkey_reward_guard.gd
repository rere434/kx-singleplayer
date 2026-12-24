extends SceneTree
## Actual archived earned 7/8/9, original source, a pure candidate and
## explicit negative controls. No user/profile write or actual battle run.
const M=preload("res://game/ascension_monkey_reward.gd")
const J=preload("res://game/pet_journal.gd")
const B=preload("res://game/pet_birth_stats.gd")
const P=preload("res://game/source_encounters.gd")
const Art=preload("res://game/pet_arts.gd")
const Native=preload("res://fx/native_pet_presentation.gd")
const Present=preload("res://fx/monkey_ranked_presentation.gd")
var checks=0;var errors=[]
func ck(b:bool,msg:String):
	checks+=1
	if not b:printerr("MONKEY_SOURCE_FAIL ",msg);errors.append(msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=3 or FileAccess.get_sha256(a[1])!=a[2] or FileAccess.file_exists(M.OVER):quit(2);return
	var raw=JSON.parse_string(FileAccess.get_file_as_string(a[1]));var p=raw.profile
	var original=p.duplicate(true);var birth=B.new();var pool=P.new()
	ck(birth.open(a[0]).ok and pool.load_local(a[0]).ok,"actual source model and individual table")
	var e=M.earned(p,a[0]);ck(not e.is_empty(),"original actual nine stage archive, verified 7/8/9 source")
	ck(not M.preview(p,a[0],birth,pool).ok,"local substitution default disabled even on actual archive")
	var f=FileAccess.open(M.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"enabled":true}));f.close()
	var q=M.preview(p,a[0],birth,pool)
	ck(q.ok,"existing real 17/18/19 source receipts and actual body qualify: "+str(q.get("message","")))
	if not q.ok:finish();return
	var result=M.claim(p,a[0],birth,pool,q)
	ck(result.ok and p==original,"candidate not applied before writer: "+str(result.get("message","")))
	if not result.ok:finish();return
	var next=result.profile;var key=q.key;var pet=next.pets[key]
	ck(pet.type_id=="211300" and pet.avatar=="monster_443" and pet.origin==M.ROUTE and pet.total_stars==0 and not pet.has(Art.KEY) and not pet.deployed and next.gold==original.gold and next.wins==original.wins and next.local_immortal_progress_v1==original.local_immortal_progress_v1 and next.local_immortal_attributes_v1==original.local_immortal_attributes_v1,"new zero-star reserve only; no original forty-star assignment, skill or point")
	ck(birth.inspect(pet).ok and J.valid(next[J.KEY]) and J.proof(pet).route==M.ROUTE and next[J.KEY].individuals[pet.birth6.uid].wins==0 and next[J.KEY].individuals[pet.birth6.uid].released,"true UID, exact original individual range and own new zero-win journal")
	ck(not M.combat_pet(next,pet,birth).is_empty() and not M.preview(next,a[0],birth,pool).ok,"only original claimed individual may enter; duplicate claim denied")
	var records=J.project(next,birth).individuals.filter(func(v):return v.uid==pet.birth6.uid)
	ck(records.size()==1 and J.detail(records[0]).contains("本机飞升领取") and not J.detail(records[0]).contains("怪物 ") and J.detail(records[0]).contains("尚无存档实战收据"),"real individual details identify the historical reward substitute rather than nonexistent caught monster")
	var bad=next.duplicate(true);bad.pets["copy"]=pet.duplicate(true);ck(M.combat_pet(bad,bad.pets[key],birth).is_empty(),"duplicate uid cannot enter")
	bad=next.duplicate(true);bad.pets[key].birth6.uid="other";ck(M.combat_pet(bad,bad.pets[key],birth).is_empty(),"wrong UID not relinked")
	bad=next.duplicate(true);bad.pets[key].avatar="monster_101";ck(M.combat_pet(bad,bad.pets[key],birth).is_empty(),"wrong original body not relinked")
	bad=next.duplicate(true);bad.local_immortal_progress_v1.history[7].trial.ticket=bad.local_immortal_progress_v1.history[6].trial.ticket;ck(M.combat_pet(bad,bad.pets[key],birth).is_empty(),"wrong historical duplicated trial cannot keep real source authority")
	bad=original.duplicate(true);bad.local_immortal_progress_v1.history.pop_back();ck(not M.preview(bad,a[0],birth,pool).ok,"must have actual completed rank19, not merely old exact levels")
	bad=original.duplicate(true)
	var proto=original.pets.values()[0]
	for i in range(32):bad.pets["capacity-"+str(i)]=proto.duplicate(true)
	ck(not M.preview(bad,a[0],birth,pool).ok,"full real carry space blocks grant")
	var art=Art.new();art.load_local(a[0])
	ck(art.monkey_ranks.grades.size()==9 and art.ranks.grades.size()==9,"both original full source rank sets")
	var routes=Native.routes_from_source(a[0])
	for i in range(1,10):
		var r=art.monkey_ranks.grades.get(i,{});var route=routes.get(M.ART+":"+str(i),{})
		var ref=Present.EXPECTED[i-1]
		ck(not r.is_empty() and r.cost==ref[0] and r.percent==ref[1] and r.stun_player_pct==ref[2] and r.stun_monster_pct==ref[3] and r.route_proof==route and Present.actual_route(route),"true exact nine-grade original row, cooldown, hit and stun probabilities "+str(i))
	var lesson=art.offer(next,key);ck(lesson.ok and lesson.skill==M.ART,"real grant may now explicitly pay I")
	ck(art.learn(next,lesson,func(_x):return {"ok":true}).ok and art.pet_row(next.pets[key]).rank==1,"first paid source candidate (controlled sink, not actual saved battle)")
	ck(not art.next_rank(next,key,birth).ok,"new pet cannot upgrade with owner's old wins")
	ck(FileAccess.get_sha256(a[1])==a[2] and p==original,"real original archive unchanged")
	finish()
func finish():
	print("ASCENSION_MONKEY_REWARD_GUARD ",JSON.stringify({"checks":checks,"errors":errors,"scope":"actual source + previously earned archive read only; pure controlled candidate, not saved acquisition or real gameplay"}))
	quit(0 if errors.is_empty() else 1)
