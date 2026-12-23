extends SceneTree
# Synthetic fixtures only. Temporary directory created fresh, never points at installed game assets/saves.
const Journal=preload("res://app/quest_journal_model.gd")
const LocalArt=preload("res://app/quest_journal_skin.gd")
const Source=preload("res://game/source_quest.gd")
var tests_ok=0
var fails=[]
func c(test:bool,s:String)->void:
	if test:tests_ok+=1
	else:fails.append(s)
func linefile(path:String,body:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(body);f.close()
func _initialize()->void:call_deferred("run")
func run()->void:
	var j=Journal.new();j.setup("",{})
	c(j.phase()==-1 and j.current_id()=="" and j.destination().is_empty(),"missing sources fail closed")
	c(j.rows_for("available").is_empty() and j.rows_for("archive").is_empty(),"missing root cannot invent tasks")
	var skin=LocalArt.new();skin.root=""
	c(skin.image("missionbg1")==null and skin.image("../bad")==null and skin.count==0,"missing and traversal assets refused")
	var dir=DirAccess.create_temp("kx-journal-model-",false)
	if dir==null:push_error("cannot create isolated temporary fixture");quit(2);return
	var root_path=dir.get_current_dir();dir.make_dir("ini")
	linefile(root_path.path_join("ini/Questinfo.dat"),"[quest_id:901]\nName=MockOne\nContent=[chk_world 999]\nBeginNpcID=[A 1 10089 1 1]\n[quest_id:902]\nName=OtherZone\nBeginNpcID=[A 1 10088 1 1]\n[quest_id:3752]\nName=Tutorial\nIntentionDesp=EofIncluded")
	linefile(root_path.path_join("ini/QuestInfo2.dat"),"[quest_id:901]\nName=DifferentSource\nFinishNpcID=[B 2 10089 1 1]")
	j.setup(root_path,{})
	c(j.phase()==-1 and j.rows_for("active").is_empty(),"unsupported partial source cannot become active")
	var q=j.rows_for("archive")
	c(q.size()==3,"target scope and teaching only")
	if q.size()==3:
		c(q[0].id=="901" and q[1].id=="901" and q[0].book!=q[1].book,"duplicate ID in another file is a separate preview")
		c(q[2].intentiondesp=="EofIncluded","literal EOF with no newline parsed")
		c(q[0].status=="archive" and q[1].status=="archive" and q[0].get("content",q[1].get("content",""))=="[chk_world 999]","unknown tokens and duplicate sources do not grant quests")
	c(j.clean_goal("找[npc Fiction 12 34 5 6]；[chk_world 9]")=="找Fiction；[chk_world 9]","display one valid NPC, do not act on unknown tags")
	var src=Source.new();src.cfg={"quest_ids":["11","12"]};src.rows={"11":{"name":"one","start":{"id":"a"},"end":{"id":"b"}},"12":{"name":"two","start":{"id":"b"},"end":{"id":"c"}}}
	var states=[["available","locked","11","a"],["active","locked","11","b"],["done","available","12","b"],["done","active","12","c"],["done","done","",""]]
	for i in 5:
		var p={"money":987,"actors":["mock"],"source_clue_earring":{"version":1,"phase":i,"earring":1 if i==1 else 0}}
		var before=p.duplicate(true);j.setup("",p,src)
		c(j.state_for("11")==states[i][0] and j.state_for("12")==states[i][1],"state phase"+str(i))
		c(j.current_id()==states[i][2] and str(j.destination().get("id",""))==states[i][3],"destination phase"+str(i))
		c(j.state_for("other")=="archive" and p==before,"no writes or unknown unlock phase "+str(i))
	for bad in [{"version":1,"phase":19,"earring":0},{"version":1,"phase":0.2,"earring":0},{"version":1,"phase":0,"earring":1}]:
		var p={"source_clue_earring":bad};j.setup("",p,src);c(j.phase()==-1 and j.rows_for("available").is_empty(),"corrupt source progress refused")
	dir.remove("ini/Questinfo.dat");dir.remove("ini/QuestInfo2.dat");dir.remove("ini");DirAccess.remove_absolute(root_path)
	print("JOURNAL_MODEL ",JSON.stringify({"passed":tests_ok,"failures":fails}))
	quit(0 if fails.is_empty() else 1)
