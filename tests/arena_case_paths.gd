extends SceneTree
const Lookup=preload("res://runtime/local_path.gd")
const Index=preload("res://runtime/local_catalog.gd")
const Intro=preload("res://app/first_steps.gd")
const Arena=preload("res://app/arena.gd")
var checks=[]
var errors=[]
func ck(ok:bool,what:String):
	if ok:checks.append(what)
	else:errors.append(what)
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var src=args[0];var bad=args[1];var scan=Index.scan(src)
	ck(scan.ok,"mixed root scanned")
	ck(Lookup.file(src,"c3/3dbattle/6000/1.dds").ends_with("/C3/3DBATTLE/6000/1.DdS"),"preserve real path")
	ck(Intro.first_background_issue(src,scan)=="","four source files on actual casing")
	ck(Lookup.file(src,"c3/../secret")=="" and Lookup.file(src,"/c3/file")=="" and Lookup.file(src,"c3//file")=="","invalid component rejected")
	var a=Arena.new()
	ck(a._make_geo(src) and a.bg_meshes.size()==2,"both supplied original background meshes renderable")
	a.free()
	ck(Lookup.file(bad,"c3/3dbattle/6000/1.c3")=="","case collision rejected")
	ck(Lookup.file(bad,"c3/3dbattle/6000/2.dds")=="","link never selected")
	print("ARENA_CASE ",JSON.stringify({"passed":checks.size(),"failed":errors,"checks":checks}));quit(0 if errors.is_empty() else 1)
