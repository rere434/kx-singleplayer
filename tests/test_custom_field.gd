extends SceneTree
const P=preload("res://game/custom_field.gd")
var good={"enabled":true,"schema":P.SCHEMA,"maps":{"5topure05-01":["841100","420100"]}}
var n=0;var bad=[]
func ok(v:bool,label_:String):
	n+=1
	if not v:bad.append(label_);printerr("ERR ",label_)
func file(txt):
	var f=FileAccess.open(P.FILE,FileAccess.WRITE);f.store_string(txt);f=null
func pump(s):
	var lim=Time.get_ticks_msec()+35000
	while s.phase in ["models","terrain","index"] and Time.get_ticks_msec()<lim:s.step()
func _initialize():run.call_deferred()
func run():
	var home=OS.get_environment("HOME").simplify_path()
	if not home.get_file().begins_with("kx-custom-field-") or not ProjectSettings.globalize_path(P.FILE).simplify_path().begins_with(home+"/"):quit(2);return
	var root_="";var e=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
		if a.begins_with("--supplement-root="):e=a.trim_prefix("--supplement-root=")
	if not root_.simplify_path().begins_with(home+"/"):quit(2);return
	ok(not P.hint("bamboo").ok,"absent disabled")
	for malformed in ["[]","{","1",JSON.stringify({"schema":P.SCHEMA,"enabled":1,"maps":{}}),JSON.stringify({"schema":P.SCHEMA,"enabled":true,"maps":{},"silver":500}),"x".repeat(33000)]:
		file(malformed);ok(not P.hint("bamboo").ok,"bad JSON/structure/length refused")
	for k in ["../bamboo","bad.dmap","C:/x","fixture","training","set/one",""]:
		var d=good.duplicate(true);d.maps={};d.maps[k]=["1","2"];file(JSON.stringify(d));ok(not P.hint(k).ok,"refuse file injection/pseudo world: "+k)
	for a in [[1,"2"],["01","2"],["2","2"],["-1","2"],["1.5","2"],["123456789","2"],["1","2","3"],{"types":["1","2"],"reward":99}]:
		var d=good.duplicate(true);d.maps["5topure05-01"]=a;file(JSON.stringify(d));ok(not P.hint("5topure05-01").ok,"deny malformed ids or reward payload")
	var d=good.duplicate(true);d.enabled=false;file(JSON.stringify(d));ok(not P.hint("5topure05-01").ok,"explicit false")
	file(JSON.stringify(good));ok(not P.hint("southgate").ok and P.hint("5topure05-01").ok,"per-map grant only")
	d=good.duplicate(true);d.maps["centercity03"]=["841100","420100"];file(JSON.stringify(d));var q=P.new();ok(not q.start(root_,e,"centercity03") and q.why.contains("实体"),"table-only not a physical map")
	for spec in [["99999999","420100"],["841100","200110"]]:
		d=good.duplicate(true);d.maps.fifth=spec;file(JSON.stringify(d));q=P.new();q.start(root_,e,"fifth");pump(q);ok(q.phase=="failed","unlinked id or same-look aliases refused: "+str(spec))
	d=good.duplicate(true);d.maps.fifth=["841100","420100"];file(JSON.stringify(d));q=P.new();q.start(root_,e,"fifth");pump(q)
	ok(q.phase=="ready" and q.pool.checked.size()==2,"new physical map selects exact two looks")
	var path=root_.path_join("c3/monster/101/401.c3");var tmp=path+".fixture-off"
	ok(DirAccess.rename_absolute(path,tmp)==OK,"hide a private-copy original action after verification")
	ok(not q.current(root_,e,"fifth") and q.why.contains("已变化"),"stale geometry denied at confirm")
	q=P.new();q.start(root_,e,"fifth");pump(q)
	ok(q.phase=="failed" and q.why.contains("401.c3"),"missing source action never falls back to idle")
	ok(DirAccess.rename_absolute(tmp,path)==OK,"restore private temporary source")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.FILE));print("CUSTOM_FIELD_RULES ",JSON.stringify({"checks":n,"failed":bad}));quit(0 if bad.is_empty() else 1)
