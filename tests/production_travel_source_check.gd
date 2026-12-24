extends SceneTree
## No profile or slot required. User's own actual full resource root only.
const P=preload("res://game/production_travel.gd")
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	if not args.has("--source"):print("PRODUCTION_TRAVEL_SOURCE_CHECK ",JSON.stringify({"status":2,"reason":"missing --source"}));quit(2);return
	var p=P.new()
	if not p.begin(args["--source"],args.get("--supplement",""),true):
		print("PRODUCTION_TRAVEL_SOURCE_CHECK ",JSON.stringify({"status":2,"source":p.summary(),"no_player_slot":true}));quit(2);return
	var ticks=0
	while p.phase in ["checking","finding"] and ticks<100000:p.step(256,70000);ticks+=1
	var ok=p.phase=="ready" and p.fresh()
	print("PRODUCTION_TRAVEL_SOURCE_CHECK ",JSON.stringify({"status":0 if ok else 1,"source":p.summary(),"no_player_slot":true,"no_live_player_transfer":true,"config_enabled":P.config().get("enabled",false)}));quit(0 if ok else 1)
