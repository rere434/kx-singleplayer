extends SceneTree
const SQ=preload("res://game/source_quest.gd")
const PAGE=preload("res://app/source_quest_page.gd")
var passed:=0
var failed:Array=[]
func check(ok:bool,label_:String)->void:
	if ok:passed+=1
	else:failed.append(label_);push_error(label_)
class MockWorld:
	extends Node
	var snapshot:Dictionary
	func is_reachable_cell(c:Vector2i)->bool:return c.x>=0 and c.y>=0
	func state()->Dictionary:return snapshot
	func can_talk_source_quest()->bool:return snapshot.get("steps_left",-1)==0 and not snapshot.get("engaged",true)
func _initialize()->void:call_deferred("run")

func _write(path:String,s:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func _row(id:String,pre:String,a:String,b:String,check_:String)->String:
	return "[quest_id:%s]\nName=合成线索\nLv_min=87\nLv_max=300\nprequest=%s\nBeginNpcID=[%s]\nFinishNpcID=[%s]\nIntentAmount=1\nIntention0=去[npc %s]（线索）[%s]\nIntentionDesp=合成步骤\nContent=测试叙述\\n第二段\nPrize=样本奖励\nCanAccept=0\nAuto=2\n"%[id,pre,a,b,b,check_]
func _state(base:String,cell:Array)->Dictionary:
	return {"source":base,"external":true,"map":"5topure05-01","poi_domain":"10089","poi_cell":cell.duplicate(),"cell":cell.duplicate(),"steps_left":0,"engaged":false}
func _exercise(base:String, real:bool)->void:
	var q=SQ.new();var loaded=q.load_local(base);check(loaded.ok,"load local: "+str(real)+": "+str(loaded))
	if not loaded.ok:return
	var p={"level":13,"xp":17,"inventory":{},"gold":9};var old=p.duplicate(true)
	var actors=[q.rows["3548"].start,q.rows["3548"].end,q.rows["3549"].start,q.rows["3549"].end]
	var w=MockWorld.new();root.add_child(w)
	var page=PAGE.new();root.add_child(page)
	var saves=[0];page.changed.connect(func():saves[0]+=1)
	for ix in 4:
		var a:Dictionary=actors[ix];var pos=Vector2i(a.cell[0],a.cell[1])
		w.snapshot=_state(base,a.cell);w.snapshot.poi_npc_id=a.id;var where=w.snapshot
		var probe=q.describe(p,where,"10089",a.id,pos)
		check(probe.ok and probe.phase==ix and probe.level_min==87,"safe stage "+str(ix))
		var changed=p.duplicate(true)
		var bad=where.duplicate(true);bad.cell=[pos.x+4,pos.y]
		check(not q.step(p,bad,"10089",a.id,pos,ix).ok and changed==p,"distant mark can't submit")
		bad=where.duplicate(true);bad.poi_domain="10090"
		check(not q.step(p,bad,"10089",a.id,pos,ix).ok and changed==p,"map alias denied")
		bad=where.duplicate(true);bad.poi_npc_id="9999"
		check(not q.step(p,bad,"10089",a.id,pos,ix).ok and changed==p,"wrong marker at same cell")
		bad=where.duplicate(true);bad.engaged=true
		check(not q.step(p,bad,"10089",a.id,pos,ix).ok and changed==p,"not in battle")
		bad=where.duplicate(true);bad.external=false
		check(not q.step(p,bad,"10089",a.id,pos,ix).ok and changed==p,"not training art")
		check(not q.step(p,where,"10089",a.id,pos,ix+1).ok and p==changed,"stale submission")
		page.open_for(q,p,w,"10089",a.id,pos,func(_next):return {"ok":true})
		check(not page._commit.disabled and page._source.text.contains("无奖线索不发放") and page._source.text.contains(probe.check),"page verified original")
		page._commit.pressed.emit();check(saves[0]==ix+1,"single save "+str(ix));page.hide()
		check(p[SQ.SAVE_KEY].phase==ix+1 and p[SQ.SAVE_KEY].earring==(1 if ix==0 else 0),"isolated token")
		var copy=JSON.parse_string(JSON.stringify(p));check(copy[SQ.SAVE_KEY].phase==ix+1,"save JSON roundtrip")
		if ix==0 and real:check(probe.check=="chk_item 1 2011200 1" and probe.goal.contains("珍珠耳环") and probe.prize.contains("15156"),"real item/reward evidence")
	p.erase(SQ.SAVE_KEY);check(p==old,"no xp, level, gear or currency changed")
	p[SQ.SAVE_KEY]={"version":1,"phase":1,"earring":0};var corrupted=p.duplicate(true)
	var last:Dictionary=actors[3]
	check(q.describe(p,w.state(),"10089",last.id,Vector2i(last.cell[0],last.cell[1])).code=="save" and p==corrupted,"corrupt clue isolated")
	page.free();w.free()
func run()->void:
	root.size=Vector2i(1280,760)
	var tmp="user://quest-evidence-%d"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(tmp+"/ini")
	var a="测试人甲 4176 10089 52 46";var b="测试人乙 4175 10089 41 28";var c="测试人丙 4177 10089 32 29"
	var first=_row("3548","3547",a,b,"chk_item 1 2011200 1");var second=_row("3549","3548",b,c,"chk_quest 4979 0 1 1")
	var path=tmp+"/ini/Questinfo.dat";_write(path,first+second);_exercise(tmp,false)
	var q=SQ.new()
	for malformed in [first+first+second,first+second.replace("chk_quest 4979","chk_quest 6666"),first.replace("chk_item 1 2011200 1","chk_item 1 2011201 1")+second,first+second.replace("10089 32 29","10090 32 29")]:
		_write(path,malformed);check(not q.load_local(tmp).ok and q.rows.is_empty(),"fail closed malformed")
	DirAccess.remove_absolute(tmp+"/ini/Questinfo.dat");DirAccess.remove_absolute(tmp+"/ini");DirAccess.remove_absolute(tmp)
	check(not q.load_local(tmp).ok,"missing source does not fabricate")
	var args=OS.get_cmdline_user_args()
	if args.size()==1:_exercise(args[0],true)
	print(JSON.stringify({"passed":passed,"failed":failed,"actual_sample":args.size()==1}))
	quit(0 if failed.is_empty() else 1)
