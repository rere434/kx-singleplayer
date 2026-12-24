extends SceneTree
## Original-free renderer contract tests. Fabricated marker bytes exercise digest binding only, not C3 baking.
const Host=preload("res://world/map_scene_effects.gd")
const Reader=preload("res://world/source_reader.gd")
var good=0
var bad=0
func check(flag:bool,tag:String):
	if flag:good+=1
	else:bad+=1;printerr("FAIL: "+tag)
func write_(p:String,bytes:PackedByteArray):
	DirAccess.make_dir_recursive_absolute(p.get_base_dir());var f=FileAccess.open(p,FileAccess.WRITE);f.store_buffer(bytes)
func j(p:String,obj):write_(p,JSON.stringify(obj).to_utf8_buffer())
func _initialize():call_deferred("test")
func test():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("--fixture-dir="):quit(2);return
	var tmp=args[0].trim_prefix("--fixture-dir=")
	if not tmp.is_absolute_path() or not DirAccess.dir_exists_absolute(tmp) or not DirAccess.open(tmp).get_files().is_empty() or not DirAccess.open(tmp).get_directories().is_empty():quit(2);return
	var src=tmp.path_join("src");var cache=tmp.path_join("cache");var key="spark";var dir="c3/effect/scene/fx/spark";var sources=[]
	for name_ in ["a.c3","color.dds"]:
		var p=dir+"/"+name_;var data=("unit-test-only "+name_).to_utf8_buffer();write_(src.path_join(p),data)
		sources.append({"path":p,"size":data.size(),"sha256":FileAccess.get_sha256(src.path_join(p))})
	var mapfile="map/map/testmap.dmap";write_(src.path_join(mapfile),"unit-test-map".to_utf8_buffer());var hash_=FileAccess.get_sha256(src.path_join(mapfile))
	var im=Image.create(20,10,false,Image.FORMAT_RGBA8);im.fill(Color.RED);im.fill_rect(Rect2i(10,0,10,10),Color.GREEN)
	var rel="atlases/spark.webp";write_(cache.path_join(rel),im.save_webp_to_buffer(true))
	var g={"status":"ready","binding":Host.BINDING,"src":rel,"sha256":FileAccess.get_sha256(cache.path_join(rel)),"sources":sources,"source_dir":dir,"cellW":10,"cellH":10,"cols":2,"frames":2,"fps":5,"duration":0.4,"anchor":[0.5,0.8],"map_width":40,"map_height":20}
	var cat={"schema":"kx.local.scene-effects/1","maps":{"testmap":{"path":mapfile,"sha256":hash_,"state":"typed","placements":4,"keys":{"spark":3,"absent":1}}},"groups":{"spark":g}}
	var path=cache.path_join("scene_effects.json");j(path,cat)
	var r=Reader.new();r.open(src);var fx=Host.new()
	var recs=[{"key":"spark","record":8,"xy":[400,500],"raw6":[0.,0.,0.,1.,1.,1.]},{"key":"spark","record":9,"xy":[410,575],"raw6":[0.,0.,0.,.2,.2,.2]},{"key":"spark","record":10,"xy":[410,575],"raw6":[10.,0.,0.,1.,1.,1.]},{"key":"absent","record":11,"xy":[410,580],"raw6":[0.,0.,0.,1.,1.,1.]}]
	var m={"id":"testmap","cols":10,"rows":10,"picture":Vector2(300,300),"object_scan":{"status":"typed","effects":recs}}
	var opts={"mode":"calibrated_only","loop":true}
	var cal={"schema":"kx.scene-anchors/1","maps":{"testmap":{"sha256":hash_,"anchors":[{"record":8,"key":key,"world":[50,60]},{"record":9,"key":key,"world":[60,135]}]}}}
	var p=Node2D.new();root.add_child(p)
	fx.start(r,m,hash_,p,cache,opts,cal)
	if fx.audit.shown!=2:printerr("source audit: ",fx.audit)
	check(fx.audit.shown==2 and p.get_child_count()==2 and fx.audit.not_bound.get("unverified_transform")==1 and fx.audit.not_bound.get("missing_or_partial_group")==1,"two exact source placements, missing and unsupported rotations withheld")
	if p.get_child_count()==2:
		var first=p.get_child(0);var second=p.get_child(1)
		check(first.position==Vector2(50,60) and second.position==Vector2(60,135),"actual record positions are distinct")
		check(first.offset==Vector2(-5,-8) and second.scale.is_equal_approx(Vector2(.8,.4)),"normalized anchor and per-record uniform scale")
		check(first.get_meta("source_effect_key")=="spark" and first.get_meta("map_effect_record")==8,"source identity preserved")
		fx.step(.21);check(first.region_rect==Rect2(10,0,10,10),"original-free two-frame atlas advances")
		fx.step(.41);check(first.region_rect==Rect2(0,0,10,10),"loop wraps")
	for n in p.get_children():n.free()
	opts.loop=false;fx.start(r,m,hash_,p,cache,opts,cal);fx.step(.81)
	check(p.get_child_count()==2 and p.get_child(0).region_rect==Rect2(10,0,10,10),"explicit once holds final frame")
	for n in p.get_children():n.free()
	var wrong=cal.duplicate(true);wrong.maps.testmap.anchors[1].world=[61,135];fx.start(r,m,hash_,p,cache,opts,wrong)
	check(fx.audit.shown==0 and fx.audit.state=="unverified_placement","disagreeing surveyed anchors")
	fx.start(r,m,hash_,p,cache,{"mode":"preview_cave","loop":true},{})
	check(fx.audit.shown==0 and fx.audit.state=="unverified_placement","no projection or filename-based default for other maps")
	var wrongmap=cat.duplicate(true);wrongmap.maps.testmap.sha256="0".repeat(64);j(path,wrongmap)
	fx.start(r,m,hash_,p,cache,opts,cal);check(fx.audit.state=="changed_map" and not fx.audit.shown,"DMAP source must match")
	for broken in [["sha256","1".repeat(64)],["status","partial"],["binding","similar_name"],["cellW",20000],["anchor",[2,0]],["src","../atlas.webp"]]:
		var mod=cat.duplicate(true);mod.groups.spark[broken[0]]=broken[1];j(path,mod);fx.start(r,m,hash_,p,cache,opts,cal)
		check(not fx.audit.shown,"reject "+str(broken[0]))
	j(path,cat);write_(src.path_join(dir+"/a.c3"),"changed sample".to_utf8_buffer());r.open(src);fx.start(r,m,hash_,p,cache,opts,cal)
	check(not fx.audit.shown,"source mismatch invalidates ready cache")
	write_(src.path_join(dir+"/a.c3"),"unit-test-only a.c3".to_utf8_buffer());write_(src.path_join(dir+"/extra.c3"),"extra".to_utf8_buffer());r.open(src);fx.start(r,m,hash_,p,cache,opts,cal)
	check(not fx.audit.shown,"additional C3 invalidates source set")
	DirAccess.remove_absolute(src.path_join(dir+"/extra.c3"));DirAccess.make_dir_recursive_absolute(src.path_join("c3/effect/scene/other/spark"));r.open(src)
	fx.start(r,m,hash_,p,cache,opts,cal);check(not fx.audit.shown,"same key in two directories refused")
	fx.start(r,m,hash_,p,cache,{"mode":"off","loop":true},cal);check(fx.audit.state=="off" and not fx.audit.shown,"fully disabled")
	p.free();print("SCENE_EFFECT_RUNTIME_PASS ",good,"/",good+bad);quit(0 if bad==0 else 1)
