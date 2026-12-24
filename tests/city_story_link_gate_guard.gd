extends SceneTree
## Model only, authored ground fixture; a valid two-map task contract
## must NOT permit 3601 acceptance if the three-map connector is disabled.
const PanelModel=preload("res://quests/handoff/panel.gd")
const City=preload("res://quests/local_routes/city_story_link.gd")
const Link=preload("res://quests/local_routes/desert_story_link.gd")
var n=0
var fail=[]
func _initialize():call_deferred("run")
func chk(v:bool,s:String):
	print("CITY_GATE ",s," ",v)
	if v:n+=1
	else:fail.append(s)
func run():
	var source="";var real=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fixture="):source=a.trim_prefix("--fixture=")
		elif a.begins_with("--original="):real=a.trim_prefix("--original=")
	var panel=PanelModel.new()
	var cfg=Link.config()
	if cfg.is_empty() or cfg.enabled or source=="" or real=="":panel.free();quit(2);return
	# Read source under the authored two-floor fixture, never complete an actual
	# task or run writer. Here quest endpoints are independently admitted.
	var out=panel._read("3601",source,"",[Link.CAVE,Link.DESERT,City.CITY],100,[])
	panel.selected="3601";panel.links["3601"]=out.link
	chk(out.rows["3601"].readiness().ok and out.link!=null and not out.link.ready and not panel.city_ready() and not panel.city_ready(true),
		"two endpoint model can be valid but disabled three-map bridge blocks new acceptance before any F")
	panel.selected="3602";panel.links.clear()
	chk(not panel.city_ready() and not panel.city_ready(true),"missing bridge locks second task independently")
	panel.selected="3600";chk(panel.city_ready() and panel.city_ready(true),"existing real cave 3600 unaffected")
	var city=City.new()
	chk(not city.prepare(real,"",{Link.C:Link.CAVE,Link.D:Link.DESERT,City.CITY_DOMAIN:City.CITY}) and city.why.contains("newdesert.dmap"),"actual cloud source cannot pretend absent middle DMAP")
	panel.free()
	print("CITY_GATE_DONE ",n,"/",n+fail.size());quit(0 if fail.is_empty() else 1)
