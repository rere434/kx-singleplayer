extends SceneTree
const C=preload("res://game/story_contract.gd")
var ok=0
var bad=[]
func check(v:bool,label_:String):
	if v:ok+=1
	else:bad.append(label_);push_error(label_)
func put(path:String,data:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(data);f.close()
func mockrow(id:String,pr:String,a:String,b:String,cond:String,prize:String)->String:
	return "[quest_id:%s]\nName=Test %s\nLv_min=87\nLv_max=300\nprequest=%s\nBeginNpcID=[%s]\nFinishNpcID=[%s]\nIntentAmount=1\nIntention0=[npc %s][%s]\nIntentionDesp=Mock goal\nContent=Mock story\nPrize=%s\nCanAccept=0\nAuto=2\n"%[id,id,pr,a,b,b,cond,prize]
func walk(root_path:String,who:Dictionary)->Dictionary:
	return {"source":root_path,"external":true,"map":C.PHYSICAL,"poi_domain":C.MAP,"poi_cell":who.cell.duplicate(),"poi_npc_id":who.id,"cell":who.cell.duplicate(),"engaged":false,"steps_left":0}
func exercise(dir:String,actual:bool,native:bool=false)->void:
	var c=C.new();check(c.load_local(dir,100,""),"load "+str(actual)+" "+c.why)
	if c.why!="":return
	var p={"level":13,"xp":37,"gold":200,"inventory":{"mock":"untouched"},"source_clue_earring":{"version":1,"phase":4,"earring":0}}
	var X=preload("res://game/experience_progression.gd")
	if native:
		var cur=preload("res://game/experience_curve.gd").new();check(cur.open(dir).ok,"actual source curves for controlled quest receipt test")
		p.created_role={"name":"独立任务核验"};p.xp=0;var proposed=X.enroll(p,cur,1,20)
		if not proposed.ok:check(false,"source curve enrollment");return
		p[X.KEY]=proposed.marker;p.xp=37
	var before=p.duplicate(true);var durable={};var saves=[0];var income=0;var expected=p.duplicate(true)
	var writer=func(candidate:Dictionary):
		durable.data=JSON.parse_string(JSON.stringify(candidate));saves[0]+=1;return {"ok":true}
	for n in range(6):
		var s=c.status(p)
		if not s.ok:check(false,"active stage "+str(n)+" "+str(s));return
		var d:Dictionary=s.destination;var v=Vector2i(d.cell[0],d.cell[1]);var w=walk(dir,d);var checkpoint=p.duplicate(true)
		check(s.stage==n and s.row.id==C.IDS[floori(n*.5)],"order "+str(n))
		for wrong in [{"source":"other"},{"external":false},{"map":"bamboo"},{"poi_domain":"99"},{"poi_npc_id":"999"},{"cell":[0,0]},{"engaged":true},{"steps_left":10}]:
			var u=w.duplicate(true);u.merge(wrong,true)
			check(not c.advance(p,u,C.MAP,d.id,v,n,writer).ok and p==checkpoint,"bad location "+str(n)+str(wrong))
		check(not c.advance(p,w,C.MAP,d.id,v,n+1,writer).ok and p==checkpoint,"stale click")
		check(not c.advance(p,w,C.MAP,d.id,v,n,func(_cand):return {"ok":false}).ok and p==checkpoint,"writer rollback")
		var award=int(s.row.actual_xp)
		var res=c.advance(p,w,C.MAP,d.id,v,n,writer)
		check(res.ok and p[C.KEY].stage==n+1 and JSON.parse_string(JSON.stringify(p))==durable.data,"one transaction persisted")
		check(not c.advance(p,w,C.MAP,d.id,v,n,writer).ok and saves[0]==n+1,"one receipt after repeated click")
		p=durable.data.duplicate(true)
		check(c.status(p).ok and c.status(p).stage==n+1,"restored state readable")
		check(c.status(p).bag.size()==(1 if n==0 else 0) and int(c.status(p).bag.get(C.ITEM,0))==(1 if n==0 else 0),"earring gained/removed exactly once")
		if n%2==1:income+=award
		if native:
			var gain=award if n%2==1 else 0;var plan=X.apply_hero(expected,gain,100)
			check(plan.ok and p.level==expected.level and p.xp==expected.xp and p[X.KEY]==JSON.parse_string(JSON.stringify(before[X.KEY])),"actual original task receipt uses selected non-linear source curve once")
		else:check(int(p.level)*100+int(p.xp)==1337+income,"actual XP conversion; no second rewards")
	check(c.status(p).done and c.status(p).receipts.size()==3,"three real separate receipts")
	check(p.gold==200 and p.inventory==before.inventory and p.source_clue_earring==JSON.parse_string(JSON.stringify(before.source_clue_earring)),"isolated from gear/gold/old practice")
	var invalid=p.duplicate(true);invalid[C.KEY].bag[C.ITEM]=3;check(not c.status(invalid).ok,"corrupt bag blocked")
	var empty={"level":13,"xp":0};var at=c._cfg({"local_min_level":18});check(at and c.status(empty).has("blocked"),"local minimum applied")
	check(c._cfg({"entry_gate":"disabled_without_3547"}) and c.status(empty).has("blocked"),"no invented prerequisite when disabled")
	var p2={"level":13,"xp":0,C.KEY:{"version":1,"stage":2,"bag":{},"receipts":[{"id":"3548","xp":45,"yuanying":0}]}}
	check(c._cfg({"server_dialog_check":"disabled_without_server"}) and c.status(p2).has("blocked"),"no fake server flag")
	print("contract "+str(actual)+": actual sum "+str(income)+" start/finish "+str(p.level)+"/"+str(p.xp))
func _initialize()->void:call_deferred("run")
func run()->void:
	var tmp=DirAccess.create_temp("kx-story-")
	if not tmp:quit(1);return
	var dir=tmp.get_current_dir();tmp.make_dir_recursive("ini/sdb_tsv")
	var a="Alpha 4176 10089 2 1";var b="Beta 4175 10089 4 1";var z="Gamma 4177 10089 5 2"
	var src=mockrow("3548","3547",a,b,"chk_item 1 2011200 1","经验:11300 元婴经验:12700")+mockrow("3549","3548",b,z,"chk_quest 4979 0 1 1","经验:11900 元婴经验:13700")+mockrow("3550","3549",z,a,"chk_quest 4979 0 1 1","经验:16300 元婴经验:13200")
	var q=dir+"/ini/Questinfo.dat";var item=dir+"/ini/sdb_tsv/ItemType.tsv"
	put(q,src);put(item,"uID\tszName\n2011200\tSyntheticItem\n");exercise(dir,false)
	for modsrc in [src+src,src.replace("[npc Beta 4175","[npc Beta 4900"),src.replace("chk_quest 4979","chk_quest 0"),src.replace("经验:11300","礼袋:1")]:
		put(q,modsrc);check(not C.new().load_local(dir,100,""),"source drift fail closed")
	put(q,src);put(item,"uID\tszName\n2011200\tA\n2011200\tB\n");check(not C.new().load_local(dir,100,""),"ambiguous item denied")
	var ov=dir+"/override.json";put(ov,'{"hero_xp_divisor":0}');check(not C.new().load_local(dir,100,ov),"bad override denied")
	var args=OS.get_cmdline_user_args()
	if args.size()==1:exercise(args[0],true);exercise(args[0],true,true)
	print("STORY_CONTRACT ",JSON.stringify({"passed":ok,"fails":bad}));quit(0 if bad.is_empty() else 1)
