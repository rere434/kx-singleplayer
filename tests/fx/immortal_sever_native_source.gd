extends SceneTree
## Real original MagicType/SkillStatus, not a player obtained skill.
const F=preload("res://fx/immortal_sever_presentation.gd")
const N=preload("res://fx/native_pet_presentation.gd")
const FX=preload("res://fx/skill_fx.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("IMMORTAL_SEVER_SOURCE_FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	if a.size()!=2:quit(2);return
	var rows=N.routes_from_source(a[0],F.NAMES)
	ck(rows.size()==14 and rows.has("100027:81") and rows.has("100027:92"),"actual 12 ordinary plus two separate special rows")
	ck(F.actual_absent_status(a[0]),"actual SkillStatus table contains none of the original root's rows")
	ck(not F.original(81,rows["100027:81"]) and not F.original(92,rows["100027:92"]),"special 81/92 cannot donate any ordinary route")
	ck(rows["100027:81"].actions.uAtkAction=="641" and rows["100027:81"].groups.map(func(q):return q.name)==["shhill_raw","shhill_scre","shhill_all","shhill_floor","shhill_si"],"actual distinct 81 choreography, raw nonordinary")
	ck(rows["100027:92"].groups.map(func(q):return q.name)==["skill297","skill176"],"actual nonordinary 92 graphics never use")
	var fx=FX.new();root.add_child(fx);ck(fx.setup(a[0],a[1]),"actual external prepared cache")
	N.install(fx,a[0],F.NAMES)
	for grade in range(1,13):
		var key=F.ID+":"+str(grade);var r=rows[key]
		ck(F.original(grade,r) and r==rows[F.ID+":1"],"exact actual ordinary 902/empty attack/320 source/NULL sound and image "+key)
		var wrong=r.duplicate(true);wrong.groups=rows["100027:81"].groups
		ck(not F.original(grade,wrong),"no 81 shhill borrowed")
		wrong=r.duplicate(true);wrong.groups=rows["100027:92"].groups
		ck(not F.original(grade,wrong),"no 92 skill297/176 borrowed")
		var cues=[];var cb=func(s,ph,code):cues.append([s,ph,code])
		fx.action_cue.connect(cb);var before=[fx.issued_fx,fx.issued_sounds]
		fx.play_phase(F.ID,"intone",Vector2(90,80),Vector2(180,70),grade)
		fx.play_phase(F.ID,"hit",Vector2(90,80),Vector2(180,70),grade,{"contacts":[]})
		ck(cues==[[F.ID,"intone",902]],"actual original own902 and no hit for empty actual target set")
		fx.play_phase(F.ID,"hit",Vector2(90,80),Vector2(180,70),grade,{"contacts":[{"id":"enemy1","pos":Vector2(180,70)}]})
		ck(cues==[[F.ID,"intone",902],[F.ID,"hit",320]] and fx.issued_fx==before[0] and fx.issued_sounds==before[1],"controlled contact yields one source 320 and no borrowed art or audio")
		fx.action_cue.disconnect(cb);fx.retire_turn_fx()
	fx.audio.shutdown();fx.free()
	print("IMMORTAL_SEVER_SOURCE ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual 12 ordinary origin rows and special rejection, actual no status; controlled phase tests only, not earned skill or real damage"}))
	quit(0 if errors.is_empty() else 1)
