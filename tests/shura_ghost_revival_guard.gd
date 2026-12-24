extends SceneTree
const M=preload("res://game/martial_school.gd")
const S=preload("res://game/shura_ghost_revival.gd")
const Sim=preload("res://game/battle_sim.gd")
var passed=0;var errors=[]
func ck(y,msg):
	if y:passed+=1
	else:errors.append(msg);printerr("REVIVE_FAIL ",msg)
func _initialize():call_deferred("go")
func go():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var m=M.new().setup_school(3);ck(m.load_source(src).ok,"src");ck(m.spirit.limit.get(S.ID)==9,"9 original rows")
	var r=m.rank_row(S.ID,1);ck(not r.is_empty(),"source 300078 I")
	if r.is_empty():
		print("GHOST_REVIVAL_GUARD ",JSON.stringify({"passed":passed,"errors":errors}));quit(1);return
	ck(r.reviewed_ghosts.size()==13 and r.officer_gate,"reviewed independent type/look map; 20-star original uplift")
	var e=[];var sim=Sim.new()
	var u={"id":"hero1","side":"ally","source_appearance":"test_owner","local_pet_office":{"parts":[{"role":"113","type":"301800","key":"starter","uid":"officer","stars":20}]}}
	var t={"id":"pet1","side":"ally","hp":0,"max_hp":1000,"mp":11,"source_type":"301200","source_appearance":"monster_454","source_pet_id":"my_record","assist_uid":"sample","auto_template":"hatched_catalog"}
	var a={"id":"my_record","deployed":true,"avatar":"monster_454","type_id":"301200"}
	S.identify(t,a,r);ck(S.eligible(t,r),"controlled matched corpse");ck(not S.eligible(t.merged({"hp":1},true),r),"living")
	for change in [{"assist_uid":"other"},{"source_appearance":"monster_400"},{"id":"hero2"},{"side":"enemy"},{"source_pet_id":"different"},{"source_type":"301800"}]:ck(not S.eligible(t.merged(change,true),r),"different corpse "+str(change))
	for i in 9:
		var row=m.rank_row(S.ID,i+1);ck(row.cost==280+15*i and row.percent==S.POSITIVE[i] and row.gp_cost==0 and row.source_costs.is_empty(),"source MP,percent,unknown tree fee %d"%i)
		ck(row.route_proof.groups.size()==2 and row.route_proof.groups[1].name=="magic_200032" and row.native_drill.AttackAct=="400" and row.native_drill.TargetDelay=="300","separate training vs actual cast")
		t.hp=0;e=[];S.cast(sim,e,u,t,row);ck(e.size()==1 and e[0].kind=="revive" and e[0].rank==i+1 and e[0].source_pet_id=="my_record" and e[0].uid=="sample" and e[0].target_type=="301200" and e[0].before_hp==0 and e[0].after_hp==t.hp and e[0].local_officer_percent==0 and e[0].officer_uid=="officer" and t.hp==10*row.percent and t.mp==11,"controlled actual function, never extra MP or body")
	ck(m.rank_row(S.ID,10).is_empty() and not m.course_ids().has("300052"),"not same-name 300052 or invented X")
	var boosted=r.merged({"officer_extra_pct":5},true)
	for pair in [[19,0],[20,5],[70,5]]:
		t.hp=0;u.local_pet_office.parts[0].stars=pair[0];e=[];S.cast(sim,e,u,t,boosted);ck(e.size()==1 and e[0].local_officer_percent==pair[1] and t.hp==(20+pair[1])*10,"local opt-in officer extra, same target")
	t.hp=0;u.local_pet_office.parts[0].role="112";e=[];S.cast(sim,e,u,t,boosted);ck(t.hp==200 and e[0].officer_uid=="","other office never adds")
	var non=M.new().setup_school(2);ck(non.spirit.parse_course(non).is_empty(),"wrong school")
	var h=FileAccess.open(S.OVERLAY,FileAccess.WRITE);h.store_string('{"enabled":false}');h.close();ck(m.rank_row(S.ID,1).is_empty(),"disabled source cannot cast");print("GHOST_REVIVAL_GUARD ",JSON.stringify({"passed":passed,"errors":errors,"reviewed_types":r.reviewed_ghosts.size()}));quit(0 if errors.is_empty() else 1)
