extends SceneTree
const Proof=preload("res://world/shop_proof.gd")
const M=preload("res://game/blessing_experience.gd")
var count=0;var errors=[]
func ck(q,msg):
	count+=1;if not q:errors.append(msg);printerr("FAIL ",msg)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=1:quit(3);return
	var r=Proof.new();r.load_facts(a[0]);var fact=r.records.get("1693",{})
	ck(fact.get("cell")==[306,260] and fact.get("map_pin")==[303,260],"exact navigation vs source flag")
	ck(fact.get("nickname")=="通宝仙" and fact.get("domain")=="1000" and fact.get("kind")=="blessing_site" and fact.get("quest")=="","no invented quest or seller")
	ck(r.current(true,"blessing_site"),"native NPC + flag + nav + logical map")
	var n=[r._one(r._rows(r._text(r._load("NpcID.dat"))),"sect","1693")]
	var f=[r._one(r._rows(r._text(r._load("MapFlagNPC.ini"))),"sect","1693")]
	var v=[r._one(r._rows(r._text(r._load("MapDestination.ini"))),"sect","神祝双倍经验")]
	for k in ["npcid","mapid","mark","pos","type"]:
		var bad=v.duplicate(true);bad[0][k]="x";ck(r.blessing_record(n,f,bad).is_empty(),"bad native nav "+k)
	for k in ["mapid","pos","ani","tips"]:
		var bad=f.duplicate(true);bad[0][k]="x";ck(r.blessing_record(n,bad,v).is_empty(),"bad native flag "+k)
	ck(r.blessing_record(n+n,f,v).is_empty() and r.blessing_record(n,f+f,v).is_empty() and r.blessing_record(n,f,v+v).is_empty(),"ambiguous candidates rejected")
	ck(r.blessing_record([],f,v).is_empty(),"native name required")
	var b=M.new();ck(b.prepare(a[0]) and b.fresh(true) and b.practice.rows.size()==3,"same original M49 model and signed membership paths")
	ck(not b.available({},M.Rest.now()).ok and not b.grant({},M.Rest.now()).ok,"no free benefit without authentic signed membership")
	print("BLESSING_COUNTER_GUARD ",JSON.stringify({"checks":count,"errors":errors}));quit(0 if errors.is_empty() else 1)
